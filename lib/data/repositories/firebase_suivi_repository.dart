// =====================================================================
//  firebase_suivi_repository.dart : SUIVI DU LIVREUR EN TEMPS RÉEL
//
//  Le téléphone du livreur écrit sa position dans Firestore
//  (« suivi_livraisons/<commandeId> »). Le ticket du client écoute ce
//  document : la carte bouge dès que le livreur avance, sans actualiser.
//
//  Vie privée : seuls le livreur affecté et le client de la commande
//  peuvent lire cette position (règles Firestore).
// =====================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../core/firebase_pret.dart';
import '../models/models.dart';
import 'suivi_repository.dart';

class FirebaseSuiviRepository implements SuiviRepository {
  FirebaseSuiviRepository({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestoreDonne = firestore,
        _authDonne = auth;

  final FirebaseFirestore? _firestoreDonne;
  final FirebaseAuth? _authDonne;

  FirebaseFirestore get _firestore =>
      _firestoreDonne ?? FirebaseFirestore.instance;
  FirebaseAuth get _auth => _authDonne ?? FirebaseAuth.instance;

  DocumentReference<Map<String, dynamic>> _doc(String commandeId) =>
      _firestore.collection('suivi_livraisons').doc(commandeId);

  String get _uid {
    final utilisateur = _auth.currentUser;
    if (utilisateur == null) {
      throw StateError('Vous devez être connecté.');
    }
    return utilisateur.uid;
  }

  @override
  Future<void> envoyerPosition(PositionLivreur position) async {
    await assurerFirebase();
    if (position.livreurId != _uid) {
      throw StateError('Position d’un autre livreur.');
    }
    await _doc(position.commandeId).set(position.toJson());
  }

  @override
  Future<PositionLivreur?> positionDuLivreur(String commandeId) async {
    await assurerFirebase();
    try {
      final document = await _doc(commandeId).get();
      if (!document.exists || document.data() == null) return null;
      return PositionLivreur.fromJson(document.data()!);
    } catch (_) {
      return null;
    }
  }

  @override
  Stream<PositionLivreur?> suivrePosition(String commandeId) async* {
    await assurerFirebase();
    yield* _doc(commandeId).snapshots().map((document) {
      if (!document.exists || document.data() == null) return null;
      try {
        return PositionLivreur.fromJson(document.data()!);
      } catch (_) {
        return null;
      }
    });
  }
}
