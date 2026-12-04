import 'package:flutter_test/flutter_test.dart';

import 'package:marche_connect/core/router/routes.dart';

import 'helpers.dart';

import 'package:marche_connect/core/router/app_router.dart';

void main() {
  testWidgets(
    'Depuis l’accueil, le bouton Se connecter ouvre le formulaire',
    (tester) async {
      final c = conteneurDeTest();
      await lancerApp(tester, c);

      await tester.tap(find.text('Se connecter').first);
      await tester.pumpAndSettle();

      expect(find.text('Adresse e-mail'), findsOneWidget);
      expect(find.text('Mot de passe'), findsOneWidget);
      expect(find.text('Recevoir le code'), findsNothing);
    },
  );

  testWidgets(
    'Le formulaire permet d’accéder à la création de compte',
    (tester) async {
      final c = conteneurDeTest();
      await lancerApp(tester, c);

      c.read(routerProvider).go(Routes.connexion);
      await tester.pumpAndSettle();

      await tester.tap(
        find.text('Pas encore de compte ? Créer un compte'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nom complet'), findsOneWidget);
      expect(find.text('Adresse e-mail'), findsOneWidget);
      expect(find.text('Confirmer le mot de passe'), findsOneWidget);
    },
  );
}