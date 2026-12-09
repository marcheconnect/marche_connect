// =====================================================================
//  suivi_repository.dart : CONTRAT du suivi du livreur en direct
//
//  Livreur → envoyerPosition() à chaque déplacement pendant la livraison.
//  Client  → suivrePosition() pour afficher la carte en TEMPS RÉEL :
//            chaque nouvelle position du livreur arrive sans rechargement.
//
//  La position n'existe QUE pendant l'étape « En livraison ».
// =====================================================================

import '../models/models.dart';

abstract interface class SuiviRepository {
  /// Enregistre la dernière position du livreur pour une commande.
  /// Refusé si la commande n'est pas « En livraison ».
  Future<void> envoyerPosition(PositionLivreur position);

  /// Dernière position connue du livreur, ou null si la commande n'est
  /// pas en cours de livraison (vie privée) ou si rien n'a été envoyé.
  Future<PositionLivreur?> positionDuLivreur(String commandeId);

  /// Flux temps réel de la position : une nouvelle valeur à chaque mise
  /// à jour envoyée par le téléphone du livreur.
  Stream<PositionLivreur?> suivrePosition(String commandeId);
}
