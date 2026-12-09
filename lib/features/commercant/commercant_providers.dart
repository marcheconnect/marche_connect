// =====================================================================
//  commercant_providers.dart : DONNÉES et ACTIONS de l'espace commerçant
//
//  - Données : mon étal, mes produits, commandes reçues (EN DIRECT
//    pour les commandes : Firestore pousse chaque changement).
//  - Actions (CommercantActions) : chaque action appelle le repository
//    PUIS « invalide » la liste concernée → elle se recharge et l'écran
//    se met à jour tout seul.
// =====================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/models.dart';
import '../../data/repositories/providers.dart';
import '../auth/session_provider.dart';
import '../commande/commande_providers.dart';
import '../vitrine/vitrine_providers.dart';

/// Identifiant de l'étal du commerçant connecté (null pour les autres rôles).
final monEtalIdProvider = Provider<String?>(
  (ref) => ref.watch(sessionProvider)?.etalId,
);

final monEtalProvider = FutureProvider.autoDispose<Etal?>((ref) async {
  final id = ref.watch(monEtalIdProvider);
  if (id == null) return null;
  return ref.watch(etalRepositoryProvider).trouverEtal(id);
});

/// TOUS mes produits, épuisés compris (le commerçant voit tout son stock).
final mesProduitsProvider = FutureProvider.autoDispose<List<Produit>>((
  ref,
) async {
  final id = ref.watch(monEtalIdProvider);
  if (id == null) return [];
  return ref
      .watch(produitRepositoryProvider)
      .listerProduits(id, inclureEpuises: true);
});

/// Commandes reçues par mon étal, EN DIRECT, la plus récente en premier.
/// Firestore pousse chaque nouvelle commande ou changement de statut.
final commandesRecuesProvider = StreamProvider.autoDispose<List<Commande>>((
  ref,
) {
  final id = ref.watch(monEtalIdProvider);
  if (id == null) return Stream.value(const <Commande>[]);
  return ref.watch(commandeRepositoryProvider).suivreCommandesDeLEtal(id);
});

/// Nombre de commandes qui attendent une réponse (pastille de l'onglet).
final nbCommandesEnAttenteProvider = Provider.autoDispose<int>((ref) {
  final liste = ref.watch(commandesRecuesProvider).value ?? [];
  return liste.where((c) => c.statut == StatutCommande.enAttente).length;
});

/// Réclamations reçues par MON étal (seul le commerçant les voit).
final reclamationsEtalProvider = FutureProvider.autoDispose<List<Litige>>((
  ref,
) async {
  final id = ref.watch(monEtalIdProvider);
  if (id == null) return [];
  return ref.watch(litigeRepositoryProvider).listerLitigesDeLEtal(id);
});

/// Nombre de réclamations encore ouvertes (pastille de l'onglet).
final nbReclamationsOuvertesProvider = Provider.autoDispose<int>((ref) {
  final liste = ref.watch(reclamationsEtalProvider).value ?? [];
  return liste.where((l) => l.estOuvert).length;
});

// ---------------------------------------------------------------------
//  ACTIONS
// ---------------------------------------------------------------------

class CommercantActions {
  CommercantActions(this._ref);

  final Ref _ref;

  // ---------- Création de l'étal ----------

  /// Premier passage d'un commerçant inscrit : il n'a pas encore d'étal.
  /// On crée l'étal dans Firestore (le profil reçoit son etalId dans la
  /// même écriture), puis on met la SESSION à jour : tous les écrans de
  /// l'espace commerçant se rechargent avec le nouvel étal.
  Future<Etal> creerMonEtal({
    required String nom,
    required String telephone,
    required String marche,
    required Commune commune,
    required String emplacement,
    required List<CategorieProduit> categories,
  }) async {
    final utilisateur = _ref.read(sessionProvider);
    if (utilisateur == null || utilisateur.role != Role.commercant) {
      throw StateError('Seul un compte commerçant peut créer un étal.');
    }

    final etal = await _ref
        .read(etalRepositoryProvider)
        .creerEtal(
          Etal(
            id: '', // attribué par Firestore
            nom: nom.trim(),
            nomCommercant: utilisateur.nom,
            telephone: telephone.trim(),
            marche: marche.trim(),
            commune: commune,
            emplacement: emplacement.trim(),
            categories: categories,
          ),
        );

    _ref
        .read(sessionProvider.notifier)
        .connecter(utilisateur.copyWith(etalId: etal.id));
    _ref.invalidate(etalsFiltresProvider);
    return etal;
  }

  // ---------- Produits ----------

  /// UX-04 : Disponible ⇄ Épuisé en un geste.
  Future<void> basculerDisponibilite(Produit produit) async {
    await _ref
        .read(produitRepositoryProvider)
        .basculerDisponibilite(produit.id);
    _ref.invalidate(mesProduitsProvider);
  }

  /// MAR-03 : nouveau prix (les commandes déjà passées gardent l'ancien).
  Future<void> changerPrix(Produit produit, int nouveauPrix) async {
    await _ref
        .read(produitRepositoryProvider)
        .changerPrix(produit.id, nouveauPrix);
    _ref.invalidate(mesProduitsProvider);
    // La vitrine du client montre aussitôt le nouveau prix (et l'ancien barré).
    _ref.invalidate(produitsEtalProvider);
  }

  Future<Produit> ajouterProduit({
    required String nom,
    required int prix,
    required UniteVente unite,
    required CategorieProduit categorie,
    String? description,
    String? photoUrl,
  }) async {
    final etalId = _ref.read(monEtalIdProvider)!;
    final produit = await _ref
        .read(produitRepositoryProvider)
        .ajouterProduit(
          etalId: etalId,
          nom: nom,
          prix: prix,
          unite: unite,
          categorie: categorie,
          description: description,
          photoUrl: photoUrl,
        );
    // L'étal apparaît aussi dans le rayon de ce nouvel article.
    await _ref
        .read(etalRepositoryProvider)
        .ajouterCategorie(etalId, categorie);
    _ref.invalidate(mesProduitsProvider);
    _ref.invalidate(monEtalProvider);
    _ref.invalidate(etalsFiltresProvider);
    return produit;
  }

  /// Annonce (ou arrête) les soldes de la boutique : le bandeau « SOLDES »
  /// apparaît tout de suite chez les clients.
  Future<void> modifierSolde({required bool enSolde, int? remise}) async {
    await _ref
        .read(etalRepositoryProvider)
        .modifierSolde(
          _ref.read(monEtalIdProvider)!,
          enSolde: enSolde,
          remise: remise,
        );
    _ref.invalidate(monEtalProvider);
    _ref.invalidate(etalsFiltresProvider);
    _ref.invalidate(etalProvider);
  }

  /// Ouvre ou ferme l'étal : fermé, il apparaît grisé chez les clients.
  Future<void> modifierOuverture({required bool ouvert}) async {
    await _ref
        .read(etalRepositoryProvider)
        .modifierOuverture(_ref.read(monEtalIdProvider)!, ouvert: ouvert);
    _ref.invalidate(monEtalProvider);
    _ref.invalidate(etalsFiltresProvider);
    _ref.invalidate(etalProvider);
  }

  // ---------- Commandes ----------

  Future<void> changerStatut(Commande commande, StatutCommande statut) async {
    // La liste des commandes est un flux : Firestore la met à jour seul.
    await _ref
        .read(commandeRepositoryProvider)
        .changerStatut(commande.id, statut);
  }

  /// Réponse du commerçant à une réclamation de SON étal.
  Future<void> repondreLitige(
    Litige litige, {
    required StatutLitige decision,
    required String reponse,
  }) async {
    await _ref
        .read(litigeRepositoryProvider)
        .traiter(litige.id, decision: decision, reponse: reponse);
    _ref.invalidate(reclamationsEtalProvider);
    _ref.invalidate(litigeDeCommandeProvider(litige.commandeId));
  }

  /// Mode assisté : commande saisie pour un client sans smartphone.
  /// Le commerçant la saisit lui-même : elle est confirmée d'office.
  Future<Commande> creerCommandeAssistee({
    required String nomClient,
    required String telephoneClient,
    required List<LigneCommande> lignes,
    required MoyenPaiement moyenPaiement,
  }) async {
    final repo = _ref.read(commandeRepositoryProvider);
    final commande = await repo.creerCommande(
      etalId: _ref.read(monEtalIdProvider)!,
      nomClient: nomClient,
      telephoneClient: telephoneClient,
      lignes: lignes,
      modeLivraison: ModeLivraison.retrait,
      moyenPaiement: moyenPaiement,
      saisieAssistee: true,
    );
    final confirmee = await repo.changerStatut(
      commande.id,
      StatutCommande.confirmee,
    );
    return confirmee;
  }
}

final commercantActionsProvider = Provider<CommercantActions>(
  (ref) => CommercantActions(ref),
);
