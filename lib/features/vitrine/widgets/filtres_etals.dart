// =====================================================================
//  filtres_etals.dart : barre de recherche + puces de filtre
//
//   ┌ 🔍 Rechercher un étal, un marché… ┐
//   ┌ 📍 Commune : Cocody 🏠                 ▾ ┐   ← liste déroulante
//   [🥬 Légumes] [🍎 Fruits] [🍽 Plats cuisinés] …     ← défile →
// =====================================================================

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/utils/icones.dart';
import '../../../core/widgets/champ_commune.dart';
import '../../../data/models/models.dart';
import '../vitrine_providers.dart';

class FiltresEtalsBarre extends ConsumerStatefulWidget {
  const FiltresEtalsBarre({super.key});

  @override
  ConsumerState<FiltresEtalsBarre> createState() => _FiltresEtalsBarreState();
}

class _FiltresEtalsBarreState extends ConsumerState<FiltresEtalsBarre> {
  final _recherche = TextEditingController();

  /// « Anti-rebond » (debounce) : on attend 400 ms sans frappe avant de
  /// lancer la recherche. Sans ça, « tomate » ferait 6 appels réseau.
  Timer? _antiRebond;

  @override
  void dispose() {
    _antiRebond?.cancel();
    _recherche.dispose();
    super.dispose();
  }

  void _surSaisie(String texte) {
    _antiRebond?.cancel();
    _antiRebond = Timer(const Duration(milliseconds: 400), () {
      ref.read(filtresEtalsProvider.notifier).rechercher(texte);
    });
    setState(() {}); // pour afficher/masquer la croix d'effacement
  }

  @override
  Widget build(BuildContext context) {
    final filtres = ref.watch(filtresEtalsProvider);
    final actions = ref.read(filtresEtalsProvider.notifier);

    // Si les filtres sont effacés ailleurs (« Effacer les filtres »),
    // on vide aussi le champ texte.
    if (filtres.recherche.isEmpty &&
        _recherche.text.isNotEmpty &&
        _antiRebond?.isActive != true) {
      _recherche.clear();
    }

    final enRecherche = filtres.recherche.isNotEmpty;
    // Catégories du rayon choisi (« Autres » reste caché).
    final categories = [
      for (final c in filtres.rayon.categories)
        if (c != CategorieProduit.autres) c,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ---------- Recherche + commune ----------
        // Large (≥ 620) : côte à côte sur UNE ligne ; étroit : l'un sous l'autre.
        // 🏠 = la commune du client (choix par défaut).
        LayoutBuilder(
          builder: (context, box) {
            final recherche = TextField(
              controller: _recherche,
              onChanged: _surSaisie,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Rechercher un étal, un marché…',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _recherche.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Effacer la recherche',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _recherche.clear();
                          _surSaisie('');
                        },
                      ),
              ),
            );
            final commune = ChampCommune(
              valeur: filtres.commune,
              avecToutes: true,
              communeMaison: actions.communeDuClient,
              onChanged: actions.choisirCommune,
            );
            const marges = EdgeInsets.fromLTRB(
              AppSpacing.m,
              AppSpacing.m,
              AppSpacing.m,
              AppSpacing.xs,
            );
            if (box.maxWidth >= 620) {
              return Padding(
                padding: marges,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 3, child: recherche),
                    const SizedBox(width: AppSpacing.s),
                    Expanded(flex: 2, child: commune),
                  ],
                ),
              );
            }
            return Padding(
              padding: marges,
              child: Column(
                children: [
                  recherche,
                  const SizedBox(height: AppSpacing.s),
                  commune,
                ],
              ),
            );
          },
        ),

        // ---------- RAYONS : un rayon est TOUJOURS sélectionné ----------
        // (Alimentation au départ). Pendant une recherche par nom, on cherche
        // dans tous les rayons : aucun n'est alors surligné.
        _BarreRayons(
          rayon: enRecherche ? null : filtres.rayon,
          soldes: filtres.soldes,
          onRayon: actions.choisirRayon,
          onSoldes: actions.basculerSoldes,
        ),

        // ---------- Catégories du rayon choisi (avec icônes, UX-02) ----------
        // Cachées pour « Soldes », pendant une recherche, et pour un rayon
        // qui n'a qu'une catégorie (Beauté).
        AnimatedSize(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: (filtres.soldes || enRecherche || categories.length < 2)
                ? const SizedBox(key: ValueKey('aucune'), width: double.infinity)
                : _LignePuces(
                    key: ValueKey(filtres.rayon),
                    children: [
                      FilterChip(
                        avatar: const Icon(Icons.apps, size: 18),
                        label: const Text('Tout'),
                        selected: filtres.categorie == null,
                        showCheckmark: false,
                        onSelected: (_) => actions.choisirCategorie(null),
                      ),
                      for (final categorie in categories)
                        FilterChip(
                          avatar: Icon(iconeCategorie(categorie), size: 18),
                          label: Text(categorie.libelle),
                          selected: filtres.categorie == categorie,
                          showCheckmark: false,
                          onSelected: (_) => actions.choisirCategorie(categorie),
                        ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

/// Une ligne de puces qui défile horizontalement (pas de retour à la
/// ligne : on garde de la place pour la liste des étals).
class _LignePuces extends StatelessWidget {
  const _LignePuces({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.m,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        children: [
          for (final puce in children) ...[
            puce,
            const SizedBox(width: AppSpacing.s),
          ],
        ],
      ),
    );
  }
}

/// La rangée des grands rayons : Alimentation, Mode, Beauté, Maison, Soldes.
/// Téléphone : on la fait défiler ; grand écran : les tuiles se partagent la ligne.
class _BarreRayons extends StatelessWidget {
  const _BarreRayons({
    required this.rayon,
    required this.soldes,
    required this.onRayon,
    required this.onSoldes,
  });

  final Rayon? rayon; // null = aucun surligné (recherche en cours)
  final bool soldes;
  final ValueChanged<Rayon> onRayon;
  final VoidCallback onSoldes;

  @override
  Widget build(BuildContext context) {
    final tuiles = <Widget>[
      for (final r in Rayon.values)
        _TuileRayon(
          icone: iconeRayon(r),
          libelle: r.libelle,
          choisi: !soldes && rayon == r,
          onTap: () => onRayon(r),
        ),
      _TuileRayon(
        icone: Icons.local_offer_rounded,
        libelle: 'Soldes',
        choisi: soldes,
        onTap: onSoldes,
      ),
    ];

    return LayoutBuilder(
      builder: (context, box) {
        const marges = EdgeInsets.symmetric(
          horizontal: AppSpacing.m,
          vertical: AppSpacing.xs,
        );
        if (box.maxWidth >= 640) {
          return Padding(
            padding: marges,
            child: Row(
              children: [
                for (final (i, tuile) in tuiles.indexed) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.s),
                  Expanded(child: tuile),
                ],
              ],
            ),
          );
        }
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: marges,
          child: Row(
            children: [
              for (final tuile in tuiles)
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.s),
                  child: SizedBox(width: 108, child: tuile),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Une tuile de rayon : icône + nom. La tuile choisie s'anime (couleur, taille).
class _TuileRayon extends StatelessWidget {
  const _TuileRayon({
    required this.icone,
    required this.libelle,
    required this.choisi,
    required this.onTap,
  });

  final IconData icone;
  final String libelle;
  final bool choisi;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final couleur = choisi ? AppColors.primaireFonce : AppColors.texteSecondaire;
    final rayon = BorderRadius.circular(AppRadius.carte);

    return Semantics(
      button: true,
      selected: choisi,
      label: libelle,
      excludeSemantics: true,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: choisi ? AppColors.primaireClair : Colors.white,
          borderRadius: rayon,
          border: Border.all(
            color: choisi ? AppColors.primaireFonce : AppColors.bordure,
            width: choisi ? 1.6 : 1,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: rayon,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedScale(
                    scale: choisi ? 1.15 : 1,
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutBack,
                    child: Icon(icone, size: 26, color: couleur),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    libelle,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: couleur,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
