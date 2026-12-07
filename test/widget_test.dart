// =====================================================================
// widget_test.dart : tests de démarrage et de navigation
// =====================================================================

import 'package:flutter_test/flutter_test.dart';

import 'package:marche_connect/core/widgets/identite.dart';
import 'package:marche_connect/core/router/app_router.dart';
import 'package:marche_connect/core/router/routes.dart';

import 'helpers.dart';

void main() {
  testWidgets(
    "L'application démarre sur la liste des étals, sans compte",
    (tester) async {
      final c = conteneurDeTest();
      await lancerApp(tester, c);

      expect(find.byType(LogoMarcheConnect), findsOneWidget);
      expect(find.text('Se connecter'), findsOneWidget);
    },
  );

  testWidgets(
    'Espace commerçant sans compte → redirigé vers la connexion',
    (tester) async {
      final c = conteneurDeTest();
      await lancerApp(tester, c);

      c.read(routerProvider).go(Routes.commercant);
      await tester.pumpAndSettle();

      expect(find.text('Adresse e-mail'), findsOneWidget);
      expect(find.text('Mot de passe'), findsOneWidget);
      expect(find.text('Se connecter'), findsOneWidget);
      expect(find.text('Recevoir le code'), findsNothing);
    },
  );
}