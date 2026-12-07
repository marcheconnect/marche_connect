
import '../models/models.dart';

/// Rôles accessibles librement à l'inscription.
const rolesInscriptionLibre = [
  Role.client,
  Role.commercant,
  Role.livreur,
];
/// Contrat commun aux repositories d'authentification.
abstract interface class AuthRepository {
  /// Connexion avec e-mail et mot de passe.
  Future<Utilisateur> connecter({
    required String email,
    required String motDePasse,
  });

  /// Création d'un compte avec e-mail et mot de passe.
  Future<Utilisateur> inscrire({
    required String email,
    required String motDePasse,
    required String nom,
    required Role role,
    Commune? commune,
  });

  /// Déconnexion.
  Future<void> deconnecter();
}
