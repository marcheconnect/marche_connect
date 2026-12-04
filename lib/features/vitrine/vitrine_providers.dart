// =====================================================================
//  vitrine_providers.dart : les DONNÉES des écrans de la vitrine
//
//  Deux sortes de providers :
//
//  1. NotifierProvider  → un état que l'écran MODIFIE (les filtres).
//  2. FutureProvider    → des données CHARGÉES (liste d'étals, produits).
//     Il donne un AsyncValue, qui vaut à tout moment :
//       - loading (chargement)  → Chargement()
//       - error   (échec)       → MessageErreur(onReessayer)
//       - data    (résultat)    → la liste
//
//  `.family` : un provider « à paramètre ». etalProvider('e-1') et
//  etalProvider('e-2') sont deux chargements distincts.
//  `.autoDispose` : les données sont libérées quand plus aucun écran
//  ne les affiche (économie de mémoire).
// =====================================================================

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/models.dart';
import '../../data/repositories/providers.dart';
import '../auth/session_provider.dart';

// ---------------------------------------------------------------------
//  FILTRES de la liste des étals
// ---------------------------------------------------------------------

class FiltresEtals {
  const FiltresEtals({
    this.commune,
    this.rayon = Rayon.alimentation,
    this.categorie,
    this.recherche = '',
    this.soldes = false,
  });

  final Commune? commune; // null = toutes les communes

  /// Grand rayon choisi : TOUJOURS un rayon sélectionné (Alimentation au départ).
  final Rayon rayon;

  /// Catégorie à l'intérieur du rayon (null = « Tout le rayon »).
  final CategorieProduit? categorie;

  final String recherche;

  /// Vrai = on ne montre que les boutiques en solde.
  final bool soldes;

  /// Vrai si l'utilisateur a changé quelque chose par rapport au départ.
  bool get actifs =>
      commune != null ||
      rayon != Rayon.alimentation ||
      categorie != null ||
      recherche.isNotEmpty ||
      soldes;
}

class FiltresEtalsNotifier extends Notifier<FiltresEtals> {
  @override
  FiltresEtals build() {
    // Au départ : TOUTES les communes (un étal créé dans une autre commune
    // que celle du client doit rester visible). Les étals de la commune du
    // client sont simplement placés en premier (voir etalsFiltresProvider).
    // ref.watch : les filtres repartent de zéro à chaque connexion.
    ref.watch(
      sessionProvider.select((u) => u?.role == Role.client ? u?.commune : null),
    );
    return const FiltresEtals();
  }

  /// Commune du client connecté (repérée par 🏠 dans la liste), sinon null.
  Commune? get communeDuClient {
    final u = ref.read(sessionProvider);
    return u?.role == Role.client ? u?.commune : null;
  }

  void choisirCommune(Commune? commune) => state = FiltresEtals(
    commune: commune == state.commune ? null : commune,
    rayon: state.rayon,
    categorie: state.categorie,
    recherche: state.recherche,
    soldes: state.soldes,
  );

  /// Choisir un rayon remet la catégorie à « Tout le rayon » et arrête le
  /// filtre « Soldes ».
  void choisirRayon(Rayon rayon) => state = FiltresEtals(
    commune: state.commune,
    rayon: rayon,
    recherche: state.recherche,
  );

  void choisirCategorie(CategorieProduit? categorie) => state = FiltresEtals(
    commune: state.commune,
    rayon: state.rayon,
    categorie: categorie == state.categorie ? null : categorie,
    recherche: state.recherche,
    soldes: state.soldes,
  );

  void basculerSoldes() => state = FiltresEtals(
    commune: state.commune,
    rayon: state.rayon,
    recherche: state.recherche,
    soldes: !state.soldes,
  );

  void rechercher(String texte) => state = FiltresEtals(
    commune: state.commune,
    rayon: state.rayon,
    categorie: state.categorie,
    recherche: texte.trim(),
    soldes: state.soldes,
  );

  /// Remet les filtres de départ (rayon Alimentation, rien d'autre).
  void effacer() => state = const FiltresEtals();
}

final filtresEtalsProvider =
    NotifierProvider<FiltresEtalsNotifier, FiltresEtals>(
      FiltresEtalsNotifier.new,
    );

/// Liste des étals selon les filtres.
/// Quand on TAPE une recherche (ou qu'on affiche les soldes), on cherche dans
/// TOUS les rayons : on ne veut pas rater « Pagnes » parce que « Alimentation »
/// est sélectionné.
final etalsFiltresProvider = FutureProvider.autoDispose<List<Etal>>((
  ref,
) async {
  final filtres = ref.watch(filtresEtalsProvider);
  final partout = filtres.recherche.isNotEmpty || filtres.soldes;
  final etals = await ref
      .watch(etalRepositoryProvider)
      .listerEtals(
        commune: filtres.commune,
        rayon: partout ? null : filtres.rayon,
        categorie: partout ? null : filtres.categorie,
        recherche: filtres.recherche,
        soldesSeulement: filtres.soldes,
      );

  // Client connecté : les étals de SA commune d'abord (🏠), puis les autres.
  // Tri stable : l'ordre d'origine (mis en avant d'abord) est conservé.
  final maCommune = ref
      .read(filtresEtalsProvider.notifier)
      .communeDuClient;
  if (maCommune == null || filtres.commune != null) return etals;
  return [
    ...etals.where((e) => e.commune == maCommune),
    ...etals.where((e) => e.commune != maCommune),
  ];
});

final etalProvider = FutureProvider.autoDispose.family<Etal?, String>((
  ref,
  id,
) {
  return ref.watch(etalRepositoryProvider).trouverEtal(id);
});

/// Produits visibles par le client (épuisés masqués, MAR-01).
final produitsEtalProvider = FutureProvider.autoDispose
    .family<List<Produit>, String>((ref, etalId) {
      return ref.watch(produitRepositoryProvider).listerProduits(etalId);
    });
