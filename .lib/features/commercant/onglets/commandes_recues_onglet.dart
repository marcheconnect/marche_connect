
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/design/mise_en_page.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/models.dart';
import '../commercant_providers.dart';

class CommandesRecuesOnglet extends ConsumerStatefulWidget {
  const CommandesRecuesOnglet({super.key});

  @override
  ConsumerState<CommandesRecuesOnglet> createState() =>
      _CommandesRecuesOngletState();
}

class _CommandesRecuesOngletState
    extends ConsumerState<CommandesRecuesOnglet> {
  Timer? _actualisation;

  @override
  void initState() {
    super.initState();

    _actualisation = Timer.periodic(
      const Duration(seconds: 30),
      (_) {
        if (mounted) {
          ref.invalidate(commandesRecuesProvider);
        }
      },
    );
  }

  @override
  void dispose() {
    _actualisation?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final commandes = ref.watch(commandesRecuesProvider);

    return commandes.when(
      loading: () => const Chargement(
        message: 'Chargement des commandes…',
      ),
      error: (_, _) => MessageErreur(
        onReessayer: () => ref.invalidate(commandesRecuesProvider),
      ),
      data: (liste) {
        final triees = [...liste]
          ..sort((a, b) => b.creeLe.compareTo(a.creeLe));

        List<Commande> avec(StatutCommande statut) {
          return triees
              .where((commande) => commande.statut == statut)
              .toList();
        }

        final aConfirmer = avec(StatutCommande.enAttente);
        final aPreparer = avec(StatutCommande.confirmee);

        final pretes = [
          ...avec(StatutCommande.prete),
          ...avec(StatutCommande.enLivraison),
        ]..sort((a, b) => b.creeLe.compareTo(a.creeLe));

        final terminees = triees
            .where((commande) => commande.statut.estTerminee)
            .toList();

        return RefreshIndicator(
          onRefresh: () async {
            await ref.refresh(commandesRecuesProvider.future);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: Ecran.padding(
              context,
              maxWidth: 820,
            ).copyWith(bottom: 96),
            children: [
              _Resume(nbNouvelles: aConfirmer.length),

              const SizedBox(height: AppSpacing.l),

              _Section(
                titre: 'À confirmer',
                commandes: aConfirmer,
              ),

              _Section(
                titre: 'À préparer',
                commandes: aPreparer,
              ),

              _Section(
                titre: 'Prêtes et livraisons',
                commandes: pretes,
              ),

              if (terminees.isNotEmpty)
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(
                    'Commandes terminées (${terminees.length})',
                  ),
                  children: [
                    for (final commande in terminees) ...[
                      CarteCommande(
                        commande: commande,
                        titre: commande.nomClient,
                        onTap: () => context.push(
                          Routes.ticket(commande.id),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.s),
                    ],
                  ],
                ),

              if (liste.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: AppSpacing.xl),
                  child: EtatVide(
                    titre: 'Pas encore de commande',
                    message:
                        'Partagez le QR de votre étal pour recevoir des commandes.',
                    icone: Icons.inbox,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

// =====================================================================
// RESUME DES COMMANDES
// =====================================================================

class _Resume extends StatelessWidget {
  const _Resume({required this.nbNouvelles});

  final int nbNouvelles;

  @override
  Widget build(BuildContext context) {
    final aucune = nbNouvelles == 0;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.m),
      decoration: BoxDecoration(
        color: aucune
            ? AppColors.primaireClair
            : AppColors.accentClair,
        borderRadius: BorderRadius.circular(AppRadius.moyen),
      ),
      child: Row(
        children: [
          Icon(
            aucune
                ? Icons.check_circle
                : Icons.notifications_active,
            color: aucune
                ? AppColors.primaireFonce
                : AppColors.surAccent,
          ),
          const SizedBox(width: AppSpacing.s),
          Expanded(
            child: Text(
              aucune
                  ? 'Aucune commande à confirmer'
                  : '$nbNouvelles nouvelle${nbNouvelles > 1 ? 's' : ''} commande${nbNouvelles > 1 ? 's' : ''}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================================
// SECTION DE COMMANDES
// =====================================================================

class _Section extends StatelessWidget {
  const _Section({
    required this.titre,
    required this.commandes,
  });

  final String titre;
  final List<Commande> commandes;

  @override
  Widget build(BuildContext context) {
    if (commandes.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '$titre (${commandes.length})',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.s),

        for (final commande in commandes) ...[
          _CarteCommandeRecue(commande: commande),
          const SizedBox(height: AppSpacing.m),
        ],
      ],
    );
  }
}

// =====================================================================
// CARTE ET ACTIONS D'UNE COMMANDE
// =====================================================================

class _CarteCommandeRecue extends ConsumerStatefulWidget {
  const _CarteCommandeRecue({
    required this.commande,
  });

  final Commande commande;

  @override
  ConsumerState<_CarteCommandeRecue> createState() =>
      _CarteCommandeRecueState();
}

class _CarteCommandeRecueState
    extends ConsumerState<_CarteCommandeRecue> {
  bool _enCours = false;

  void _message(String message, {bool erreur = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: erreur ? Colors.red.shade700 : null,
        ),
      );
  }

  Future<void> _passerA(StatutCommande statut) async {
    if (_enCours) return;

    setState(() => _enCours = true);

    try {
      await ref
          .read(commercantActionsProvider)
          .changerStatut(widget.commande, statut);

      if (!mounted) return;

      final message = switch (statut) {
        StatutCommande.confirmee => 'Commande confirmée.',
        StatutCommande.prete => 'Commande prête.',
        StatutCommande.livree => 'Remise au client enregistrée.',
        StatutCommande.annulee => 'Commande refusée.',
        _ => 'Commande mise à jour.',
      };

      _message(message);
    } catch (e) {
      _message(
        'Impossible de modifier cette commande. Réessayez.',
        erreur: true,
      );
    } finally {
      if (mounted) {
        setState(() => _enCours = false);
      }
    }
  }

  // -------------------------------------------------------------------
  // REFUSER UNE COMMANDE
  // -------------------------------------------------------------------

  Future<void> _refuser() async {
    if (_enCours) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(
          Icons.warning_amber_rounded,
          color: AppColors.erreur,
          size: 36,
        ),
        title: const Text('Refuser cette commande ?'),
        content: const Text(
          'Cette commande sera annulée. '
          'Assurez-vous de pouvoir informer le client.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Garder la commande'),
          ),
          FilledButton(
            style: AppTheme.boutonDanger,
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Refuser'),
          ),
        ],
      ),
    );

    if (ok == true && mounted) {
      await _passerA(StatutCommande.annulee);
    }
  }

  // -------------------------------------------------------------------
  // APPELER LE CLIENT
  // -------------------------------------------------------------------

  Future<void> _appelerClient() async {
    final telephone = widget.commande.telephoneClient.trim();

    if (telephone.isEmpty) {
      _message('Aucun numéro de téléphone disponible.',
          erreur: true);
      return;
    }

    try {
      final uri = Uri(
        scheme: 'tel',
        path: telephone,
      );

      final ouvert = await launchUrl(uri);

      if (!ouvert && mounted) {
        _message(
          'Impossible de lancer l’appel.',
          erreur: true,
        );
      }
    } catch (_) {
      _message(
        'Impossible de contacter le client.',
        erreur: true,
      );
    }
  }

  // -------------------------------------------------------------------
  // ACTIONS SELON LE STATUT
  // -------------------------------------------------------------------

  Widget _construireActions(Commande commande) {
    switch (commande.statut) {
      case StatutCommande.enAttente:
        return Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _enCours ? null : _refuser,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.erreur,
                  side: const BorderSide(
                    color: AppColors.erreur,
                    width: 1.5,
                  ),
                ),
                icon: const Icon(Icons.close),
                label: const Text('Refuser'),
              ),
            ),
            const SizedBox(width: AppSpacing.s),
            Expanded(
              child: FilledButton.icon(
                onPressed: _enCours
                    ? null
                    : () => _passerA(StatutCommande.confirmee),
                icon: const Icon(Icons.check),
                label: const Text('Confirmer'),
              ),
            ),
          ],
        );

      case StatutCommande.confirmee:
        return FilledButton.icon(
          onPressed: _enCours
              ? null
              : () => _passerA(StatutCommande.prete),
          icon: const Icon(Icons.inventory_2),
          label: const Text('Commande prête'),
        );

      case StatutCommande.prete:
        if (commande.modeLivraison == ModeLivraison.retrait) {
          return FilledButton.icon(
            onPressed: _enCours
                ? null
                : () => _passerA(StatutCommande.livree),
            icon: const Icon(Icons.handshake),
            label: const Text('Remise au client'),
          );
        }

        return const _InformationLivraison(
          message: 'En attente du livreur',
          icone: Icons.delivery_dining,
        );

      case StatutCommande.enLivraison:
        return const _InformationLivraison(
          message: 'Le livreur est en route',
          icone: Icons.local_shipping,
        );

      case StatutCommande.livree:
      case StatutCommande.annulee:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    final commande = widget.commande;
    final textes = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CarteCommande(
          commande: commande,
          titre: commande.saisieAssistee
              ? '${commande.nomClient} (assistée)'
              : commande.nomClient,
          onTap: () => context.push(
            Routes.ticket(commande.id),
          ),
        ),

        // Produits à préparer.
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.m,
            vertical: AppSpacing.s,
          ),
          child: Text(
            [
              for (final ligne in commande.lignes)
                '${ligne.nomProduit} × ${formaterQuantite(ligne.quantite, ligne.unite)}',
            ].join(' · '),
            style: textes.bodyMedium,
          ),
        ),

        if (commande.statut == StatutCommande.enAttente)
          Padding(
            padding: const EdgeInsets.only(
              left: AppSpacing.m,
              bottom: AppSpacing.s,
            ),
            child: Text(
              'À confirmer avant ${formaterHeure(commande.limiteConfirmation)}',
              style: textes.bodySmall?.copyWith(
                color: AppColors.attente,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),

        if (_enCours)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.s),
            child: Center(
              child: CircularProgressIndicator(),
            ),
          )
        else
          _construireActions(commande),

        if (commande.statut == StatutCommande.enAttente ||
            commande.statut == StatutCommande.confirmee ||
            commande.statut == StatutCommande.prete)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _enCours ? null : _appelerClient,
              icon: const Icon(Icons.call, size: 20),
              label: const Text('Appeler le client'),
            ),
          ),
      ],
    );
  }
}

// =====================================================================
// INFORMATION SUR UNE LIVRAISON
// =====================================================================

class _InformationLivraison extends StatelessWidget {
  const _InformationLivraison({
    required this.message,
    required this.icone,
  });

  final String message;
  final IconData icone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.m),
      decoration: BoxDecoration(
        color: AppColors.primaireClair,
        borderRadius: BorderRadius.circular(AppRadius.moyen),
      ),
      child: Row(
        children: [
          Icon(
            icone,
            color: AppColors.primaireFonce,
          ),
          const SizedBox(width: AppSpacing.s),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
