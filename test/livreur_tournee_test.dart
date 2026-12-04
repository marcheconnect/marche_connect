// =====================================================================
//  livreur_tournee_test.dart : inscription d'un livreur et commandes
//  disponibles dans la mÃªme commune (tournÃ©es)
// =====================================================================

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marche_connect/core/router/app_router.dart';
import 'package:marche_connect/core/router/routes.dart';
import 'package:marche_connect/data/models/models.dart';
import 'package:marche_connect/data/repositories/providers.dart';
import 'package:marche_connect/features/auth/session_provider.dart';

import 'helpers.dart';

/// Fait dÃ©filer la liste jusqu'au texte, l'amÃ¨ne en HAUT de l'Ã©cran
/// (sinon il peut rester cachÃ© sous la barre fixÃ©e en bas), puis le touche.
Future<void> toucher(WidgetTester tester, Finder cible) async {
  await tester.scrollUntilVisible(cible, 200, scrollable: find.byType(Scrollable).first);
  await tester.ensureVisible(cible);
  await tester.pumpAndSettle();
  await tester.tap(cible);
  await tester.pumpAndSettle();
}

void main() {
  test('Disponibles : seulement la commune demandÃ©e, sans livreur', () async {
    final c = conteneurDeTest();
    final repo = c.read(commandeRepositoryProvider);

    final cocody = await repo.commandesDisponibles(Commune.cocody);
    expect(cocody.map((x) => x.id), unorderedEquals(['c-4', 'c-5'])); // pas c-1 (dÃ©jÃ  pris)
    final abobo = await repo.commandesDisponibles(Commune.abobo);
    expect(abobo.single.id, 'c-6');
  });

  test('Une commande ne peut Ãªtre acceptÃ©e que par UN livreur', () async {
    final c = conteneurDeTest();
    final repo = c.read(commandeRepositoryProvider);

    expect((await repo.accepterLivraison('c-4', 'u-3'))?.livreurId, 'u-3');
    expect(await repo.accepterLivraison('c-4', 'u-99'), isNull); // trop tard
    expect(await repo.commandesDisponibles(Commune.cocody), hasLength(1));
  });

  testWidgets('Ibrahim (course Ã  Cocody) voit et accepte les autres commandes de Cocody', (tester) async {
    final c = conteneurDeTest();
    final db = c.read(mockDatabaseProvider);
    c.read(sessionProvider.notifier).connecter(db.utilisateurs.firstWhere((u) => u.role == Role.livreur));
    await lancerApp(tester, c);
    c.read(routerProvider).go(Routes.livreur);
    await tester.pumpAndSettle();

    expect(find.text('Mes courses (1)'), findsOneWidget);
    // Ibrahim travaille Ã  AdjamÃ©, mais sa course va Ã  Cocody : on lui
    // propose les commandes de COCODY (mÃªme trajet).
    await tester.scrollUntilVisible(find.text('Disponibles Ã  Cocody (2)'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Fatou Bamba'), findsOneWidget);
    expect(find.text('Aminata Coulibaly'), findsNothing); // Abobo

    await toucher(tester, find.text('Accepter cette livraison').first);

    expect(db.commandes.firstWhere((x) => x.id == 'c-4').livreurId, 'u-3');
    await tester.scrollUntilVisible(find.text('Mes courses (2)'), -200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Mes courses (2)'), findsOneWidget);
  });

  testWidgets("Inscription d'un livreur : il arrive sur SON interface", (tester) async {
  final c = conteneurDeTest();
  await lancerApp(tester, c);

  c.read(routerProvider).go(
    '${Routes.connexion}?retour=${Uri.encodeComponent(Routes.panier)}',
  );
  await tester.pumpAndSettle();

  await tester.tap(find.text('Pas encore de compte ? CrÃ©er un compte'));
  await tester.pumpAndSettle();

  await tester.enterText(
    find.widgetWithText(TextFormField, 'Nom complet'),
    'Moussa Diallo',
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Adresse e-mail'),
    'moussa@test.com',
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
  await tester.tap(find.text('Cocody').last);
  await tester.pumpAndSettle();

  await tester.tap(find.text('CrÃ©er mon compte'));
  await tester.pumpAndSettle();

  expect(c.read(sessionProvider)?.role, Role.livreur);
  expect(c.read(sessionProvider)?.email, 'moussa@test.com');
  expect(find.text('Mes missions'), findsOneWidget);
  expect(find.text('Mes courses (0)'), findsOneWidget);

  await tester.scrollUntilVisible(
    find.text('Disponibles Ã  Cocody (2)'),
    200,
    scrollable: find.byType(Scrollable).first,
  );
});
}
