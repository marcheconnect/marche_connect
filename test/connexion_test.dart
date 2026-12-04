
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:marche_connect/data/models/models.dart';
import 'package:marche_connect/data/repositories/auth_repository.dart';
import 'package:marche_connect/data/repositories/providers.dart';
import 'package:marche_connect/features/auth/connexion_controller.dart';
import 'package:marche_connect/features/auth/session_provider.dart';

class FauxAuthRepository implements AuthRepository {
  final Map<String, Utilisateur> comptes = {};
  final Map<String, String> motsDePasse = {};

  @override
  Future<Utilisateur> connecter({
    required String email,
    required String motDePasse,
  }) async {
    final utilisateur = comptes[email.trim().toLowerCase()];

    if (utilisateur == null ||
        motsDePasse[email.trim().toLowerCase()] != motDePasse) {
      throw StateError('Identifiants incorrects.');
    }

    return utilisateur;
  }

  @override
  Future<Utilisateur> inscrire({
    required String email,
    required String motDePasse,
    required String nom,
    required Role role,
    Commune? commune,
  }) async {
    final adresse = email.trim().toLowerCase();

    if (comptes.containsKey(adresse)) {
      throw StateError('Cet e-mail possède déjà un compte.');
    }

    if (!rolesInscriptionLibre.contains(role) || commune == null) {
      throw ArgumentError('Informations invalides.');
    }

    final utilisateur = Utilisateur(
      id: 'test-${comptes.length + 1}',
      telephone: '',
      email: adresse,
      nom: nom,
      role: role,
      commune: commune,
    );

    comptes[adresse] = utilisateur;
    motsDePasse[adresse] = motDePasse;

    return utilisateur;
  }

  @override
  Future<void> deconnecter() async {}
}

void main() {
  group('ConnexionController', () {
    late FauxAuthRepository repository;
    late ProviderContainer conteneur;

    setUp(() {
      repository = FauxAuthRepository();

      conteneur = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(repository),
        ],
      );
    });

    tearDown(() {
      conteneur.dispose();
    });

    test('Inscription : création du compte client', () async {
      conteneur.listen(connexionControllerProvider, (_, _) {});

      final controleur =
          conteneur.read(connexionControllerProvider.notifier);

      final succes = await controleur.inscrire(
        email: 'client@test.com',
        motDePasse: 'secret123',
        nom: 'Client Test',
        role: Role.client,
        commune: Commune.cocody,
      );

      expect(succes, isTrue);
      expect(conteneur.read(sessionProvider)?.nom, 'Client Test');
      expect(conteneur.read(sessionProvider)?.email, 'client@test.com');
      expect(conteneur.read(sessionProvider)?.role, Role.client);
    });

    test('Connexion : accès avec les bons identifiants', () async {
      await repository.inscrire(
        email: 'client@test.com',
        motDePasse: 'secret123',
        nom: 'Client Test',
        role: Role.client,
        commune: Commune.cocody,
      );

      conteneur.listen(connexionControllerProvider, (_, _) {});

      final controleur =
          conteneur.read(connexionControllerProvider.notifier);

      final succes = await controleur.connecter(
        email: 'client@test.com',
        motDePasse: 'secret123',
      );

      expect(succes, isTrue);
      expect(conteneur.read(sessionProvider)?.nom, 'Client Test');
    });

    test('Connexion : refus avec un mauvais mot de passe', () async {
      await repository.inscrire(
        email: 'client@test.com',
        motDePasse: 'secret123',
        nom: 'Client Test',
        role: Role.client,
        commune: Commune.cocody,
      );

      conteneur.listen(connexionControllerProvider, (_, _) {});

      final controleur =
          conteneur.read(connexionControllerProvider.notifier);

      final succes = await controleur.connecter(
        email: 'client@test.com',
        motDePasse: 'mauvais123',
      );

      expect(succes, isFalse);
      expect(conteneur.read(sessionProvider), isNull);
      expect(
        conteneur.read(connexionControllerProvider).erreur,
        isNotNull,
      );
    });
  });
}
