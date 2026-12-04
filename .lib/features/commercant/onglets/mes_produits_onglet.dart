
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/apparition.dart';
import '../../../core/design/mise_en_page.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../../../data/models/models.dart';
import '../commercant_providers.dart';

class MesProduitsOnglet extends ConsumerStatefulWidget {
  const MesProduitsOnglet({super.key});

  @override
  ConsumerState<MesProduitsOnglet> createState() =>
      _MesProduitsOngletState();
}

class _MesProduitsOngletState
    extends ConsumerState<MesProduitsOnglet> {
  final Set<String> _actionsEnCours = {};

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

  Future<void> _basculerDisponibilite(Produit produit) async {
    if (_actionsEnCours.contains(produit.id)) return;

    setState(() => _actionsEnCours.add(produit.id));

    try {
      await ref
          .read(commercantActionsProvider)
          .basculerDisponibilite(produit);

      _message(
        produit.disponible
            ? '${produit.nom} est maintenant épuisé.'
            : '${produit.nom} est maintenant disponible.',
      );
    } catch (e) {
      _message(
        'Impossible de modifier la disponibilité : $e',
        erreur: true,
      );
    } finally {
      if (mounted) {
        setState(() => _actionsEnCours.remove(produit.id));
      }
    }
  }

  Future<void> _changerPrix(Produit produit) async {
    if (_actionsEnCours.contains(produit.id)) return;

    final nouveauPrix = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _FeuillePrix(produit: produit),
    );

    if (!mounted || nouveauPrix == null || nouveauPrix == produit.prix) {
      return;
    }

    setState(() => _actionsEnCours.add(produit.id));

    try {
      await ref
          .read(commercantActionsProvider)
          .changerPrix(produit, nouveauPrix);

      _message(
        '${produit.nom} : ${formaterPrix(nouveauPrix)} F / ${produit.unite.symbole}',
      );
    } catch (e) {
      _message(
        'Impossible de modifier le prix : $e',
        erreur: true,
      );
    } finally {
      if (mounted) {
        setState(() => _actionsEnCours.remove(produit.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final produits = ref.watch(mesProduitsProvider);

    return produits.when(
      loading: () => const Chargement(
        message: 'Chargement de vos produits…',
      ),
      error: (_, _) => MessageErreur(
        onReessayer: () => ref.invalidate(mesProduitsProvider),
      ),
      data: (liste) {
        final nbDispo = liste.where((p) => p.disponible).length;
        final nbEpuises = liste.length - nbDispo;

        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(mesProduitsProvider);
            await ref.read(mesProduitsProvider.future);
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: Ecran.padding(context, maxWidth: 820)
                .copyWith(bottom: 100),
            children: [
              _ResumeProduits(
                total: liste.length,
                disponibles: nbDispo,
                epuises: nbEpuises,
              ),
              const SizedBox(height: AppSpacing.m),

              if (liste.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: EtatVide(
                    titre: 'Aucun produit',
                    message:
                        'Ajoutez votre premier produit pour commencer à vendre.',
                    icone: Icons.inventory_2,
                  ),
                )
              else ...[
                Text(
                  'Touchez un produit pour modifier son prix.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.m),

                for (final (i, produit) in liste.indexed) ...[
                  Apparition(
                    rang: i,
                    child: Stack(
                      children: [
                        CarteProduit(
                          produit: produit,
                          onBasculer: _actionsEnCours.contains(produit.id)
                              ? null
                              : () => _basculerDisponibilite(produit),
                          onTap: _actionsEnCours.contains(produit.id)
                              ? null
                              : () => _changerPrix(produit),
                        ),
                        if (_actionsEnCours.contains(produit.id))
                          Positioned.fill(
                            child: ColoredBox(
                              color: Colors.black.withValues(alpha: 0.08),
                              child: const Center(
                                child: CircularProgressIndicator(),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s),
                ],
              ],
            ],
          ),
        );
      },
    );
  }
}

class _ResumeProduits extends StatelessWidget {
  const _ResumeProduits({
    required this.total,
    required this.disponibles,
    required this.epuises,
  });

  final int total;
  final int disponibles;
  final int epuises;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Mon stock',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.m),
            Row(
              children: [
                Expanded(
                  child: _StatistiqueStock(
                    valeur: '$total',
                    titre: 'Total',
                    icone: Icons.inventory_2_outlined,
                  ),
                ),
                Expanded(
                  child: _StatistiqueStock(
                    valeur: '$disponibles',
                    titre: 'Disponibles',
                    icone: Icons.check_circle_outline,
                    couleur: Colors.green,
                  ),
                ),
                Expanded(
                  child: _StatistiqueStock(
                    valeur: '$epuises',
                    titre: 'Épuisés',
                    icone: Icons.remove_circle_outline,
                    couleur: Colors.orange,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatistiqueStock extends StatelessWidget {
  const _StatistiqueStock({
    required this.valeur,
    required this.titre,
    required this.icone,
    this.couleur,
  });

  final String valeur;
  final String titre;
  final IconData icone;
  final Color? couleur;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(
          icone,
          color: couleur ?? AppColors.texteSecondaire,
          size: 22,
        ),
        const SizedBox(height: 6),
        Text(
          valeur,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        Text(
          titre,
          style: Theme.of(context).textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

// =====================================================================
// FEUILLE DE MODIFICATION DU PRIX
// =====================================================================

class _FeuillePrix extends StatefulWidget {
  const _FeuillePrix({required this.produit});

  final Produit produit;

  @override
  State<_FeuillePrix> createState() => _FeuillePrixState();
}

class _FeuillePrixState extends State<_FeuillePrix> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _controleur =
      TextEditingController(text: '${widget.produit.prix}');

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  void _valider() {
    if (!_formKey.currentState!.validate()) return;

    final prix = int.parse(
      _controleur.text.replaceAll(' ', ''),
    );

    Navigator.pop(context, prix);
  }

  @override
  Widget build(BuildContext context) {
    final produit = widget.produit;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.l,
          AppSpacing.l,
          AppSpacing.l,
          MediaQuery.viewInsetsOf(context).bottom + AppSpacing.l,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Modifier le prix',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                produit.nom,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.s),
              Text(
                'Les commandes déjà passées conservent leur ancien prix.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.m),
              TextFormField(
                controller: _controleur,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                ],
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
                decoration: InputDecoration(
                  labelText: 'Nouveau prix',
                  suffixText: 'F / ${produit.unite.symbole}',
                  prefixIcon: const Icon(Icons.payments_outlined),
                ),
                validator: validerPrix,
                onFieldSubmitted: (_) => _valider(),
              ),
              const SizedBox(height: AppSpacing.l),
              FilledButton.icon(
                onPressed: _valider,
                icon: const Icon(Icons.save_outlined),
                label: const Text('Enregistrer le prix'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
