// =====================================================================
//  confidentialite_test.dart : page Politique de confidentialité
// =====================================================================

import 'package:flutter_test/flutter_test.dart';

import 'package:marche_connect/core/router/app_router.dart';
import 'package:marche_connect/core/router/redirection.dart';
import 'package:marche_connect/core/router/routes.dart';
import 'package:marche_connect/features/legal/texte_confidentialite.dart';

import 'helpers.dart';

void main() {
  test('Page publique : accessible sans compte', () {
    expect(calculerRedirection(null, Uri.parse(Routes.confidentialite)), isNull);
  });

  test('Le texte couvre les points attendus (loi 2013-450)', () {
    final titres = sectionsConfidentialite.map((s) => s.titre).join(' ');
    for (final mot in ['responsable', 'données', 'partagées', 'gardons', 'droits', 'Sécurité']) {
      expect(titres, contains(mot));
    }
    final texte = sectionsConfidentialite.expand((s) => s.paragraphes).join(' ');
    expect(texte, contains('2013-450'));
    expect(texte, contains('ARTCI'));
  });

  testWidgets('Lien depuis la connexion → la page s\'ouvre', (tester) async {
    final c = conteneurDeTest();
    await lancerApp(tester, c);
    c.read(routerProvider).go(Routes.connexion);
    await tester.pumpAndSettle();

    await tester.tapOnText(find.textRange.ofSubstring('politique de confidentialité'));
    await tester.pumpAndSettle();

    expect(find.text('Politique de confidentialité'), findsOneWidget);
    expect(find.textContaining('Dernière mise à jour'), findsOneWidget);
  });

  testWidgets('Adresse directe /confidentialite (lien des stores)', (tester) async {
    final c = conteneurDeTest();
    await lancerApp(tester, c);
    c.read(routerProvider).go(Routes.confidentialite);
    await tester.pumpAndSettle();
    expect(find.text('1. Qui est responsable de vos données ?'), findsOneWidget);
  });
}
