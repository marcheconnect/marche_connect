// =====================================================================
//  litige_repository_mixte.dart : Firestore + enregistrement local
//
//  Règle de sécurité : une réclamation ne doit JAMAIS disparaître.
//    - étal de démonstration ou hors ligne → enregistrement local ;
//    - vrai étal et connecté            → Firestore, PUIS copie locale ;
//    - Firestore en échec               → on garde quand même en local.
//  Le commerçant de l'étal réunit les deux listes (sans doublons).
// =====================================================================

import '../local/litige_repository_stocke.dart';
import '../models/models.dart';
import 'litige_repository.dart';
import 'repositories_mixtes.dart' show estCommandeDemo;

class LitigeRepositoryMixte implements LitigeRepository {
  LitigeRepositoryMixte(this._reel, this._local);

  final LitigeRepository _reel;
  final LitigeRepositoryStocke _local;

  bool _estDemo(String commandeId) =>
      estCommandeDemo(commandeId);

  @override
  Future<Litige> signaler({
    required Commande commande,
    required MotifLitige motif,
    String description = '',
  }) async {
    // Commande de démonstration (ou identifiant local) : stockage local.
    if (_estDemo(commande.id)) {
      return _local.signaler(
        commande: commande,
        motif: motif,
        description: description,
      );
    }

    try {
      final litige = await _reel.signaler(
        commande: commande,
        motif: motif,
        description: description,
      );
      // Copie locale : le client et le commerçant de ce téléphone la
      // voient même sans connexion.
      await _local.enregistrerExistant(litige);
      return litige;
    } catch (_) {
      // Pas de réseau, pas de compte Firebase ou règles non déployées :
      // on n'annonce pas un faux échec, on enregistre sur l'appareil.
      return _local.signaler(
        commande: commande,
        motif: motif,
        description: description,
      );
    }
  }

  @override
  Future<Litige?> litigeDeLaCommande(String commandeId) async {
    if (!_estDemo(commandeId)) {
      final reel = await _reel.litigeDeLaCommande(commandeId);
      if (reel != null) return reel;
    }
    return _local.litigeDeLaCommande(commandeId);
  }

  @override
  Future<List<Litige>> listerLitigesDeLEtal(
    String etalId, {
    StatutLitige? statut,
  }) async {
    List<Litige> reels = [];
    try {
      reels = await _reel.listerLitigesDeLEtal(etalId, statut: statut);
    } catch (_) {
      // Hors ligne / pas propriétaire côté Firestore : liste locale.
    }
    final locaux = await _local.listerLitigesDeLEtal(etalId, statut: statut);

    // Fusion sans doublon : Firestore est prioritaire (plus récent si
    // la réclamation a été traitée depuis un autre téléphone).
    final parId = <String, Litige>{
      for (final l in locaux) l.id: l,
      for (final l in reels) l.id: l,
    };
    final liste = parId.values.toList()
      ..sort((a, b) {
        if (a.estOuvert != b.estOuvert) return a.estOuvert ? -1 : 1;
        return a.creeLe.compareTo(b.creeLe);
      });
    return liste;
  }

  @override
  Future<Litige> traiter(
    String litigeId, {
    required StatutLitige decision,
    required String reponse,
  }) async {
    // Identifiant « l-… » = réclamation de démonstration enregistrée
    // sur l'appareil : inutile d'interroger Firestore.
    if (litigeId.startsWith('l-')) {
      return _local.traiter(
        litigeId,
        decision: decision,
        reponse: reponse,
      );
    }

    Litige? traite;
    try {
      traite = await _reel.traiter(
        litigeId,
        decision: decision,
        reponse: reponse,
      );
    } catch (_) {
      // Réclamation locale (ou Firestore indisponible).
    }

    if (traite != null) {
      await _local.enregistrerExistant(traite);
      return traite;
    }

    // Traitement local : met aussi à jour la commande de démonstration
    // remboursée, pour que les chiffres restent cohérents.
    return _local.traiter(
      litigeId,
      decision: decision,
      reponse: reponse,
    );
  }
}
