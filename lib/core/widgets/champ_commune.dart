// =====================================================================
//  champ_commune.dart : choix de la COMMUNE dans une liste déroulante
//
//   ┌ 📍 Commune ─────────────────────── ▾ ┐
//   │  Cocody                    🏠        │   ← on touche : la liste s'ouvre
//   └──────────────────────────────────────┘
//        ┌───────────────────────────┐
//        │ Toutes les communes       │   (option, accueil seulement)
//        │ Cocody  🏠       500 F    │   (🏠 = votre commune ; prix = livraison)
//        │ Abobo            1 000 F  │
//        │ …                         │
//        └───────────────────────────┘
//
//  Un seul composant pour les 3 endroits où l'on choisit une commune :
//  filtre de l'accueil, inscription et adresse de livraison. Il prend
//  peu de place, même quand on ajoutera d'autres communes d'Abidjan.
// =====================================================================

import 'package:flutter/material.dart';

import '../../data/models/models.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';

class ChampCommune extends StatelessWidget {
  const ChampCommune({
    super.key,
    required this.valeur,
    required this.onChanged,
    this.libelle = 'Commune',
    this.avecToutes = false,
    this.communeMaison,
    this.detail,
    this.validator,
    this.errorText,
  });

  /// Commune choisie (null = aucune, ou « Toutes » si [avecToutes]).
  final Commune? valeur;
  final ValueChanged<Commune?> onChanged;
  final String libelle;

  /// Ajoute l'option « Toutes les communes » (valeur null) en tête.
  final bool avecToutes;

  /// Commune de l'utilisateur : repérée par une petite maison.
  final Commune? communeMaison;

  /// Texte affiché à droite d'une commune (ex. frais de livraison).
  final String Function(Commune commune)? detail;

  /// Validation dans un Form (ex. commune obligatoire à l'inscription).
  final FormFieldValidator<Commune?>? validator;

  /// Message d'erreur affiché sans Form (ex. panier).
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<Commune?>(
      // La clé suit la valeur : si elle change ailleurs (« Effacer les
      // filtres »), le champ se met à jour.
      key: ValueKey(valeur),
      initialValue: valeur,
      onChanged: onChanged,
      validator: validator,
      isExpanded: true,
      borderRadius: BorderRadius.circular(AppRadius.moyen),
      dropdownColor: AppColors.surface,
      icon: const Icon(Icons.expand_more_rounded),
      menuMaxHeight: 360,
      decoration: InputDecoration(
        labelText: libelle,
        prefixIcon: const Icon(Icons.location_on_outlined),
        errorText: errorText,
      ),
      hint: const Text('Sélectionner…'),
      items: [
        if (avecToutes)
          const DropdownMenuItem<Commune?>(
            value: null,
            child: Text('Toutes les communes'),
          ),
        for (final c in Commune.values)
          DropdownMenuItem<Commune?>(
            value: c,
            child: _Ligne(
              commune: c,
              maison: c == communeMaison,
              detail: detail?.call(c),
            ),
          ),
      ],
    );
  }
}

class _Ligne extends StatelessWidget {
  const _Ligne({required this.commune, required this.maison, this.detail});

  final Commune commune;
  final bool maison;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Flexible(child: Text(commune.libelle, overflow: TextOverflow.ellipsis)),
        if (maison) ...[
          const SizedBox(width: AppSpacing.xs),
          const Tooltip(
            message: 'Votre commune',
            child: Icon(
              Icons.home_rounded,
              size: 18,
              color: AppColors.primaireFonce,
            ),
          ),
        ],
        if (detail != null) ...[
          const Spacer(),
          Text(detail!, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ],
    );
  }
}
