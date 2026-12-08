// =====================================================================
// providers.dart : POINT DE BRANCHEMENT DES DONNÉES
// =====================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/enums.dart';
import 'firebase_commande_repository.dart';
import 'firebase_auth_repository.dart';
import 'firebase_etal_repository.dart';
import 'firebase_produit_repository.dart';
import 'repositories_mixtes.dart';

import '../local/etat_reseau.dart';
import '../local/litige_repository_stocke.dart';
import '../local/repositories_en_cache.dart';
import '../local/stockage_local.dart';

import '../mock/mock_data.dart';
import '../mock/mock_repositories.dart';
import '../mock/mock_suivi_repository.dart';

import '../../features/auth/session_provider.dart';

import 'auth_repository.dart';
import 'commande_repository.dart';
import 'etal_repository.dart';
import 'firebase_litige_repository.dart';
import 'litige_repository.dart';
import 'litige_repository_mixte.dart';
import 'produit_repository.dart';
import 'suivi_repository.dart';

final mockDatabaseProvider = Provider<MockDatabase>(
  (ref) => MockDatabase(),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => FirebaseAuthRepository(),
);

final stockageLocalProvider = Provider<StockageLocal>(
  (ref) => StockageMemoire(),
);

SignalerReseau _signalerReseau(Ref ref) =>
    ({required bool horsLigne, DateTime? donneesDu}) {
      final etat = ref.read(etatReseauProvider.notifier);
      horsLigne ? etat.horsLigne(donneesDu) : etat.enLigne();
    };

/// Étals : vrais étals Firebase + étals de test, pour TOUT LE MONDE.
/// (voir repositories_mixtes.dart ; `afficherEtalsDemo = false` pour
/// masquer les étals de test en production)
final etalReseauProvider = Provider<EtalRepository>(
  (ref) => EtalRepositoryMixte(
    FirebaseEtalRepository(),
    MockEtalRepository(ref.watch(mockDatabaseProvider)),
  ),
);

final etalRepositoryProvider = Provider<EtalRepository>(
  (ref) => EtalRepositoryEnCache(
    ref.watch(etalReseauProvider),
    ref.watch(stockageLocalProvider),
    _signalerReseau(ref),
  ),
);

/// Produits : Firebase pour les vrais étals, démo pour les étals de test.
final produitReseauProvider = Provider<ProduitRepository>(
  (ref) => ProduitRepositoryMixte(
    FirebaseProduitRepository(),
    MockProduitRepository(ref.watch(mockDatabaseProvider)),
  ),
);

final produitRepositoryProvider = Provider<ProduitRepository>(
  (ref) => ProduitRepositoryEnCache(
    ref.watch(produitReseauProvider),
    ref.watch(stockageLocalProvider),
    _signalerReseau(ref),
  ),
);

final commandeRepositoryProvider = Provider<CommandeRepository>((ref) {
  final utilisateur = ref.watch(sessionProvider);

  if (utilisateur != null &&
      (utilisateur.role == Role.client ||
          utilisateur.role == Role.commercant ||
          utilisateur.role == Role.livreur)) {
    // Vrais étals → Firestore ; étals de test → démo.
    return CommandeRepositoryMixte(
      FirebaseCommandeRepository(),
      MockCommandeRepository(ref.watch(mockDatabaseProvider)),
    );
  }

  return MockCommandeRepository(ref.watch(mockDatabaseProvider));
});

final suiviRepositoryProvider = Provider<SuiviRepository>(
  (ref) => MockSuiviRepository(ref.watch(mockDatabaseProvider)),
);

/// Réclamations conservées sur l'appareil (Hive / IndexedDB).
final litigeLocalProvider = Provider<LitigeRepositoryStocke>(
  (ref) => LitigeRepositoryStocke(
    ref.watch(mockDatabaseProvider),
    ref.watch(stockageLocalProvider),
  ),
);

/// Réclamations : Firestore pour les vrais étals, stockage local pour
/// les étals de démonstration. Chaque commerçant ne voit que les
/// réclamations de SON étal.
final litigeRepositoryProvider = Provider<LitigeRepository>(
  (ref) => LitigeRepositoryMixte(
    FirebaseLitigeRepository(),
    ref.watch(litigeLocalProvider),
  ),
);
