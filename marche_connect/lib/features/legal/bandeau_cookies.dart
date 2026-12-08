// =====================================================================
//  bandeau_cookies.dart : BANDEAU DE CONSENTEMENT (cookies et stockage)
//
//   ┌──────────────────────────────────────────────────────────┐
//   │ 🍪 Vos données sur cet appareil                           │
//   │ Nous enregistrons seulement ce qui est nécessaire (panier, │
//   │ catalogue hors ligne, connexion). Aucun cookie publicitaire.│
//   │ Mesure d'audience anonyme : seulement si vous acceptez.    │
//   │ En savoir plus                                             │
//   │ [ Essentiels uniquement ]          [ Tout accepter ]       │
//   └──────────────────────────────────────────────────────────┘
//
//  Affiché en bas de TOUS les écrans tant que l'utilisateur n'a pas
//  choisi (branché dans main.dart). Il ne cache rien : l'écran remonte
//  au-dessus de lui.
//  Les deux boutons ont la même taille : refuser est aussi simple
//  qu'accepter.
// =====================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/router/app_router.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_sizes.dart';
import '../../core/design/verre.dart';
import 'consentement_provider.dart';

class BandeauCookies extends ConsumerWidget {
  const BandeauCookies({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(consentementProvider) != ChoixConsentement.aDemander) {
      return const SizedBox.shrink();
    }
    final choix = ref.read(consentementProvider.notifier);
    final textes = Theme.of(context).textTheme;

    // Le bandeau est placé au-dessus du routeur (main.dart) : on passe
    // par le routeur lui-même pour ouvrir la politique de confidentialité.
    void enSavoirPlus() =>
        ref.read(routerProvider).push(Routes.confidentialite);

    // DESIGN « VERRE » : panneau flottant, détaché des bords.
    return SafeArea(
      top: false,
      child: Verre(
        margin: const EdgeInsets.fromLTRB(
          AppSpacing.s,
          AppSpacing.xs,
          AppSpacing.s,
          AppSpacing.s,
        ),
        padding: const EdgeInsets.all(AppSpacing.m),
        rayon: AppRadius.grand,
        opacite: 0.94,
        child: Center(
          // ADAPTATION MOBILE : au plus 45 % de la hauteur de l'écran.
          // Le texte défile si besoin ; les boutons restent toujours visibles.
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 720,
              maxHeight: MediaQuery.sizeOf(context).height * 0.45,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.cookie_outlined,
                              color: AppColors.primaireFonce,
                            ),
                            const SizedBox(width: AppSpacing.s),
                            Expanded(
                              child: Text(
                                'Vos données sur cet appareil',
                                style: textes.titleMedium,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Nous enregistrons seulement ce qui est nécessaire : panier, catalogue '
                          'hors ligne et connexion. Aucun cookie publicitaire. Mesure d\'audience '
                          'anonyme : seulement si vous acceptez.',
                          style: textes.bodySmall,
                        ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: enSavoirPlus,
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                            ),
                            child: const Text('En savoir plus'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: choix.essentielsSeulement,
                        child: const Text(
                          'Essentiels uniquement',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.s),
                    Expanded(
                      child: FilledButton(
                        onPressed: choix.toutAccepter,
                        child: const Text(
                          'Tout accepter',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
