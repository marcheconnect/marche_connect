// =====================================================================
//  source_position.dart : D'OÙ VIENT la position du livreur ?
//
//  Une seule source : le VRAI GPS du téléphone (paquet geolocator).
//  IL N'Y A AUCUN TRAJET SIMULÉ : sans GPS, le partage s'arrête et le
//  livreur est invité à activer la localisation.
// =====================================================================

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

/// Une position mesurée.
class Coordonnees {
  const Coordonnees(this.latitude, this.longitude, {this.precisionMetres});

  final double latitude;
  final double longitude;
  final double? precisionMetres;
}

/// Erreur avec un message clair pour le livreur.
class PositionIndisponible implements Exception {
  const PositionIndisponible(this.message);
  final String message;

  @override
  String toString() => message;
}

abstract interface class SourcePosition {
  /// Flux de positions : une nouvelle valeur à chaque déplacement.
  Stream<Coordonnees> suivre();
}

// ---------------------------------------------------------------------
//  VRAI GPS
// ---------------------------------------------------------------------
class SourceGps implements SourcePosition {
  const SourceGps();

  @override
  Stream<Coordonnees> suivre() async* {
    // 1. Le GPS du téléphone est-il allumé ?
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const PositionIndisponible(
        'Activez la localisation (GPS) du téléphone.',
      );
    }
    // 2. L'application a-t-elle le droit de lire la position ?
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission(); // fenêtre du système
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw const PositionIndisponible(
        "Autorisez l'accès à la position pour que le client suive sa livraison.",
      );
    }
    // 3. Flux de positions : une nouvelle valeur tous les 15 m parcourus
    //    (économise la batterie et les données, UX-03).
    yield* Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 15,
      ),
    ).map(
      (p) => Coordonnees(p.latitude, p.longitude, precisionMetres: p.accuracy),
    );
  }
}

// ---------------------------------------------------------------------
//  PROVIDER
// ---------------------------------------------------------------------

/// La source utilisée : le GPS du téléphone.
/// Les tests remplacent ce provider par une fausse source.
final sourcePositionProvider = Provider<SourcePosition>(
  (ref) => const SourceGps(),
);
