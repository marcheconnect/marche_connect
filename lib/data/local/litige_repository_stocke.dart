// =====================================================================
//  litige_repository_stocke.dart : RÉCLAMATIONS ENREGISTRÉES SUR LE TÉLÉPHONE
//
//  Pourquoi ? Avant, les réclamations étaient gardées en mémoire :
//  elles disparaissaient au redémarrage et le commerçant ne les voyait
//  jamais. Elles sont maintenant enregistrées (Hive / IndexedDB) et
//  réapparaissent à chaque lancement, côté client comme côté commerçant.
// =====================================================================

import 'dart:convert';

import '../local/stockage_local.dart';
import '../mock/mock_data.dart';
import '../models/models.dart';
import '../repositories/litige_repository.dart';

class LitigeRepositoryStocke implements LitigeRepository {
  LitigeRepositoryStocke(this._db, this._stockage) {
    _litiges = _charger();
  }

  // « v2 » : les anciennes données de démonstration (réclamation l-1)
  // ne sont plus reprises.
  static const _cle = 'reclamations_v2';

  final MockDatabase _db;
  final StockageLocal _stockage;

  late List<Litige> _litiges;

  List<Litige> _charger() {
    final brut = _stockage.lire(_cle);
    if (brut == null || brut.isEmpty) {
      return [];
    }
    try {
      final liste = (jsonDecode(brut) as List)
          .map((e) => Litige.fromJson(e as Map<String, dynamic>))
          .toList();
      return liste;
    } catch (_) {
      return [];
    }
  }

  Future<void> _sauver(List<Litige> liste) async {
    await _stockage.ecrire(
      _cle,
      jsonEncode(liste.map((l) => l.toJson()).toList()),
    );
  }

  @override
  Future<Litige> signaler({
    required Commande commande,
    required MotifLitige motif,
    String description = '',
  }) async {
    if (commande.statut != StatutCommande.livree) {
      throw StateError(
        'Seule une commande livrée peut faire l\'objet d\'une réclamation.',
      );
    }
    final litige = Litige(
      id: 'l-${DateTime.now().microsecondsSinceEpoch}',
      commandeId: commande.id,
      etalId: commande.etalId,
      numeroCommande: commande.numero,
      nomEtal: commande.nomEtal,
      nomClient: commande.nomClient,
      telephoneClient: commande.telephoneClient,
      montantCommande: commande.total,
      motif: motif,
      description: description.trim(),
      creeLe: DateTime.now(),
    );
    _litiges.add(litige);
    await _sauver(_litiges);
    return litige;
  }

  @override
  Future<Litige?> litigeDeLaCommande(String commandeId) async {
    return _litiges.where((l) => l.commandeId == commandeId).firstOrNull;
  }

  @override
  Future<List<Litige>> listerLitigesDeLEtal(
    String etalId, {
    StatutLitige? statut,
  }) async {
    final liste = _litiges
        .where(
          (l) =>
              l.etalId == etalId && (statut == null || l.statut == statut),
        )
        .toList()
      ..sort(_urgence);
    return liste;
  }

  @override
  Future<Litige> traiter(
    String litigeId, {
    required StatutLitige decision,
    required String reponse,
  }) async {
    if (decision == StatutLitige.ouvert) {
      throw ArgumentError('Décision invalide.');
    }
    final i = _litiges.indexWhere((l) => l.id == litigeId);
    if (i == -1) throw StateError('Réclamation introuvable : $litigeId');

    final traite = _litiges[i].copyWith(
      statut: decision,
      reponse: reponse.trim(),
      traiteLe: DateTime.now(),
    );
    _litiges[i] = traite;
    await _sauver(_litiges);

    if (decision == StatutLitige.rembourse) {
      final j = _db.commandes.indexWhere((c) => c.id == traite.commandeId);
      if (j != -1) {
        _db.commandes[j] = _db.commandes[j].copyWith(
          statutPaiement: StatutPaiement.rembourse,
        );
      }
    }
    return traite;
  }

  /// Copie locale d'une réclamation reçue de Firestore : le client et
  /// le commerçant la voient même sans connexion.
  Future<void> enregistrerExistant(Litige litige) async {
    final i = _litiges.indexWhere((l) => l.id == litige.id);
    if (i == -1) {
      _litiges.add(litige);
    } else {
      _litiges[i] = litige;
    }
    await _sauver(_litiges);
  }

  bool existe(String litigeId) => _litiges.any((l) => l.id == litigeId);

  static int _urgence(Litige a, Litige b) {
    if (a.estOuvert != b.estOuvert) return a.estOuvert ? -1 : 1;
    return a.creeLe.compareTo(b.creeLe);
  }
}
