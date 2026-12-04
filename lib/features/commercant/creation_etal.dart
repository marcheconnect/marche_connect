// =====================================================================
//  creation_etal.dart : PREMIER PASSAGE d'un commerçant sans étal
//
//  Un commerçant qui vient de s'inscrire (Firebase) n'a pas encore
//  d'étal : son profil a `etalId == null`. Avant ce formulaire, l'espace
//  commerçant affichait « Aucun étal lié à ce compte » sans issue.
//
//   Créer mon étal
//   Nom de l'étal      [Étal de Mariam            ]
//   Téléphone          [07 01 02 03 04            ]
//   Marché             [Grand marché d'Adjamé     ]
//   Commune            [Adjamé                  ▼]
//   Emplacement        [Allée C, étal n° 14       ]
//   Ce que je vends    (Légumes) (Pagnes) (Beauté)…
//   [               Créer mon étal               ]
// =====================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_sizes.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../auth/session_provider.dart';
import 'commercant_providers.dart';

class CreationEtal extends ConsumerStatefulWidget {
  const CreationEtal({super.key});

  @override
  ConsumerState<CreationEtal> createState() => _CreationEtalState();
}

class _CreationEtalState extends ConsumerState<CreationEtal> {
  final _formKey = GlobalKey<FormState>();
  final _nom = TextEditingController();
  final _telephone = TextEditingController();
  final _marche = TextEditingController();
  final _emplacement = TextEditingController();

  Commune? _commune;
  final Set<CategorieProduit> _categories = {};
  bool _enCours = false;
  String? _erreurCategories;

  @override
  void initState() {
    super.initState();
    final utilisateur = ref.read(sessionProvider);
    _commune = utilisateur?.commune;
    if (utilisateur != null && utilisateur.telephone.isNotEmpty) {
      _telephone.text = utilisateur.telephone;
    }
  }

  @override
  void dispose() {
    _nom.dispose();
    _telephone.dispose();
    _marche.dispose();
    _emplacement.dispose();
    super.dispose();
  }

  Future<void> _valider() async {
    final formulaireOk = _formKey.currentState!.validate();
    setState(() {
      _erreurCategories = _categories.isEmpty
          ? 'Choisissez au moins une catégorie'
          : null;
    });
    if (!formulaireOk || _categories.isEmpty) return;

    setState(() => _enCours = true);
    try {
      await ref
          .read(commercantActionsProvider)
          .creerMonEtal(
            nom: _nom.text,
            telephone: _telephone.text.replaceAll(RegExp(r'\D'), ''),
            marche: _marche.text,
            commune: _commune!,
            emplacement: _emplacement.text,
            categories: _categories.toList(),
          );
      // La session contient maintenant l'etalId : l'espace commerçant
      // se reconstruit tout seul avec ses 3 onglets.
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Impossible de créer l'étal : $e")),
      );
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.m),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Créer mon étal', style: textes.headlineSmall),
                const SizedBox(height: AppSpacing.s),
                Text(
                  'Votre compte commerçant est prêt. Décrivez votre étal '
                  'pour que les clients puissent vous trouver.',
                  style: textes.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.l),
                TextFormField(
                  controller: _nom,
                  enabled: !_enCours,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: "Nom de l'étal",
                    hintText: 'Ex. : Étal de Mariam',
                    prefixIcon: Icon(Icons.storefront),
                  ),
                  validator: (v) => validerObligatoire(v, champ: "le nom de l'étal"),
                ),
                const SizedBox(height: AppSpacing.m),
                TextFormField(
                  controller: _telephone,
                  enabled: !_enCours,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Téléphone de l’étal',
                    hintText: 'Ex. : 07 01 02 03 04',
                    prefixIcon: Icon(Icons.phone),
                  ),
                  validator: validerTelephone,
                ),
                const SizedBox(height: AppSpacing.m),
                TextFormField(
                  controller: _marche,
                  enabled: !_enCours,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Marché',
                    hintText: "Ex. : Grand marché d'Adjamé",
                    prefixIcon: Icon(Icons.location_city),
                  ),
                  validator: (v) => validerObligatoire(v, champ: 'le marché'),
                ),
                const SizedBox(height: AppSpacing.m),
                ChampCommune(
                  libelle: 'Commune du marché',
                  valeur: _commune,
                  onChanged: (c) => setState(() => _commune = c),
                  validator: (c) => c == null ? 'Choisissez la commune' : null,
                ),
                const SizedBox(height: AppSpacing.m),
                TextFormField(
                  controller: _emplacement,
                  enabled: !_enCours,
                  decoration: const InputDecoration(
                    labelText: 'Emplacement dans le marché',
                    hintText: 'Ex. : Allée C, étal n° 14',
                    prefixIcon: Icon(Icons.place),
                  ),
                  validator: (v) =>
                      validerObligatoire(v, champ: "l'emplacement"),
                ),
                const SizedBox(height: AppSpacing.l),
                Text('Ce que je vends', style: textes.titleMedium),
                const SizedBox(height: AppSpacing.s),
                Wrap(
                  spacing: AppSpacing.s,
                  runSpacing: AppSpacing.s,
                  children: [
                    for (final c in CategorieProduit.values)
                      FilterChip(
                        label: Text(c.libelle),
                        selected: _categories.contains(c),
                        onSelected: _enCours
                            ? null
                            : (choisi) => setState(() {
                                choisi
                                    ? _categories.add(c)
                                    : _categories.remove(c);
                                if (_categories.isNotEmpty) {
                                  _erreurCategories = null;
                                }
                              }),
                      ),
                  ],
                ),
                if (_erreurCategories != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    _erreurCategories!,
                    style: textes.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.l),
                FilledButton(
                  onPressed: _enCours ? null : _valider,
                  child: _enCours
                      ? const SizedBox.square(
                          dimension: 24,
                          child: CircularProgressIndicator(strokeWidth: 3),
                        )
                      : const Text('Créer mon étal'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
