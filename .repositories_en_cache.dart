
// =====================================================================
//  repositories_en_cache.dart : le CATALOGUE HORS LIGNE (UX-03)
// =====================================================================

import 'dart:convert';

import '../models/models.dart';
import '../repositories/etal_repository.dart';
import '../repositories/produit_repository.dart';
import 'stockage_local.dart';

typedef SignalerReseau = void Function({
  required bool horsLigne,
  DateTime? donneesDu,
});

// ---------------------------------------------------------------------
//  CACHE COMMUN
// ---------------------------------------------------------------------
class _Cache {
  _Cache(this._stockage);

  final StockageLocal _stockage;

  Future<void> enregistrer(
    String cle,
    List<Map<String, dynamic>> elements,
  ) {
    return _stockage.ecrire(
      cle,
      jsonEncode({
        'date': DateTime.now().toIso8601String(),
        'elements': elements,
      }),
    );
  }

  (DateTime, List<Map<String, dynamic>>)? relire(String cle) {
    final texte = _stockage.lire(cle);
    if (texte == null) return null;

    final json = jsonDecode(texte) as Map<String, dynamic>;

    return (
      DateTime.parse(json['date'] as String),
      (json['elements'] as List).cast<Map<String, dynamic>>(),
    );
  }
}

// =====================================================================
//  ÉTALS
// =====================================================================
class EtalRepositoryEnCache implements EtalRepository {
  EtalRepositoryEnCache(this._reseau, StockageLocal stockage, this._signaler)
      : _cache = _Cache(stockage);

  static const _cle = 'cache_etals';

  final EtalRepository _reseau;
  final _Cache _cache;
  final SignalerReseau _signaler;

  @override
  Future<List<Etal>> listerEtals({
    Commune? commune,
    CategorieProduit? categorie,
    String? recherche,
    Rayon? rayon,
    bool soldesSeulement = false,
  }) async {
    var reseauCoupe = false;

    try {
      final tous = await _reseau.listerEtals();

      await _cache.enregistrer(
        _cle,
        [for (final e in tous) e.toJson()],
      );

      _signaler(horsLigne: false);
    } catch (_) {
      reseauCoupe = true;
    }

    final copie = _cache.relire(_cle);

    if (copie == null) {
      throw StateError('Hors ligne et aucun catalogue enregistré.');
    }

    final (date, elements) = copie;

    if (reseauCoupe) {
      _signaler(horsLigne: true, donneesDu: date);
    }

    final texte = recherche?.trim().toLowerCase() ?? '';

    final etals = elements.map(Etal.fromJson).where((e) {
      if (commune != null && e.commune != commune) return false;

      if (categorie != null && !e.categories.contains(categorie)) {
        return false;
      }

      if (rayon != null && !e.categories.any((c) => c.rayon == rayon)) {
        return false;
      }

      if (soldesSeulement && !e.enSolde) return false;

      if (texte.isNotEmpty &&
          !e.nom.toLowerCase().contains(texte) &&
          !e.nomCommercant.toLowerCase().contains(texte) &&
          !e.marche.toLowerCase().contains(texte)) {
        return false;
      }

      return true;
    }).toList();

    return etals;
  }

  @override
  Future<Etal?> trouverEtal(String id) async {
    try {
      final etal = await _reseau.trouverEtal(id);
      _signaler(horsLigne: false);
      return etal;
    } catch (_) {
      final copie = _cache.relire(_cle);

      if (copie == null) rethrow;

      _signaler(horsLigne: true, donneesDu: copie.$1);

      return copie.$2
          .map(Etal.fromJson)
          .where((e) => e.id == id)
          .firstOrNull;
    }
  }

  /// Crée un étal dans le repository réseau.
  /// Actualise également le catalogue local s'il existe déjà.
  @override
  Future<Etal> creerEtal(Etal etal) async {
    final nouvelEtal = await _reseau.creerEtal(etal);

    try {
      final copie = _cache.relire(_cle);

      if (copie != null) {
        final elements = copie.$2
            .where((e) => e['id'] != nouvelEtal.id)
            .toList();

        elements.add(nouvelEtal.toJson());

        await _cache.enregistrer(_cle, elements);
      }
    } catch (_) {
      // Une erreur de cache ne doit pas annuler la création de l'étal.
    }

    _signaler(horsLigne: false);

    return nouvelEtal;
  }

  /// Modifie les informations principales de l'étal.
  /// Actualise également le catalogue local s'il existe déjà.
  @override
  Future<Etal> modifierInformations({
    required String etalId,
    required String nom,
    required String marche,
    required Commune commune,
    required String emplacement,
  }) async {
    final etal = await _reseau.modifierInformations(
      etalId: etalId,
      nom: nom,
      marche: marche,
      commune: commune,
      emplacement: emplacement,
    );

    try {
      final copie = _cache.relire(_cle);

      if (copie != null) {
        final elements = copie.$2
            .where((e) => e['id'] != etalId)
            .toList();

        elements.add(etal.toJson());

        await _cache.enregistrer(_cle, elements);
      }
    } catch (_) {
      // Une erreur de cache ne doit pas annuler la modification réseau.
    }

    _signaler(horsLigne: false);

    return etal;
  }

  @override
  Future<Etal> modifierSolde(
    String etalId, {
    required bool enSolde,
    int? remise,
  }) =>
      _reseau.modifierSolde(
        etalId,
        enSolde: enSolde,
        remise: remise,
      );

  @override
  Future<Etal> ajouterCategorie(
    String etalId,
    CategorieProduit categorie,
  ) =>
      _reseau.ajouterCategorie(etalId, categorie);

  @override
  Future<Etal> modifierOuverture(
    String etalId, {
    required bool ouvert,
  }) =>
      _reseau.modifierOuverture(
        etalId,
        ouvert: ouvert,
      );
}

// =====================================================================
//  PRODUITS
// =====================================================================
class ProduitRepositoryEnCache implements ProduitRepository {
  ProduitRepositoryEnCache(
    this._reseau,
    StockageLocal stockage,
    this._signaler,
  ) : _cache = _Cache(stockage);

  final ProduitRepository _reseau;
  final _Cache _cache;
  final SignalerReseau _signaler;

  static String _cle(String etalId) => 'cache_produits_$etalId';

  @override
  Future<List<Produit>> listerProduits(
    String etalId, {
    bool inclureEpuises = false,
  }) async {
    try {
      final tous = await _reseau.listerProduits(
        etalId,
        inclureEpuises: true,
      );

      await _cache.enregistrer(
        _cle(etalId),
        [for (final p in tous) p.toJson()],
      );

      _signaler(horsLigne: false);

      return tous
          .where((p) => inclureEpuises || p.visibleParClient)
          .toList();
    } catch (_) {
      final copie = _cache.relire(_cle(etalId));

      if (copie == null) rethrow;

      _signaler(horsLigne: true, donneesDu: copie.$1);

      return copie.$2
          .map(Produit.fromJson)
          .where((p) => inclureEpuises || p.visibleParClient)
          .toList();
    }
  }

  @override
  Future<Produit?> trouverProduit(String id) =>
      _reseau.trouverProduit(id);

  @override
  Future<Produit> basculerDisponibilite(String produitId) =>
      _reseau.basculerDisponibilite(produitId);

  @override
  Future<Produit> changerPrix(String produitId, int nouveauPrix) =>
      _reseau.changerPrix(produitId, nouveauPrix);

  @override
  Future<Produit> ajouterProduit({
    required String etalId,
    required String nom,
    required int prix,
    required UniteVente unite,
    required CategorieProduit categorie,
    String? description,
    String? photoUrl,
  }) =>
      _reseau.ajouterProduit(
        etalId: etalId,
        nom: nom,
        prix: prix,
        unite: unite,
        categorie: categorie,
        description: description,
        photoUrl: photoUrl,
      );
}
