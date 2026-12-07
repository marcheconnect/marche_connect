// =====================================================================
//  rayons_soldes_test.dart : rayons du marché, prix barré, boutique en solde
// =====================================================================

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:marche_connect/data/mock/mock_data.dart';
import 'package:marche_connect/data/mock/mock_repositories.dart';
import 'package:marche_connect/features/vitrine/vitrine_providers.dart';
import 'package:marche_connect/data/models/models.dart';

import 'helpers.dart';

void main() {
  test('Chaque catégorie appartient à UN seul rayon', () {
    for (final c in CategorieProduit.values) {
      final rayons = Rayon.values.where((r) => r.categories.contains(c));
      expect(rayons.length, 1, reason: c.libelle);
      expect(c.rayon, rayons.single);
    }
  });

  test('Promotion : baisser le prix garde l\'ancien prix (barré), le relever l\'efface', () {
    final db = MockDatabase();
    final p = db.produits.firstWhere((p) => p.prix >= 400 && p.prixAvant == null);

    final moinsCher = p.changerPrix(p.prix - 100);
    expect(moinsCher.enPromotion, isTrue);
    expect(moinsCher.prixAvant, p.prix);
    expect(moinsCher.remisePourcent, greaterThan(0));

    final plusCher = moinsCher.changerPrix(p.prix + 100);
    expect(plusCher.enPromotion, isFalse);
    expect(plusCher.prixAvant, isNull);
  });

  test('Le prix barré survit à la sauvegarde (JSON)', () {
    final db = MockDatabase();
    final p = db.produits.firstWhere((p) => p.prixAvant != null);
    final relu = Produit.fromJson(p.toJson());
    expect(relu.prixAvant, p.prixAvant);
    expect(relu.enPromotion, isTrue);
  });

  test('Filtre par rayon et par soldes', () async {
    final db = MockDatabase();
    final repo = MockEtalRepository(db, latence: Duration.zero);

    final mode = (await repo.listerEtals(rayon: Rayon.mode)).map((e) => e.nom);
    expect(mode, containsAll(['Pagnes Akissi', 'Mode Aïcha']));
    expect(mode, isNot(contains('Étal de Mariam')));

    final divers = (await repo.listerEtals(rayon: Rayon.divers)).map((e) => e.nom);
    expect(divers, ['Divers Ibrahim']);

    final soldes = await repo.listerEtals(soldesSeulement: true);
    expect(soldes.every((e) => e.enSolde), isTrue);
    expect(soldes.map((e) => e.nom), containsAll(['Pagnes Akissi', 'Mode Aïcha']));
  });

  test('Le commerçant lance puis arrête les soldes de sa boutique', () async {
    final db = MockDatabase();
    final repo = MockEtalRepository(db, latence: Duration.zero);

    final enSolde = await repo.modifierSolde('e-1', enSolde: true, remise: 30);
    expect(enSolde.libelleSolde, 'SOLDES −30 %');
    expect((await repo.trouverEtal('e-1'))!.enSolde, isTrue);

    final fini = await repo.modifierSolde('e-1', enSolde: false);
    expect(fini.libelleSolde, isNull);
    expect(fini.remiseSolde, isNull);
  });

  test('Le commerçant ferme puis rouvre son étal', () async {
    final db = MockDatabase();
    final repo = MockEtalRepository(db, latence: Duration.zero);

    expect((await repo.modifierOuverture('e-1', ouvert: false)).ouvert, isFalse);
    expect((await repo.trouverEtal('e-1'))!.ouvert, isFalse);
    expect((await repo.modifierOuverture('e-1', ouvert: true)).ouvert, isTrue);
  });

  test('Un article d\'un nouveau type range l\'étal dans le bon rayon', () async {
    final db = MockDatabase();
    final repo = MockEtalRepository(db, latence: Duration.zero);

    expect((await repo.listerEtals(rayon: Rayon.mode)).any((e) => e.id == 'e-1'), isFalse);
    await repo.ajouterCategorie('e-1', CategorieProduit.vetements);
    expect((await repo.listerEtals(rayon: Rayon.mode)).any((e) => e.id == 'e-1'), isTrue);
  });

  testWidgets('Accueil : « Alimentation » est choisi au départ, puis on change de rayon', (tester) async {
    final c = conteneurDeTest();
    await lancerApp(tester, c);

    expect(c.read(filtresEtalsProvider).rayon, Rayon.alimentation);

    await choisirRayon(tester, 'Mode');
    expect(c.read(filtresEtalsProvider).rayon, Rayon.mode);
    await tester.scrollUntilVisible(find.text('Mode Aïcha'), 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('Mode Aïcha'), findsOneWidget);
    // La boutique en solde l'annonce sur sa carte.
    expect(find.text('SOLDES −30 %'), findsOneWidget);
  });
}
