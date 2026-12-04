// =====================================================================
//  client_shell.dart : la « coquille » des écrans principaux du client
//
//  Une coquille (shell) est un cadre commun autour de plusieurs écrans.
//  Seul le contenu (`child`) change ; la navigation s'adapte à l'écran :
//
//   TÉLÉPHONE (< 900)                 ORDINATEUR / TABLETTE (≥ 900)
//  ┌──────────────────────────┐      ┌────────┬─────────────────────┐
//  │   écran actuel (child)   │      │ 🏪 Étals│                     │
//  │                          │      │ 🛒 Panier│  écran actuel      │
//  ├──────────────────────────┤      │ 🧾 Cmd  │                     │
//  │  🏪 Étals  🛒② Panier  🧾 │      └────────┴─────────────────────┘
//  └──────────────────────────┘        menu à gauche (libellés ≥ 1200)
// =====================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/panier/panier_provider.dart';
import '../design/barre_navigation_verre.dart';
import '../design/mise_en_page.dart';
import '../theme/app_sizes.dart';
import '../widgets/identite.dart';
import 'routes.dart';

class ClientShell extends ConsumerWidget {
  const ClientShell({super.key, required this.child});

  /// L'écran à afficher à côté ou au-dessus de la navigation.
  final Widget child;

  /// Les onglets, dans l'ordre : (adresse, icône, libellé).
  static const _onglets = [
    (Routes.etals, Icons.storefront, 'Étals'),
    (Routes.panier, Icons.shopping_cart, 'Panier'),
    (Routes.mesCommandes, Icons.receipt_long, 'Commandes'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Adresse actuelle → numéro de l'onglet à surligner.
    final adresse = GoRouterState.of(context).uri.path;
    final trouve = _onglets.indexWhere((o) => adresse.startsWith(o.$1));
    final index = trouve < 0 ? 0 : trouve;
    // .select : ne redessine la navigation que si le NOMBRE change.
    final nbPanier = ref.watch(panierProvider.select((p) => p.nombreLignes));

    // Icône avec pastille (nombre de produits) pour l'onglet Panier.
    Widget icone(String route, IconData donnee) {
      final badge = Badge(
        isLabelVisible: route == Routes.panier && nbPanier > 0,
        label: Text('$nbPanier'),
        child: Icon(donnee),
      );
      if (route != Routes.panier || nbPanier == 0) return badge;
      // Le panier « rebondit » à chaque produit ajouté ou retiré
      // (la clé change avec le nombre : l'animation repart).
      return TweenAnimationBuilder<double>(
        key: ValueKey(nbPanier),
        tween: Tween<double>(
          begin: MediaQuery.disableAnimationsOf(context) ? 1 : 1.5,
          end: 1,
        ),
        duration: const Duration(milliseconds: 500),
        curve: Curves.elasticOut,
        builder: (context, echelle, enfant) =>
            Transform.scale(scale: echelle, child: enfant),
        child: badge,
      );
    }

    return LayoutBuilder(
      builder: (context, contraintes) {
        // ---------------- ORDINATEUR / TABLETTE : menu à gauche ----------------
        if (contraintes.maxWidth >= Ecran.tablette) {
          final etendu = contraintes.maxWidth >= Ecran.bureau;
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  extended: etendu,
                  selectedIndex: index,
                  // context.go : REMPLACE la page (pas d'empilement).
                  onDestinationSelected: (i) => context.go(_onglets[i].$1),
                  labelType: etendu
                      ? NavigationRailLabelType.none
                      : NavigationRailLabelType.all,
                  leading: etendu
                      ? const Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: AppSpacing.m,
                            horizontal: AppSpacing.s,
                          ),
                          child: LogoMarcheConnect(taille: 30),
                        )
                      : const SizedBox(height: AppSpacing.m),
                  destinations: [
                    for (final (route, donnee, libelle) in _onglets)
                      NavigationRailDestination(
                        icon: icone(route, donnee),
                        label: Text(libelle),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1),
                // LargeurDisponible : le contenu connaît sa vraie largeur.
                Expanded(child: LargeurDisponible(child: child)),
              ],
            ),
          );
        }

        // ---------------- TÉLÉPHONE : barre flottante en bas ----------------
        return Scaffold(
          body: child,
          bottomNavigationBar: BarreNavigationVerre(
            barre: NavigationBar(
              selectedIndex: index,
              onDestinationSelected: (i) => context.go(_onglets[i].$1),
              destinations: [
                for (final (route, donnee, libelle) in _onglets)
                  NavigationDestination(
                    icon: icone(route, donnee),
                    label: libelle,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
