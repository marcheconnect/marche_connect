// =====================================================================
//  photo_produit.dart : photo d'un produit ou d'un étal
//
//  Deux origines possibles pour `url` :
//   - « assets/... »   → image INTÉGRÉE à l'application (photos de démo,
//                         dossier assets/images/) : s'affiche même hors ligne ;
//   - « https://... »  → image sur Internet (plus tard : photos envoyées
//                         par les commerçants et stockées sur le serveur).
//
//  - Sans photo, ou photo introuvable / réseau coupé → l'icône de la
//    catégorie sur fond orange clair. Jamais de croix rouge.
// =====================================================================

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../images_disponibles.dart';
import '../theme/app_colors.dart';
import '../theme/app_sizes.dart';

class PhotoProduit extends StatelessWidget {
  const PhotoProduit({
    super.key,
    required this.iconeRemplacement,
    this.url,
    this.taille = AppSizes.photoProduit,
  });

  /// Adresse de la photo (peut être vide).
  final String? url;

  /// Icône affichée s'il n'y a pas de photo (voir utils/icones.dart).
  final IconData iconeRemplacement;

  final double taille;

  @override
  Widget build(BuildContext context) {
    final remplacement = Container(
      width: taille,
      height: taille,
      color: AppColors.primaireClair,
      child: Icon(
        iconeRemplacement,
        color: AppColors.primaireFonce,
        size: taille * 0.45,
      ),
    );

    // cacheWidth : l'image est décodée à la taille AFFICHÉE (×3 pour les
    // écrans haute définition), pas à sa taille d'origine. Économise
    // beaucoup de mémoire sur les petits téléphones.
    final largeurDecodee = (taille * 3).round();
    final source = url;

    final Widget image;
    if (source == null) {
      image = remplacement;
    } else if (source.startsWith('data:')) {
      // Photo prise ou choisie par le commerçant (texte base64).
      final octets = _decoder(source);
      image = octets == null
          ? remplacement
          : Image.memory(
              octets,
              width: taille,
              height: taille,
              fit: BoxFit.cover,
              cacheWidth: largeurDecodee,
              errorBuilder: (_, _, _) => remplacement,
            );
    } else if (source.startsWith('assets/') &&
        !ImagesDisponibles.existe(source)) {
      // Photo pas encore ajoutée : on ne la demande pas (pas de lien
      // cassé / erreur 404), on affiche directement l'icône.
      image = remplacement;
    } else if (source.startsWith('assets/')) {
      image = Image.asset(
        source,
        width: taille,
        height: taille,
        fit: BoxFit.cover, // remplit le carré sans déformer
        cacheWidth: largeurDecodee,
        // Fichier pas encore ajouté dans assets/images/ : icône.
        errorBuilder: (_, _, _) => remplacement,
      );
    } else {
      image = Image.network(
        source,
        width: taille,
        height: taille,
        fit: BoxFit.cover,
        cacheWidth: largeurDecodee,
        errorBuilder: (_, _, _) => remplacement,
      );
    }

    // ClipRRect = découpe son contenu avec des coins arrondis.
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.petit),
      child: image,
    );
  }
}

/// Décode une photo « data:image/jpeg;base64,.... » (null si le texte est abîmé).
Uint8List? _decoder(String source) {
  try {
    return base64Decode(source.substring(source.indexOf(',') + 1));
  } catch (_) {
    return null;
  }
}
