// =====================================================================
//  images_disponibles.dart : quelles images existent VRAIMENT dans l'app ?
//
//  Les produits de démo pointent vers des photos (assets/images/...)
//  qui ne sont pas toutes encore créées. Sans vérification, chaque photo
//  manquante provoque une erreur « 404 » (lien cassé) dans le navigateur.
//
//  Au démarrage, on lit la liste officielle des fichiers intégrés à
//  l'application (AssetManifest, générée par Flutter à la compilation).
//  PhotoProduit ne demande ensuite QUE les images présentes ; pour les
//  autres, il affiche directement l'icône de la catégorie.
//
//  Dès qu'une photo est ajoutée dans assets/images/ (puis l'application
//  relancée), elle apparaît automatiquement : rien d'autre à modifier.
// =====================================================================

import 'package:flutter/services.dart';

abstract final class ImagesDisponibles {
  /// null = liste pas encore chargée (ex. dans les tests) : on laisse
  /// alors Image.asset essayer, avec son icône de secours.
  static Set<String>? _chemins;

  /// À appeler une fois au démarrage (main.dart).
  static Future<void> charger() async {
    try {
      final manifeste = await AssetManifest.loadFromAssetBundle(rootBundle);
      _chemins = manifeste.listAssets().toSet();
    } catch (_) {
      _chemins = null; // en cas de souci, on garde le comportement de secours
    }
  }

  /// Vrai si l'image intégrée existe (ou si on ne sait pas encore).
  static bool existe(String chemin) => _chemins?.contains(chemin) ?? true;

  /// Pour les tests : impose la liste des images présentes.
  static void definirPourTests(Set<String>? chemins) => _chemins = chemins;
}
