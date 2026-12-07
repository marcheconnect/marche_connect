// =====================================================================
//  ecran_demarrage.dart : PAGE DE CHARGEMENT AVANT D'ENTRER DANS L'APPLI
//
//   ┌──────────────────────────────────────┐
//   │                                      │
//   │     (sac doré + « Marché Connect »)  │  ← image de marque, fondue
//   │     Acheter • Vendre • Connectez-vous│     dans un fond vert très sombre
//   │                                      │
//   │      ▬▬▬▬▬▬▬▬▬▬░░░░░░  Chargement…   │  ← barre dorée
//   └──────────────────────────────────────┘
//
//  - Affichée une seule fois, au lancement, pendant environ 2,6 secondes,
//    puis elle disparaît en fondu et laisse voir l'application.
//  - L'image est assets/images/marque_chargement.jpg. Si elle est absente,
//    un simple texte la remplace : l'application démarre quand même.
//  - Si le téléphone a désactivé les animations (réglage d'accessibilité),
//    la page est plus courte et sans mouvement.
// =====================================================================

import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Image de marque (à placer dans assets/images/).
const String _imageMarque = 'assets/images/marque_chargement.jpg';

const Color _fondSombre = Color(0xFF010803);
const Color _vertProfond = Color(0xFF06331D);
const Color _or = Color(0xFFF2B01E);

class AvecEcranDemarrage extends StatefulWidget {
  const AvecEcranDemarrage({
    super.key,
    required this.child,
    this.duree = const Duration(milliseconds: 2600),
  });

  /// L'application, affichée sous la page de chargement.
  final Widget child;

  /// Durée d'affichage de la page de chargement.
  final Duration duree;

  @override
  State<AvecEcranDemarrage> createState() => _AvecEcranDemarrageState();
}

class _AvecEcranDemarrageState extends State<AvecEcranDemarrage>
    with TickerProviderStateMixin {
  late final AnimationController _entree = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final AnimationController _progression = AnimationController(
    vsync: this,
    duration: widget.duree,
  );

  bool _lance = false;
  bool _visible = true; // la page est-elle encore dans l'arbre ?
  bool _sortie = false; // fondu de sortie en cours

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_lance) return;
    _lance = true;

    final reduit = MediaQuery.disableAnimationsOf(context);
    if (reduit) {
      _entree.value = 1;
      _progression.duration = const Duration(milliseconds: 700);
    }

    // On charge l'image AVANT de démarrer : pas de clignotement.
    // Si elle est introuvable, on démarre quand même.
    precacheImage(
      const AssetImage(_imageMarque),
      context,
      onError: (_, _) {},
    ).whenComplete(_demarrer);
  }

  void _demarrer() {
    if (!mounted) return;
    if (!_entree.isCompleted) _entree.forward();
    _progression.forward().whenComplete(() {
      if (mounted) setState(() => _sortie = true);
    });
  }

  @override
  void dispose() {
    _entree.dispose();
    _progression.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      textDirection: TextDirection.ltr,
      children: [
        Positioned.fill(child: widget.child),
        if (_visible)
          Positioned.fill(
            child: IgnorePointer(
              ignoring: _sortie,
              child: AnimatedOpacity(
                opacity: _sortie ? 0 : 1,
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeOut,
                onEnd: () {
                  if (_sortie && mounted) setState(() => _visible = false);
                },
                child: _Page(entree: _entree, progression: _progression),
              ),
            ),
          ),
      ],
    );
  }
}

class _Page extends StatelessWidget {
  const _Page({required this.entree, required this.progression});

  final Animation<double> entree;
  final Animation<double> progression;

  @override
  Widget build(BuildContext context) {
    final bas = MediaQuery.paddingOf(context).bottom;

    return Material(
      type: MaterialType.transparency,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.15),
            radius: 1.15,
            colors: [_vertProfond, _fondSombre],
          ),
        ),
        child: Stack(
          children: [
            // ---------- L'image de marque, fondue dans le décor ----------
            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, box) {
                  final cote = math.min(box.maxWidth, box.maxHeight * 0.8);
                  return Center(
                    child: FadeTransition(
                      opacity: entree,
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 0.93, end: 1).animate(
                          CurvedAnimation(
                            parent: entree,
                            curve: Curves.easeOutCubic,
                          ),
                        ),
                        child: SizedBox.square(
                          dimension: cote,
                          child: const _ImageFondue(),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // ---------- Barre de chargement dorée ----------
            Positioned(
              left: 56,
              right: 56,
              bottom: 44 + bas,
              child: AnimatedBuilder(
                animation: progression,
                builder: (context, _) => Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: Curves.easeInOut.transform(progression.value),
                        minHeight: 4,
                        backgroundColor: Colors.white12,
                        valueColor: const AlwaysStoppedAnimation<Color>(_or),
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Chargement…',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// L'image dont les bords s'estompent : les coins colorés de l'illustration
/// disparaissent et elle se fond dans le fond vert sombre.
class _ImageFondue extends StatelessWidget {
  const _ImageFondue();

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (zone) => const RadialGradient(
        radius: 0.72,
        colors: [Colors.white, Colors.white, Colors.transparent],
        stops: [0.0, 0.62, 1.0],
      ).createShader(zone),
      child: Image.asset(
        _imageMarque,
        fit: BoxFit.contain,
        errorBuilder: (context, erreur, trace) => const Center(
          child: Text(
            'MARCHÉ_CONNECT',
            style: TextStyle(
              color: _or,
              fontSize: 28,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5,
            ),
          ),
        ),
      ),
    );
  }
}
