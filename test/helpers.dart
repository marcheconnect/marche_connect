import 'package:marche_connect/features/commercant/selecteur_photo.dart';
import 'package:marche_connect/core/widgets/champ_commune.dart';
// =====================================================================
//  helpers.dart : outils partagés par les tests
//
//  conteneurDeTest() : un conteneur Riverpod avec une base de démo
//  neuve et des repositories SANS latence (tests rapides).
// =====================================================================

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// Riverpod 3 range le type « Override » dans misc.dart.
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import 'package:marche_connect/data/local/stockage_local.dart';
import 'package:marche_connect/data/repositories/providers.dart';
import 'package:marche_connect/features/legal/consentement_provider.dart';
import 'package:marche_connect/main.dart';

import 'support/mock/mock_data.dart';
import 'support/mock/mock_repositories.dart';
import 'support/mock/mock_suivi_repository.dart';

/// Accès direct à la base de test (remplacé dans conteneurDeTest).
final mockDatabaseProvider = Provider<MockDatabase>(
  (ref) => throw UnimplementedError('À remplacer par conteneurDeTest().'),
);

/// `autres` : remplacements supplémentaires propres à un test
/// (ex. une fausse source GPS).
/// `avecBandeauCookies` : faux par défaut → le choix « Essentiels
/// uniquement » est déjà enregistré, le bandeau ne gêne pas les tests.
ProviderContainer conteneurDeTest({List<Override> autres = const [], bool avecBandeauCookies = false}) {
  final db = MockDatabase();
  final stockage = StockageMemoire();
  if (!avecBandeauCookies) {
    stockage.ecrire(
      cleConsentement,
      jsonEncode({'choix': ChoixConsentement.essentielsSeulement.name, 'version': versionConsentement}),
    );
  }
  final container = ProviderContainer(overrides: [
    ...autres,
    // Pas de caméra ni de galerie en test : une mini-photo (1 pixel) est « prise ».
    selecteurPhotoProvider.overrideWithValue(
      (BuildContext context, {required bool camera}) async => photoDeTest,
    ),
    stockageLocalProvider.overrideWithValue(stockage),
    mockDatabaseProvider.overrideWithValue(db),
    authRepositoryProvider.overrideWithValue(MockAuthRepository(db, latence: Duration.zero)),
    // On remplace la partie « réseau » : le cache hors ligne reste actif.
    etalReseauProvider.overrideWithValue(MockEtalRepository(db, latence: Duration.zero)),
    produitReseauProvider.overrideWithValue(MockProduitRepository(db, latence: Duration.zero)),
    commandeRepositoryProvider.overrideWithValue(MockCommandeRepository(db, latence: Duration.zero)),
    litigeRepositoryProvider.overrideWithValue(MockLitigeRepository(db, latence: Duration.zero)),
    suiviRepositoryProvider.overrideWithValue(MockSuiviRepository(db, latence: Duration.zero)),
  ]);
  addTearDown(container.dispose);
  return container;
}

/// Lance l'application complète avec ce conteneur, sur un écran de
/// téléphone (400 × 900) plutôt que la fenêtre de test par défaut (800 × 600).
Future<void> lancerApp(WidgetTester tester, ProviderContainer c, {Size taille = const Size(400, 900)}) async {
  tester.view.physicalSize = taille;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // Le décor du fond et l'écran de lancement bouclent sans fin : en test,
  // on demande « mouvement réduit » (comme un téléphone qui économise la
  // batterie) pour que pumpAndSettle puisse se terminer.
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  await tester.pumpWidget(UncontrolledProviderScope(container: c, child: const MarcheConnectApp()));
  await tester.pumpAndSettle();
}


/// Une photo de 1 pixel (texte base64), utilisée à la place de la caméra.
const photoDeTest =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';

/// Touche la tuile d'un rayon (« Mode », « Beauté », « Soldes »…) sur l'accueil.
Future<void> choisirRayon(WidgetTester tester, String libelle) async {
  final tuile = find.text(libelle).first;
  await tester.ensureVisible(tuile);
  await tester.pumpAndSettle();
  await tester.tap(tuile);
  await tester.pumpAndSettle();
}

/// Ouvre la liste déroulante des communes et choisit [libelle]
/// (« Treichville », « Toutes les communes »…).
Future<void> choisirCommune(WidgetTester tester, String libelle) async {
  final champ = find.byType(ChampCommune).first;
  await tester.ensureVisible(champ);
  await tester.pumpAndSettle();
  await tester.tap(champ);
  await tester.pumpAndSettle();
  // .last : l'élément du menu ouvert (le champ fermé contient aussi le texte).
  await tester.tap(find.text(libelle).last);
  await tester.pumpAndSettle();
}
