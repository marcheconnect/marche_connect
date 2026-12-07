
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/design/mise_en_page.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_sizes.dart';
import '../../core/utils/icones.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/photo_produit.dart';
import '../../data/models/models.dart';
import 'commercant_providers.dart';
import 'selecteur_photo.dart';

class AjoutProduitScreen extends ConsumerStatefulWidget {
  const AjoutProduitScreen({super.key});

  @override
  ConsumerState<AjoutProduitScreen> createState() =>
      _AjoutProduitScreenState();
}

class _AjoutProduitScreenState
    extends ConsumerState<AjoutProduitScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nom = TextEditingController();
  final _prix = TextEditingController();
  final _description = TextEditingController();

  UniteVente _unite = UniteVente.piece;
  CategorieProduit? _categorie;
  String? _photo;

  bool _enCours = false;

  @override
  void dispose() {
    _nom.dispose();
    _prix.dispose();
    _description.dispose();
    super.dispose();
  }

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

  Future<void> _demanderPhoto(
    FormFieldState<String> champ, {
    required bool camera,
  }) async {
    if (_enCours) return;

    try {
      final photo = await ref.read(selecteurPhotoProvider)(
        context,
        camera: camera,
      );

      if (photo == null || !mounted) return;

      setState(() => _photo = photo);
      champ.didChange(photo);
    } catch (e) {
      _message(
        "Impossible de récupérer la photo. Réessayez.",
        erreur: true,
      );
    }
  }

  Future<void> _publier(CategorieProduit categorie) async {
    if (_enCours) return;

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    final prix = int.tryParse(_prix.text.trim());

    if (prix == null || prix <= 0) {
      _message('Veuillez saisir un prix valide.', erreur: true);
      return;
    }

    setState(() => _enCours = true);

    try {
      final produit = await ref
          .read(commercantActionsProvider)
          .ajouterProduit(
            nom: _nom.text.trim(),
            prix: prix,
            unite: _unite,
            categorie: categorie,
            description: _description.text.trim().isEmpty
                ? null
                : _description.text.trim(),
            photoUrl: _photo,
          );

      if (!mounted) return;

      _message('${produit.nom} a été publié avec succès !');

      context.pop();
    } catch (e) {
      _message(
        "La publication a échoué. Vérifiez votre connexion et réessayez.",
        erreur: true,
      );
    } finally {
      if (mounted) {
        setState(() => _enCours = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    final etal = ref.watch(monEtalProvider).value;

    final categorieParDefaut =
        etal != null && etal.categories.isNotEmpty
            ? etal.categories.first
            : CategorieProduit.autres;

    final categorie = _categorie ?? categorieParDefaut;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nouveau produit'),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: Ecran.padding(context),
          child: FilledButton.icon(
            onPressed: _enCours ? null : () => _publier(categorie),
            icon: _enCours
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.publish),
            label: Text(
              _enCours ? 'Publication en cours…' : 'Publier le produit',
            ),
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: Ecran.padding(context).copyWith(
            bottom: AppSpacing.xl,
          ),
          children: [
            Text(
              'Présentez votre produit à vos clients.',
              style: textes.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Ajoutez une photo, un nom et un prix pour publier votre article.',
              style: textes.bodyMedium?.copyWith(
                color: AppColors.texteSecondaire,
              ),
            ),

            const SizedBox(height: AppSpacing.l),

            // PHOTO DU PRODUIT
            Text('Photo du produit *', style: textes.titleMedium),
            const SizedBox(height: AppSpacing.s),

            FormField<String>(
              validator: (value) =>
                  _photo == null || _photo!.isEmpty
                      ? "Ajoutez une photo du produit."
                      : null,
              builder: (champ) => Column(
                children: [
                  Center(
                    child: _photo == null
                        ? Container(
                            width: 170,
                            height: 170,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceGrisee,
                              borderRadius: BorderRadius.circular(
                                AppRadius.carte,
                              ),
                              border: Border.all(
                                color: champ.hasError
                                    ? AppColors.erreur
                                    : AppColors.bordureChamp,
                                width: champ.hasError ? 2 : 1,
                              ),
                            ),
                            child: const Icon(
                              Icons.add_a_photo_outlined,
                              size: 48,
                              color: AppColors.texteSecondaire,
                            ),
                          )
                        : ClipRRect(
                            borderRadius: BorderRadius.circular(
                              AppRadius.carte,
                            ),
                            child: PhotoProduit(
                              url: _photo,
                              iconeRemplacement:
                                  iconeCategorie(categorie),
                              taille: 170,
                            ),
                          ),
                  ),
                  const SizedBox(height: AppSpacing.s),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: AppSpacing.s,
                    runSpacing: AppSpacing.s,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _enCours
                            ? null
                            : () => _demanderPhoto(
                                  champ,
                                  camera: true,
                                ),
                        icon: const Icon(Icons.photo_camera),
                        label: Text(
                          _photo == null
                              ? 'Prendre une photo'
                              : 'Reprendre',
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: _enCours
                            ? null
                            : () => _demanderPhoto(
                                  champ,
                                  camera: false,
                                ),
                        icon: const Icon(Icons.photo_library),
                        label: const Text('Galerie'),
                      ),
                    ],
                  ),
                  if (champ.hasError)
                    Padding(
                      padding: const EdgeInsets.only(
                        top: AppSpacing.s,
                      ),
                      child: Text(
                        champ.errorText!,
                        style: const TextStyle(
                          color: AppColors.erreur,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.l),

            // NOM
            TextFormField(
              controller: _nom,
              enabled: !_enCours,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nom du produit *',
                hintText: 'Ex. : Tomates fraîches',
                prefixIcon: Icon(Icons.label_outline),
              ),
              validator: (value) =>
                  validerObligatoire(value, champ: 'le nom du produit'),
            ),

            const SizedBox(height: AppSpacing.m),

            // PRIX
            TextFormField(
              controller: _prix,
              enabled: !_enCours,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
              ],
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
              decoration: InputDecoration(
                labelText: 'Prix *',
                hintText: 'Ex. : 500',
                prefixIcon: const Icon(Icons.payments_outlined),
                suffixText: 'F / ${_unite.symbole}',
              ),
              validator: validerPrix,
            ),

            const SizedBox(height: AppSpacing.l),

            // UNITE
            Text('Unité de vente', style: textes.titleMedium),
            const SizedBox(height: AppSpacing.s),

            Wrap(
              spacing: AppSpacing.s,
              runSpacing: AppSpacing.s,
              children: [
                for (final unite in UniteVente.values)
                  ChoiceChip(
                    label: Text(unite.libelle),
                    selected: _unite == unite,
                    onSelected: _enCours
                        ? null
                        : (_) => setState(() => _unite = unite),
                  ),
              ],
            ),

            const SizedBox(height: AppSpacing.l),

            // CATEGORIES
            Text('Catégorie', style: textes.titleMedium),
            const SizedBox(height: AppSpacing.s),

            for (final rayon in Rayon.values) ...[
              Padding(
                padding: const EdgeInsets.only(
                  top: AppSpacing.s,
                  bottom: AppSpacing.xs,
                ),
                child: Text(
                  rayon.libelle,
                  style: textes.labelLarge?.copyWith(
                    color: AppColors.texteSecondaire,
                  ),
                ),
              ),
              Wrap(
                spacing: AppSpacing.s,
                runSpacing: AppSpacing.s,
                children: [
                  for (final cat in rayon.categories)
                    ChoiceChip(
                      avatar: Icon(
                        iconeCategorie(cat),
                        size: 18,
                      ),
                      label: Text(cat.libelle),
                      selected: categorie == cat,
                      onSelected: _enCours
                          ? null
                          : (_) => setState(() => _categorie = cat),
                    ),
                ],
              ),
            ],

            const SizedBox(height: AppSpacing.l),

            // DESCRIPTION
            TextFormField(
              controller: _description,
              enabled: !_enCours,
              minLines: 2,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Description (facultatif)',
                hintText: 'Ex. : Tas de 5 tomates bien mûres.',
                prefixIcon: Icon(Icons.description_outlined),
                alignLabelWithHint: true,
              ),
            ),

            const SizedBox(height: AppSpacing.l),

            Container(
              padding: const EdgeInsets.all(AppSpacing.m),
              decoration: BoxDecoration(
                color: AppColors.surfaceGrisee,
                borderRadius: BorderRadius.circular(AppRadius.carte),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: AppColors.texteSecondaire,
                  ),
                  const SizedBox(width: AppSpacing.s),
                  Expanded(
                    child: Text(
                      'Votre produit sera publié comme disponible. '
                      'Vous pourrez ensuite le déclarer épuisé ou modifier '
                      'son prix depuis votre espace commerçant.',
                      style: textes.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
