// =====================================================================
//  mon_etal_onglet.dart : MON ÉTAL et son QR à imprimer
//
//  MAR-05 : « Étal identifiable : nom, marché, emplacement ; QR
//  plastifié résistant ». Ce QR contient l'adresse publique de la
//  vitrine : n'importe quel appareil photo l'ouvre, sans installation.
// =====================================================================

import 'package:flutter/material.dart';

import '../../../core/design/mise_en_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/config.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/widgets/widgets.dart';
import '../commercant_providers.dart';

class MonEtalOnglet extends ConsumerWidget {
  const MonEtalOnglet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final etal = ref.watch(monEtalProvider);
    final textes = Theme.of(context).textTheme;

    return etal.when(
      loading: () => const Chargement(),
      error: (e, _) => MessageErreur(
        message: detailErreur(e),
        onReessayer: () => ref.invalidate(monEtalProvider),
      ),
      data: (e) {
        if (e == null) return const EtatVide(titre: 'Étal introuvable');
        final lien = lienPublicEtal(e.id);

        return ListView(
          padding: Ecran.padding(context, maxWidth: 720),
          children: [
            // ---------- Ouvert / fermé ----------
            Card(
              child: SwitchListTile(
                secondary: Icon(
                  e.ouvert ? Icons.storefront : Icons.nightlight_round,
                  color: AppColors.primaireFonce,
                ),
                title: Text(e.ouvert ? 'Étal ouvert' : 'Étal fermé'),
                subtitle: Text(
                  e.ouvert
                      ? 'Les clients peuvent commander chez vous.'
                      : "Votre étal apparaît grisé : fermez-le le soir ou quand vous n'avez plus de stock.",
                ),
                value: e.ouvert,
                onChanged: (v) => ref
                    .read(commercantActionsProvider)
                    .modifierOuverture(ouvert: v),
              ),
            ),
            const SizedBox(height: AppSpacing.m),

            // ---------- Soldes : annoncer les promotions de la boutique ----------
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.m),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.local_offer_rounded,
                          color: AppColors.primaireFonce,
                        ),
                        const SizedBox(width: AppSpacing.s),
                        Expanded(
                          child: Text(
                            'Boutique en solde',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        Switch(
                          value: e.enSolde,
                          onChanged: (v) => ref
                              .read(commercantActionsProvider)
                              .modifierSolde(
                                enSolde: v,
                                remise: v ? (e.remiseSolde ?? 20) : null,
                              ),
                        ),
                      ],
                    ),
                    Text(
                      e.enSolde
                          ? 'Le bandeau « ${e.libelleSolde} » est affiché sur votre étal pour tous les clients.'
                          : 'Activez les soldes : un bandeau « SOLDES » s\'affiche sur votre étal pour tous les clients.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (e.enSolde) ...[
                      const SizedBox(height: AppSpacing.s),
                      Wrap(
                        spacing: AppSpacing.s,
                        runSpacing: AppSpacing.s,
                        children: [
                          for (final r in const [10, 20, 30, 40, 50])
                            ChoiceChip(
                              label: Text('−$r %'),
                              selected: e.remiseSolde == r,
                              onSelected: (_) => ref
                                  .read(commercantActionsProvider)
                                  .modifierSolde(enSolde: true, remise: r),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.s),
                      Text(
                        'Pensez à baisser le prix de vos articles (onglet Produits) : l\'ancien prix s\'affichera barré.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.m),

            // ---------- Le QR à imprimer ----------
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.l),
                child: Column(
                  children: [
                    Text(
                      e.nom,
                      style: textes.headlineSmall,
                      textAlign: TextAlign.center,
                    ),
                    Text(
                      '${e.marche} · ${e.emplacement}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpacing.m),
                    Container(
                      color: Colors.white,
                      padding: const EdgeInsets.all(AppSpacing.s),
                      child: QrImageView(
                        data: lien,
                        size: 220,
                        backgroundColor: Colors.white,
                        errorCorrectionLevel: QrErrorCorrectLevel.H,
                        semanticsLabel: 'QR code de la vitrine ${e.nom}',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.s),
                    Text('Scannez pour commander', style: textes.titleMedium),
                    const SizedBox(height: AppSpacing.xs),
                    SelectableText(lien, style: textes.bodySmall), // copiable
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.m),

            // ---------- Conseils ----------
            const _Conseil(
              icone: Icons.print,
              texte:
                  "Imprimez ce QR (capture d'écran ou impression), "
                  'plastifiez-le et accrochez-le bien en vue sur votre étal.',
            ),
            const _Conseil(
              icone: Icons.share,
              texte: 'Partagez le lien dans vos statuts WhatsApp, TikTok ou Facebook.',
            ),
            const SizedBox(height: AppSpacing.m),
            OutlinedButton.icon(
              onPressed: () => context.push(Routes.etal(e.id)),
              icon: const Icon(Icons.visibility),
              label: const Text('Voir ma vitrine comme un client'),
            ),
          ],
        );
      },
    );
  }
}

class _Conseil extends StatelessWidget {
  const _Conseil({required this.icone, required this.texte});

  final IconData icone;
  final String texte;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icone, color: AppColors.primaireFonce),
          const SizedBox(width: AppSpacing.s),
          Expanded(child: Text(texte)),
        ],
      ),
    );
  }
}
