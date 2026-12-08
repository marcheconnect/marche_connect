// =====================================================================
//  verre_test.dart : design « VERRE » — lisibilité et accessibilité
//
//  Le verre est translucide : la couleur du décor transparaît. On calcule
//  la couleur RÉELLE derrière le texte dans le PIRE cas (verre posé sur
//  le cœur du halo orange, le plus intense du décor) et on vérifie que
//  les textes restent au-dessus de 4,5:1 (WCAG AA, plein soleil UX-06).
// =====================================================================

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marche_connect/core/design/verre.dart';
import 'package:marche_connect/core/theme/app_colors.dart';

double contraste(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final (claire, sombre) = la > lb ? (la, lb) : (lb, la);
  return (claire + 0.05) / (sombre + 0.05);
}

void main() {
  // Décor, pire cas : halo orange à 28 % sur le haut du dégradé (#FFF6EC).
  final decor = Color.alphaBlend(
    AppColors.orangeDrapeau.withValues(alpha: 0.28),
    const Color(0xFFFFF6EC),
  );

  // Verre le plus transparent utilisé avec du texte : 78 % de blanc.
  final verre = Color.alphaBlend(AppColors.surface.withValues(alpha: 0.78), decor);
  // Cartes ordinaires (thème) : verreCarte.
  final carte = Color.alphaBlend(AppColors.verreCarte, decor);

  for (final (nom, fond) in [('panneau de verre', verre), ('carte translucide', carte)]) {
    test('$nom : texte principal, secondaire, orange foncé et boutons ≥ 4,5:1', () {
      expect(contraste(AppColors.texte, fond), greaterThanOrEqualTo(4.5));
      expect(contraste(AppColors.texteSecondaire, fond), greaterThanOrEqualTo(4.5));
      expect(contraste(AppColors.primaireFonce, fond), greaterThanOrEqualTo(4.5));
      expect(contraste(AppColors.bouton, fond), greaterThanOrEqualTo(4.5));
      expect(contraste(AppColors.succes, fond), greaterThanOrEqualTo(4.5));
    });
  }

  testWidgets('Contraste élevé demandé par le téléphone → verre opaque, sans flou', (tester) async {
    await tester.pumpWidget(const MediaQuery(
      data: MediaQueryData(highContrast: true),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Verre(child: Text('Bonjour')),
      ),
    ));
    expect(find.byType(BackdropFilter), findsNothing);
  });

  testWidgets('Par défaut : flou de l\'arrière-plan actif', (tester) async {
    await tester.pumpWidget(const Directionality(
      textDirection: TextDirection.ltr,
      child: Verre(child: Text('Bonjour')),
    ));
    expect(find.byType(BackdropFilter), findsOneWidget);
  });
}
