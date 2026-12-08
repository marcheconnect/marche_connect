import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:marche_connect/core/widgets/identite.dart';
import 'package:marche_connect/core/router/app_router.dart';
import 'package:marche_connect/core/router/routes.dart';
import 'package:marche_connect/data/models/models.dart';
import 'package:marche_connect/data/repositories/providers.dart';
import 'package:marche_connect/features/auth/session_provider.dart';

import 'helpers.dart';

void main() {
  testWidgets('Inscription d’un livreur : accès à Mes missions', (tester) async {
    final c = conteneurDeTest();
    await lancerApp(tester, c);

    c.read(routerProvider).go('${Routes.connexion}?mode=inscription');
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nom complet'),
      'Ibrahim Koné',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Adresse e-mail'),
      'ibrahim@test.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Mot de passe'),
      'secret123',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirmer le mot de passe'),
      'secret123',
    );

    await tester.tap(find.text('Client').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Livreur').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Commune'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abobo').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Créer mon compte'));
    await tester.pumpAndSettle();

    expect(c.read(sessionProvider)?.role, Role.livreur);
    expect(c.read(sessionProvider)?.email, 'ibrahim@test.com');
    expect(c.read(mockDatabaseProvider).utilisateurs.last.commune, Commune.abobo);
    expect(find.text('Mes missions'), findsOneWidget);
  });

  testWidgets('Inscription d’un client à Treichville', (tester) async {
    final c = conteneurDeTest();
    await lancerApp(tester, c, taille: const Size(400, 2000));

    c.read(routerProvider).go('${Routes.connexion}?mode=inscription');
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nom complet'),
      'Fatou',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Adresse e-mail'),
      'fatou@test.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Mot de passe'),
      'secret123',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirmer le mot de passe'),
      'secret123',
    );

    await tester.tap(find.text('Commune'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Treichville').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Créer mon compte'));
    await tester.pumpAndSettle();

    expect(c.read(sessionProvider)?.role, Role.client);
    expect(c.read(sessionProvider)?.email, 'fatou@test.com');
    expect(find.byType(LogoMarcheConnect), findsOneWidget);
    // Au départ, TOUTES les communes sont visibles (les étals de la commune
    // du client passent simplement en premier).
    expect(find.text('9 étals'), findsOneWidget);
  });

  testWidgets('Visiteur sans compte : toutes les communes', (tester) async {
    final c = conteneurDeTest();
    await lancerApp(tester, c);

    await tester.scrollUntilVisible(
      find.text('9 étals'),
      300,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text('9 étals'), findsOneWidget);
  });
}