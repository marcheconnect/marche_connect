
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/config.dart';
import '../../../core/design/mise_en_page.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/models.dart';
import '../commercant_providers.dart';

class MonEtalOnglet extends ConsumerWidget {
  const MonEtalOnglet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final etal = ref.watch(monEtalProvider);
    final textes = Theme.of(context).textTheme;

    return etal.when(
      loading: () => const Chargement(),
      error: (_, _) =>
          MessageErreur(onReessayer: () => ref.invalidate(monEtalProvider)),
      data: (e) {
        if (e == null) return const EtatVide(titre: 'Étal introuvable');

        final lien = lienPublicEtal(e.id);

        return ListView(
          padding: Ecran.padding(context, maxWidth: 720),
          children: [
            // INFORMATIONS DE L'ÉTAL
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.m),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.storefront,
                          color: AppColors.primaireFonce,
                        ),
                        const SizedBox(width: AppSpacing.s),
                        Expanded(
                          child: Text(
                            'Informations de mon étal',
                            style: textes.titleMedium,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Modifier mon étal',
                          onPressed: () => _modifierEtal(context, ref, e),
                          icon: const Icon(Icons.edit),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.s),
                    Text(
                      e.nom,
                      style: textes.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text('Marché : ${e.marche}'),
                    Text('Commune : ${e.commune.name}'),
                    Text('Emplacement : ${e.emplacement}'),
                    const SizedBox(height: AppSpacing.s),
                    OutlinedButton.icon(
                      onPressed: () => _modifierEtal(context, ref, e),
                      icon: const Icon(Icons.edit),
                      label: const Text('Modifier les informations'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.m),

            // OUVERTURE / FERMETURE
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

            // SOLDES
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
                            style: textes.titleMedium,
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
                          : 'Activez les soldes : un bandeau « SOLDES » s’affiche sur votre étal pour tous les clients.',
                      style: textes.bodySmall,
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
                        'Pensez à baisser le prix de vos articles (onglet Produits) : l’ancien prix s’affichera barré.',
                        style: textes.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.m),

            // QR CODE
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
                    Text(
                      'Scannez pour commander',
                      style: textes.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    SelectableText(lien, style: textes.bodySmall),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.m),

            const _Conseil(
              icone: Icons.print,
              texte:
                  "Imprimez ce QR (capture d'écran ou impression), plastifiez-le et accrochez-le bien en vue sur votre étal.",
            ),
            const _Conseil(
              icone: Icons.share,
              texte:
                  'Partagez le lien dans vos statuts WhatsApp, TikTok ou Facebook.',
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

  Future<void> _modifierEtal(
    BuildContext context,
    WidgetRef ref,
    Etal etal,
  ) async {
    final nomController = TextEditingController(text: etal.nom);
    final marcheController = TextEditingController(text: etal.marche);
    final emplacementController =
        TextEditingController(text: etal.emplacement);

    Commune communeSelectionnee = etal.commune;
    bool enregistrement = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Modifier mon étal'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nomController,
                      decoration: const InputDecoration(
                        labelText: 'Nom de l’étal',
                        prefixIcon: Icon(Icons.store),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: marcheController,
                      decoration: const InputDecoration(
                        labelText: 'Nom du marché',
                        prefixIcon: Icon(Icons.storefront),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<Commune>(
                      value: communeSelectionnee,
                      decoration: const InputDecoration(
                        labelText: 'Commune',
                        prefixIcon: Icon(Icons.location_city),
                      ),
                      items: Commune.values.map((commune) {
                        return DropdownMenuItem(
                          value: commune,
                          child: Text(commune.name),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            communeSelectionnee = value;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: emplacementController,
                      decoration: const InputDecoration(
                        labelText: 'Emplacement précis',
                        prefixIcon: Icon(Icons.place),
                        hintText: 'Ex : Rangée B, étal 12',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: enregistrement
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('Annuler'),
                ),
                FilledButton(
                  onPressed: enregistrement
                      ? null
                      : () async {
                          if (nomController.text.trim().isEmpty ||
                              marcheController.text.trim().isEmpty ||
                              emplacementController.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Veuillez remplir tous les champs.',
                                ),
                              ),
                            );
                            return;
                          }

                          setDialogState(() {
                            enregistrement = true;
                          });

                          try {
                            await ref
                                .read(commercantActionsProvider)
                                .modifierInformations(
                                  nom: nomController.text,
                                  marche: marcheController.text,
                                  commune: communeSelectionnee,
                                  emplacement: emplacementController.text,
                                );

                            if (!context.mounted) return;

                            Navigator.pop(dialogContext);

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Informations de l’étal mises à jour !',
                                ),
                              ),
                            );
                          } catch (erreur) {
                            setDialogState(() {
                              enregistrement = false;
                            });

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Erreur : $erreur'),
                              ),
                            );
                          }
                        },
                  child: enregistrement
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('Enregistrer'),
                ),
              ],
            );
          },
        );
      },
    );

    nomController.dispose();
    marcheController.dispose();
    emplacementController.dispose();
  }
}

class _Conseil extends StatelessWidget {
  const _Conseil({
    required this.icone,
    required this.texte,
  });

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
