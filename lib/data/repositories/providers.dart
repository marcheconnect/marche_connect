// =====================================================================
//  providers.dart : POINT DE BRANCHEMENT DES DONNÉES
//
//  Toutes les données viennent de Firebase (Firestore / Auth) :
//  plus aucune donnée de démonstration dans l'application.
//  Les listes utiles (commandes, missions, positions) sont servies par
//  des flux temps réel.
// =====================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../local/etat_reseau.dart';
import '../local/litige_repository_stocke.dart';
import '../local/repositories_en_cache.dart';
import '../local/stockage_local.dart';

import 'auth_repository.dart';
import 'commande_repository.dart';
import 'etal_repository.dart';
import 'firebase_auth_repository.dart';
import 'firebase_commande_repository.dart';
import 'firebase_etal_repository.dart';
import 'firebase_litige_repository.dart';
import 'firebase_produit_repository.dart';
import 'firebase_suivi_repository.dart';
import 'litige_repository.dart';
import 'litige_repository_mixte.dart';
import 'produit_repository.dart';
import 'suivi_repository.dart';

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

/// Catalogue : Firestore (cache local conservé pour le mode hors ligne).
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

/// Commandes : Firestore uniquement (temps réel via les flux).
final commandeRepositoryProvider = Provider<CommandeRepository>(
  (ref) => FirebaseCommandeRepository(),
);

/// Position du livreur pendant la livraison (temps réel).
final suiviRepositoryProvider = Provider<SuiviRepository>(
  (ref) => FirebaseSuiviRepository(),
);

/// Réclamations conservées sur l'appareil en secours (Hive / IndexedDB).
final litigeLocalProvider = Provider<LitigeRepositoryStocke>(
  (ref) => LitigeRepositoryStocke(ref.watch(stockageLocalProvider)),
);

/// Réclamations : Firestore, avec une copie locale si le réseau manque.
final litigeRepositoryProvider = Provider<LitigeRepository>(
  (ref) => LitigeRepositoryMixte(
    FirebaseLitigeRepository(),
    ref.watch(litigeLocalProvider),
  ),
);
