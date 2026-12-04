// =====================================================================
//  interactif.dart : donne de la VIE aux cartes (animations discrètes)
//
//  - souris posée dessus (ordinateur) : la carte grossit un peu ;
//  - doigt ou clic enfoncé : la carte « s'enfonce » légèrement ;
//  - relâché : elle revient en douceur.
//
//  Si la personne a demandé de réduire les animations (réglages du
//  téléphone), rien ne bouge : on respecte son choix.
// =====================================================================

import 'package:flutter/widgets.dart';

class Interactif extends StatefulWidget {
  const Interactif({super.key, required this.child});

  final Widget child;

  @override
  State<Interactif> createState() => _InteractifState();
}

class _InteractifState extends State<Interactif> {
  bool _survol = false;
  bool _appuye = false;

  @override
  Widget build(BuildContext context) {
    final sansAnimation = MediaQuery.disableAnimationsOf(context);
    final echelle = sansAnimation
        ? 1.0
        : (_appuye ? 0.985 : (_survol ? 1.012 : 1.0));

    return MouseRegion(
      onEnter: (_) => setState(() => _survol = true),
      onExit: (_) => setState(() => _survol = false),
      // Listener : écoute le doigt SANS gêner le bouton qui est dessous.
      child: Listener(
        onPointerDown: (_) => setState(() => _appuye = true),
        onPointerUp: (_) => setState(() => _appuye = false),
        onPointerCancel: (_) => setState(() => _appuye = false),
        child: AnimatedScale(
          scale: echelle,
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
          child: widget.child,
        ),
      ),
    );
  }
}
