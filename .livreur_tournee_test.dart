 import 'package:marche_connect/data/mock/mock_data.dart';
 
  testWidgets("Inscription d'un livreur : il arrive sur SON interface", (tester) async {
    final c = conteneurDeTest();
    await lancerApp(tester, c);

    c.read(routerProvider).go(
      '${Routes.connexion}?retour=${Uri.encodeComponent(Routes.panier)}',
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pas encore de compte ? Créer un compte'));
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

    await tester.tap(find.text('Créer mon compte'));
    await tester.pumpAndSettle();

    expect(c.read(sessionProvider)?.role, Role.livreur);
    expect(c.read(sessionProvider)?.email, 'moussa@test.com');
    expect(find.text('Mes missions'), findsOneWidget);
    expect(find.text('Mes courses (0)'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Disponibles à Cocody (2)'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
  });