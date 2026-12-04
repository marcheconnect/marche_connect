// =====================================================================
//  mise_en_page.dart : l'adaptation à la TAILLE de l'écran (responsive)
//
//  Trois familles d'écrans :
//    - téléphone  (< 900)  : une colonne, barre de navigation en bas ;
//    - tablette / petit PC (≥ 900) : cartes sur 2 colonnes, menu à gauche ;
//    - grand écran (≥ 1200) : cartes sur 3 colonnes, menu à gauche avec
//      les libellés, contenu centré (largeur max 1200).
//
//  Tout le monde utilise les mêmes seuils (ici) : pour changer un seuil,
//  on le change UNE seule fois.
// =====================================================================

import 'dart:math' as math;
import 'dart:ui' show Size;

import 'package:flutter/widgets.dart';

import '../theme/app_sizes.dart';

/// Dit à tout ce qui est en dessous la largeur RÉELLEMENT disponible.
///
/// Avec un menu à gauche, l'écran fait 1280 px mais le contenu seulement
/// ~1000 px. Sans ce widget, `MediaQuery.sizeOf(context).width` (utilisé par
/// `Ecran.padding`, `Ecran.colonnes`…) donnerait 1280 et les marges seraient
/// fausses. On « corrige » donc la taille vue par le contenu.
class LargeurDisponible extends StatelessWidget {
  const LargeurDisponible({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            size: Size(
              box.maxWidth,
              box.hasBoundedHeight ? box.maxHeight : mq.size.height,
            ),
          ),
          child: child,
        );
      },
    );
  }
}

abstract final class Ecran {
  /// À partir de cette largeur : menu latéral et cartes sur 2 colonnes.
  static const double tablette = 900;

  /// À partir de cette largeur : cartes sur 3 colonnes, menu avec libellés.
  static const double bureau = 1200;

  /// Largeur maximale du contenu (au-delà, les marges grandissent).
  static const double largeurMax = 1200;

  /// Nombre de colonnes de cartes pour la largeur DISPONIBLE du contenu
  /// (pas de l'écran : le menu de gauche en prend une partie).
  static int colonnes(double largeur) {
    if (largeur >= 1100) return 3;
    if (largeur >= 820) return 2;
    return 1;
  }

  /// Marge à gauche et à droite pour centrer un contenu de `maxWidth`.
  static double margeLaterale(
    double largeur, {
    double maxWidth = largeurMax,
  }) => math.max(0, (largeur - maxWidth) / 2);

  /// Marges d'un écran « formulaire / liste » : 16 sur téléphone, et sur
  /// grand écran le contenu reste centré, sans dépasser `maxWidth`.
  static EdgeInsets padding(
    BuildContext context, {
    double maxWidth = 720,
    double vertical = AppSpacing.m,
  }) {
    final largeur = MediaQuery.sizeOf(context).width;
    final horizontal = math.max(AppSpacing.m, (largeur - maxWidth) / 2);
    return EdgeInsets.symmetric(horizontal: horizontal, vertical: vertical);
  }
}
