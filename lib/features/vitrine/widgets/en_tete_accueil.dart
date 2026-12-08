// =====================================================================
//  en_tete_accueil.dart : LE GRAND PANNEAU D'ACCUEIL (page d'accueil client)
//
//   ┌────────────────────────────────────────────┐
//   │ ✦ MARCHÉ CONNECT                  ✦        │
//   │ Bonjour Awa !                  (  sac doré │
//   │ Le meilleur du marché          flottant,   │
//   │ à portée de main               arcs dorés, │
//   │ [ Créer un compte ]            étincelles) │
//   ├────────────────────────────────────────────┤
//   │ 🛡 Paiement      ⚡ Livraison    🤝 Proximité │
//   │   sécurisé         rapide         garantie  │
//   └────────────────────────────────────────────┘
//
//  - Fond vert profond en dégradé, liseré doré, ombre portée.
//  - Le sac du logo flotte doucement ; des arcs dorés, des étincelles et
//    une lueur passante donnent de la vie (cycle de 9 secondes).
//  - Visiteur : bouton doré « Créer un compte ». Connecté : « Bonjour [prénom] ».
//  - Le mouvement s'arrête si le téléphone demande de réduire les animations.
//  - Image : assets/images/sac_marque.png (si elle manque, le panneau
//    s'affiche quand même, avec le filigrane de sacs d'avant).
// =====================================================================

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design/mise_en_page.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../auth/session_provider.dart';

const Color _or = Color(0xFFF2B01E);

class EnTeteAccueil extends ConsumerStatefulWidget {
  const EnTeteAccueil({super.key});

  @override
  ConsumerState<EnTeteAccueil> createState() => _EnTeteAccueilState();
}

class _EnTeteAccueilState extends ConsumerState<EnTeteAccueil>
    with SingleTickerProviderStateMixin {
  late final AnimationController _temps = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 9),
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
      _temps.value = 0.25;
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
    final utilisateur = ref.watch(sessionProvider);
    final prenom = utilisateur?.nom.trim().split(' ').first;
    final visiteur = utilisateur == null;
    final large = MediaQuery.sizeOf(context).width >= Ecran.tablette;

    return Semantics(
      container: true,
      label: 'Accueil Marché Connect',
      child: Container(
        margin: const EdgeInsets.fromLTRB(
          AppSpacing.m,
          AppSpacing.m,
          AppSpacing.m,
          0,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.grand),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF021F12), Color(0xFF04512C), Color(0xFF0A7A41)],
          ),
          border: Border.all(color: _or.withValues(alpha: 0.55), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF001D10).withValues(alpha: 0.38),
              blurRadius: 26,
              offset: const Offset(0, 12),
            ),
            BoxShadow(
              color: _or.withValues(alpha: 0.14),
              blurRadius: 34,
              spreadRadius: -10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Haut(
              temps: _temps,
              prenom: prenom,
              visiteur: visiteur,
              large: large,
            ),
            const _BandeauAtouts(),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
//  Partie haute : décor animé + sac + texte
// ---------------------------------------------------------------------
class _Haut extends StatelessWidget {
  const _Haut({
    required this.temps,
    required this.prenom,
    required this.visiteur,
    required this.large,
  });

  final Animation<double> temps;
  final String? prenom;
  final bool visiteur;
  final bool large;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final largeurSac = large ? 300.0 : box.maxWidth * 0.50;

        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            // ---------- Décor : lueur, arcs dorés, étincelles ----------
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(painter: _PeintreHero(temps)),
              ),
            ),

            // ---------- Le sac du logo, qui flotte ----------
            Positioned(
              right: large ? 18 : -10,
              bottom: large ? 10 : 4,
              width: largeurSac,
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: temps,
                  builder: (context, enfant) {
                    final a = 2 * math.pi * temps.value;
                    return Transform.translate(
                      offset: Offset(0, -7 * math.sin(a)),
                      child: Transform.rotate(
                        angle: 0.025 * math.sin(a + 0.8),
                        child: enfant,
                      ),
                    );
                  },
                  child: Image.asset(
                    'assets/images/sac_marque.png',
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => Opacity(
                      opacity: 0.5,
                      child: Image.asset(
                        'assets/images/sacs_filigrane.png',
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // ---------- Le texte ----------
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: large ? 236 : 218),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  large ? 32 : 22,
                  large ? 30 : 24,
                  large ? 32 : 20,
                  large ? 28 : 22,
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: large ? 400 : box.maxWidth * 0.72,
                    ),
                    child: _Texte(
                      prenom: prenom,
                      visiteur: visiteur,
                      large: large,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Texte extends StatelessWidget {
  const _Texte({
    required this.prenom,
    required this.visiteur,
    required this.large,
  });

  final String? prenom;
  final bool visiteur;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final salut = prenom == null || prenom!.isEmpty
        ? 'Bonjour !'
        : 'Bonjour $prenom !';

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Petite étiquette de la marque.
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _or.withValues(alpha: 0.55)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.shopping_bag_outlined, size: 14, color: _or),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'MARCHÉ CONNECT',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _or,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          salut,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Colors.white,
            fontSize: large ? 38 : 31,
            height: 1.08,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.9,
            shadows: [
              Shadow(
                color: Colors.black.withValues(alpha: 0.35),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text.rich(
          TextSpan(
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.96),
              fontSize: large ? 19 : 16.5,
              height: 1.3,
              fontWeight: FontWeight.w500,
            ),
            children: const [
              TextSpan(text: 'Le meilleur du marché\n'),
              TextSpan(
                text: 'à portée de main',
                style: TextStyle(color: _or, fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
        if (visiteur) ...[
          const SizedBox(height: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: _or,
              foregroundColor: AppColors.surAccent,
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              shape: const StadiumBorder(),
              elevation: 6,
              shadowColor: _or.withValues(alpha: 0.55),
              textStyle: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
            onPressed: () =>
                context.push('${Routes.connexion}?mode=inscription'),
            icon: const Icon(Icons.person_add_alt_1, size: 20),
            label: const Text('Créer un compte'),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------
//  Bandeau du bas : les 3 atouts
// ---------------------------------------------------------------------
class _BandeauAtouts extends StatelessWidget {
  const _BandeauAtouts();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.24),
        border: Border(top: BorderSide(color: _or.withValues(alpha: 0.30))),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            const Expanded(
              child: _Atout(
                icone: Icons.verified_user_outlined,
                texte: 'Paiement\nsécurisé',
              ),
            ),
            _separateur(),
            const Expanded(
              child: _Atout(icone: Icons.bolt, texte: 'Livraison\nrapide'),
            ),
            _separateur(),
            const Expanded(
              child: _Atout(
                icone: Icons.handshake_outlined,
                texte: 'Proximité\ngarantie',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _separateur() => Container(
    width: 1,
    margin: const EdgeInsets.symmetric(vertical: 2),
    color: _or.withValues(alpha: 0.35),
  );
}

class _Atout extends StatelessWidget {
  const _Atout({required this.icone, required this.texte});

  final IconData icone;
  final String texte;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icone, color: _or, size: 22),
        const SizedBox(height: 4),
        Text(
          texte,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11.5,
            height: 1.2,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------
//  Le décor animé : lueur dorée, arcs, lueur passante, étincelles
// ---------------------------------------------------------------------
class _PeintreHero extends CustomPainter {
  _PeintreHero(this.temps) : super(repaint: temps);

  final Animation<double> temps;

  @override
  void paint(Canvas canvas, Size taille) {
    final t = temps.value;
    final a = 2 * math.pi * t;
    final w = taille.width;
    final h = taille.height;

    // ---------- 1. Lueur dorée derrière le sac ----------
    final centreLueur = Offset(w * 0.78, h * 0.52);
    final rayonLueur = h * (0.95 + 0.04 * math.sin(a));
    canvas.drawCircle(
      centreLueur,
      rayonLueur,
      Paint()
        ..shader = RadialGradient(
          colors: [
            _or.withValues(alpha: 0.30),
            AppColors.vertDrapeau.withValues(alpha: 0.12),
            Colors.transparent,
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(Rect.fromCircle(center: centreLueur, radius: rayonLueur)),
    );

    // ---------- 2. Deux grands arcs dorés (orbites du logo) ----------
    void arc(double decalage, double epaisseur, double alpha) {
      final dy = h * 0.035 * math.sin(a + decalage);
      final chemin = Path()
        ..moveTo(-w * 0.08, h * (0.98 + decalage * 0.02) + dy)
        ..cubicTo(
          w * 0.22,
          h * 0.42 + dy,
          w * 0.64,
          h * 0.16 - dy,
          w * 1.08,
          h * (0.50 + decalage * 0.03),
        );
      canvas.drawPath(
        chemin,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = epaisseur
          ..strokeCap = StrokeCap.round
          ..shader = LinearGradient(
            colors: [
              _or.withValues(alpha: 0),
              _or.withValues(alpha: alpha),
              _or.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromLTWH(0, 0, w, h)),
      );
    }

    arc(0.0, 2.6, 0.55);
    arc(0.9, 1.4, 0.35);

    // ---------- 3. Lueur qui traverse le panneau ----------
    final x = (t * 1.7 - 0.35) * w; // part de la gauche, sort à droite
    final bande = Path()
      ..moveTo(x, 0)
      ..lineTo(x + w * 0.16, 0)
      ..lineTo(x + w * 0.16 - h * 0.35, h)
      ..lineTo(x - h * 0.35, h)
      ..close();
    canvas.drawPath(
      bande,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: 0.10),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromLTWH(x - h * 0.35, 0, w * 0.16 + h * 0.35, h)),
    );

    // ---------- 4. Étincelles à quatre branches (scintillent) ----------
    void etincelle(Offset p, double r, double phase, double vitesse) {
      final eclat = 0.5 + 0.5 * math.sin(a * vitesse + phase); // 0 → 1
      final taille = r * (0.55 + 0.45 * eclat);
      final alpha = 0.25 + 0.65 * eclat;

      final chemin = Path()
        ..moveTo(p.dx, p.dy - taille)
        ..quadraticBezierTo(p.dx, p.dy, p.dx + taille, p.dy)
        ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy + taille)
        ..quadraticBezierTo(p.dx, p.dy, p.dx - taille, p.dy)
        ..quadraticBezierTo(p.dx, p.dy, p.dx, p.dy - taille)
        ..close();
      canvas.drawPath(chemin, Paint()..color = Colors.white.withValues(alpha: alpha));
      canvas.drawCircle(
        p,
        taille * 0.22,
        Paint()..color = _or.withValues(alpha: alpha),
      );
    }

    etincelle(Offset(w * 0.52, h * 0.16), 9, 0.0, 1);
    etincelle(Offset(w * 0.94, h * 0.12), 12, 1.7, 2);
    etincelle(Offset(w * 0.64, h * 0.82), 7, 3.1, 1);
    etincelle(Offset(w * 0.34, h * 0.90), 6, 4.4, 2);
    etincelle(Offset(w * 0.88, h * 0.80), 8, 5.3, 1);

    // ---------- 5. Fines particules dorées qui montent ----------
    for (var i = 0; i < 12; i++) {
      final graine = i * 12.9898 + 3.0;
      final x0 = (math.sin(graine) * 43758.5453).abs() % 1.0;
      final tours = 1 + (i % 2);
      final y = 1.0 - ((t * tours + x0 * 3.7) % 1.0);
      final opacite = 0.15 + 0.30 * math.sin(math.pi * y);
      canvas.drawCircle(
        Offset(w * (0.30 + 0.70 * x0), h * y),
        1.2 + (i % 3) * 0.7,
        Paint()..color = _or.withValues(alpha: opacite),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PeintreHero ancien) => ancien.temps != temps;
}
