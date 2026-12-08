// =====================================================================
//  ecran_demarrage.dart : PREMIER ÉCRAN (photo plein écran + chargement)
//
//   ┌──────────────────────────────────────┐
//   │   (même photo, floutée : remplit      │
//   │    tout l'écran, y compris les zones  │
//   │    vides autour de l'image carrée)    │
//   │   ┌──────────────────────────────┐    │
//   │   │  la photo, ENTIÈRE et NETTE  │    │  ← rien n'est coupé
//   │   └──────────────────────────────┘    │
//   │        ▬▬▬▬▬▬▬░░░░░░░░               │  ← barre dorée
//   │             Chargement…              │
//   └──────────────────────────────────────┘
//
//  - Affichée une seule fois au lancement, 3 secondes, puis fondu
//    vers l'application. La barre ne démarre qu'une fois la photo affichée.
//  - La photo occupe toute la largeur et reste entièrement visible
//    (BoxFit.contain) : aucun recadrage, aucun masque. Le reste de l'écran
//    est rempli par la même photo, floutée et assombrie, qui respire
//    lentement (zoom avant/arrière + halo doré) pour donner vie au fond.
//  - Si l'image est introuvable, un fond vert sombre + la barre restent :
//    l'application démarre quand même.
//  - Mouvement réduit (accessibilité) : chargement plus court, fond fixe.
// =====================================================================

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

const String _imageDemarrage = 'assets/images/marque_chargement.jpg';
const Color _fond = Color(0xFF04120A);
const Color _or = Color(0xFFF2B01E);

class AvecEcranDemarrage extends StatefulWidget {
  const AvecEcranDemarrage({
    super.key,
    required this.child,
    this.duree = const Duration(seconds: 3),
  });

  /// L'application, préparée sous la photo pendant le chargement.
  final Widget child;

  /// Durée de la barre de chargement.
  final Duration duree;

  @override
  State<AvecEcranDemarrage> createState() => _AvecEcranDemarrageState();
}

class _AvecEcranDemarrageState extends State<AvecEcranDemarrage>
    with TickerProviderStateMixin {
  late final AnimationController _progression =
      AnimationController(vsync: this, duration: widget.duree);

  // Le fond flouté « respire » pendant tout l'écran de chargement.
  late final AnimationController _ambiance = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 12),
  );
  late final Animation<double> _flottement = CurvedAnimation(
    parent: _ambiance,
    curve: Curves.easeInOut,
  );

  bool _demarre = false;
  bool _imagePrete = false;
  bool _sortie = false;
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    // Dès la première image, la barre avance : l'écran de lancement est
    // vivant tout de suite. La photo, elle, s'affiche dès qu'elle est
    // décodée (quelques millisecondes plus tard).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _progression.duration = const Duration(milliseconds: 1200);
      } else {
        _ambiance.repeat(reverse: true);
      }

      precacheImage(
        const AssetImage(_imageDemarrage),
        context,
        onError: (_, _) {},
      ).whenComplete(() {
        if (mounted) setState(() => _imagePrete = true);
      });

      _demarrer();
    });
  }

  void _demarrer() {
    if (!mounted || _demarre) return;
    _demarre = true;
    _progression.forward().whenComplete(() {
      if (mounted) setState(() => _sortie = true);
    });  }

  @override
  void dispose() {
    _progression.dispose();
    _ambiance.dispose();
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
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOut,
                onEnd: () {
                  if (_sortie && mounted) {
                    // Le fondu est terminé : plus rien à animer.
                    _ambiance.stop();
                    setState(() => _visible = false);
                  }
                },
                child: _Ecran(
                  imagePrete: _imagePrete,
                  progression: _progression,
                  ambiance: _flottement,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Ecran extends StatelessWidget {
  const _Ecran({
    required this.imagePrete,
    required this.progression,
    required this.ambiance,
  });

  final bool imagePrete;
  final Animation<double> progression;

  /// Va-et-vient lent (0 → 1 → 0) du décor flouté.
  final Animation<double> ambiance;

  @override
  Widget build(BuildContext context) {
    final bas = MediaQuery.paddingOf(context).bottom;

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: _fond),

          // ---------- La photo : entière et nette, fond flouté autour ----------
          if (imagePrete)
            Positioned.fill(
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 0, end: 1),
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOut,
                builder: (context, valeur, enfant) =>
                    Opacity(opacity: valeur, child: enfant),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                  // Ambiance : la même photo, floutée, remplit tout l'écran.
                  // Elle zoome et glisse lentement, en boucle : le fond est
                  // vivant dès l'ouverture de l'application.
                  AnimatedBuilder(
                    animation: ambiance,
                    builder: (context, enfant) => Transform.scale(
                      scale: 1.14 + 0.08 * ambiance.value,
                      alignment: Alignment.center,
                      child: Transform.translate(
                        offset: Offset(-10 + 20 * ambiance.value, -6),
                        child: enfant,
                      ),
                    ),
                    child: ImageFiltered(
                      imageFilter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                      child: Image.asset(
                        _imageDemarrage,
                        fit: BoxFit.cover,
                        filterQuality: FilterQuality.low,
                        gaplessPlayback: true,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                  const ColoredBox(color: Color(0x59000000)),

                  // Halo doré qui pulse doucement sur le décor.
                  AnimatedBuilder(
                    animation: ambiance,
                    builder: (context, _) => DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(0, 0.1),
                          radius: 0.95,
                          colors: [
                            _or.withValues(
                              alpha: 0.05 + 0.06 * ambiance.value,
                            ),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),

                  // La photo elle-même, sans recadrage, rendue nette.
                  // Ses bords haut et bas se fondent dans le décor flouté.
                  Center(
                    child: ShaderMask(
                      blendMode: BlendMode.dstIn,
                      shaderCallback: (zone) => const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Colors.white,
                          Colors.white,
                          Colors.transparent,
                        ],
                        stops: [0.0, 0.09, 0.91, 1.0],
                      ).createShader(zone),
                      child: Image.asset(
                        _imageDemarrage,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.high,
                        gaplessPlayback: true,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                  ],
                ),
              ),
            ),

          // ---------- Barre de chargement dorée, posée sur la photo ----------
          Positioned(
            left: 24,
            right: 24,
            bottom: 40 + bas,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 180,
                    child: AnimatedBuilder(
                      animation: progression,
                      builder: (context, _) => ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: LinearProgressIndicator(
                          value: Curves.easeInOut.transform(progression.value),
                          minHeight: 5,
                          backgroundColor: Colors.black26,
                          valueColor:
                              const AlwaysStoppedAnimation<Color>(_or),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  AnimatedBuilder(
                    animation: progression,
                    builder: (context, _) => Text(
                      'Chargement… ${(progression.value * 100).round()} %',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        letterSpacing: 0.6,
                        shadows: [
                          Shadow(blurRadius: 8, color: Colors.black87),
                          Shadow(blurRadius: 2, color: Colors.black54),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
