// =====================================================================
//  squelette.dart : fausses cartes qui « respirent » pendant le chargement
//
//  Au lieu d'un cercle qui tourne sur un écran vide, on montre déjà la
//  FORME de la liste : l'application paraît plus rapide et plus vivante.
// =====================================================================

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import 'verre.dart';

class SqueletteCartes extends StatefulWidget {
  const SqueletteCartes({super.key, this.colonnes = 1, this.lignes = 4});

  /// 1, 2 ou 3 cartes côte à côte (comme la vraie liste).
  final int colonnes;
  final int lignes;

  @override
  State<SqueletteCartes> createState() => _SqueletteCartesState();
}

class _SqueletteCartesState extends State<SqueletteCartes>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controleur = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final Animation<double> _opacite = Tween<double>(begin: 0.45, end: 1)
      .animate(CurvedAnimation(parent: _controleur, curve: Curves.easeInOut));

  @override
  void initState() {
    super.initState();
    _controleur.repeat(reverse: true);
  }

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  Widget _bloc(double largeur, double hauteur) => Container(
    width: largeur,
    height: hauteur,
    decoration: BoxDecoration(
      color: AppColors.surfaceGrisee,
      borderRadius: BorderRadius.circular(AppRadius.petit),
    ),
  );

  Widget _carte() => Verre(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.m),
      child: Row(
        children: [
          _bloc(72, 72),
          const SizedBox(width: AppSpacing.m),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _bloc(150, 16),
                const SizedBox(height: AppSpacing.s),
                _bloc(double.infinity, 12),
                const SizedBox(height: AppSpacing.s),
                _bloc(110, 12),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Recherche des étals…',
      child: ExcludeSemantics(
        child: FadeTransition(
          opacity: _opacite,
          child: Column(
            children: [
              for (var i = 0; i < widget.lignes; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.s),
                  child: Row(
                    children: [
                      for (var j = 0; j < widget.colonnes; j++) ...[
                        if (j > 0) const SizedBox(width: AppSpacing.s),
                        Expanded(child: _carte()),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
