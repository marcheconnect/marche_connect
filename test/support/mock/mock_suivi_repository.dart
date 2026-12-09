// =====================================================================
//  mock_suivi_repository.dart : suivi en direct pour les TESTS uniquement
//  (positions en mémoire ; l'application utilise Firestore).
// =====================================================================

import 'package:marche_connect/data/models/models.dart';
import 'package:marche_connect/data/repositories/suivi_repository.dart';
import 'mock_data.dart';
import 'mock_repositories.dart' show latenceParDefaut;

class MockSuiviRepository implements SuiviRepository {
  MockSuiviRepository(this._db, {this.latence = latenceParDefaut});

  final MockDatabase _db;
  final Duration latence;

  bool _enLivraison(String commandeId) => _db.commandes.any(
    (c) => c.id == commandeId && c.statut == StatutCommande.enLivraison,
  );

  @override
  Future<void> envoyerPosition(PositionLivreur position) async {
    await _db.reseau(latence);
    if (!_enLivraison(position.commandeId)) {
      throw StateError(
        'La commande ${position.commandeId} n\'est pas en livraison.',
      );
    }
    _db.positions[position.commandeId] = position;
    _db.signaler();
  }

  @override
  Future<PositionLivreur?> positionDuLivreur(String commandeId) async {
    await _db.reseau(latence);
    // Vie privée : rien n'est montré en dehors de la livraison.
    if (!_enLivraison(commandeId)) return null;
    return _db.positions[commandeId];
  }

  @override
  Stream<PositionLivreur?> suivrePosition(String commandeId) async* {
    PositionLivreur? lire() =>
        _enLivraison(commandeId) ? _db.positions[commandeId] : null;
    await _db.reseau(latence);
    yield lire();
    await for (final _ in _db.changements) {
      yield lire();
    }
  }
}
