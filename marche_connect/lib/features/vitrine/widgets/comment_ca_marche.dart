// =====================================================================
//  comment_ca_marche.dart : « Comment ça marche » en 3 étapes
//
//   ┌─────────┐ ┌─────────┐ ┌─────────┐
//   │   (1)   │ │   (2)   │ │   (3)   │
//   │ Choisir │ │  Payer  │ │ Suivre  │
//   └─────────┘ └─────────┘ └─────────┘
//
//  Affiché aux VISITEURS (pas encore connectés) : c'est la promesse du
//  service, comme sur la page d'accueil d'un site professionnel.
//  Les 3 tuiles arrivent l'une après l'autre (Apparition en cascade).
// =====================================================================

import 'package:flutter/material.dart';

import '../../../core/design/apparition.dart';
import '../../../core/design/verre.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';

class CommentCaMarche extends StatelessWidget {
  const CommentCaMarche({super.key});

  static const _etapes = [
    (Icons.storefront_rounded, 'Choisissez', 'un étal de votre marché'),
    (Icons.phone_android_rounded, 'Payez', 'par Mobile Money'),
    (Icons.delivery_dining_rounded, 'Suivez', 'votre livreur en direct'),
  ];

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    // UNE seule carte légère (au lieu de trois tuiles) : moins de blocs,
    // moins de couleurs, la page respire.
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.m,
        AppSpacing.m,
        AppSpacing.m,
        0,
      ),
      child: Verre(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.m,
          vertical: AppSpacing.m,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(
                'Comment ça marche',
                style: textes.titleSmall?.copyWith(
                  color: AppColors.texteSecondaire,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.s + 2),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, (icone, titre, detail)) in _etapes.indexed) ...[
                  if (i > 0)
                    Container(
                      width: 1,
                      height: 56,
                      margin: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s,
                      ),
                      color: AppColors.bordure,
                    ),
                  Expanded(
                    child: Apparition(
                      rang: i + 1,
                      child: _Etape(icone: icone, titre: titre, detail: detail),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Une étape : petite icône verte, mot en gras, détail discret.
class _Etape extends StatelessWidget {
  const _Etape({required this.icone, required this.titre, required this.detail});

  final IconData icone;
  final String titre;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icone, color: AppColors.secondaire, size: 26),
        const SizedBox(height: 6),
        Text(
          titre,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: AppColors.texte,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          detail,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12.5,
            height: 1.3,
            color: AppColors.texteSecondaire,
          ),
        ),
      ],
    );
  }
}
