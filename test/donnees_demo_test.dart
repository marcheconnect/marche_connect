// =====================================================================
//  donnees_demo_test.dart : cohérence des données de démonstration
//
//  Évite les erreurs faciles quand on ajoute des données à la main :
//  identifiants en double, produit sans étal, commerçant sans étal…
// =====================================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:marche_connect/data/mock/mock_data.dart';
import 'package:marche_connect/data/models/models.dart';

void main() {
  final db = MockDatabase();

  test('Quantités : 13 étals, 74 produits, 5 clients, 6 livreurs, 9 commerçants', () {
    int nb(Role r) => db.utilisateurs.where((u) => u.role == r).length;
    expect(db.etals.length, 13);
    expect(db.produits.length, 74);
    expect(nb(Role.client), 5);
    expect(nb(Role.livreur), 6);
    expect(nb(Role.commercant), 9);
  });

  test('Aucun identifiant ni numéro de téléphone en double', () {
    List<String> doublons(Iterable<String> valeurs) {
      final vus = <String>{};
      return [for (final v in valeurs) if (!vus.add(v)) v];
    }

    expect(doublons(db.utilisateurs.map((u) => u.id)), isEmpty);
    expect(doublons(db.utilisateurs.map((u) => u.telephone)), isEmpty);
    expect(doublons(db.etals.map((e) => e.id)), isEmpty);
    expect(doublons(db.produits.map((p) => p.id)), isEmpty);
    expect(doublons(db.commandes.map((c) => c.numero)), isEmpty);
  });

  test('Chaque produit appartient à un étal existant', () {
    final idsEtals = db.etals.map((e) => e.id).toSet();
    for (final p in db.produits) {
      expect(idsEtals, contains(p.etalId), reason: p.nom);
    }
  });

  test('Chaque étal a au moins 3 produits', () {
    for (final e in db.etals) {
      expect(db.produits.where((p) => p.etalId == e.id).length, greaterThanOrEqualTo(3), reason: e.nom);
    }
  });

  test('Chaque commune pilote a au moins 2 étals et un livreur', () {
    for (final commune in Commune.values.where((c) => c.pilote)) {
      expect(db.etals.where((e) => e.commune == commune).length, greaterThanOrEqualTo(2),
          reason: commune.libelle);
      expect(db.utilisateurs.any((u) => u.role == Role.livreur && u.commune == commune), isTrue,
          reason: commune.libelle);
    }
  });

  test('Les commerçants des nouveaux étals ont un compte relié à leur étal', () {
    for (final e in db.etals.where((e) => int.parse(e.id.substring(2)) >= 6)) {
      final compte = db.utilisateurs.where((u) => u.etalId == e.id).single;
      expect(compte.role, Role.commercant);
      expect(compte.telephone, e.telephone);
    }
  });

  test('Les numéros de téléphone sont valides (10 chiffres, 01/05/07)', () {
    for (final u in db.utilisateurs) {
      expect(RegExp(r'^(01|05|07)\d{8}$').hasMatch(u.telephone), isTrue, reason: u.nom);
    }
  });
}
