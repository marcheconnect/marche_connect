import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/design/barre_navigation_verre.dart';
import '../../core/design/mise_en_page.dart';
import '../../core/router/routes.dart';
import '../auth/session_provider.dart';
import 'commercant_providers.dart';
import 'onglets/commandes_recues_onglet.dart';
import 'onglets/mes_produits_onglet.dart';
import 'onglets/mon_etal_onglet.dart';

class EspaceCommercantScreen extends ConsumerStatefulWidget {
  const EspaceCommercantScreen({super.key});

  @override
  ConsumerState<EspaceCommercantScreen> createState() =>
      _EspaceCommercantScreenState();
}

class _EspaceCommercantScreenState
    extends ConsumerState<EspaceCommercantScreen> {
  int _onglet = 0;

  @override
  Widget build(BuildContext context) {
    final etal = ref.watch(monEtalProvider);
    final nbEnAttente = ref.watch(nbCommandesEnAttenteProvider);

    const libelles = ['Commandes', 'Produits', 'Mon étal'];

    final icones = <Widget>[
      Badge(
        isLabelVisible: nbEnAttente > 0,
        label: Text('$nbEnAttente'),
        child: const Icon(Icons.receipt_long),
      ),
      const Icon(Icons.inventory_2),
      const Icon(Icons.storefront),
    ];

    final contenu = IndexedStack(
      index: _onglet,
      children: const [
        CommandesRecuesOnglet(),
        MesProduitsOnglet(),
        MonEtalOnglet(),
      ],
    );

    return LayoutBuilder(
      builder: (context, box) {
        final large = box.maxWidth >= Ecran.tablette;
        final etendu = box.maxWidth >= Ecran.bureau;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              etal.value?.nom ?? 'Espace commerçant',
            ),
            actions: [
              IconButton(
                tooltip: 'Se déconnecter',
                icon: const Icon(Icons.logout),
                onPressed: () async {
                  await ref
                      .read(sessionProvider.notifier)
                      .deconnecter();
                },
              ),
            ],
          ),

          body: large
              ? Row(
                  children: [
                    NavigationRail(
                      extended: etendu,
                      selectedIndex: _onglet,
                      onDestinationSelected: (i) {
                        setState(() => _onglet = i);
                      },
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
                    Expanded(
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints:
                              const BoxConstraints(maxWidth: 1000),
                          child: contenu,
                        ),
                      ),
                    ),
                  ],
                )
              : contenu,

          floatingActionButton: switch (_onglet) {
            0 => FloatingActionButton.extended(
                onPressed: () {
                  context.push(Routes.commercantAssiste);
                },
                icon: const Icon(Icons.support_agent),
                label: const Text('Commande assistée'),
              ),
            1 => FloatingActionButton.extended(
                onPressed: () {
                  context.push(Routes.commercantNouveauProduit);
                },
                icon: const Icon(Icons.add_a_photo),
                label: const Text('Photo et prix'),
              ),
            _ => null,
          },

          bottomNavigationBar: large
              ? null
              : BarreNavigationVerre(
                  barre: NavigationBar(
                    selectedIndex: _onglet,
                    onDestinationSelected: (i) {
                      setState(() => _onglet = i);
                    },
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
