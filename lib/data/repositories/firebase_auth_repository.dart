
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';
import 'auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  @override
  Future<Utilisateur> connecter({
    required String email,
    required String motDePasse,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim().toLowerCase(),
      password: motDePasse,
    );

    final user = credential.user!;

    try {
      final doc = await _firestore
          .collection('utilisateurs')
          .doc(user.uid)
          .get();

      if (!doc.exists || doc.data() == null) {
        throw StateError('Profil utilisateur introuvable.');
      }

      return Utilisateur.fromJson({
        ...doc.data()!,
        'id': user.uid,
        'email': user.email,
      });
    } catch (_) {
      await _auth.signOut();
      rethrow;
    }
  }

  @override
  Future<Utilisateur> inscrire({
    required String email,
    required String motDePasse,
    required String nom,
    required Role role,
    Commune? commune,
  }) async {
    if (!rolesInscriptionLibre.contains(role)) {
      throw ArgumentError('Ce rôle ne peut pas être choisi à l’inscription.');
    }

    if (commune == null) {
      throw ArgumentError('La commune est obligatoire.');
    }

    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim().toLowerCase(),
      password: motDePasse,
    );

    final user = credential.user!;

    await user.updateDisplayName(nom.trim());

    final profil = Utilisateur(
      id: user.uid,
      telephone: '',
      email: user.email,
      nom: nom.trim(),
      role: role,
      commune: commune,
    );

    try {
      await _firestore
          .collection('utilisateurs')
          .doc(user.uid)
          .set(profil.toJson());

      return profil;
    } catch (_) {
      await _auth.signOut();
      rethrow;
    }
  }

  @override
  Future<void> deconnecter() async {
    await _auth.signOut();
  }
}
