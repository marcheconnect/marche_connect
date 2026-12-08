
import 'package:flutter/material.dart';

import '../../data/models/models.dart';
import '../design/interactif.dart';
import '../design/verre.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/icones.dart';
import 'badges.dart';
import 'photo_produit.dart';

class CarteProduit extends StatelessWidget {
  const CarteProduit({
    super.key,
    required this.produit,
    this.onAjouter,
    this.onBasculer,
    this.onTap,
    this.quantiteDansPanier = 0,
  });

  final Produit produit;
  final VoidCallback? onAjouter;
  final VoidCallback? onBasculer;
  final VoidCallback? onTap;
  final double quantiteDansPanier;

  bool get _modeCommercant => onBasculer != null;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;

    return Interactif(
      child: Verre(
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.m),
            child: _modeCommercant
                ? _construireCarteCommercant(textes)
                : _construireCarteClient(textes),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // MODE COMMERÇANT : disposition verticale adaptée aux petits écrans
  // ============================================================

  Widget _construireCarteCommercant(TextTheme textes) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PhotoProduit(
              url: produit.photoUrl,
              iconeRemplacement: iconeCategorie(produit.categorie),
            ),
            const SizedBox(width: AppSpacing.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    produit.nom,
                    style: textes.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    formaterPrixUnitaire(produit.prix, produit.unite),
                    style: textes.titleLarge?.copyWith(
                      color: AppColors.primaireFonce,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    formaterMiseAJourPrix(produit.prixMisAJourLe),
                    style: textes.bodySmall?.copyWith(
                      color: AppColors.texteSecondaire,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Flexible(
              child: Row(
                children: [
                  Icon(
                    Icons.edit,
                    size: 16,
                    color: AppColors.primaireFonce,
                  ),
                  SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      'Modifier le prix',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaireFonce,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _InterrupteurDisponibilite(
              disponible: produit.disponible,
              onBasculer: onBasculer!,
            ),
          ],
        ),
      ],
    );
  }

  // ============================================================
  // MODE CLIENT : conservation de la présentation horizontale
  // ============================================================

  Widget _construireCarteClient(TextTheme textes) {
    return Row(
      children: [
        PhotoProduit(
          url: produit.photoUrl,
          iconeRemplacement: iconeCategorie(produit.categorie),
        ),
        const SizedBox(width: AppSpacing.m),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                produit.nom,
                style: textes.titleMedium,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.s,
                runSpacing: AppSpacing.xs,
                children: [
                  Text(
                    formaterPrixUnitaire(produit.prix, produit.unite),
                    style: textes.titleLarge?.copyWith(
                      color: AppColors.primaireFonce,
                    ),
                  ),
                  if (produit.enPromotion) ...[
                    Text(
                      formaterPrix(produit.prixAvant!),
                      style: textes.bodyMedium?.copyWith(
                        color: AppColors.texteSecondaire,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                    Etiquette(
                      texte: '−${produit.remisePourcent} %',
                      icone: Icons.local_offer_rounded,
                      couleur: AppColors.surPrimaire,
                      fond: AppColors.primaire,
                    ),
                  ],
                ],
              ),
              Text(
                formaterMiseAJourPrix(produit.prixMisAJourLe),
                style: textes.bodySmall?.copyWith(
                  color: AppColors.texteSecondaire,
                ),
              ),
              if (quantiteDansPanier > 0) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${formaterQuantite(quantiteDansPanier, produit.unite)} dans le panier',
                  style: textes.bodySmall?.copyWith(
                    color: AppColors.succes,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.s),
        if (!produit.disponible)
          const BadgeDisponibilite(disponible: false)
        else if (onAjouter != null)
          _BoutonAjouter(onAjouter: onAjouter!),
      ],
    );
  }
}

class _BoutonAjouter extends StatelessWidget {
  const _BoutonAjouter({required this.onAjouter});

  final VoidCallback onAjouter;

  @override
  Widget build(BuildContext context) {
    return IconButton.filled(
      onPressed: onAjouter,
      icon: const Icon(Icons.add_shopping_cart),
      tooltip: 'Ajouter au panier',
      style: AppTheme.boutonIcone(
        taille: const Size(
          AppSizes.hauteurBouton,
          AppSizes.hauteurBouton,
        ),
      ),
    );
  }
}

class _InterrupteurDisponibilite extends StatelessWidget {
  const _InterrupteurDisponibilite({
    required this.disponible,
    required this.onBasculer,
  });

  final bool disponible;
  final VoidCallback onBasculer;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Switch(
          value: disponible,
          onChanged: (_) => onBasculer(),
          trackColor: WidgetStateProperty.resolveWith(
            (etats) => etats.contains(WidgetState.selected)
                ? AppColors.succes
                : AppColors.erreur,
          ),
        ),
        Text(
          disponible ? 'Dispo' : 'Épuisé',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: disponible ? AppColors.succes : AppColors.erreur,
          ),
        ),
      ],
    );
  }
}
