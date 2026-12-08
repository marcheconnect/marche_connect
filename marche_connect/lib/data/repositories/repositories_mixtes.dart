// =====================================================================
//  repositories_mixtes.dart : étals RÉELS (Firebase) + étals de TEST (démo)
//
//  Les clients voient les deux à la fois :
//    - les étals créés par de vrais commerçants (Firestore) ;
//    - les étals de démonstration de mock_data.dart (e-1, e-2…).
//
//  Chaque appel est AIGUILLÉ selon l'identifiant :
//    étal    « e-… »  → démo      sinon → Firebase
//    produit « p-… »  → démo      sinon → Firebase
//    commande « c-… » → démo      sinon → Firebase
//  (un identifiant Firestore n'a jamais de tiret : aucun risque de confusion)
//
//  🚀 Pour la mise en production, passez `afficherEtalsDemo` à false :
//     seuls les étals réels resteront visibles.
// =====================================================================

import 'package:flutter/foundation.dart';

import '../models/models.dart';
import 'commande_repository.dart';
import 'etal_repository.dart';
import 'produit_repository.dart';

/// Mettre à false avant la publication sur les stores.
const bool afficherEtalsDemo = true;

bool estEtalDemo(String id) => id.startsWith('e-');
bool estProduitDemo(String id) => id.startsWith('p-');
bool estCommandeDemo(String id) => id.startsWith('c-');

// ---------------------------------------------------------------------
//  ÉTALS
// ---------------------------------------------------------------------

class EtalRepositoryMixte implements EtalRepository {
  EtalRepositoryMixte(this._reel, this._demo);

  final EtalRepository _reel;
  final EtalRepository _demo;

  EtalRepository _pour(String etalId) =>
      afficherEtalsDemo && estEtalDemo(etalId) ? _demo : _reel;

  @override
  Future<List<Etal>> listerEtals({
    Commune? commune,
    CategorieProduit? categorie,
    String? recherche,
    Rayon? rayon,
    bool soldesSeulement = false,
  }) async {
    // 1. Vrais étals (Firestore). Une erreur ici ne doit plus être muette :
    //    on l'affiche dans le terminal de `flutter run`.
    List<Etal> reels = [];
    Object? erreurFirebase;
    try {
      reels = await _reel.listerEtals(
        commune: commune,
        categorie: categorie,
        recherche: recherche,
        rayon: rayon,
        soldesSeulement: soldesSeulement,
      );
      debugPrint('[Étals] Firestore : ${reels.length} étal(s) réel(s) trouvé(s).');
    } catch (e) {
      erreurFirebase = e;
      debugPrint('[Étals] ⚠ ERREUR Firestore, étals réels non chargés : $e');
    }

    if (!afficherEtalsDemo) {
      if (erreurFirebase != null) throw erreurFirebase;
      return reels;
    }

    // 2. Étals de démonstration.
    List<Etal> demo = [];
    try {
      demo = await _demo.listerEtals(
        commune: commune,
        categorie: categorie,
        recherche: recherche,
        rayon: rayon,
        soldesSeulement: soldesSeulement,
      );
    } catch (_) {}

    // Firebase en échec ET rien à montrer : on laisse l'erreur remonter
    // (le cache hors ligne prendra le relais).
    if (erreurFirebase != null && demo.isEmpty) throw erreurFirebase;

    // Les VRAIS étals toujours en premier, puis ceux de démonstration.
    return [...reels, ...demo];
  }

  @override
  Future<Etal?> trouverEtal(String id) => _pour(id).trouverEtal(id);

  // La création concerne toujours un vrai commerçant : Firebase.
  @override
  Future<Etal> creerEtal(Etal etal) => _reel.creerEtal(etal);

  @override
  Future<Etal> modifierInformations({
    required String etalId,
    required String nom,
    required String marche,
    required Commune commune,
    required String emplacement,
  }) => _pour(etalId).modifierInformations(
    etalId: etalId,
    nom: nom,
    marche: marche,
    commune: commune,
    emplacement: emplacement,
  );

  @override
  Future<Etal> modifierSolde(
    String etalId, {
    required bool enSolde,
    int? remise,
  }) => _pour(etalId).modifierSolde(etalId, enSolde: enSolde, remise: remise);

  @override
  Future<Etal> modifierOuverture(String etalId, {required bool ouvert}) =>
      _pour(etalId).modifierOuverture(etalId, ouvert: ouvert);

  @override
  Future<Etal> ajouterCategorie(String etalId, CategorieProduit categorie) =>
      _pour(etalId).ajouterCategorie(etalId, categorie);
}

// ---------------------------------------------------------------------
//  PRODUITS
// ---------------------------------------------------------------------

class ProduitRepositoryMixte implements ProduitRepository {
  ProduitRepositoryMixte(this._reel, this._demo);

  final ProduitRepository _reel;
  final ProduitRepository _demo;

  ProduitRepository _parEtal(String etalId) =>
      afficherEtalsDemo && estEtalDemo(etalId) ? _demo : _reel;

  ProduitRepository _parProduit(String produitId) =>
      afficherEtalsDemo && estProduitDemo(produitId) ? _demo : _reel;

  @override
  Future<List<Produit>> listerProduits(
    String etalId, {
    bool inclureEpuises = false,
  }) => _parEtal(etalId).listerProduits(etalId, inclureEpuises: inclureEpuises);

  @override
  Future<Produit?> trouverProduit(String id) => _parProduit(id).trouverProduit(id);

  @override
  Future<Produit> basculerDisponibilite(String produitId) =>
      _parProduit(produitId).basculerDisponibilite(produitId);

  @override
  Future<Produit> changerPrix(String produitId, int nouveauPrix) =>
      _parProduit(produitId).changerPrix(produitId, nouveauPrix);

  @override
  Future<Produit> ajouterProduit({
    required String etalId,
    required String nom,
    required int prix,
    required UniteVente unite,
    required CategorieProduit categorie,
    String? description,
    String? photoUrl,
  }) => _parEtal(etalId).ajouterProduit(
    etalId: etalId,
    nom: nom,
    prix: prix,
    unite: unite,
    categorie: categorie,
    description: description,
    photoUrl: photoUrl,
  );
}

// ---------------------------------------------------------------------
//  COMMANDES
//  Une commande passée sur un étal de test reste dans la démo ;
//  une commande sur un vrai étal va dans Firestore.
// ---------------------------------------------------------------------

class CommandeRepositoryMixte implements CommandeRepository {
  CommandeRepositoryMixte(this._reel, this._demo);

  final CommandeRepository _reel;
  final CommandeRepository _demo;

  CommandeRepository _parEtal(String etalId) =>
      afficherEtalsDemo && estEtalDemo(etalId) ? _demo : _reel;

  CommandeRepository _parCommande(String id) =>
      afficherEtalsDemo && estCommandeDemo(id) ? _demo : _reel;

  /// Les deux listes réunies, la plus récente en premier.
  Future<List<Commande>> _fusion(
    Future<List<Commande>> Function(CommandeRepository r) appel,
  ) async {
    final reelles = await appel(_reel);
    if (!afficherEtalsDemo) return reelles;
    List<Commande> demo = [];
    try {
      demo = await appel(_demo);
    } catch (_) {}
    final toutes = [...reelles, ...demo];
    toutes.sort((a, b) => b.creeLe.compareTo(a.creeLe));
    return toutes;
  }

  @override
  Future<Commande> creerCommande({
    required String etalId,
    required String nomClient,
    required String telephoneClient,
    required List<LigneCommande> lignes,
    required ModeLivraison modeLivraison,
    required MoyenPaiement moyenPaiement,
    String? clientId,
    int fraisLivraison = 0,
    String? adresseLivraison,
    Commune? communeLivraison,
    DateTime? heureRetrait,
    bool saisieAssistee = false,
  }) => _parEtal(etalId).creerCommande(
    etalId: etalId,
    nomClient: nomClient,
    telephoneClient: telephoneClient,
    lignes: lignes,
    modeLivraison: modeLivraison,
    moyenPaiement: moyenPaiement,
    clientId: clientId,
    fraisLivraison: fraisLivraison,
    adresseLivraison: adresseLivraison,
    communeLivraison: communeLivraison,
    heureRetrait: heureRetrait,
    saisieAssistee: saisieAssistee,
  );

  @override
  Future<Commande?> trouverCommande(String id) =>
      _parCommande(id).trouverCommande(id);

  @override
  Future<Commande?> trouverParNumero(String numero) async {
    Commande? trouvee;
    try {
      trouvee = await _reel.trouverParNumero(numero);
    } catch (_) {}
    if (trouvee != null || !afficherEtalsDemo) return trouvee;
    return _demo.trouverParNumero(numero);
  }

  @override
  Future<List<Commande>> commandesDuClient(String clientId) =>
      _fusion((r) => r.commandesDuClient(clientId));

  @override
  Future<List<Commande>> commandesDeLEtal(String etalId) =>
      _parEtal(etalId).commandesDeLEtal(etalId);

  @override
  Future<List<Commande>> missionsDuLivreur(String livreurId) =>
      _fusion((r) => r.missionsDuLivreur(livreurId));

  @override
  Future<List<Commande>> commandesDisponibles(Commune commune) =>
      _fusion((r) => r.commandesDisponibles(commune));

  @override
  Future<Commande?> accepterLivraison(String commandeId, String livreurId) =>
      _parCommande(commandeId).accepterLivraison(commandeId, livreurId);

  @override
  Future<Commande> changerStatut(String commandeId, StatutCommande statut) =>
      _parCommande(commandeId).changerStatut(commandeId, statut);

  @override
  Future<Commande?> validerRemise(String contenuQrOuNumero) async {
    Commande? resultat;
    try {
      resultat = await _reel.validerRemise(contenuQrOuNumero);
    } catch (_) {
      if (!afficherEtalsDemo) rethrow;
    }
    if (resultat != null || !afficherEtalsDemo) return resultat;
    return _demo.validerRemise(contenuQrOuNumero);
  }

  @override
  Future<Commande> confirmerReception(String commandeId) =>
      _parCommande(commandeId).confirmerReception(commandeId);
}
