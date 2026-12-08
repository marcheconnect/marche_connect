// =====================================================================
//  liste_etals_screen.dart : ACCUEIL CLIENT — les étals du marché
//
//  Module « Vitrine et recherche » : recherche + filtres par commune
//  et catégorie. Consultable SANS compte (UX-01).
//
//   ┌ MARCHÉ_CONNECT                 [Se connecter] ┐
//   │ 🔍 Rechercher…                                │
//   │ [Toutes] [Cocody] [Abobo] …                   │
//   │ [Légumes] [Fruits] …                          │
//   │ 5 étals                                       │
//   │ ┌ Chez Tantie Awa ★ 4,8   [Mis en avant] ┐    │
//   │ ┌ Étal de Mariam ★ 4,6                  ┐    │
//   └───────────────────────────────────────────────┘
// =====================================================================

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/design/apparition.dart';
import '../../core/design/mise_en_page.dart';
import '../../core/design/remonter_en_haut.dart';
import '../../core/design/squelette.dart';
import '../../core/design/verre.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_sizes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../../data/repositories/providers.dart';
import '../auth/changer_profil.dart';
import '../auth/session_provider.dart';
import '../legal/lien_confidentialite.dart';
import 'vitrine_providers.dart';
import 'widgets/comment_ca_marche.dart';
import 'widgets/en_tete_accueil.dart';
import 'widgets/filtres_etals.dart';

class ListeEtalsScreen extends ConsumerWidget {
  const ListeEtalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final utilisateur = ref.watch(sessionProvider);
    // AsyncValue<List<Etal>> : chargement, erreur ou données.
    final etals = ref.watch(etalsFiltresProvider);
    final filtres = ref.watch(filtresEtalsProvider);
    final communeClient = ref
        .read(filtresEtalsProvider.notifier)
        .communeDuClient;

    // ADAPTATION AU GRAND ÉCRAN : contenu centré (1200 max) et cartes
    // sur 1, 2 ou 3 colonnes selon la largeur (voir core/design/mise_en_page.dart).
    final largeur = MediaQuery.sizeOf(context).width;
    final marge = Ecran.margeLaterale(largeur);
    final colonnes = Ecran.colonnes(largeur);

    return Scaffold(
      appBar: AppBar(
        // Logo de la marque dans la barre verte.
        title: const LogoMarcheConnect(surBarre: true),
        actions: [
          // Développement uniquement : simuler une coupure réseau.
          if (kDebugMode) const _BoutonCoupureReseau(),
          if (utilisateur == null)
            const _BoutonsVisiteur()
          else ...[
            const BoutonChangerProfil(),
            IconButton(
              tooltip: 'Se déconnecter (${utilisateur.nom})',
              icon: const Icon(Icons.logout),
              onPressed: () => ref.read(sessionProvider.notifier).deconnecter(),
            ),
          ],
        ],
      ),
      // Tout défile ensemble (CustomScrollView) : la recherche et les
      // filtres remontent avec la liste, la liste garde toute la place.
      // RefreshIndicator : tirer vers le bas pour recharger.
      body: AvecRemonterEnHaut(
        builder: (controleur) => RefreshIndicator(
        onRefresh: () => ref.refresh(etalsFiltresProvider.future),
        child: CustomScrollView(
          controller: controleur,
          // AlwaysScrollable : « tirer pour recharger » marche même si la
          // liste est courte.
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            _centre(
              marge,
              const SliverToBoxAdapter(child: BandeauHorsLigne()),
            ), // sans réseau (UX-03)
            // Panneau d'accueil, puis recherche et filtres dans un second panneau.
            _centre(
              marge,
              const SliverToBoxAdapter(child: Apparition(child: EnTeteAccueil())),
            ),
            // Visiteur : la promesse du service en 3 étapes.
            if (utilisateur == null)
              _centre(marge, const SliverToBoxAdapter(child: CommentCaMarche())),
            _centre(
              marge,
              const SliverToBoxAdapter(
                child: Apparition(
                  rang: 1,
                  child: Verre(
                    margin: EdgeInsets.fromLTRB(
                      AppSpacing.m,
                      AppSpacing.m,
                      AppSpacing.m,
                      0,
                    ),
                    padding: EdgeInsets.only(bottom: AppSpacing.s),
                    rayon: AppRadius.grand,
                    child: FiltresEtalsBarre(),
                  ),
                ),
              ),
            ),

            // .when : un affichage pour chacun des 3 états. Les états
            // « chargement / erreur / vide » remplissent l'espace restant.
            ...etals.when(
              // Chargement : de fausses cartes qui « respirent ».
              loading: () => [
                _centre(
                  marge,
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.m,
                        AppSpacing.m,
                        AppSpacing.m,
                        0,
                      ),
                      child: SqueletteCartes(colonnes: colonnes),
                    ),
                  ),
                ),
              ],
              error: (erreur, _) => [
                _centre(
                  marge,
                  SliverFillRemaining(
                    hasScrollBody: false,
                    // invalidate : oublie le résultat et relance le chargement.
                    child: MessageErreur(
                      onReessayer: () => ref.invalidate(etalsFiltresProvider),
                    ),
                  ),
                ),
              ],
              data: (liste) => liste.isEmpty
                  ? [
                      _centre(
                        marge,
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: EtatVide(
                            titre: 'Aucun étal trouvé',
                            message: 'Essayez une autre commune ou un autre mot.',
                            icone: Icons.search_off,
                            libelleAction: 'Effacer les filtres',
                            onAction: () =>
                                ref.read(filtresEtalsProvider.notifier).effacer(),
                          ),
                        ),
                      ),
                    ]
                  : [
                      // Titre de la section + compteur « 11 étals ».
                      _centre(
                        marge,
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.m,
                              AppSpacing.m,
                              AppSpacing.m,
                              0,
                            ),
                            child: _TitreSection(
                              compteur: Text(
                                _compteur(
                                  liste.length,
                                  filtres.commune,
                                  communeClient,
                                ),
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: AppColors.texteSecondaire),
                              ),
                            ),
                          ),
                        ),
                      ),
                      // Les cartes, rangées par lignes de 1, 2 ou 3 colonnes.
                      _centre(
                        marge,
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.m,
                            AppSpacing.s,
                            AppSpacing.m,
                            0,
                          ),
                          sliver: SliverList.separated(
                            itemCount: (liste.length + colonnes - 1) ~/ colonnes,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: AppSpacing.s),
                            itemBuilder: (context, ligne) =>
                                _ligneEtals(context, liste, ligne, colonnes),
                          ),
                        ),
                      ),
                      _centre(
                        marge,
                        const SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.all(AppSpacing.m),
                            child: LienConfidentialite(),
                          ),
                        ),
                      ),
                    ],
            ),
          ],
        ),
      ),
      ),
    );
  }
}

/// Centre un contenu sur grand écran : marge à gauche et à droite.
Widget _centre(double marge, Widget sliver) => SliverPadding(
  padding: EdgeInsets.symmetric(horizontal: marge),
  sliver: sliver,
);

/// Une ligne de cartes : 1 carte sur téléphone, 2 ou 3 côte à côte sur
/// grand écran (toutes de la même hauteur). La dernière ligne est complétée
/// par des cases vides pour que les cartes gardent la même largeur.
Widget _ligneEtals(
  BuildContext context,
  List<Etal> liste,
  int ligne,
  int colonnes,
) {
  final debut = ligne * colonnes;

  // Les cartes arrivent en cascade (les 6 premières décalées).
  Widget carte(int k) {
    final etal = liste[k];
    return Apparition(
      key: ValueKey(etal.id),
      rang: k > 6 ? 6 : k,
      child: CarteEtal(
        etal: etal,
        // push : la vitrine s'ouvre AU-DESSUS (bouton retour).
        onTap: () => context.push(Routes.etal(etal.id)),
      ),
    );
  }

  if (colonnes == 1) return carte(debut);
  return IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var j = 0; j < colonnes; j++) ...[
          if (j > 0) const SizedBox(width: AppSpacing.s),
          Expanded(
            child: debut + j < liste.length
                ? carte(debut + j)
                : const SizedBox.shrink(),
          ),
        ],
      ],
    ),
  );
}

/// Boutons du visiteur dans la barre du haut : « Se connecter » (vert) et
/// « Créer un compte ». Ils s'adaptent à la largeur pour ne pas surcharger :
///   - grand écran      : les deux avec leur texte ;
///   - téléphone moyen  : « Se connecter » avec texte ; « Créer un compte » est dans le panneau d'accueil ;
///   - petit téléphone  : deux icônes (avec infobulle).
class _BoutonsVisiteur extends StatelessWidget {
  const _BoutonsVisiteur();

  @override
  Widget build(BuildContext context) {
    final etroit = _ecranEtroit(context);
    final complet = !etroit && MediaQuery.sizeOf(context).width >= 640;
    final adresseInscription = '${Routes.connexion}?mode=inscription';

    final connexion = etroit
        ? IconButton.filled(
            tooltip: 'Se connecter',
            style: AppTheme.boutonIcone(),
            onPressed: () => context.push(Routes.connexion),
            icon: const Icon(Icons.login),
          )
        : FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m),
              // Fin liseré blanc : le vert se détache bien de l'orange.
              side: const BorderSide(color: AppColors.blancDrapeau, width: 1.5),
            ),
            onPressed: () => context.push(Routes.connexion),
            icon: const Icon(Icons.login, size: 20),
            label: const Text('Se connecter'),
          );

    final inscription = complet
        ? OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.m),
            ),
            onPressed: () => context.push(adresseInscription),
            icon: const Icon(Icons.person_add_alt_1, size: 20),
            label: const Text('Créer un compte'),
          )
        // Petit téléphone : simple icône. Largeur moyenne : rien ici, le
        // bouton « Créer un compte » est alors dans le panneau d'accueil.
        : (etroit
              ? IconButton(
                  tooltip: 'Créer un compte',
                  icon: const Icon(Icons.person_add_alt_1),
                  onPressed: () => context.push(adresseInscription),
                )
              : null);

    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.s),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          connexion,
          if (inscription != null) ...[
            const SizedBox(width: AppSpacing.s),
            inscription,
          ],
        ],
      ),
    );
  }
}

/// (Développement) Bouton 📶 qui coupe / rétablit le réseau SIMULÉ,
/// pour tester le mode hors ligne sans débrancher le Wi-Fi.
class _BoutonCoupureReseau extends ConsumerStatefulWidget {
  const _BoutonCoupureReseau();

  @override
  ConsumerState<_BoutonCoupureReseau> createState() =>
      _BoutonCoupureReseauState();
}

class _BoutonCoupureReseauState extends ConsumerState<_BoutonCoupureReseau> {
  @override
  Widget build(BuildContext context) {
    final db = ref.watch(mockDatabaseProvider);
    return IconButton(
      tooltip: db.reseauCoupe
          ? 'Rétablir le réseau (démo)'
          : 'Couper le réseau (démo)',
      icon: Icon(db.reseauCoupe ? Icons.wifi_off : Icons.wifi),
      onPressed: () {
        setState(() => db.reseauCoupe = !db.reseauCoupe);
        ref.invalidate(etalsFiltresProvider); // recharge la liste
      },
    );
  }
}

/// Titre de la section « Étals du marché » + compteur en dessous.
class _TitreSection extends StatelessWidget {
  const _TitreSection({required this.compteur});

  final Widget compteur;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Les étals du marché',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: 2),
          compteur,
        ],
      ),
    );
  }
}

/// « 11 étals », « 4 étals à Cocody » ou « 4 étals à Cocody · votre commune ».
String _compteur(int n, Commune? commune, Commune? communeClient) {
  final base = '$n étal${n > 1 ? 's' : ''}';
  if (commune == null) return base;
  return commune == communeClient
      ? '$base à ${commune.libelle} · votre commune'
      : '$base à ${commune.libelle}';
}

/// Vrai sur un petit téléphone, ou quand le texte est agrandi dans les
/// réglages d'accessibilité : on économise la place dans la barre du haut.
bool _ecranEtroit(BuildContext context) {
  final largeur = MediaQuery.sizeOf(context).width;
  final agrandi = MediaQuery.textScalerOf(context).scale(10) > 12;
  return largeur < 380 || (agrandi && largeur < 440);
}