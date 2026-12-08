// =====================================================================
//  lien_confidentialite.dart : liens vers les PAGES JURIDIQUES
//
//  À placer partout où l'on crée un compte ou collecte des données
//  (connexion, inscription) et en bas de l'accueil. Deux formes :
//   - LienConfidentialite()  → « Conditions générales · Confidentialité »
//   - LienConfidentialite(avecAcceptation: true) → « En continuant, vous
//       acceptez nos conditions générales et notre politique de
//       confidentialité. »
// =====================================================================

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/routes.dart';
import 'consentement_provider.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_sizes.dart';

class LienConfidentialite extends ConsumerStatefulWidget {
  const LienConfidentialite({super.key, this.avecAcceptation = false});

  final bool avecAcceptation;

  @override
  ConsumerState<LienConfidentialite> createState() =>
      _LienConfidentialiteState();
}

class _LienConfidentialiteState extends ConsumerState<LienConfidentialite> {
  late final _gererCookies = TapGestureRecognizer()
    ..onTap = () => ref.read(consentementProvider.notifier).revoir();
  // Un lien dans un texte (TextSpan) a besoin d'un « reconnaisseur » de
  // toucher, qu'il faut libérer dans dispose().
  late final _versConditions = TapGestureRecognizer()
    ..onTap = () => context.push(Routes.conditions);
  late final _versConfidentialite = TapGestureRecognizer()
    ..onTap = () => context.push(Routes.confidentialite);

  @override
  void dispose() {
    _versConditions.dispose();
    _versConfidentialite.dispose();
    _gererCookies.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: AppColors.texteSecondaire);
    final lien = base?.copyWith(
      color: AppColors.primaireFonce,
      fontWeight: FontWeight.w700,
      decoration: TextDecoration.underline,
    );
    final acceptation = widget.avecAcceptation;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s),
      // Semantics(link) : annoncé comme un lien par les lecteurs d'écran.
      child: Semantics(
        link: true,
        child: Text.rich(
          TextSpan(
            style: base,
            children: [
              if (acceptation)
                const TextSpan(text: 'En continuant, vous acceptez nos '),
              TextSpan(
                text: acceptation
                    ? 'conditions générales'
                    : 'Conditions générales',
                style: lien,
                recognizer: _versConditions,
              ),
              TextSpan(text: acceptation ? ' et notre ' : '  ·  '),
              TextSpan(
                text: acceptation
                    ? 'politique de confidentialité'
                    : 'Politique de confidentialité',
                style: lien,
                recognizer: _versConfidentialite,
              ),
              if (acceptation) const TextSpan(text: '.'),
              // En bas de l'accueil : rouvrir le bandeau de consentement.
              if (!acceptation) ...[
                const TextSpan(text: '  ·  '),
                TextSpan(
                  text: 'Gérer les cookies',
                  style: lien,
                  recognizer: _gererCookies,
                ),
              ],
            ],
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
