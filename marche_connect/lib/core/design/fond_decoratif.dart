// =====================================================================
//  fond_decoratif.dart : LE FOND ANIMÉ VERT DE TOUTES LES PAGES
//
//  Un fond VERT (menthe → vert d'eau), élégant, qui bouge très doucement
//  (cycle de 30 secondes) :
//   - un dégradé vert clair, avec un voile de lumière en haut ;
//   - des halos qui dérivent : vert profond, blanc lumineux, orange, doré ;
//   - des rubans qui ondulent en bas : nappe vert foncé, ruban doré,
//     fil blanc et fil orange, comme les arcs du logo ;
//   - de fines particules (dorées et blanches) qui montent doucement.
//
//  Le vert reste assez CLAIR pour que les textes sombres de l'application
//  restent lisibles. Pour un vert plus soutenu ou plus pâle, changez
//  seulement les trois couleurs de _degradeBase ci-dessous.
//
//  Sobriété et économie :
//   - tout est dessiné par UN seul CustomPainter, dans un RepaintBoundary ;
//   - l'animation s'arrête quand la page n'est plus visible (TickerMode)
//     et si le téléphone demande de réduire les animations.
//
//  Utilisation (déjà en place via MetaPage) :
//    FondDecoratif(child: ...)            // fond animé
//    FondDecoratif(avecSacs: true, ...)   // + filigrane de sacs
// =====================================================================

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Couleur de fond « de secours » (derrière tout), même famille de vert.
const Color couleurFondVert = Color(0xFFB4DDC1);

const Color _or = Color(0xFFF2B01E);
const Color _vertProfond = Color(0xFF064526);

/// Les 3 couleurs du dégradé (haut gauche → bas droite). Plus pâle : éclaircir.
/// Plus soutenu : assombrir légèrement (garder un texte sombre lisible).
const List<Color> _degradeBase = [
  Color(0xFFD9F1E0), // menthe très claire
  Color(0xFFB4DDC1), // vert d'eau
  Color(0xFF97CFAA), // vert tendre
];

class FondDecoratif extends StatefulWidget {
  const FondDecoratif({super.key, this.child, this.avecSacs = false});

  final Widget? child;
  final bool avecSacs;

  @override
  State<FondDecoratif> createState() => _FondDecoratifState();
}

class _FondDecoratifState extends State<FondDecoratif>
    with SingleTickerProviderStateMixin {
  // Un tour complet en 30 secondes : mouvement à peine perceptible, calme.
  late final AnimationController _temps = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 30),
  );
  bool? _mouvementReduit;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduit = MediaQuery.disableAnimationsOf(context);
    if (reduit == _mouvementReduit) return;
    _mouvementReduit = reduit;
    if (reduit) {
      _temps.stop();
      _temps.value = 0.3; // image fixe, jolie
    } else {
      _temps.repeat();
    }
  }

  @override
  void dispose() {
    _temps.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: _PeintreFond(_temps),
                child: const SizedBox.expand(),
              ),
              if (widget.avecSacs)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: 0.10,
                      child: Image.asset(
                        'assets/images/sacs_filigrane.png',
                        fit: BoxFit.cover,
                        alignment: Alignment.center,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (widget.child != null) widget.child!,
      ],
    );
  }
}

class _PeintreFond extends CustomPainter {
  _PeintreFond(this.temps) : super(repaint: temps);

  final Animation<double> temps;

  @override
  void paint(Canvas canvas, Size taille) {
    final t = temps.value; // 0 → 1, puis recommence (tout est périodique)
    final a = 2 * math.pi * t;
    final w = taille.width;
    final h = taille.height;
    final zone = Offset.zero & taille;

    // ---------- 1. Dégradé vert de base ----------
    canvas.drawRect(
      zone,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _degradeBase,
        ).createShader(zone),
    );

    // Voile de lumière en haut : donne de la profondeur et fait ressortir
    // les cartes blanches.
    final voile = Rect.fromLTWH(0, 0, w, h * 0.42);
    canvas.drawRect(
      voile,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.38),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(voile),
    );

    // ---------- 2. Halos de lumière qui dérivent ----------
    void halo(Offset centre, double rayon, Color couleur, double alpha) {
      canvas.drawCircle(
        centre,
        rayon,
        Paint()
          ..shader = RadialGradient(
            colors: [
              couleur.withValues(alpha: alpha),
              couleur.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: centre, radius: rayon)),
      );
    }

    // Vert profond, en haut à gauche.
    halo(
      Offset(w * (-0.05 + 0.10 * math.sin(a)), h * (0.04 + 0.05 * math.cos(a))),
      w * 0.95,
      AppColors.vertDrapeau,
      0.26,
    );
    // Blanc lumineux, au centre haut.
    halo(
      Offset(w * (0.55 + 0.08 * math.cos(a)), h * (0.10 + 0.03 * math.sin(a))),
      w * 0.75,
      Colors.white,
      0.40,
    );
    // Orange, à droite.
    halo(
      Offset(w * (1.05 + 0.08 * math.cos(a)), h * (0.42 + 0.07 * math.sin(a))),
      w * 0.62,
      AppColors.orangeDrapeau,
      0.15,
    );
    // Doré, en bas à droite.
    halo(
      Offset(
        w * (0.95 + 0.07 * math.sin(a + 1.5)),
        h * (1.00 + 0.04 * math.cos(a)),
      ),
      w * 0.75,
      _or,
      0.20,
    );
    // Vert foncé, en bas à gauche (profondeur).
    halo(
      Offset(
        w * (-0.05 + 0.06 * math.cos(a + 0.7)),
        h * (0.98 + 0.03 * math.sin(a)),
      ),
      w * 0.85,
      _vertProfond,
      0.20,
    );

    // ---------- 3. Rubans qui ondulent (comme les arcs du logo) ----------
    Path onde(double base, double amplitude, double phase, double frequence) {
      final chemin = Path();
      const pas = 12.0;
      for (var x = 0.0; x <= w + pas; x += pas) {
        final u = x / w;
        final y =
            base +
            amplitude * math.sin(frequence * u * 2 * math.pi + phase) +
            amplitude *
                0.35 *
                math.sin(2.3 * frequence * u * 2 * math.pi - phase);
        if (x == 0) {
          chemin.moveTo(x, y);
        } else {
          chemin.lineTo(x, y);
        }
      }
      return chemin;
    }

    // Nappe vert foncé translucide tout en bas.
    final nappe = onde(h * 0.935, h * 0.014, -2 * a, 1.1)
      ..lineTo(w + 12, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      nappe,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _vertProfond.withValues(alpha: 0.20),
            _vertProfond.withValues(alpha: 0.08),
          ],
        ).createShader(Rect.fromLTWH(0, h * 0.90, w, h * 0.10)),
    );

    // Ruban doré, plus lumineux au centre qu'aux bords.
    canvas.drawPath(
      onde(h * 0.905, h * 0.018, a, 1.0),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            _or.withValues(alpha: 0),
            _or.withValues(alpha: 0.75),
            _or.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // Fil blanc, au-dessus.
    canvas.drawPath(
      onde(h * 0.885, h * 0.014, a + 0.6, 1.2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: 0.55),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // Fin ruban orange.
    canvas.drawPath(
      onde(h * 0.865, h * 0.012, a + 1.2, 1.4),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: [
            AppColors.orangeDrapeau.withValues(alpha: 0),
            AppColors.orangeDrapeau.withValues(alpha: 0.40),
            AppColors.orangeDrapeau.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // ---------- 4. Fines particules qui montent (dorées et blanches) ----------
    const nombre = 16;
    for (var i = 0; i < nombre; i++) {
      // « Hasard » stable : toujours les mêmes positions de départ.
      final graine = i * 12.9898;
      final x0 = (math.sin(graine) * 43758.5453).abs() % 1.0;
      final tours = 1 + (i % 2); // 1 ou 2 montées par cycle
      final y = 1.0 - ((t * tours + x0 * 3.7) % 1.0);
      final ondulation =
          math.sin(2 * math.pi * (t * (1 + (i % 3)) + x0)) * 0.015;
      final rayon = 1.6 + (i % 4) * 0.9;
      // Plus visibles au milieu de leur montée, discrètes aux extrémités.
      final opacite = 0.22 + 0.26 * math.sin(math.pi * y);
      final couleur = i.isEven ? _or : Colors.white;

      canvas.drawCircle(
        Offset(w * (x0 + ondulation), h * y),
        rayon,
        Paint()..color = couleur.withValues(alpha: opacite),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PeintreFond ancien) => ancien.temps != temps;
}
