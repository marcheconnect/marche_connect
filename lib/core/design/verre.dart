// =====================================================================
//  verre.dart : le panneau « VERRE DÉPOLI » (glassmorphism)
//
//   ┌──────────────────────────────┐   ← liseré blanc lumineux
//   │  contenu                      │   ← fond blanc translucide
//   │  (le décor derrière est flou) │     + dégradé de reflet
//   └──────────────────────────────┘   ← ombre douce
//
//  Comment ça marche :
//   1. BackdropFilter floute ce qui se trouve DERRIÈRE le panneau
//      (les taches de couleur du fond décoratif) ;
//   2. un fond blanc translucide (≈ 78 %) garde le texte très lisible ;
//   3. un liseré blanc et un léger dégradé imitent le reflet du verre.
//
//  LISIBILITÉ (UX-06, plein soleil) : le blanc reste majoritaire, donc
//  les contrastes du texte restent ceux du thème (test/verre_test.dart
//  le vérifie dans le pire cas).
//  ACCESSIBILITÉ : si le téléphone demande un « contraste élevé », le
//  panneau devient blanc opaque, sans flou.
//  PERFORMANCE : BackdropFilter.grouped + BackdropGroup (main.dart) :
//  tous les panneaux d'un écran partagent UN SEUL calcul de flou, ce qui
//  reste fluide même sur un téléphone d'entrée de gamme.
// =====================================================================

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';

class Verre extends StatelessWidget {
  const Verre({
    super.key,
    required this.child,
    this.rayon = AppRadius.carte,
    this.padding = EdgeInsets.zero,
    this.margin = EdgeInsets.zero,
    this.opacite = 0.92,
    this.teinte = AppColors.surface,
    this.flou = 18,
    this.ombre = true,
    this.bordure,
    this.onTap,
  });

  final Widget child;
  final double rayon;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;

  /// Part de blanc du verre (0 = invisible, 1 = opaque).
  /// Ne pas descendre sous 0,7 pour un panneau qui contient du texte.
  final double opacite;

  /// Couleur du verre (blanc par défaut ; un vert ou orange très clair
  /// pour un panneau « teinté »).
  final Color teinte;

  /// Intensité du flou de l'arrière-plan.
  final double flou;
  final bool ombre;

  /// Bordure particulière (ex. rouge pour un litige en retard).
  final BorderSide? bordure;

  /// Rend tout le panneau touchable (effet d'appui dans les coins arrondis).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final arrondi = BorderRadius.circular(rayon);
    final contrasteEleve = MediaQuery.highContrastOf(context);
    final a = contrasteEleve ? 1.0 : opacite;

    Widget contenu = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: arrondi,
        // Reflet : un peu plus clair en haut à gauche.
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            teinte.withValues(alpha: (a + 0.10).clamp(0, 1)),
            teinte.withValues(alpha: a),
          ],
        ),
        border: Border.fromBorderSide(
          bordure ??
              BorderSide(
                color: contrasteEleve
                    ? AppColors.bordureChamp
                    : AppColors.lisereVerre,
                width: 1,
              ),
        ),
      ),
      // Material transparent : permet l'effet d'appui (InkWell) des enfants.
      child: Material(
        type: MaterialType.transparency,
        child: onTap == null
            ? Padding(padding: padding, child: child)
            : InkWell(
                onTap: onTap,
                borderRadius: arrondi,
                child: Padding(padding: padding, child: child),
              ),
      ),
    );

    if (!contrasteEleve && flou > 0) {
      contenu = BackdropFilter.grouped(
        filter: ImageFilter.blur(sigmaX: flou, sigmaY: flou),
        child: contenu,
      );
    }

    final panneau = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: arrondi,
        boxShadow: ombre
            ? const [
                // Ombre douce et large : le panneau « flotte ».
                BoxShadow(
                  color: Color(0x0F15191E),
                  blurRadius: 28,
                  offset: Offset(0, 8),
                ),
              ]
            : null,
      ),
      // ClipRRect : le flou et le contenu restent dans les coins arrondis.
      child: ClipRRect(borderRadius: arrondi, child: contenu),
    );

    return Padding(
      padding: margin,
      // Panneau touchable : à la souris (ordinateur), il se soulève.
      child: onTap == null ? panneau : _Soulevement(child: panneau),
    );
  }
}

/// Survol à la souris : le panneau monte de 3 px (animation douce).
/// Sans effet sur téléphone (pas de survol au doigt).
class _Soulevement extends StatefulWidget {
  const _Soulevement({required this.child});

  final Widget child;

  @override
  State<_Soulevement> createState() => _SoulevementState();
}

class _SoulevementState extends State<_Soulevement> {
  bool _survol = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _survol = true),
      onExit: (_) => setState(() => _survol = false),
      child: AnimatedSlide(
        offset: Offset(0, _survol ? -0.02 : 0),
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        child: AnimatedScale(
          scale: _survol ? 1.01 : 1,
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          child: widget.child,
        ),
      ),
    );
  }
}
