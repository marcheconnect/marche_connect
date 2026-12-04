// =====================================================================
//  vitrine_test.dart : tests des écrans Liste des étals et Vitrine
// =====================================================================

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:marche_connect/core/router/app_router.dart';
import 'package:marche_connect/core/router/routes.dart';
import 'package:marche_connect/features/panier/panier_provider.dart';

import 'helpers.dart';

void main() {
  testWidgets('Filtre par commune : Treichville → ses étals du rayon choisi (Alimentation, puis Mode)', (tester) async {
    final c = conteneurDeTest();
    await lancerApp(tester, c);

    // Liste déroulante des communes → Treichville.
    await choisirCommune(tester, 'Treichville');
    await tester.scrollUntilVisible(find.text('2 étals à Treichville'), 300, scrollable: find.byType(Scrollable).first);

    // Rayon « Alimentation » (choisi au départ) : Les Fruits de Fanta, Maquis Chez Ladji.
    expect(find.text('2 étals à Treichville'), findsOneWidget);
    expect(find.text('Pagnes Akissi'), findsNothing); // rayon Mode
    expect(find.text('Étal de Mariam'), findsNothing); // Adjamé
    expect(find.text('Boucherie Moussa'), findsNothing); // Abobo

    // Rayon « Mode » : Pagnes Akissi.
    await choisirRayon(tester, 'Mode');
    await tester.scrollUntilVisible(find.text('Pagnes Akissi'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Pagnes Akissi'), findsOneWidget);
    expect(find.textContaining('à Treichville'), findsOneWidget);
  });

  testWidgets('Recherche sans résultat → « Effacer les filtres »', (tester) async {
    final c = conteneurDeTest();
    await lancerApp(tester, c);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump(const Duration(milliseconds: 500)); // anti-rebond
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Aucun étal trouvé'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Aucun étal trouvé'), findsOneWidget);

    // Le bouton est sous le panneau d'accueil : on le fait apparaître.
    await tester.ensureVisible(find.text('Effacer les filtres'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Effacer les filtres'));
    await tester.pumpAndSettle();
    // Rayon de départ : Alimentation → 9 étals sur les 13 de la démonstration.
    await tester.scrollUntilVisible(find.text('9 étals'), -300, scrollable: find.byType(Scrollable).first);
    expect(find.text('9 étals'), findsOneWidget);
  });

  testWidgets('Vitrine (scan du QR) : épuisé masqué, ajout au panier', (tester) async {
    final c = conteneurDeTest();
    await lancerApp(tester, c);

    c.read(routerProvider).push(Routes.etal('e-1'));
    await tester.pumpAndSettle();

    expect(find.text('Étal de Mariam'), findsWidgets);
    expect(find.text('Tomates'), findsOneWidget);
    expect(find.text('Piment frais'), findsNothing); // MAR-01

    await tester.tap(find.byTooltip('Ajouter au panier').first);
    await tester.pumpAndSettle();

    expect(find.text('Tomates ajouté au panier'), findsOneWidget);
    expect(find.text('Voir le panier'), findsOneWidget);
    expect(find.text('500 F'), findsOneWidget); // total dans la barre
    expect(c.read(panierProvider).quantiteDe('p-101'), 1);
  });

  testWidgets('QR inconnu → « Étal introuvable »', (tester) async {
    final c = conteneurDeTest();
    await lancerApp(tester, c);

    c.read(routerProvider).go(Routes.etal('xyz'));
    await tester.pumpAndSettle();
    expect(find.text('Étal introuvable'), findsOneWidget);
  });
}
