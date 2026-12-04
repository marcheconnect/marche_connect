
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/etat_vide.dart';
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
  int _index = 0;

  static const List<Widget> _pages = [
    CommandesRecuesOnglet(),
    MesProduitsOnglet(),
    MonEtalOnglet(),
  ];

  static const List<String> _titres = [
    'Commandes reçues',
    'Mes produits',
    'Mon étal',
  ];

  @override
  Widget build(BuildContext context) {
    final etalAsync = ref.watch(monEtalProvider);
    final commandesEnAttente = ref.watch(nbCommandesEnAttenteProvider);

    return Scaffold(
      appBar: AppBar(
        title: etalAsync.when(
          loading: () => Text(_titres[_index]),
          error: (_, __) => Text(_titres[_index]),
          data: (etal) => Text(
            etal?.nom ?? _titres[_index],
            overflow: TextOverflow.ellipsis,
          ),
        ),
        centerTitle: false,
      ),

      body: IndexedStack(
        index: _index,
        children: _pages,
      ),

      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) {
          setState(() => _index = index);
        },
        destinations: [
          NavigationDestination(
            icon: Badge(
              isLabelVisible: commandesEnAttente > 0,
              label: Text('$commandesEnAttente'),
              child: const Icon(Icons.receipt_long_outlined),
            ),
            selectedIcon: const Icon(Icons.receipt_long),
            label: 'Commandes',
          ),
          const NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Produits',
          ),
          const NavigationDestination(
            icon: Icon(Icons.store_outlined),
            selectedIcon: Icon(Icons.store),
            label: 'Mon étal',
          ),
        ],
      ),
    );
  }
}
