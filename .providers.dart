// =====================================================================
// providers.dart : POINT DE BRANCHEMENT DES DONNÉES
// =====================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/enums.dart';
import 'firebase_commande_repository.dart';
import 'firebase_auth_repository.dart';
import 'firebase_etal_repository.dart';
import 'firebase_produit_repository.dart';

import '../local/etat_reseau.dart';
import '../local/repositories_en_cache.dart';
import '../local/stockage_local.dart';

import '../mock/mock_admin_repositories.dart';
import '../mock/mock_data.dart';
import '../mock/mock_repositories.dart';
import '../mock/mock_suivi_repository.dart';

import '../../features/auth/session_provider.dart';

import 'admin_repository.dart';
import 'auth_repository.dart';
import 'commande_repository.dart';
import 'etal_repository.dart';
import 'litige_repository.dart';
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

/// Étals : Firebase pour TOUT LE MONDE (visiteurs, clients, livreurs,
/// commerçants). Avant, seuls les commerçants lisaient Firebase : un étal
/// créé par un commerçant restait invisible dans la liste des clients,
/// qui voyaient encore les étals de démonstration.
final etalReseauProvider = Provider<EtalRepository>(
  (ref) => FirebaseEtalRepository(),
);

final etalRepositoryProvider = Provider<EtalRepository>(
  (ref) => EtalRepositoryEnCache(
    ref.watch(etalReseauProvider),
    ref.watch(stockageLocalProvider),
    _signalerReseau(ref),
  ),
);

/// Produits : Firebase pour tout le monde (même raison que les étals).
final produitReseauProvider = Provider<ProduitRepository>(
  (ref) => FirebaseProduitRepository(),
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
    return FirebaseCommandeRepository();
  }

  return MockCommandeRepository(ref.watch(mockDatabaseProvider));
});

final suiviRepositoryProvider = Provider<SuiviRepository>(
  (ref) => MockSuiviRepository(ref.watch(mockDatabaseProvider)),
);

final litigeRepositoryProvider = Provider<LitigeRepository>(
  (ref) => MockLitigeRepository(ref.watch(mockDatabaseProvider)),
);

final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => MockAdminRepository(ref.watch(mockDatabaseProvider)),
);
