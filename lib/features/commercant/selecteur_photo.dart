// =====================================================================
//  selecteur_photo.dart : prendre ou choisir la PHOTO d'un article
//
//  - « Prendre une photo » : la CAMÉRA s'ouvre dans l'application
//    (camera_photo_screen.dart), sur téléphone comme sur ordinateur ;
//  - « Galerie » : on choisit une photo déjà enregistrée.
//  La photo est transformée en texte « data:image/jpeg;base64,… » : ainsi
//  elle voyage comme le reste des informations du produit et s'affiche
//  chez tous les clients.
//
//  Un PROVIDER la fournit : les tests le remplacent par une fausse photo
//  (ils n'ont ni caméra ni galerie).
// =====================================================================

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import 'camera_photo_screen.dart';

/// Demande une photo. `camera: true` = caméra, sinon galerie.
/// Renvoie null si la personne annule.
typedef SelecteurPhoto =
    Future<String?> Function(BuildContext context, {required bool camera});

Future<String?> _choisirPhoto(
  BuildContext context, {
  required bool camera,
}) async {
  if (camera) {
    // L'écran de la caméra se ferme en renvoyant la photo (ou rien).
    return Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        fullscreenDialog: true,
        builder: (_) => const CameraPhotoScreen(),
      ),
    );
  }
  final fichier = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 900,
    maxHeight: 900,
    imageQuality: 75,
  );
  if (fichier == null) return null;
  final octets = await fichier.readAsBytes();
  return 'data:image/jpeg;base64,${base64Encode(octets)}';
}

final selecteurPhotoProvider = Provider<SelecteurPhoto>(
  (ref) => _choisirPhoto,
);
