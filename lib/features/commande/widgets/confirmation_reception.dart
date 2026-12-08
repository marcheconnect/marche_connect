// =====================================================================
//  confirmation_reception.dart : « J'ai reçu ma commande »
//
//  Affiché au CLIENT sur le ticket d'une commande livrée.
//  Le client confirme la remise : le commerçant voit aussitôt
//  « Réception confirmée par le client » dans son espace.
// =====================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/models.dart';
import '../../../data/repositories/providers.dart';
import '../../auth/session_provider.dart';
import '../commande_providers.dart';

class ConfirmationReception extends ConsumerStatefulWidget {
  const ConfirmationReception({super.key, required this.commande});

  final Commande commande;

  @override
  ConsumerState<ConfirmationReception> createState() =>
      _ConfirmationReceptionState();
}

class _ConfirmationReceptionState
    extends ConsumerState<ConfirmationReception> {
  bool _enCours = false;

  Future<void> _confirmer() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer la réception ?'),
        content: const Text(
          'Le commerçant sera prévenu que vous avez bien reçu votre commande.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Pas encore'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.check),
            label: const Text("Oui, j'ai reçu"),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _enCours = true);
    try {
      await ref
          .read(commandeRepositoryProvider)
          .confirmerReception(widget.commande.id);
      ref.invalidate(commandeProvider(widget.commande.id));
      ref.invalidate(mesCommandesProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Merci ! Le commerçant est prévenu de la réception.'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Confirmation impossible. Réessayez.'),
          ),
        );
      }
    }
    if (mounted) setState(() => _enCours = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.commande;
    final client = ref.watch(sessionProvider);

    // Seul le client de la commande confirme (pas le commerçant,
    // ni le livreur, ni un simple visiteur).
    if (c.clientId == null || client?.id != c.clientId) {
      return const SizedBox.shrink();
    }

    if (c.receptionConfirmee) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.m),
        decoration: BoxDecoration(
          color: AppColors.primaireClair,
          borderRadius: BorderRadius.circular(AppRadius.moyen),
        ),
        child: Row(
          children: [
            const Icon(Icons.verified, color: AppColors.primaireFonce),
            const SizedBox(width: AppSpacing.s),
            Expanded(
              child: Text(
                c.receptionConfirmeeLe == null
                    ? 'Réception confirmée. Le commerçant est prévenu.'
                    : 'Réception confirmée le '
                          '${formaterDateCourte(c.receptionConfirmeeLe!)} à '
                          '${formaterHeure(c.receptionConfirmeeLe!)}. '
                          'Le commerçant est prévenu.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.m),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.moyen),
        border: Border.all(color: AppColors.primaire, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Vous avez bien reçu votre commande ?',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Prévenez le commerçant en un geste : cela confirme la remise.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.s),
          FilledButton.icon(
            onPressed: _enCours ? null : _confirmer,
            icon: const Icon(Icons.task_alt),
            label: const Text("J'ai reçu ma commande"),
          ),
        ],
      ),
    );
  }
}
