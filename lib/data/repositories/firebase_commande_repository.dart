import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/firebase_pret.dart';
import '../models/models.dart';
import 'commande_repository.dart';

class FirebaseCommandeRepository implements CommandeRepository {
  FirebaseCommandeRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestoreDonne = firestore,
        _authDonne = auth;

  // Rien n'est touché ici : Firebase peut encore démarrer pendant que
  // l'écran de lancement est affiché.
  final FirebaseFirestore? _firestoreDonne;
  final FirebaseAuth? _authDonne;

  FirebaseFirestore get _firestore =>
      _firestoreDonne ?? FirebaseFirestore.instance;
  FirebaseAuth get _auth => _authDonne ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _commandes =>
      _firestore.collection('commandes');

  CollectionReference<Map<String, dynamic>> get _utilisateurs =>
      _firestore.collection('utilisateurs');

  CollectionReference<Map<String, dynamic>> get _etals =>
      _firestore.collection('etals');

  // ------------------------------------------------------------
  // UTILITAIRES
  // ------------------------------------------------------------

  String get _uid {
    final utilisateur = _auth.currentUser;

    if (utilisateur == null) {
      throw StateError('Vous devez être connecté.');
    }

    return utilisateur.uid;
  }

  Future<Map<String, dynamic>> _profil() async {
    final document = await _utilisateurs.doc(_uid).get();

    if (!document.exists || document.data() == null) {
      throw StateError('Profil utilisateur introuvable.');
    }

    return document.data()!;
  }

  Future<void> _exigerRole(List<Role> roles) async {
    final profil = await _profil();
    final role = profil['role'];

    if (!roles.any((element) => element.name == role)) {
      throw StateError('Vous n’avez pas les droits nécessaires.');
    }
  }

  Commande _convertir(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    return Commande.fromJson({
      ...document.data()!,
      'id': document.id,
    });
  }

  Future<bool> _estProprietaire(String etalId) async {
    final etal = await _etals.doc(etalId).get();

    return etal.exists && etal.data()?['proprietaireUid'] == _uid;
  }

  bool _estDisponible(Commande commande) {
    return commande.modeLivraison == ModeLivraison.livraison &&
        commande.livreurId == null &&
        (commande.statut == StatutCommande.confirmee ||
            commande.statut == StatutCommande.prete);
  }

  // ------------------------------------------------------------
  // CRÉATION D'UNE COMMANDE
  // ------------------------------------------------------------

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
    if (lignes.isEmpty) {
      throw ArgumentError('La commande doit contenir au moins un produit.');
    }

    if (fraisLivraison < 0) {
      throw ArgumentError('Les frais de livraison sont invalides.');
    }

    final uid = _uid;
    final profil = await _profil();

    if (saisieAssistee) {
      if (profil['role'] != Role.commercant.name ||
          profil['etalId'] != etalId ||
          !await _estProprietaire(etalId)) {
        throw StateError('Vous ne pouvez pas saisir une commande pour cet étal.');
      }
    } else {
      if (profil['role'] != Role.client.name) {
        throw StateError('Seul un client peut passer une commande.');
      }

      if (clientId != null && clientId != uid) {
        throw StateError('Identifiant client invalide.');
      }
    }

    final etal = await _etals.doc(etalId).get();

    if (!etal.exists) {
      throw StateError('Cet étal n’existe pas.');
    }

    if (modeLivraison == ModeLivraison.livraison &&
        (communeLivraison == null ||
            adresseLivraison == null ||
            adresseLivraison.trim().isEmpty)) {
      throw ArgumentError('L’adresse et la commune de livraison sont obligatoires.');
    }

    final maintenant = DateTime.now();

    final reference = _commandes.doc();
    final numero = await _reserverNumero(reference.id);

    final commande = Commande(
      id: reference.id,
      numero: numero,
      etalId: etalId,
      nomEtal: etal.data()?['nom'] as String? ?? 'Étal',
      clientId: saisieAssistee ? null : uid,
      nomClient: nomClient,
      telephoneClient: telephoneClient,
      lignes: lignes,
      modeLivraison: modeLivraison,
      fraisLivraison:
          modeLivraison == ModeLivraison.retrait ? 0 : fraisLivraison,
      adresseLivraison:
          modeLivraison == ModeLivraison.retrait ? null : adresseLivraison,
      communeLivraison:
          modeLivraison == ModeLivraison.retrait ? null : communeLivraison,
      heureRetrait: heureRetrait,
      moyenPaiement: moyenPaiement,
      statut: StatutCommande.enAttente,
      statutPaiement: moyenPaiement == MoyenPaiement.aLaLivraison
          ? StatutPaiement.enAttente
          : StatutPaiement.paye,
      creeLe: maintenant,
      saisieAssistee: saisieAssistee,
    );

    await reference.set(commande.toJson());

    return commande;
  }

  Future<String> _reserverNumero(String commandeId) async {
    final aleatoire = Random.secure();
    final reservations = _firestore.collection('numeros_commandes');

    for (var tentative = 0; tentative < 20; tentative++) {
      final numero = (100000 + aleatoire.nextInt(900000)).toString();
      final reservation = reservations.doc(numero);

      final reserve = await _firestore.runTransaction<bool>((transaction) async {
        final document = await transaction.get(reservation);

        if (document.exists) {
          return false;
        }

        transaction.set(reservation, {
          'commandeId': commandeId,
          'creeLe': DateTime.now().toIso8601String(),
        });

        return true;
      });

      if (reserve) {
        return numero;
      }
    }

    throw StateError('Impossible de générer un numéro de commande.');
  }

  // ------------------------------------------------------------
  // RECHERCHE D'UNE COMMANDE
  // ------------------------------------------------------------

  @override
  Future<Commande?> trouverCommande(String id) async {
    await assurerFirebase();
    final document = await _commandes.doc(id).get();

    if (!document.exists) return null;

    final commande = _convertir(document);

    if (!await _peutVoir(commande)) {
      throw StateError('Accès refusé à cette commande.');
    }

    return commande;
  }

  @override
  Future<Commande?> trouverParNumero(String numero) async {
    await assurerFirebase();
    final resultat = await (await _requeteParNumero(numero.trim()))
        .limit(1)
        .get();

    if (resultat.docs.isEmpty) return null;

    final commande = _convertir(resultat.docs.first);

    if (!await _peutVoir(commande)) {
      throw StateError('Accès refusé à cette commande.');
    }

    return commande;
  }

  /// Recherche par numéro LIMITÉE à ce que le compte a le droit de voir.
  /// Firestore refuse une requête qui pourrait renvoyer des commandes
  /// d'autres personnes : on ajoute donc le filtre qui correspond au rôle.
  Future<Query<Map<String, dynamic>>> _requeteParNumero(String numero) async {
    final profil = await _profil();
    final role = profil['role'];
    var requete = _commandes.where('numero', isEqualTo: numero);

    if (role == Role.commercant.name) {
      requete = requete.where('etalId', isEqualTo: profil['etalId']);
    } else if (role == Role.livreur.name) {
      requete = requete.where('livreurId', isEqualTo: _uid);
    } else if (role == Role.client.name) {
      requete = requete.where('clientId', isEqualTo: _uid);
    } else {
      throw StateError('Profil non autorisé.');
    }

    return requete;
  }

  Future<bool> _peutVoir(Commande commande) async {
    final profil = await _profil();
    final role = profil['role'];

    if (role == Role.client.name) {
      return commande.clientId == _uid;
    }

    if (role == Role.commercant.name) {
      return profil['etalId'] == commande.etalId &&
          await _estProprietaire(commande.etalId);
    }

    if (role == Role.livreur.name) {
      return commande.livreurId == _uid;
    }

    return false;
  }

  // ------------------------------------------------------------
  // LISTES DE COMMANDES
  // ------------------------------------------------------------

  @override
  Future<List<Commande>> commandesDuClient(String clientId) async {
    await assurerFirebase();
    await _exigerRole([Role.client]);

    if (clientId != _uid) {
      throw StateError('Accès refusé.');
    }

    final resultat =
        await _commandes.where('clientId', isEqualTo: _uid).get();

    final commandes = resultat.docs.map(_convertir).toList();

    commandes.sort((a, b) => b.creeLe.compareTo(a.creeLe));

    return commandes;
  }

  @override
  Future<List<Commande>> commandesDeLEtal(String etalId) async {
    await assurerFirebase();
    await _exigerRole([Role.commercant]);

    if (!await _estProprietaire(etalId)) {
      throw StateError('Vous n’êtes pas propriétaire de cet étal.');
    }

    final resultat =
        await _commandes.where('etalId', isEqualTo: etalId).get();

    final commandes = resultat.docs.map(_convertir).toList();

    commandes.sort((a, b) => b.creeLe.compareTo(a.creeLe));

    return commandes;
  }

  @override
  Future<List<Commande>> missionsDuLivreur(String livreurId) async {
    await assurerFirebase();
    await _exigerRole([Role.livreur]);

    if (livreurId != _uid) {
      throw StateError('Accès refusé.');
    }

    final resultat =
        await _commandes.where('livreurId', isEqualTo: _uid).get();

    final commandes = resultat.docs
        .map(_convertir)
        .where((commande) =>
            commande.statut == StatutCommande.confirmee ||
            commande.statut == StatutCommande.prete ||
            commande.statut == StatutCommande.enLivraison)
        .toList();

    commandes.sort((a, b) => b.creeLe.compareTo(a.creeLe));

    return commandes;
  }

  @override
  Future<List<Commande>> commandesDisponibles(Commune commune) async {
    await assurerFirebase();
    await _exigerRole([Role.livreur]);

    final profil = await _profil();

    if (profil['commune'] != commune.name) {
      throw StateError('Vous ne pouvez pas consulter cette commune.');
    }

    final resultat = await _commandes
        .where('modeLivraison', isEqualTo: ModeLivraison.livraison.name)
        .where('communeLivraison', isEqualTo: commune.name)
        .get();

    final commandes = resultat.docs
        .map(_convertir)
        .where(_estDisponible)
        .toList();

    commandes.sort((a, b) {
      if (a.statut != b.statut) {
        return a.statut == StatutCommande.prete ? -1 : 1;
      }

      return a.creeLe.compareTo(b.creeLe);
    });

    return commandes;
  }

  // ------------------------------------------------------------
  // ACCEPTATION D'UNE LIVRAISON
  // ------------------------------------------------------------

  @override
  Future<Commande?> accepterLivraison(
    String commandeId,
    String livreurId,
  ) async {
    await _exigerRole([Role.livreur]);

    if (livreurId != _uid) {
      throw StateError('Identifiant livreur invalide.');
    }

    final profil = await _profil();
    final reference = _commandes.doc(commandeId);

    return _firestore.runTransaction<Commande?>((transaction) async {
      final document = await transaction.get(reference);

      if (!document.exists) return null;

      final commande = _convertir(document);

      if (!_estDisponible(commande) ||
          commande.communeLivraison?.name != profil['commune']) {
        return null;
      }

      transaction.update(reference, {'livreurId': _uid});

      return commande.copyWith(livreurId: _uid);
    });
  }

  // ------------------------------------------------------------
  // CHANGEMENT DE STATUT
  // ------------------------------------------------------------

  @override
  Future<Commande> changerStatut(
    String commandeId,
    StatutCommande statut,
  ) async {
    final profil = await _profil();
    final reference = _commandes.doc(commandeId);

    return _firestore.runTransaction<Commande>((transaction) async {
      final document = await transaction.get(reference);

      if (!document.exists) {
        throw StateError('Commande introuvable.');
      }

      final commande = _convertir(document);
      final role = profil['role'];

      var autorise = false;

      if (role == Role.commercant.name) {
        final proprietaire = await _estProprietaire(commande.etalId);

        autorise = proprietaire &&
            profil['etalId'] == commande.etalId &&
            ((commande.statut == StatutCommande.enAttente &&
                    (statut == StatutCommande.confirmee ||
                        statut == StatutCommande.annulee)) ||
                (commande.statut == StatutCommande.confirmee &&
                    statut == StatutCommande.prete) ||
                (commande.statut == StatutCommande.prete &&
                    commande.modeLivraison == ModeLivraison.retrait &&
                    statut == StatutCommande.livree));
      } else if (role == Role.livreur.name) {
        autorise = commande.livreurId == _uid &&
            ((commande.statut == StatutCommande.prete &&
                    statut == StatutCommande.enLivraison) ||
                (commande.statut == StatutCommande.enLivraison &&
                    statut == StatutCommande.livree));
      }

      if (!autorise) {
        throw StateError('Cette transition de statut n’est pas autorisée.');
      }

      final miseAJour = commande.copyWith(
        statut: statut,
        confirmeeLe: statut == StatutCommande.confirmee
            ? DateTime.now()
            : commande.confirmeeLe,
      );

      transaction.update(reference, miseAJour.toJson());

      return miseAJour;
    });
  }

  // ------------------------------------------------------------
  // VALIDATION D'UNE REMISE / D'UN QR CODE
  // ------------------------------------------------------------

  @override
  Future<Commande?> validerRemise(String contenuQrOuNumero) async {
    final contenu = contenuQrOuNumero.trim();

    if (contenu.isEmpty) return null;

    String numero = contenu;
    String? idQr;

    if (contenu.startsWith('MC:CMD:')) {
      final morceaux = contenu.split(':');

      if (morceaux.length != 4) return null;

      idQr = morceaux[2];
      numero = morceaux[3];
    }

    final resultat =
        await (await _requeteParNumero(numero.replaceAll(' ', '')))
            .limit(1)
            .get();

    if (resultat.docs.isEmpty) return null;

    final reference = resultat.docs.first.reference;

    return _firestore.runTransaction<Commande?>((transaction) async {
      final document = await transaction.get(reference);

      if (!document.exists) return null;

      final commande = _convertir(document);

      if (idQr != null && commande.id != idQr) {
        return null;
      }

      final profil = await _profil();
      final role = profil['role'];

      final estCommercant = role == Role.commercant.name &&
          profil['etalId'] == commande.etalId &&
          await _estProprietaire(commande.etalId);

      final estLivreur = role == Role.livreur.name &&
          commande.livreurId == _uid;

      if (!estCommercant && !estLivreur) {
        throw StateError('Vous n’êtes pas autorisé à valider cette remise.');
      }

      if (commande.statut != StatutCommande.prete &&
          commande.statut != StatutCommande.enLivraison) {
        return null;
      }

      if (estLivreur &&
          commande.modeLivraison != ModeLivraison.livraison) {
        return null;
      }

      if (estCommercant &&
          commande.modeLivraison != ModeLivraison.retrait) {
        return null;
      }

      final miseAJour = commande.copyWith(
        statut: StatutCommande.livree,
        statutPaiement: StatutPaiement.paye,
      );

      transaction.update(reference, miseAJour.toJson());

      return miseAJour;
    });
  }

  @override
  Future<Commande> confirmerReception(String commandeId) async {
    final reference = _commandes.doc(commandeId);
    final uid = _uid;

    return _firestore.runTransaction<Commande>((transaction) async {
      final document = await transaction.get(reference);

      if (!document.exists) {
        throw StateError('Commande introuvable.');
      }

      final commande = _convertir(document);

      if (commande.clientId != uid) {
        throw StateError('Seul le client de cette commande peut confirmer.');
      }

      if (commande.statut != StatutCommande.livree) {
        throw StateError('La commande doit être livrée avant confirmation.');
      }

      final confirmeeLe = DateTime.now();

      // Mise à jour partielle : les règles Firestore n'autorisent le
      // client qu'à ces deux champs.
      transaction.update(reference, {
        'receptionConfirmee': true,
        'receptionConfirmeeLe': confirmeeLe.toIso8601String(),
      });

      return commande.copyWith(
        receptionConfirmee: true,
        receptionConfirmeeLe: confirmeeLe,
      );
    });
  }

  // ------------------------------------------------------------
  // SUIVI EN TEMPS RÉEL (Firestore)
  // ------------------------------------------------------------

  @override
  Stream<Commande?> suivreCommande(String id) async* {
    await assurerFirebase();
    yield* _commandes.doc(id).snapshots().map((document) {
      if (!document.exists || document.data() == null) return null;
      try {
        return _convertir(document);
      } catch (_) {
        return null;
      }
    });
  }

  @override
  Stream<List<Commande>> suivreCommandesDuClient(String clientId) async* {
    await assurerFirebase();
    await _exigerRole([Role.client]);

    if (clientId != _uid) {
      throw StateError('Accès refusé.');
    }

    yield* _commandes.where('clientId', isEqualTo: _uid).snapshots().map((
      resultat,
    ) {
      final commandes = resultat.docs.map(_convertir).toList();
      commandes.sort((a, b) => b.creeLe.compareTo(a.creeLe));
      return commandes;
    });
  }

  @override
  Stream<List<Commande>> suivreCommandesDeLEtal(String etalId) async* {
    await assurerFirebase();
    await _exigerRole([Role.commercant]);

    if (!await _estProprietaire(etalId)) {
      throw StateError('Vous n’êtes pas propriétaire de cet étal.');
    }

    yield* _commandes.where('etalId', isEqualTo: etalId).snapshots().map((
      resultat,
    ) {
      final commandes = resultat.docs.map(_convertir).toList();
      commandes.sort((a, b) => b.creeLe.compareTo(a.creeLe));
      return commandes;
    });
  }

  @override
  Stream<List<Commande>> suivreMissionsDuLivreur(String livreurId) async* {
    await assurerFirebase();
    await _exigerRole([Role.livreur]);

    if (livreurId != _uid) {
      throw StateError('Accès refusé.');
    }

    yield* _commandes.where('livreurId', isEqualTo: _uid).snapshots().map((
      resultat,
    ) {
      final commandes = resultat.docs
          .map(_convertir)
          .where(
            (commande) =>
                commande.statut == StatutCommande.confirmee ||
                commande.statut == StatutCommande.prete ||
                commande.statut == StatutCommande.enLivraison,
          )
          .toList();
      commandes.sort((a, b) => b.creeLe.compareTo(a.creeLe));
      return commandes;
    });
  }
}