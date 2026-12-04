// =====================================================================
// en_tete_accueil.dart — Accueil client MARCHE_CONNECT
// Reproduction du panneau inférieur gauche de la maquette officielle.
// =====================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/mise_en_page.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../auth/session_provider.dart';

class EnTeteAccueil extends ConsumerWidget {
  const EnTeteAccueil({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final utilisateur = ref.watch(sessionProvider);
    final prenom = utilisateur?.nom.trim().split(' ').first;
    final large = MediaQuery.sizeOf(context).width >= Ecran.tablette;

    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.m,
        AppSpacing.m,
        AppSpacing.m,
        0,
      ),
      constraints: BoxConstraints(minHeight: large ? 205 : 178),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.grand),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF002D19),
            Color(0xFF004323),
            Color(0xFF006333),
          ],
        ),
        border: Border.all(color: AppColors.vertDrapeau.withValues(alpha: 0.55)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF001D10).withValues(alpha: 0.28),
            blurRadius: 20,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Image extraite de la maquette : les sacs restent visibles
          // en filigrane derrière le texte, comme sur la référence.
          Positioned(
            right: -5,
            bottom: 0,
            width: large ? 220 : 178,
            height: large ? 165 : 138,
            child: IgnorePointer(
              child: Opacity(
                opacity: 0.48,
                child: Image.asset(
                  'assets/images/sacs_filigrane.png',
                  fit: BoxFit.contain,
                  alignment: Alignment.bottomRight,
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    const Color(0xFF002D19).withValues(alpha: 0.08),
                    const Color(0xFF002D19).withValues(alpha: 0.02),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              large ? 30 : 22,
              large ? 27 : 23,
              large ? 30 : 20,
              large ? 27 : 23,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: large ? 390 : 260),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      prenom == null || prenom.isEmpty
                          ? 'Bonjour !'
                          : 'Bonjour $prenom !',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: large ? 34 : 29,
                        height: 1.12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.7,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      'Découvrez nos produits et faites vos achats en toute confiance.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.96),
                        fontSize: large ? 18 : 16,
                        height: 1.35,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
