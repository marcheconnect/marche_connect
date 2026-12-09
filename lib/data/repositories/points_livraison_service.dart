// =====================================================================
//  points_livraison_service.dart : LE POINT EXACT DE LA LIVRAISON
//
//  Quand le client choisit une adresse proposée, ou place un point sur
//  la carte, on garde ses coordonnées GPS (collection Firestore
//  « positions_livraison »). Le livreur retrouve alors le point EXACT
//  au lieu de deviner l'endroit à partir d'un texte.
//
//  - Le client l'enregistre juste après avoir passé la commande.
//    Si l'enregistrement échoue, la commande n'est PAS bloquée.
//  - Le livreur le retrouve grâce au texte de l'adresse + la commune
//    (voir RoutageOsm.chercherAdresse).
// =====================================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:latlong2/latlong.dart';

import '../models/models.dart';

class PointsLivraison {
  const PointsLivraison._();

  static CollectionReference<Map<String, dynamic>> get _points =>
      FirebaseFirestore.instance.collection('positions_livraison');

  /// Mémorise le point choisi par le client pour cette commande.
  /// Ne lève jamais d'erreur : une commande ne doit pas échouer à cause
  /// de ça.
  static Future<void> enregistrer({
    required String commandeId,
    required String adresse,
    required Commune commune,
    required LatLng point,
  }) async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;

      await _points.doc(commandeId).set({
        'commandeId': commandeId,
        'clientId': uid,
        'adresse': adresse.trim(),
        'commune': commune.name,
        'latitude': point.latitude,
        'longitude': point.longitude,
        'creeLe': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // Pas grave : le livreur retombera sur la recherche d'adresse.
    }
  }

  /// Retrouve le point exact d'une adresse de livraison (null si aucun
  /// client n'en a enregistré pour ce texte dans cette commune).
  static Future<LatLng?> chercher(String adresse, Commune? commune) async {
    final texte = adresse.trim();
    if (commune == null || texte.isEmpty) return null;

    try {
      final resultat = await _points
          .where('adresse', isEqualTo: texte)
          .where('commune', isEqualTo: commune.name)
          .limit(1)
          .get();
      if (resultat.docs.isEmpty) return null;

      final donnees = resultat.docs.first.data();
      return LatLng(
        (donnees['latitude'] as num).toDouble(),
        (donnees['longitude'] as num).toDouble(),
      );
    } catch (_) {
      // Pas d'autorisation (ex. un client qui regarde l'itinéraire d'un
      // étal) ou pas de réseau : on laisse la recherche normale faire.
      return null;
    }
  }

  /// Point exact déjà enregistré pour une commande (null si inconnu).
  /// Sert au client pour afficher sa destination sur la carte du suivi.
  static Future<LatLng?> pointDeCommande(String commandeId) async {
    try {
      final document = await _points.doc(commandeId).get();
      final donnees = document.data();
      if (!document.exists || donnees == null) return null;

      return LatLng(
        (donnees['latitude'] as num).toDouble(),
        (donnees['longitude'] as num).toDouble(),
      );
    } catch (_) {
      return null;
    }
  }
}