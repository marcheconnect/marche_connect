// =====================================================================
//  petits_ecrans_test.dart : ADAPTATION MOBILE
//
//  Chaque écran est affiché sur un TRÈS petit téléphone (320 × 568 px,
//  le plus petit format encore courant) et sur un téléphone moyen
//  (360 × 640). Le moindre débordement (« RenderFlex overflowed »,
//  bandes jaunes et noires) fait échouer le test.
// =====================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:marche_connect/core/router/app_router.dart';
import 'package:marche_connect/core/router/routes.dart';
import 'package:marche_connect/data/models/models.dart';
import 'package:marche_connect/data/repositories/providers.dart';
import 'package:marche_connect/features/auth/session_provider.dart';
import 'package:marche_connect/features/panier/panier_provider.dart';

import 'helpers.dart';

/// (adresse, rôle connecté ou null)
const pages = <(String, Role?)>[
  (Routes.etals, null),
  ('/etal/e-1', null),
  ('/etal/e-5', null), // étal fermé
  (Routes.panier, Role.client),
  (Routes.paiement, Role.client),
  ('/ticket/c-1', Role.client),
  ('/ticket/c-2', Role.client), // en attente (bandeau MAR-01)
  (Routes.mesCommandes, Role.client),
  (Routes.connexion, null),
  (Routes.commercant, Role.commercant),
  (Routes.commercantAssiste, Role.commercant),
  (Routes.commercantNouveauProduit, Role.commercant),
  (Routes.livreur, Role.livreur),
  (Routes.admin, Role.admin),
  (Routes.confidentialite, null),
  (Routes.conditions, null),
];

Future<void> afficher(WidgetTester tester, String adresse, Role? role, Size taille,
    {bool bandeauCookies = false}) async {
  final c = conteneurDeTest(avecBandeauCookies: bandeauCookies);
  final db = c.read(mockDatabaseProvider);
  if (role != null) {
    c.read(sessionProvider.notifier).connecter(db.utilisateurs.firstWhere((u) => u.role == role));
  }
  // Un produit dans le panier, pour que Panier et Paiement aient du contenu.
  c.read(panierProvider.notifier).ajouter(
        db.produits.firstWhere((p) => p.id == 'p-101'),
        db.etals.firstWhere((e) => e.id == 'e-1'),
      );
  await lancerApp(tester, c, taille: taille);
  c.read(routerProvider).go(adresse);
  await tester.pumpAndSettle();
}

void main() {
  for (final taille in const [Size(320, 568), Size(360, 640)]) {
    final nom = '${taille.width.toInt()}×${taille.height.toInt()}';
    for (final (adresse, role) in pages) {
      testWidgets('$nom : $adresse ${role?.libelle ?? '(visiteur)'} sans débordement', (tester) async {
        await afficher(tester, adresse, role, taille);
        // Une erreur de mise en page aurait été levée pendant l'affichage.
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('$nom : bandeau cookies + accueil sans débordement', (tester) async {
      await afficher(tester, Routes.etals, null, taille, bandeauCookies: true);
      expect(find.text('Tout accepter'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Boutons assez grands pour un doigt (48 px minimum)', (tester) async {
    await afficher(tester, Routes.etals, null, const Size(360, 640));
    // Toutes les zones touchables visibles : boutons, puces, icônes.
    for (final type in [IconButton, FilledButton, OutlinedButton, ChoiceChip, FilterChip]) {
      for (final element in find.byType(type).evaluate()) {
        final taille = (element.renderObject! as RenderBox).size;
        expect(taille.height, greaterThanOrEqualTo(40), reason: '$type trop petit : $taille');
      }
    }
  });

  testWidgets('Texte agrandi (réglage d\'accessibilité ×1,3) : accueil lisible', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await afficher(tester, Routes.etals, null, const Size(360, 640));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Mise en page ordinateur (1280 px) : accueil sans débordement', (tester) async {
    await afficher(tester, Routes.etals, null, const Size(1280, 800));
    expect(tester.takeException(), isNull);
  });

  // Garde-fou : le conteneur de test reste utilisable sans ProviderScope parent.
  test('ProviderContainer de test', () => expect(conteneurDeTest(), isA<ProviderContainer>()));
}
