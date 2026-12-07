// =====================================================================
//  relief.dart : des BOUTONS RÉALISTES (effet « touche physique »)
//
//  Un bouton plat ressemble à une étiquette ; un bouton en relief
//  ressemble à une touche qu'on a envie d'enfoncer :
//
//    ╭──────────────────────╮  ← reflet clair en haut (la lumière vient d'en haut)
//    │      Continuer       │  ← dégradé : vert un peu plus clair → plus foncé
//    ╰──────────────────────╯  ← ombre colorée dessous : le bouton « flotte »
//
//  Les 4 états, comme une vraie touche :
//   - REPOS     : dégradé + reflet + ombre portée ;
//   - SURVOL    : (souris, sur ordinateur) un peu plus lumineux, ombre plus grande ;
//   - APPUYÉ    : plus foncé, ombre presque nulle et descend de 1 px → « enfoncé » ;
//   - DÉSACTIVÉ : gris, plat, sans ombre (on comprend qu'il ne réagit pas).
//  + FOCUS clavier (ordinateur) : anneau bien visible autour du bouton.
//
//  Utilisation : `ButtonStyle(backgroundBuilder: Relief.plein(...))`.
//  Le thème (app_theme.dart) le fait pour TOUS les boutons pleins.
// =====================================================================

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';

abstract final class Relief {
  /// Durée de l'animation entre deux états (assez courte pour paraître
  /// instantanée, assez longue pour être douce).
  static const Duration duree = Duration(milliseconds: 120);

  /// Bouton PLEIN coloré (vert par défaut) en relief.
  static ButtonLayerBuilder plein({
    Color couleur = AppColors.bouton,
    Color couleurAppuyee = AppColors.boutonAppuye,
    BorderRadius? rayon,
  }) {
    return (context, etats, child) {
      final r = rayon ?? BorderRadius.circular(AppRadius.moyen);

      if (etats.contains(WidgetState.disabled)) {
        return _Plat(rayon: r, couleur: AppColors.surfaceGrisee, child: child);
      }

      final appuye = etats.contains(WidgetState.pressed);
      final survol = etats.contains(WidgetState.hovered);
      final base = appuye ? couleurAppuyee : couleur;

      return AnimatedContainer(
        duration: duree,
        curve: Curves.easeOut,
        // Enfoncé : le bouton descend d'un pixel.
        transform: Matrix4.translationValues(0, appuye ? 1 : 0, 0),
        decoration: BoxDecoration(
          borderRadius: r,
          // Style empirique.ci : aplat net (plus de dégradé ni de reflet),
          // légèrement éclairci au survol.
          color: survol ? Color.lerp(base, Colors.white, 0.08) : base,
          boxShadow: [
            ..._anneauFocus(etats),
            if (!appuye)
              BoxShadow(
                color: base.withValues(alpha: survol ? 0.30 : 0.20),
                blurRadius: survol ? 16 : 12,
                offset: Offset(0, survol ? 6 : 4),
              ),
          ],
        ),
        child: child,
      );
    };
  }

  /// Bouton SECONDAIRE (à contour) en relief : surface blanche légèrement
  /// bombée, contour vert, petite ombre grise.
  static ButtonLayerBuilder contour({
    Color couleurContour = AppColors.bouton,
    BorderRadius? rayon,
  }) {
    return (context, etats, child) {
      final r = rayon ?? BorderRadius.circular(AppRadius.moyen);

      if (etats.contains(WidgetState.disabled)) {
        return _Plat(
          rayon: r,
          couleur: AppColors.surface,
          bordure: AppColors.surfaceGrisee,
          child: child,
        );
      }

      final appuye = etats.contains(WidgetState.pressed);
      final survol = etats.contains(WidgetState.hovered);

      return AnimatedContainer(
        duration: duree,
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, appuye ? 1 : 0, 0),
        decoration: BoxDecoration(
          borderRadius: r,
          // Aplat blanc net, contour fin (style empirique.ci).
          color: appuye || survol ? const Color(0xFFEEF8F2) : Colors.white,
          border: Border.all(color: couleurContour, width: 1.5),
          boxShadow: [..._anneauFocus(etats)],
        ),
        child: child,
      );
    };
  }

  /// Focus au clavier (Tab sur ordinateur) : anneau blanc + anneau vert
  /// foncé. Visible sur n'importe quel fond (accessibilité WCAG 2.4.7).
  static List<BoxShadow> _anneauFocus(Set<WidgetState> etats) {
    if (!etats.contains(WidgetState.focused)) return const [];
    return const [
      BoxShadow(color: Colors.white, spreadRadius: 2),
      BoxShadow(color: AppColors.secondaireFonce, spreadRadius: 4),
    ];
  }
}

/// État désactivé : aplat sans ombre ni dégradé.
class _Plat extends StatelessWidget {
  const _Plat({
    required this.rayon,
    required this.couleur,
    required this.child,
    this.bordure,
  });

  final BorderRadius rayon;
  final Color couleur;
  final Color? bordure;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: couleur,
        borderRadius: rayon,
        border: bordure == null
            ? null
            : Border.all(color: bordure!, width: 1.5),
      ),
      child: child,
    );
  }
}
