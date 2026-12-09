// =====================================================================
//  commande_providers.dart : les DONNÉES des écrans Ticket et Mes commandes
//
//  Tout est EN DIRECT : Firestore pousse chaque changement (statut,
//  position du livreur, confirmation de réception) sans actualisation.
// =====================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../data/models/models.dart';
import '../../data/repositories/points_livraison_service.dart';
import '../../data/repositories/providers.dart';
import '../auth/session_provider.dart';

/// Une commande par son identifiant (écran Ticket, /ticket/:id), en direct.
final commandeProvider = StreamProvider.autoDispose.family<Commande?, String>((
  ref,
  id,
) {
  return ref.watch(commandeRepositoryProvider).suivreCommande(id);
});

/// Position du livreur, EN DIRECT, pour une commande en livraison.
/// La carte du ticket bouge à chaque nouvelle position.
final positionLivreurProvider = StreamProvider.autoDispose
    .family<PositionLivreur?, String>((ref, commandeId) {
      return ref.watch(suiviRepositoryProvider).suivrePosition(commandeId);
    });

/// Point exact de livraison choisi par le client (null si inconnu).
final pointLivraisonProvider = FutureProvider.autoDispose.family<LatLng?, String>(
  (ref, commandeId) => PointsLivraison.pointDeCommande(commandeId),
);

/// Le litige d'une commande, s'il y en a un (ACH-04).
final litigeDeCommandeProvider = FutureProvider.autoDispose
    .family<Litige?, String>((ref, commandeId) {
      return ref.watch(litigeRepositoryProvider).litigeDeLaCommande(commandeId);
    });

/// Les commandes du client connecté, EN DIRECT (la plus récente d'abord).
/// Liste vide si personne n'est connecté.
final mesCommandesProvider = StreamProvider.autoDispose<List<Commande>>((
  ref,
) {
  final client = ref.watch(sessionProvider);
  if (client == null) return Stream.value(const <Commande>[]);
  return ref.watch(commandeRepositoryProvider).suivreCommandesDuClient(
    client.id,
  );
});
