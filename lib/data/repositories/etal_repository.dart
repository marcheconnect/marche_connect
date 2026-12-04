
import '../models/models.dart';

abstract interface class EtalRepository {
  Future<List<Etal>> listerEtals({
    Commune? commune,
    CategorieProduit? categorie,
    String? recherche,
    Rayon? rayon,
    bool soldesSeulement = false,
  });

  Future<Etal?> trouverEtal(String id);

  /// Crée un nouvel étal pour un commerçant.
  Future<Etal> creerEtal(Etal etal);

  /// Modifie les informations principales de l'étal.
  Future<Etal> modifierInformations({
    required String etalId,
    required String nom,
    required String marche,
    required Commune commune,
    required String emplacement,
  });

  /// Modifie les informations des soldes.
  Future<Etal> modifierSolde(
    String etalId, {
    required bool enSolde,
    int? remise,
  });

  /// Ouvre ou ferme l'étal.
  Future<Etal> modifierOuverture(
    String etalId, {
    required bool ouvert,
  });

  /// Ajoute une catégorie à l'étal.
  Future<Etal> ajouterCategorie(
    String etalId,
    CategorieProduit categorie,
  );
}
