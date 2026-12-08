// =====================================================================
//  livraisons_service.dart : LIVRAISONS DISPONIBLES, EN DIRECT
//
//  Ce que fait ce service pour le LIVREUR :
//
//   A. TOUTES LES COMMUNES : il voit les courses disponibles partout,
//      pas seulement dans sa commune.
//   B. EN DIRECT : la liste se met à jour toute seule. Dès qu'un livreur
//      accepte une course, elle disparaît chez tous les autres.
//   C. REFUS ENREGISTRÉ : quand un livreur refuse, c'est noté sur le
//      serveur (collection « refus_livraisons »). Cela servira à prévenir
//      le commerçant et à proposer la course à un autre livreur.
//
//  L'acceptation reste une TRANSACTION : si deux livreurs touchent
//  « Accepter » en même temps, un seul l'obtient.
// =====================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../models/models.dart';

class LivraisonsService {
  LivraisonsService({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestoreDonne = firestore,
      _authDonne = auth;

  final FirebaseFirestore? _firestoreDonne;
  final FirebaseAuth? _authDonne;

  FirebaseFirestore get _firestore =>
      _firestoreDonne ?? FirebaseFirestore.instance;
  FirebaseAuth get _auth => _authDonne ?? FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _commandes =>
      _firestore.collection('commandes');

  CollectionReference<Map<String, dynamic>> get _refus =>
      _firestore.collection('refus_livraisons');

  String get _uid {
    final utilisateur = _auth.currentUser;
    if (utilisateur == null) {
      throw StateError('Vous devez être connecté.');
    }
    return utilisateur.uid;
  }

  /// Vérifie que le profil ACTIF du compte est « livreur ».
  Future<void> _exigerLivreur() async {
    final document = await _firestore
        .collection('utilisateurs')
        .doc(_uid)
        .get();
    if (document.data()?['role'] != Role.livreur.name) {
      throw StateError('Vous n’avez pas les droits nécessaires.');
    }
  }

  Commande _convertir(DocumentSnapshot<Map<String, dynamic>> document) {
    return Commande.fromJson({...document.data()!, 'id': document.id});
  }

  /// Une course est disponible si : livraison à domicile, sans livreur,
  /// et confirmée par le commerçant (ou déjà prête).
  bool _estDisponible(Commande commande) {
    return commande.modeLivraison == ModeLivraison.livraison &&
        commande.livreurId == null &&
        (commande.statut == StatutCommande.confirmee ||
            commande.statut == StatutCommande.prete);
  }

  // ------------------------------------------------------------
  //  A + B : courses disponibles, toutes communes, EN DIRECT
  // ------------------------------------------------------------

  /// Flux des courses disponibles. Firestore envoie un nouveau résultat à
  /// chaque changement : une course prise par un autre livreur sort
  /// immédiatement de la liste.
  Stream<List<Commande>> disponiblesEnDirect() {
    // Sans serveur configuré (mode démo, tests) : aucune course distante.
    if (Firebase.apps.isEmpty) return Stream.value(const <Commande>[]);
    return _commandes
        .where('modeLivraison', isEqualTo: ModeLivraison.livraison.name)
        .where('livreurId', isNull: true)
        .where(
          'statut',
          whereIn: [StatutCommande.confirmee.name, StatutCommande.prete.name],
        )
        .snapshots()
        .map((resultat) => [for (final d in resultat.docs) _convertir(d)]);
  }

  /// Le livreur prend la course. Renvoie la commande, ou null si un autre
  /// livreur a été plus rapide. Aucune limite de commune.
  Future<Commande?> accepter(String commandeId) async {
    await _exigerLivreur();
    final uid = _uid;
    final reference = _commandes.doc(commandeId);

    return _firestore.runTransaction<Commande?>((transaction) async {
      final document = await transaction.get(reference);
      if (!document.exists) return null;

      final commande = _convertir(document);
      if (!_estDisponible(commande)) return null; // déjà prise

      transaction.update(reference, {'livreurId': uid});
      return commande.copyWith(livreurId: uid);
    });
  }

  // ------------------------------------------------------------
  //  C : refus enregistré sur le serveur
  // ------------------------------------------------------------

  /// Identifiant du document de refus : une seule trace par couple
  /// (commande, livreur).
  String _idRefus(String commandeId) => '${commandeId}_$_uid';

  /// Enregistre le refus. Les informations copiées (étal, numéro, nom du
  /// livreur) permettront de prévenir le commerçant :
  /// « livraison refusée par [nom du livreur] ».
  Future<void> refuser(Commande commande, {required String nomLivreur}) async {
    await _exigerLivreur();
    await _refus.doc(_idRefus(commande.id)).set({
      'commandeId': commande.id,
      'numero': commande.numero,
      'etalId': commande.etalId,
      'nomEtal': commande.nomEtal,
      'communeLivraison': commande.communeLivraison?.name,
      'livreurId': _uid,
      'nomLivreur': nomLivreur,
      'creeLe': FieldValue.serverTimestamp(),
    });
  }

  /// Annule le refus (bouton « Annuler » du message).
  Future<void> annulerRefus(String commandeId) async {
    await _refus.doc(_idRefus(commandeId)).delete();
  }

  /// Les commandes que CE livreur a refusées (en direct).
  Stream<Set<String>> refusEnDirect() {
    if (Firebase.apps.isEmpty || _auth.currentUser == null) {
      return Stream.value(const <String>{});
    }
    return _refus
        .where('livreurId', isEqualTo: _uid)
        .snapshots()
        .map(
          (resultat) => {
            for (final d in resultat.docs) d.data()['commandeId'] as String,
          },
        );
  }
}