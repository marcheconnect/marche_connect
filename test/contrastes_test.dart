// =====================================================================
//  contrastes_test.dart : CONTRASTES DES COULEURS (WCAG 2.1 niveau AA)
//
//  Recalcule chaque paire « texte ou icône / fond » réellement utilisée.
//    - texte : au moins 4,5:1
//    - icônes, bordures d'éléments à toucher : au moins 3:1
//  Si quelqu'un change une couleur dans app_colors.dart et casse la
//  lisibilité (UX-06 : plein soleil), ce test échoue.
// =====================================================================

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:marche_connect/core/theme/app_colors.dart';

/// Contraste WCAG entre deux couleurs (de 1:1 à 21:1).
double contraste(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final (claire, sombre) = la > lb ? (la, lb) : (lb, la);
  return (claire + 0.05) / (sombre + 0.05);
}

void main() {
  const texte = 4.5;
  const nonTexte = 3.0;

  // (avant-plan, fond, minimum, description)
  final paires = <(Color, Color, double, String)>[
    (AppColors.surPrimaire, AppColors.primaire, texte, 'texte foncé sur bouton / barre orange'),
    (AppColors.primaireFonce, AppColors.surface, texte, 'texte orange (liens, prix) sur blanc'),
    (AppColors.primaireFonce, AppColors.fond, texte, 'texte orange sur fond d\'écran'),
    (AppColors.primaireFonce, AppColors.primaireClair, texte, 'orange foncé sur sélection orange clair'),
    (AppColors.surPrimaire, AppColors.primaireAppuye, texte, 'texte sur bouton orange appuyé'),
    (AppColors.secondaireFonce, AppColors.primaire, texte, '« Connect » / onglet sur la barre orange'),
    (AppColors.blancDrapeau, AppColors.secondaire, texte, 'texte blanc sur bouton vert'),
    // BOUTONS VERTS (pleins, à contour, texte, flottants)
    (AppColors.surBouton, AppColors.bouton, texte, 'texte blanc sur bouton vert'),
    (AppColors.surBouton, AppColors.boutonAppuye, texte, 'texte blanc sur bouton vert appuyé'),
    (AppColors.bouton, AppColors.surface, texte, 'texte vert d\'un bouton à contour / texte sur blanc'),
    (AppColors.bouton, AppColors.fond, texte, 'texte vert d\'un bouton sur le fond d\'écran'),
    (AppColors.bouton, AppColors.surface, nonTexte, 'contour vert d\'un bouton sur blanc'),
    (AppColors.secondaire, AppColors.secondaireClair, texte, 'vert sur fond vert clair'),
    (AppColors.texte, AppColors.fond, texte, 'texte principal'),
    (AppColors.texteSecondaire, AppColors.surface, texte, 'texte secondaire sur carte'),
    (AppColors.texteSecondaire, AppColors.fond, texte, 'texte secondaire sur fond'),
    (AppColors.texteSecondaire, AppColors.surfaceGrisee, texte, 'texte secondaire sur zone grisée'),
    (AppColors.succes, AppColors.succesClair, texte, 'badge « Disponible »'),
    (AppColors.erreur, AppColors.erreurClair, texte, 'badge « Épuisé » / erreur'),
    (AppColors.attente, AppColors.attenteClair, texte, 'badge « En attente »'),
    (AppColors.blancDrapeau, AppColors.erreur, texte, 'bouton rouge (refuser)'),
    (AppColors.blancDrapeau, AppColors.texte, texte, 'message en bas d\'écran (SnackBar)'),
    (AppColors.primaire, AppColors.texte, texte, 'action orange sur SnackBar foncée'),
    (AppColors.texteDesactive, AppColors.surface, nonTexte, 'texte désactivé (exempté, gardé lisible)'),
    (AppColors.bordureChamp, AppColors.surface, nonTexte, 'bordure des champs et puces'),
    (AppColors.bordureChamp, AppColors.fond, nonTexte, 'bordure des champs sur fond'),
    (AppColors.primaireFonce, AppColors.surface, nonTexte, 'icônes et bordures de sélection'),
    (AppColors.vertDrapeau, AppColors.surface, nonTexte, 'pastille verte du logo'),
  ];

  for (final (avant, fond, minimum, description) in paires) {
    test('$description ≥ $minimum:1', () {
      final r = contraste(avant, fond);
      expect(r, greaterThanOrEqualTo(minimum), reason: '$description : ${r.toStringAsFixed(2)}:1');
    });
  }

  test("L'orange vif n'est PAS utilisable comme texte sur blanc (rappel de la règle)", () {
    expect(contraste(AppColors.primaire, AppColors.surface), lessThan(3));
  });
}
