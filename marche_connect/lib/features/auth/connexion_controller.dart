
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../data/models/models.dart';
import '../../data/repositories/providers.dart';
import 'session_provider.dart';

class ConnexionState {
  const ConnexionState({
    this.enCours = false,
    this.erreur,
  });

  final bool enCours;
  final String? erreur;

  ConnexionState copyWith({
    bool? enCours,
    String? erreur,
    bool effacerErreur = false,
  }) {
    return ConnexionState(
      enCours: enCours ?? this.enCours,
      erreur: effacerErreur ? null : (erreur ?? this.erreur),
    );
  }
}

class ConnexionController extends Notifier<ConnexionState> {
  @override
  ConnexionState build() => const ConnexionState();

  Future<bool> connecter({
    required String email,
    required String motDePasse,
  }) async {
    state = state.copyWith(enCours: true, effacerErreur: true);

    try {
      final utilisateur = await ref.read(authRepositoryProvider).connecter(
            email: email,
            motDePasse: motDePasse,
          );

      ref.read(sessionProvider.notifier).connecter(utilisateur);
      state = state.copyWith(enCours: false);
      return true;
    } on FirebaseAuthException catch (e) {
      state = state.copyWith(
        enCours: false,
        erreur: _messageErreur(e.code),
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        enCours: false,
        erreur: 'Connexion impossible. Vérifiez vos informations.',
      );
      return false;
    }
  }

  Future<bool> inscrire({
    required String email,
    required String motDePasse,
    required String nom,
    required Role role,
    Commune? commune,
  }) async {
    state = state.copyWith(enCours: true, effacerErreur: true);

    try {
      final utilisateur = await ref.read(authRepositoryProvider).inscrire(
            email: email,
            motDePasse: motDePasse,
            nom: nom,
            role: role,
            commune: commune,
          );

      ref.read(sessionProvider.notifier).connecter(utilisateur);
      state = state.copyWith(enCours: false);
      return true;
    } on FirebaseAuthException catch (e) {
      state = state.copyWith(
        enCours: false,
        erreur: _messageErreur(e.code),
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        enCours: false,
        erreur: e is ArgumentError
            ? e.message.toString()
            : 'Création du compte impossible.',
      );
      return false;
    }
  }

  String _messageErreur(String code) {
    switch (code) {
      case 'invalid-email':
        return 'Adresse e-mail invalide.';
      case 'user-not-found':
      case 'invalid-credential':
        return 'E-mail ou mot de passe incorrect.';
      case 'wrong-password':
        return 'Mot de passe incorrect.';
      case 'email-already-in-use':
        return 'Cette adresse e-mail possède déjà un compte. '
            'Connectez-vous, puis utilisez le bouton ⇄ en haut de l’écran '
            'pour ajouter un autre profil (commerçant ou livreur).';
      case 'weak-password':
        return 'Le mot de passe doit contenir au moins 6 caractères.';
      case 'network-request-failed':
        return 'Vérifiez votre connexion Internet.';
      case 'too-many-requests':
        return 'Trop de tentatives. Réessayez plus tard.';
      default:
        return 'Une erreur est survenue. Réessayez.';
    }
  }
}

final connexionControllerProvider =
    NotifierProvider.autoDispose<ConnexionController, ConnexionState>(
  ConnexionController.new,
);
