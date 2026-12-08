// =====================================================================
//  reclamations_onglet.dart : les RÉCLAMATIONS de MON étal
//
//  Une réclamation déposée par un client ne va qu'au commerçant
//  propriétaire de l'étal concerné (aucun back-office).
//  Le commerçant peut appeler le client et répondre : remboursement
//  ou rejet, avec un message (réponse attendue sous 48 h).
// =====================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/design/mise_en_page.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/models.dart';
import '../commercant_providers.dart';

class ReclamationsOnglet extends ConsumerWidget {
  const ReclamationsOnglet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reclamations = ref.watch(reclamationsEtalProvider);

    return reclamations.when(
      loading: () => const Chargement(message: 'Chargement des réclamations…'),
      error: (e, _) => MessageErreur(
        message: detailErreur(e),
        onReessayer: () => ref.invalidate(reclamationsEtalProvider),
      ),
      data: (liste) {
        if (liste.isEmpty) {
          return const EtatVide(
            titre: 'Aucune réclamation',
            message:
                'Les problèmes signalés par vos clients apparaîtront ici.',
            icone: Icons.verified_user_outlined,
          );
        }
        final ouvertes = liste.where((l) => l.estOuvert).toList();
        final traitees = liste.where((l) => !l.estOuvert).toList();

        return RefreshIndicator(
          onRefresh: () => ref.refresh(reclamationsEtalProvider.future),
          child: ListView(
            padding: Ecran.padding(context, maxWidth: 820).copyWith(bottom: 96),
            children: [
              _Resume(nbOuvertes: ouvertes.length),
              const SizedBox(height: AppSpacing.m),
              if (ouvertes.isNotEmpty) ...[
                Text(
                  'À traiter (${ouvertes.length})',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.s),
                for (final l in ouvertes) ...[
                  _CarteReclamation(litige: l),
                  const SizedBox(height: AppSpacing.m),
                ],
              ],
              if (traitees.isNotEmpty)
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text('Traitées (${traitees.length})'),
                  children: [
                    for (final l in traitees) ...[
                      _CarteReclamation(litige: l),
                      const SizedBox(height: AppSpacing.m),
                    ],
                  ],
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Resume extends StatelessWidget {
  const _Resume({required this.nbOuvertes});

  final int nbOuvertes;

  @override
  Widget build(BuildContext context) {
    final aucune = nbOuvertes == 0;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.m),
      decoration: BoxDecoration(
        color: aucune ? AppColors.primaireClair : AppColors.attenteClair,
        borderRadius: BorderRadius.circular(AppRadius.moyen),
      ),
      child: Row(
        children: [
          Icon(
            aucune ? Icons.check_circle : Icons.support_agent,
            color: aucune ? AppColors.primaireFonce : AppColors.attente,
          ),
          const SizedBox(width: AppSpacing.s),
          Expanded(
            child: Text(
              aucune
                  ? 'Aucune réclamation en attente'
                  : '$nbOuvertes réclamation${nbOuvertes > 1 ? 's' : ''} à traiter',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _CarteReclamation extends ConsumerStatefulWidget {
  const _CarteReclamation({required this.litige});

  final Litige litige;

  @override
  ConsumerState<_CarteReclamation> createState() => _CarteReclamationState();
}

class _CarteReclamationState extends ConsumerState<_CarteReclamation> {
  Future<void> _repondre() async {
    final envoi = await showDialog<bool>(
      context: context,
      builder: (_) => _FeuilleReponse(litige: widget.litige),
    );
    if (envoi == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Réponse envoyée au client.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = widget.litige;
    final textes = Theme.of(context).textTheme;
    final enRetard = l.estEnRetard(DateTime.now());

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'N° ${l.numeroFormate} · ${l.nomClient}',
                    style: textes.titleMedium,
                  ),
                ),
                Chip(
                  label: Text(l.statut.libelle),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l.motif.libelle,
              style: textes.bodyLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            if (l.description.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(l.description),
            ],
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Commande de ${formaterPrix(l.montantCommande)} · reçue le '
              '${formaterDateCourte(l.creeLe)} à ${formaterHeure(l.creeLe)}',
              style: textes.bodySmall,
            ),
            if (l.estOuvert && enRetard) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(
                'En retard : réponse attendue avant le '
                '${formaterDateCourte(l.limiteTraitement)}',
                style: textes.bodySmall?.copyWith(
                  color: AppColors.erreur,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            if (l.reponse != null && l.reponse!.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.s),
              Text('Votre réponse : ${l.reponse}'),
            ],
            const SizedBox(height: AppSpacing.s),
            Row(
              children: [
                if (l.telephoneClient != null)
                  TextButton.icon(
                    onPressed: () => launchUrl(
                      Uri(scheme: 'tel', path: l.telephoneClient),
                    ),
                    icon: const Icon(Icons.call, size: 20),
                    label: const Text('Appeler le client'),
                  ),
                const Spacer(),
                if (l.estOuvert)
                  FilledButton.icon(
                    onPressed: _repondre,
                    icon: const Icon(Icons.reply),
                    label: const Text('Répondre'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Dialogue : décision (rembourser / rejeter) + message au client.
class _FeuilleReponse extends ConsumerStatefulWidget {
  const _FeuilleReponse({required this.litige});

  final Litige litige;

  @override
  ConsumerState<_FeuilleReponse> createState() => _FeuilleReponseState();
}

class _FeuilleReponseState extends ConsumerState<_FeuilleReponse> {
  StatutLitige _decision = StatutLitige.rembourse;
  final _reponse = TextEditingController();
  bool _enCours = false;

  @override
  void dispose() {
    _reponse.dispose();
    super.dispose();
  }

  Future<void> _envoyer() async {
    setState(() => _enCours = true);
    try {
      await ref
          .read(commercantActionsProvider)
          .repondreLitige(
            widget.litige,
            decision: _decision,
            reponse: _reponse.text,
          );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _enCours = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Envoi impossible. Vérifiez votre connexion.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    return AlertDialog(
      title: Text('Répondre à ${widget.litige.nomClient}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${widget.litige.motif.libelle} · N° ${widget.litige.numeroFormate}',
              style: textes.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.m),
            SegmentedButton<StatutLitige>(
              segments: const [
                ButtonSegment(
                  value: StatutLitige.rembourse,
                  label: Text('Rembourser'),
                  icon: Icon(Icons.payments),
                ),
                ButtonSegment(
                  value: StatutLitige.rejete,
                  label: Text('Rejeter'),
                  icon: Icon(Icons.block),
                ),
              ],
              selected: {_decision},
              onSelectionChanged: (choix) =>
                  setState(() => _decision = choix.first),
            ),
            const SizedBox(height: AppSpacing.m),
            TextField(
              controller: _reponse,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Message au client',
                hintText: 'Expliquez votre décision…',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _enCours ? null : () => Navigator.pop(context, false),
          child: const Text('Annuler'),
        ),
        FilledButton(
          style: _decision == StatutLitige.rejete
              ? AppTheme.boutonDanger
              : null,
          onPressed: _enCours || _reponse.text.trim().isEmpty
              ? null
              : _envoyer,
          child: const Text('Envoyer'),
        ),
      ],
    );
  }
}
