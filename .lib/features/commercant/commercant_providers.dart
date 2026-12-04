
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/models.dart';
import '../../data/repositories/providers.dart';
import '../auth/session_provider.dart';
import '../vitrine/vitrine_providers.dart';

final monEtalIdProvider = FutureProvider<String?>((ref) async {
  final session = ref.watch(sessionProvider);
  final auth = FirebaseAuth.instance;
  final firestore = FirebaseFirestore.instance;

  final uid = auth.currentUser?.uid;

  if (uid == null) return null;

  // 1. Chercher l'identifiant dans le profil Firestore.
  final profil = await firestore.collection('utilisateurs').doc(uid).get();

  final idProfil = profil.data()?['etalId']?.toString();

  if (idProfil != null && idProfil.isNotEmpty) {
    return idProfil;
  }

  // 2. Chercher directement l'étal par son propriétaire.
  final resultat = await firestore
      .collection('etals')
      .where('proprietaireUid', isEqualTo: uid)
      .limit(1)
      .get();

  if (resultat.docs.isNotEmpty) {
    return resultat.docs.first.id;
  }

  // 3. Dernier recours : identifiant de session.
  final idSession = session?.etalId;

  if (idSession != null && idSession.isNotEmpty) {
    return idSession;
  }

  return null;
});

final monEtalProvider = FutureProvider<Etal?>((ref) async {
  final id = await ref.watch(monEtalIdProvider.future);

  if (id == null) return null;

  return ref.read(etalRepositoryProvider).trouverEtal(id);
});

final mesProduitsProvider = FutureProvider<List<Produit>>((ref) async {
  final id = await ref.watch(monEtalIdProvider.future);

  if (id == null) return [];

  return ref
      .read(produitRepositoryProvider)
      .listerProduits(id, inclureEpuises: true);
});

final commandesRecuesProvider = FutureProvider<List<Commande>>((ref) async {
  final id = await ref.watch(monEtalIdProvider.future);

  if (id == null) return [];

  return ref.read(commandeRepositoryProvider).commandesDeLEtal(id);
});

final nbCommandesEnAttenteProvider = Provider<int>((ref) {
  final liste = ref.watch(commandesRecuesProvider).value ?? [];

  return liste.where((c) => c.statut == StatutCommande.enAttente).length;
});

class CommercantActions {
  CommercantActions(this._ref);

  final Ref _ref;

  Future<String> _etalId() async {
    final id = await _ref.read(monEtalIdProvider.future);

    if (id == null) {
      throw StateError('Aucun étal associé à ce compte.');
    }

    return id;
  }

  Future<void> basculerDisponibilite(Produit produit) async {
    await _ref.read(produitRepositoryProvider)
        .basculerDisponibilite(produit.id);
    _ref.invalidate(mesProduitsProvider);
  }

  Future<void> changerPrix(Produit produit, int nouveauPrix) async {
    await _ref.read(produitRepositoryProvider)
        .changerPrix(produit.id, nouveauPrix);
    _ref.invalidate(mesProduitsProvider);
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
    final id = await _etalId();

    final produit = await _ref.read(produitRepositoryProvider).ajouterProduit(
      etalId: id,
      nom: nom,
      prix: prix,
      unite: unite,
      categorie: categorie,
      description: description,
      photoUrl: photoUrl,
    );

    await _ref.read(etalRepositoryProvider).ajouterCategorie(id, categorie);

    _ref.invalidate(mesProduitsProvider);
    _ref.invalidate(monEtalProvider);
    _ref.invalidate(etalsFiltresProvider);

    return produit;
  }

  Future<void> modifierSolde({
    required bool enSolde,
    int? remise,
  }) async {
    final id = await _etalId();

    await _ref.read(etalRepositoryProvider).modifierSolde(
      id,
      enSolde: enSolde,
      remise: remise,
    );

    _ref.invalidate(monEtalProvider);
    _ref.invalidate(etalsFiltresProvider);
    _ref.invalidate(etalProvider);
  }

  Future<void> modifierOuverture({required bool ouvert}) async {
    final id = await _etalId();

    await _ref.read(etalRepositoryProvider)
        .modifierOuverture(id, ouvert: ouvert);

    _ref.invalidate(monEtalProvider);
    _ref.invalidate(etalsFiltresProvider);
    _ref.invalidate(etalProvider);
  }

  Future<void> changerStatut(
    Commande commande,
    StatutCommande statut,
  ) async {
    await _ref.read(commandeRepositoryProvider)
        .changerStatut(commande.id, statut);

    _ref.invalidate(commandesRecuesProvider);
  }

  Future<Commande> creerCommandeAssistee({
    required String nomClient,
    required String telephoneClient,
    required List<LigneCommande> lignes,
    required MoyenPaiement moyenPaiement,
  }) async {
    final id = await _etalId();
    final repo = _ref.read(commandeRepositoryProvider);

    final commande = await repo.creerCommande(
      etalId: id,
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

    _ref.invalidate(commandesRecuesProvider);

    return confirmee;
  }
}

final commercantActionsProvider = Provider<CommercantActions>(
  (ref) => CommercantActions(ref),
);
