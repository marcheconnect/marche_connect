import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class FondDecoratif extends StatelessWidget {
  const FondDecoratif({super.key, this.child, this.avecSacs = false});

  final Widget? child;
  final bool avecSacs;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: Stack(
            fit: StackFit.expand,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      const Color(0xFFFFF8ED),
                      AppColors.fond,
                      const Color(0xFFEAF5ED),
                    ],
                  ),
                ),
              ),
              const _Halo(
                alignement: Alignment(-1.2, -1.0),
                taille: 1.2,
                couleur: AppColors.orangeDrapeau,
                intensite: 0.13,
              ),
              const _Halo(
                alignement: Alignment(1.3, -0.1),
                taille: 0.8,
                couleur: AppColors.orangeDrapeau,
                intensite: 0.07,
              ),
              const _Halo(
                alignement: Alignment(1.2, 1.1),
                taille: 1.1,
                couleur: AppColors.vertDrapeau,
                intensite: 0.09,
              ),
              if (avecSacs)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: 0.10,
                      child: Image.asset(
                        'assets/images/sacs_filigrane.png',
                        fit: BoxFit.cover,
                        alignment: Alignment.center,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (child != null) child!,
      ],
    );
  }
}

class _Halo extends StatelessWidget {
  const _Halo({
    required this.alignement,
    required this.taille,
    required this.couleur,
    required this.intensite,
  });

  final Alignment alignement;
  final double taille;
  final Color couleur;
  final double intensite;

  @override
  Widget build(BuildContext context) {
    final diametre = MediaQuery.sizeOf(context).width * taille;

    return Align(
      alignment: alignement,
      child: IgnorePointer(
        child: Container(
          width: diametre,
          height: diametre,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                couleur.withValues(alpha: intensite),
                couleur.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
