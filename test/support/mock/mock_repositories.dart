
import 'dart:math';

import 'package:marche_connect/data/models/models.dart';
import 'package:marche_connect/data/repositories/auth_repository.dart';
import 'package:marche_connect/data/repositories/commande_repository.dart';
import 'package:marche_connect/data/repositories/etal_repository.dart';
import 'package:marche_connect/data/repositories/litige_repository.dart';
import 'package:marche_connect/data/repositories/produit_repository.dart';
import 'mock_data.dart';

const Duration latenceParDefaut = Duration(milliseconds: 300);

// =====================================================================
// CONNEXION
// =====================================================================

class MockAuthRepository implements AuthRepository {
  MockAuthRepository(this._db, {this.latence = latenceParDefaut});

  final MockDatabase _db;
  final Duration latence;

  @override
  Future<Utilisateur> connecter({
    required String email,
    required String motDePasse,
  }) async {
    await _db.reseau(latence);

    final utilisateur = _db.utilisateurs.where(
      (u) => u.email?.toLowerCase() == email.trim().toLowerCase(),
    );

    if (utilisateur.isEmpty) {
      throw StateError('Aucun compte associé à cet e-mail.');
    }

    throw UnsupportedError(
      'La connexion réelle doit utiliser Firebase Authentication.',
    );
  }

  @override
  Future<Utilisateur> inscrire({
    required String email,
    required String motDePasse,
    required String nom,
    required Role role,
    Commune? commune,
  }) async {
    await _db.reseau(latence);

    if (!rolesInscriptionLibre.contains(role)) {
      throw ArgumentError('Ce rôle ne peut pas être choisi à l’inscription.');
    }

    if (commune == null) {
      throw ArgumentError('La commune est obligatoire.');
    }

    if (_db.utilisateurs.any(
      (u) => u.email?.toLowerCase() == email.trim().toLowerCase(),
    )) {
      throw StateError('Cet e-mail possède déjà un compte.');
    }

    final nouveau = Utilisateur(
      id: 'u-${_db.utilisateurs.length + 1}',
      telephone: '',
      email: email.trim().toLowerCase(),
      nom: nom.trim(),
      role: role,
      commune: commune,
    );

    _db.utilisateurs.add(nouveau);
    return nouveau;
  }

  @override
  Future<void> deconnecter() async {
    await _db.reseau(latence);
  }
}

// =====================================================================
// ÉTALS
// =====================================================================

class MockEtalRepository implements EtalRepository {
  MockEtalRepository(this._db, {this.latence = latenceParDefaut});

  final MockDatabase _db;
  final Duration latence;

  @override
  Future<List<Etal>> listerEtals({
    Commune? commune,
    CategorieProduit? categorie,
    String? recherche,
    Rayon? rayon,
    bool soldesSeulement = false,
  }) async {
    await _db.reseau(latence);

    var resultat = _db.etals.toList();

    if (commune != null) {
      resultat = resultat.where((e) => e.commune == commune).toList();
    }

    if (categorie != null) {
      resultat = resultat
          .where((e) => e.categories.contains(categorie))
          .toList();
    }

    if (rayon != null) {
      resultat = resultat
          .where((e) => e.categories.any((c) => c.rayon == rayon))
          .toList();
    }

    if (soldesSeulement) {
      resultat = resultat.where((e) => e.enSolde).toList();
    }

    if (recherche != null && recherche.trim().isNotEmpty) {
      final texte = recherche.trim().toLowerCase();

      resultat = resultat
          .where(
            (e) =>
                e.nom.toLowerCase().contains(texte) ||
                e.nomCommercant.toLowerCase().contains(texte) ||
                e.marche.toLowerCase().contains(texte),
          )
          .toList();
    }

    resultat.sort((a, b) {
      if (a.misEnAvant != b.misEnAvant) return a.misEnAvant ? -1 : 1;
      if (a.ouvert != b.ouvert) return a.ouvert ? -1 : 1;
      return b.noteMoyenne.compareTo(a.noteMoyenne);
    });

    return resultat;
  }

  @override
  Future<Etal?> trouverEtal(String id) async {
    await _db.reseau(latence);
    return _db.etals.where((e) => e.id == id).firstOrNull;
  }

  // ============================================================
  // CRÉER UN ÉTAL
  // ============================================================

  @override
  Future<Etal> creerEtal(Etal etal) async {
    await _db.reseau(latence);

    if (_db.etals.any((e) => e.id == etal.id)) {
      throw StateError('Cet identifiant d’étal existe déjà.');
    }

    _db.etals.add(etal);
    return etal;
  }

  // ============================================================
  // MODIFIER LES INFORMATIONS DE L'ÉTAL
  // ============================================================

  @override
  Future<Etal> modifierInformations({
    required String etalId,
    required String nom,
    required String marche,
    required Commune commune,
    required String emplacement,
  }) async {
    await _db.reseau(latence);

    if (nom.trim().isEmpty ||
        marche.trim().isEmpty ||
        emplacement.trim().isEmpty) {
      throw ArgumentError('Tous les champs sont obligatoires.');
    }

    return _remplacer(
      etalId,
      (e) => e.copyWith(
        nom: nom.trim(),
        marche: marche.trim(),
        commune: commune,
        emplacement: emplacement.trim(),
      ),
    );
  }

  // ============================================================
  // MODIFIER LES SOLDES
  // ============================================================

  @override
  Future<Etal> modifierSolde(
    String etalId, {
    required bool enSolde,
    int? remise,
  }) async {
    await _db.reseau(latence);

    return _remplacer(
      etalId,
      (e) => e.avecSolde(enSolde: enSolde, remise: remise),
    );
  }

  // ============================================================
  // AJOUTER UNE CATÉGORIE
  // ============================================================

  @override
  Future<Etal> ajouterCategorie(
    String etalId,
    CategorieProduit categorie,
  ) async {
    await _db.reseau(latence);

    return _remplacer(
      etalId,
      (e) => e.categories.contains(categorie)
          ? e
          : e.copyWith(categories: [...e.categories, categorie]),
    );
  }

  // ============================================================
  // MODIFIER L'OUVERTURE
  // ============================================================

  @override
  Future<Etal> modifierOuverture(
    String etalId, {
    required bool ouvert,
  }) async {
    await _db.reseau(latence);
    return _remplacer(etalId, (e) => e.copyWith(ouvert: ouvert));
  }

  // ============================================================
  // REMPLACER UN ÉTAL
  // ============================================================

  Etal _remplacer(String id, Etal Function(Etal) modification) {
    final index = _db.etals.indexWhere((e) => e.id == id);

    if (index == -1) {
      throw StateError('Étal introuvable : $id');
    }

    final modifie = modification(_db.etals[index]);
    _db.etals[index] = modifie;

    return modifie;
  }
}

// =====================================================================
// PRODUITS
// =====================================================================

class MockProduitRepository implements ProduitRepository {
  MockProduitRepository(this._db, {this.latence = latenceParDefaut});

  final MockDatabase _db;
  final Duration latence;

  @override
  Future<List<Produit>> listerProduits(
    String etalId, {
    bool inclureEpuises = false,
  }) async {
    await _db.reseau(latence);

    return _db.produits
        .where((p) => p.etalId == etalId)
        .where((p) => inclureEpuises || p.visibleParClient)
        .toList();
  }

  @override
  Future<Produit?> trouverProduit(String id) async {
    await _db.reseau(latence);
    return _db.produits.where((p) => p.id == id).firstOrNull;
  }

  @override
  Future<Produit> basculerDisponibilite(String produitId) async {
    await _db.reseau(latence);
    return _remplacer(produitId, (p) => p.basculerDisponibilite());
  }

  @override
  Future<Produit> changerPrix(String produitId, int nouveauPrix) async {
    await _db.reseau(latence);

    if (nouveauPrix <= 0) {
      throw ArgumentError('Le prix doit être supérieur à 0 F.');
    }

    return _remplacer(produitId, (p) => p.changerPrix(nouveauPrix));
  }

  @override
  Future<Produit> ajouterProduit({
    required String etalId,
    required String nom,
    required int prix,
    required UniteVente unite,
    required CategorieProduit categorie,
    String? description,
    String? photoUrl,
  }) async {
    await _db.reseau(latence);

    final produit = Produit(
      id: 'p-${DateTime.now().microsecondsSinceEpoch}',
      etalId: etalId,
      nom: nom,
      prix: prix,
      unite: unite,
      categorie: categorie,
      prixMisAJourLe: DateTime.now(),
      description: description,
      photoUrl: photoUrl,
    );

    _db.produits.add(produit);
    return produit;
  }

  Produit _remplacer(String id, Produit Function(Produit) modification) {
    final index = _db.produits.indexWhere((p) => p.id == id);

    if (index == -1) {
      throw StateError('Produit introuvable : $id');
    }

    final modifie = modification(_db.produits[index]);
    _db.produits[index] = modifie;

    return modifie;
  }
}

// =====================================================================
// COMMANDES
// =====================================================================

class MockCommandeRepository implements CommandeRepository {
  MockCommandeRepository(this._db, {this.latence = latenceParDefaut});

  final MockDatabase _db;
  final Duration latence;
  final Random _hasard = Random();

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
  }) async {
    await _db.reseau(latence);

    if (lignes.isEmpty) {
      throw ArgumentError('Une commande doit contenir au moins un produit.');
    }

    final etal = _db.etals.firstWhere((e) => e.id == etalId);

    final commande = Commande(
      id: 'c-${_db.commandes.length + 1}',
      numero: _nouveauNumero(),
      etalId: etalId,
      nomEtal: etal.nom,
      clientId: clientId,
      nomClient: nomClient,
      telephoneClient: telephoneClient,
      lignes: lignes,
      modeLivraison: modeLivraison,
      fraisLivraison: modeLivraison == ModeLivraison.retrait
          ? 0
          : fraisLivraison,
      adresseLivraison: adresseLivraison,
      communeLivraison: modeLivraison == ModeLivraison.livraison
          ? communeLivraison
          : null,
      heureRetrait: heureRetrait,
      moyenPaiement: moyenPaiement,
      statutPaiement: moyenPaiement.estMobileMoney
          ? StatutPaiement.paye
          : StatutPaiement.enAttente,
      creeLe: DateTime.now(),
      saisieAssistee: saisieAssistee,
    );

    _db.commandes.add(commande);
    _db.signaler();
    return commande;
  }

  // -------------------------------------------------------------------
  //  FLUX « EN DIRECT » : valeur actuelle puis à chaque changement.
  // -------------------------------------------------------------------
  @override
  Stream<Commande?> suivreCommande(String commandeId) async* {
    Commande? lire() =>
        _db.commandes.where((c) => c.id == commandeId).firstOrNull;
    await _db.reseau(latence);
    yield lire();
    await for (final _ in _db.changements) {
      yield lire();
    }
  }

  @override
  Stream<List<Commande>> suivreCommandesDuClient(String clientId) async* {
    List<Commande> lire() => _plusRecentesDabord(
      _db.commandes.where((c) => c.clientId == clientId),
    );
    await _db.reseau(latence);
    yield lire();
    await for (final _ in _db.changements) {
      yield lire();
    }
  }

  @override
  Stream<List<Commande>> suivreCommandesDeLEtal(String etalId) async* {
    List<Commande> lire() => _plusRecentesDabord(
      _db.commandes.where((c) => c.etalId == etalId),
    );
    await _db.reseau(latence);
    yield lire();
    await for (final _ in _db.changements) {
      yield lire();
    }
  }

  @override
  Stream<List<Commande>> suivreMissionsDuLivreur(String livreurId) async* {
    List<Commande> lire() => _plusRecentesDabord(
      _db.commandes.where(
        (c) =>
            c.livreurId == livreurId &&
            (c.statut == StatutCommande.confirmee ||
                c.statut == StatutCommande.prete ||
                c.statut == StatutCommande.enLivraison),
      ),
    );
    await _db.reseau(latence);
    yield lire();
    await for (final _ in _db.changements) {
      yield lire();
    }
  }

  @override
  Future<Commande?> trouverCommande(String id) async {
    await _db.reseau(latence);
    return _db.commandes.where((c) => c.id == id).firstOrNull;
  }

  @override
  Future<Commande?> trouverParNumero(String numero) async {
    await _db.reseau(latence);
    final chiffres = numero.replaceAll(' ', '');
    return _db.commandes.where((c) => c.numero == chiffres).firstOrNull;
  }

  @override
  Future<List<Commande>> commandesDuClient(String clientId) async {
    await _db.reseau(latence);

    return _plusRecentesDabord(
      _db.commandes.where((c) => c.clientId == clientId),
    );
  }

  @override
  Future<List<Commande>> commandesDeLEtal(String etalId) async {
    await _db.reseau(latence);
    return _plusRecentesDabord(_db.commandes.where((c) => c.etalId == etalId));
  }

  @override
  Future<List<Commande>> missionsDuLivreur(String livreurId) async {
    await _db.reseau(latence);

    return _plusRecentesDabord(
      _db.commandes.where(
        (c) =>
            c.livreurId == livreurId &&
            (c.statut == StatutCommande.confirmee ||
                c.statut == StatutCommande.prete ||
                c.statut == StatutCommande.enLivraison),
      ),
    );
  }

  static bool _disponible(Commande c) =>
      c.modeLivraison == ModeLivraison.livraison &&
      c.livreurId == null &&
      (c.statut == StatutCommande.confirmee ||
          c.statut == StatutCommande.prete);

  @override
  Future<List<Commande>> commandesDisponibles(Commune commune) async {
    await _db.reseau(latence);

    final liste = _db.commandes
        .where((c) => _disponible(c) && c.communeLivraison == commune)
        .toList()
      ..sort((a, b) {
        if ((a.statut == StatutCommande.prete) !=
            (b.statut == StatutCommande.prete)) {
          return a.statut == StatutCommande.prete ? -1 : 1;
        }

        return a.creeLe.compareTo(b.creeLe);
      });

    return liste;
  }

  @override
  Future<Commande?> accepterLivraison(
    String commandeId,
    String livreurId,
  ) async {
    await _db.reseau(latence);

    final index = _db.commandes.indexWhere((c) => c.id == commandeId);

    if (index == -1 || !_disponible(_db.commandes[index])) {
      return null;
    }

    final acceptee = _db.commandes[index].copyWith(livreurId: livreurId);
    _db.commandes[index] = acceptee;
    _db.signaler();

    return acceptee;
  }

  @override
  Future<Commande> changerStatut(
    String commandeId,
    StatutCommande statut,
  ) async {
    await _db.reseau(latence);

    final index = _db.commandes.indexWhere((c) => c.id == commandeId);

    if (index == -1) {
      throw StateError('Commande introuvable : $commandeId');
    }

    final modifiee = _db.commandes[index].copyWith(
      statut: statut,
      confirmeeLe: statut == StatutCommande.confirmee ? DateTime.now() : null,
    );

    _db.commandes[index] = modifiee;

    if (statut.estTerminee) {
      _db.positions.remove(commandeId);
    }
    _db.signaler();

    return modifiee;
  }

  @override
  Future<Commande?> validerRemise(String contenuQrOuNumero) async {
    await _db.reseau(latence);

    final texte = contenuQrOuNumero.trim();
    final numero = texte.startsWith('MC:CMD:')
        ? texte.split(':').last
        : texte.replaceAll(' ', '');

    final index = _db.commandes.indexWhere((c) => c.numero == numero);

    if (index == -1) return null;

    final commande = _db.commandes[index];

    if (commande.statut != StatutCommande.prete &&
        commande.statut != StatutCommande.enLivraison) {
      return null;
    }

    final livree = commande.copyWith(
      statut: StatutCommande.livree,
      statutPaiement: StatutPaiement.paye,
    );

    _db.commandes[index] = livree;
    _db.positions.remove(livree.id);
    _db.signaler();

    return livree;
  }

  String _nouveauNumero() {
    String numero;

    do {
      numero = (100000 + _hasard.nextInt(900000)).toString();
    } while (_db.commandes.any((c) => c.numero == numero));

    return numero;
  }

  List<Commande> _plusRecentesDabord(Iterable<Commande> commandes) =>
      commandes.toList()..sort((a, b) => b.creeLe.compareTo(a.creeLe));

  @override
  Future<Commande> confirmerReception(String commandeId) async {
    await _db.reseau(latence);

    final index = _db.commandes.indexWhere((c) => c.id == commandeId);

    if (index == -1) {
      throw StateError('Commande introuvable : $commandeId');
    }

    final commande = _db.commandes[index];

    if (commande.statut != StatutCommande.livree) {
      throw StateError('La commande doit être livrée avant confirmation.');
    }

    final confirmee = commande.copyWith(
      receptionConfirmee: true,
      receptionConfirmeeLe: DateTime.now(),
    );

    _db.commandes[index] = confirmee;
    _db.signaler();
    return confirmee;
  }
}

// =====================================================================
//  RÉCLAMATIONS (version mémoire, pour les tests)
// =====================================================================

class MockLitigeRepository implements LitigeRepository {
  MockLitigeRepository(this._db, {this.latence = latenceParDefaut});

  final MockDatabase _db;
  final Duration latence;

  @override
  Future<Litige> signaler({
    required Commande commande,
    required MotifLitige motif,
    String description = '',
  }) async {
    await _db.reseau(latence);
    if (commande.statut != StatutCommande.livree) {
      throw StateError(
        'Seule une commande livrée peut faire l\'objet d\'un litige.',
      );
    }
    final litige = Litige(
      id: 'l-${_db.litiges.length + 1}',
      commandeId: commande.id,
      etalId: commande.etalId,
      numeroCommande: commande.numero,
      nomEtal: commande.nomEtal,
      nomClient: commande.nomClient,
      telephoneClient: commande.telephoneClient,
      montantCommande: commande.total,
      motif: motif,
      description: description.trim(),
      creeLe: DateTime.now(),
    );
    _db.litiges.add(litige);
    return litige;
  }

  @override
  Future<Litige?> litigeDeLaCommande(String commandeId) async {
    await _db.reseau(latence);
    return _db.litiges.where((l) => l.commandeId == commandeId).firstOrNull;
  }

  @override
  Future<List<Litige>> listerLitigesDeLEtal(
    String etalId, {
    StatutLitige? statut,
  }) async {
    await _db.reseau(latence);
    final liste = _db.litiges
        .where(
          (l) =>
              l.etalId == etalId && (statut == null || l.statut == statut),
        )
        .toList()
      ..sort((a, b) {
        if (a.estOuvert != b.estOuvert) return a.estOuvert ? -1 : 1;
        return a.creeLe.compareTo(b.creeLe);
      });
    return liste;
  }

  @override
  Future<Litige> traiter(
    String litigeId, {
    required StatutLitige decision,
    required String reponse,
  }) async {
    await _db.reseau(latence);
    if (decision == StatutLitige.ouvert) {
      throw ArgumentError('Décision invalide.');
    }
    final i = _db.litiges.indexWhere((l) => l.id == litigeId);
    if (i == -1) throw StateError('Litige introuvable : $litigeId');

    final traite = _db.litiges[i].copyWith(
      statut: decision,
      reponse: reponse.trim(),
      traiteLe: DateTime.now(),
    );
    _db.litiges[i] = traite;

    if (decision == StatutLitige.rembourse) {
      final j = _db.commandes.indexWhere((c) => c.id == traite.commandeId);
      if (j != -1) {
        _db.commandes[j] = _db.commandes[j].copyWith(
          statutPaiement: StatutPaiement.rembourse,
        );
      }
    }
    return traite;
  }
}
