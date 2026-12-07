// =====================================================================
//  apparition.dart : animations d'ENTRÉE (la page « s'anime »)
//
//  Apparition : l'élément arrive en fondu en montant de quelques pixels.
//  Avec `rang`, les éléments d'une liste arrivent l'un après l'autre
//  (effet « cascade ») :
//
//     carte 1  ▁▂▃▅▇  (tout de suite)
//     carte 2    ▁▂▃▅▇  (+60 ms)
//     carte 3      ▁▂▃▅▇ (+120 ms)
//
//  COMPTEUR ANIMÉ : un nombre qui défile de 0 à sa valeur (« 11 étals »).
//
//  ACCESSIBILITÉ : si le téléphone demande « réduire les animations »
//  (MediaQuery.disableAnimations), tout s'affiche directement.
//  Les animations ne jouent qu'UNE fois (pas de boucle) : aucune batterie
//  gaspillée, et les tests (pumpAndSettle) se terminent normalement.
// =====================================================================

import 'package:flutter/material.dart';

class Apparition extends StatefulWidget {
  const Apparition({
    super.key,
    required this.child,
    this.rang = 0,
    this.decalage = 16,
  });

  final Widget child;

  /// Position dans la liste : retarde l'arrivée (plafonnée à 8 éléments,
  /// pour que le bas d'une longue liste n'attende pas).
  final int rang;

  /// Distance parcourue en montant (pixels).
  final double decalage;

  static const Duration _duree = Duration(milliseconds: 420);
  static const int _pasMs = 60;

  @override
  State<Apparition> createState() => _ApparitionState();
}

class _ApparitionState extends State<Apparition>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controleur;
  late final Animation<double> _courbe;

  @override
  void initState() {
    super.initState();
    final retardMs = widget.rang.clamp(0, 8) * Apparition._pasMs;
    final totalMs = Apparition._duree.inMilliseconds + retardMs;
    _controleur = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: totalMs),
    );
    // Interval : l'animation « attend » son tour, puis se joue en 420 ms.
    _courbe = CurvedAnimation(
      parent: _controleur,
      curve: Interval(retardMs / totalMs, 1, curve: Curves.easeOutCubic),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controleur.value = 1;
    } else if (!_controleur.isAnimating && _controleur.value == 0) {
      _controleur.forward();
    }
  }

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _courbe,
      child: widget.child,
      builder: (context, child) {
        final t = _courbe.value;
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * widget.decalage),
            child: child,
          ),
        );
      },
    );
  }
}

/// Nombre qui défile de 0 à [valeur] ; [format] construit le texte.
class CompteurAnime extends StatelessWidget {
  const CompteurAnime({
    super.key,
    required this.valeur,
    required this.format,
    this.style,
  });

  final int valeur;
  final String Function(int n) format;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return Text(format(valeur), style: style);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: valeur.toDouble()),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text(format(v.round()), style: style),
    );
  }
}
