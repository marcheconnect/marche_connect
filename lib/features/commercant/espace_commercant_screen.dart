// =====================================================================
//  espace_commercant_screen.dart : ESPACE COMMERÇANT (3 onglets)
//
//  Maquette « Espace commerçant » (diapositive 14) :
//    Mes produits
//    Pagnes wax      Dispo
//    Savon karité    Épuisé
//    + Photo et prix
//    3 nouvelles commandes
//
//   ┌ Étal de Mariam                        [⎋] ┐
//   │  (contenu de l'onglet)                    │
//   │                       [+ Commande assistée]│ ← bouton flottant
//   ├───────────────────────────────────────────┤
//   │ 🧾 Commandes ③   🧺 Produits   🏪 Mon étal  │
//   └───────────────────────────────────────────┘
// =====================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/design/barre_navigation_verre.dart';
import '../../core/design/mise_en_page.dart';
import '../../core/router/routes.dart';
import '../../core/widgets/widgets.dart';
import '../../data/models/models.dart';
import '../auth/changer_profil.dart';
import '../auth/session_provider.dart';
import 'commercant_providers.dart';
import 'creation_etal.dart';
import 'onglets/commandes_recues_onglet.dart';
import 'onglets/mes_produits_onglet.dart';
import 'onglets/mon_etal_onglet.dart';
import 'onglets/reclamations_onglet.dart';

class EspaceCommercantScreen extends ConsumerStatefulWidget {
  const EspaceCommercantScreen({super.key});

  @override
  ConsumerState<EspaceCommercantScreen> createState() =>
      _EspaceCommercantScreenState();
}

class _EspaceCommercantScreenState
    extends ConsumerState<EspaceCommercantScreen> {
  int _onglet = 0; // 0 = Commandes, 1 = Produits, 2 = Mon étal, 3 = Réclamations

  @override
  Widget build(BuildContext context) {
    final etal = ref.watch(monEtalProvider);
    final nbEnAttente = ref.watch(nbCommandesEnAttenteProvider);
    final nbReclamations = ref.watch(nbReclamationsOuvertesProvider);

    // Commerçant inscrit mais sans étal encore (nouveau compte Firebase) :
    // on lui propose de créer son étal au lieu d'une page vide.
    final utilisateur = ref.watch(sessionProvider);
    if (ref.watch(monEtalIdProvider) == null &&
        utilisateur?.role == Role.commercant) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Espace commerçant'),
          actions: [
            const BoutonChangerProfil(),
            IconButton(
              tooltip: 'Se déconnecter',
              icon: const Icon(Icons.logout),
              onPressed: () =>
                  ref.read(sessionProvider.notifier).deconnecter(),
            ),
          ],
        ),
        body: const CreationEtal(),
      );
    }

    // Compte sans étal.
    if (ref.watch(monEtalIdProvider) == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Espace commerçant')),
        body: const EtatVide(
          titre: 'Aucun étal lié à ce compte',
          message: 'Connectez-vous avec un compte commerçant.',
          icone: Icons.store,
        ),
      );
    }

    // Les 4 onglets (icône + libellé), partagés par la barre du bas
    // (téléphone) et le menu de gauche (ordinateur, tablette).
    const libelles = ['Commandes', 'Produits', 'Mon étal', 'Réclamations'];
    final icones = <Widget>[
      Badge(
        isLabelVisible: nbEnAttente > 0,
        label: Text('$nbEnAttente'),
        child: const Icon(Icons.receipt_long),
      ),
      const Icon(Icons.inventory_2),
      const Icon(Icons.storefront),
      Badge(
        isLabelVisible: nbReclamations > 0,
        label: Text('$nbReclamations'),
        child: const Icon(Icons.report_problem_outlined),
      ),
    ];

    // IndexedStack : garde les 4 onglets en mémoire (la position de
    // défilement est conservée quand on passe de l'un à l'autre).
    final contenu = IndexedStack(
      index: _onglet,
      children: const [
        CommandesRecuesOnglet(),
        MesProduitsOnglet(),
        MonEtalOnglet(),
        ReclamationsOnglet(),
      ],
    );

    return LayoutBuilder(
      builder: (context, box) {
        final large = box.maxWidth >= Ecran.tablette;
        final etendu = box.maxWidth >= Ecran.bureau;

        return Scaffold(
          appBar: AppBar(
            title: Text(etal.value?.nom ?? 'Espace commerçant'),
            actions: [
              const BoutonChangerProfil(),
              IconButton(
                tooltip: 'Se déconnecter',
                icon: const Icon(Icons.logout),
                onPressed: () =>
                    ref.read(sessionProvider.notifier).deconnecter(),
              ),
            ],
          ),

          body: large
              ? Row(
                  children: [
                    NavigationRail(
                      extended: etendu,
                      selectedIndex: _onglet,
                      onDestinationSelected: (i) =>
                          setState(() => _onglet = i),
                      labelType: etendu
                          ? NavigationRailLabelType.none
                          : NavigationRailLabelType.all,
                      destinations: [
                        for (var i = 0; i < libelles.length; i++)
                          NavigationRailDestination(
                            icon: icones[i],
                            label: Text(libelles[i]),
                          ),
                      ],
                    ),
                    const VerticalDivider(width: 1),
                    // Sur grand écran, le contenu ne dépasse pas 1000 px.
                    Expanded(
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1000),
                          child: LargeurDisponible(child: contenu),
                        ),
                      ),
                    ),
                  ],
                )
              : contenu,

          // Bouton flottant : l'action principale de l'onglet affiché.
          floatingActionButton: switch (_onglet) {
            0 => FloatingActionButton.extended(
              onPressed: () => context.push(Routes.commercantAssiste),
              icon: const Icon(Icons.support_agent),
              label: const Text('Commande assistée'),
            ),
            1 => FloatingActionButton.extended(
              onPressed: () => context.push(Routes.commercantNouveauProduit),
              icon: const Icon(Icons.add_a_photo),
              label: const Text('Photo et prix'),
            ),
            _ => null,
          },

          // Téléphone : barre FLOTTANTE en verre en bas de l'écran.
          bottomNavigationBar: large
              ? null
              : BarreNavigationVerre(
                  barre: NavigationBar(
                    selectedIndex: _onglet,
                    onDestinationSelected: (i) => setState(() => _onglet = i),
                    destinations: [
                      for (var i = 0; i < libelles.length; i++)
                        NavigationDestination(
                          icon: icones[i],
                          label: libelles[i],
                        ),
                    ],
                  ),
                ),
        );
      },
    );
  }
}