// =====================================================================
//  remonter_en_haut.dart : le bouton « ↑ » qui apparaît quand on a défilé
//
//  Il grossit en douceur dès qu'on est descendu dans la liste, et ramène
//  tout en haut d'un glissement (animation de 0,5 s).
// =====================================================================

import 'package:flutter/material.dart';

import '../theme/app_sizes.dart';
import 'mise_en_page.dart';

class AvecRemonterEnHaut extends StatefulWidget {
  const AvecRemonterEnHaut({super.key, required this.builder});

  /// Construit la liste défilante en utilisant le contrôleur fourni.
  final Widget Function(ScrollController controleur) builder;

  @override
  State<AvecRemonterEnHaut> createState() => _AvecRemonterEnHautState();
}

class _AvecRemonterEnHautState extends State<AvecRemonterEnHaut> {
  final _controleur = ScrollController();
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    _controleur.addListener(_surDefilement);
  }

  void _surDefilement() {
    final visible = _controleur.hasClients && _controleur.offset > 420;
    if (visible != _visible) setState(() => _visible = visible);
  }

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final large = MediaQuery.sizeOf(context).width >= Ecran.tablette;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.builder(_controleur),
        Positioned(
          right: AppSpacing.m,
          // Sur téléphone : au-dessus de la barre de navigation flottante.
          bottom: large ? AppSpacing.l : 96,
          child: IgnorePointer(
            ignoring: !_visible,
            child: AnimatedScale(
              scale: _visible ? 1 : 0,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              child: FloatingActionButton.small(
                heroTag: null,
                tooltip: 'Remonter en haut',
                onPressed: () => _controleur.animateTo(
                  0,
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeInOut,
                ),
                child: const Icon(Icons.keyboard_arrow_up),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
