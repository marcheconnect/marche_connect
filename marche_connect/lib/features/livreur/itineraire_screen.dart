// =====================================================================
//  itineraire_screen.dart : ITINÉRAIRE INTELLIGENT DANS L'APPLICATION
//
//   ┌ ↱ Tournez à droite sur Bd Latrille ────────┐
//   │   Dans 250 m                                │
//   ├─────────────────────────────────────────────┤
//   │ (carte OpenStreetMap)                       │
//   │   🛵 vous ━━━━━━━━━━━━━━━━━━━━ 📍 client     │
//   ├─────────────────────────────────────────────┤
//   │ 11 min · 3,2 km                             │
//   │ Arrivée vers 14:32                          │
//   └─────────────────────────────────────────────┘
//
//  - On ne quitte jamais l'application (plus de Google Maps).
//  - Départ = position GPS actuelle, mise à jour pendant qu'on roule.
//  - Distance et durée restantes se mettent à jour à chaque position.
//  - Prochaine consigne affichée, avec la distance.
//  - « Presque arrivé » (moins de 250 m) et « Arrivé » (moins de 50 m),
//    avec une vibration.
//  - Si le livreur s'écarte de la route : le trajet est recalculé.
// =====================================================================

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_sizes.dart';
import '../../data/models/models.dart';
import 'routage_osm.dart';
import 'source_position.dart';

class ItineraireScreen extends StatefulWidget {
  const ItineraireScreen({
    super.key,
    required this.titre,
    this.adresse,
    this.commune,
    this.destination,
  });

  /// Titre de l'écran : « Livrer : Awa Traoré », « Récupérer : Étal… ».
  final String titre;

  /// Adresse ou point de repère écrit (« derrière la pharmacie… »).
  final String? adresse;

  /// Commune de la destination : oriente la recherche de l'adresse.
  final Commune? commune;

  /// Coordonnées exactes, si on les connaît (alors pas de recherche).
  final LatLng? destination;

  @override
  State<ItineraireScreen> createState() => _ItineraireScreenState();
}

class _ItineraireScreenState extends State<ItineraireScreen> {
  /// Abidjan : centre de la carte avant de connaître les positions.
  static const _centreAbidjan = LatLng(5.3600, -4.0083);

  /// Au-delà de cet écart à la route (mètres), on recalcule le trajet.
  static const _ecartMax = 80.0;

  /// Seuils d'alerte (mètres).
  static const _seuilProche = 250.0;
  static const _seuilArrive = 50.0;

  /// Pause minimale entre deux appels au serveur de routage.
  static const _pauseEntreCalculs = Duration(seconds: 8);

  final _controleur = MapController();
  StreamSubscription<Coordonnees>? _abonnement;

  bool _carteListe = false;
  bool _dejaAjuste = false;
  bool _calculEnCours = false;
  bool _rechercheEnCours = true;
  bool _suivre = false; // la carte suit le livreur
  DateTime? _dernierCalcul;

  bool _alerteProcheFaite = false;
  bool _alerteArriveFaite = false;

  LatLng? _moi;
  AdresseTrouvee? _arrivee;
  Trajet? _trajet;
  SuiviTrajet? _suivi;
  EtatSuivi? _etat;

  String? _erreurGps;
  bool _trajetEchoue = false;

  @override
  void initState() {
    super.initState();
    _demarrer();
  }

  @override
  void dispose() {
    _abonnement?.cancel();
    _controleur.dispose();
    super.dispose();
  }

  // -------------------------------------------------------------------
  //  Démarrage : trouver l'arrivée + suivre le GPS
  // -------------------------------------------------------------------
  Future<void> _demarrer() async {
    setState(() {
      _erreurGps = null;
      _trajetEchoue = false;
      _rechercheEnCours = true;
    });

    _suivreGps();
    await _trouverArrivee();
  }

  Future<void> _trouverArrivee() async {
    final connue = widget.destination;
    final AdresseTrouvee? trouvee = connue != null
        ? AdresseTrouvee(
            libelle: widget.adresse ?? 'Destination',
            point: connue,
          )
        : await RoutageOsm.chercherAdresse(widget.adresse, widget.commune);

    if (!mounted) return;
    setState(() {
      _arrivee = trouvee;
      _rechercheEnCours = false;
    });
    _calculerTrajet();
  }

  void _suivreGps() {
    _abonnement?.cancel();
    _abonnement = const SourceGps().suivre().listen(
      (p) {
        if (!mounted) return;
        setState(() {
          _moi = LatLng(p.latitude, p.longitude);
          _erreurGps = null;
        });
        _mettreAJourEtat();
      },
      onError: (Object e) {
        if (!mounted) return;
        setState(() {
          _erreurGps = e is PositionIndisponible
              ? e.message
              : 'Position indisponible. Vérifiez le GPS du téléphone.';
        });
      },
    );
  }

  // -------------------------------------------------------------------
  //  À chaque nouvelle position : où en est-on ?
  // -------------------------------------------------------------------
  void _mettreAJourEtat() {
    final moi = _moi;
    if (moi == null) return;

    final suivi = _suivi;
    if (suivi == null) {
      _calculerTrajet(); // pas encore de trajet : on essaie d'en calculer un
    } else {
      final etat = suivi.evaluer(moi);
      setState(() => _etat = etat);
      // Hors route : le livreur a pris un autre chemin.
      if (etat.ecartRoute > _ecartMax) _calculerTrajet();
    }

    _alertes();

    if (_suivre && _carteListe) {
      _controleur.move(moi, _controleur.camera.zoom);
    }
  }

  /// Distance restante : celle du trajet si on l'a, sinon à vol d'oiseau.
  double? _distanceRestante() {
    final etat = _etat;
    if (etat != null) return etat.distanceRestante;
    final moi = _moi;
    final arrivee = _arrivee?.point;
    if (moi == null || arrivee == null) return null;
    return const Distance().distance(moi, arrivee);
  }

  /// « Presque arrivé » et « Arrivé » : une vibration, une seule fois.
  void _alertes() {
    final d = _distanceRestante();
    if (d == null) return;

    if (!_alerteProcheFaite && d < _seuilProche) {
      _alerteProcheFaite = true;
      HapticFeedback.heavyImpact();
    }
    if (!_alerteArriveFaite && d < _seuilArrive) {
      _alerteArriveFaite = true;
      HapticFeedback.vibrate();
    }
    // Reparti loin (nouveau trajet) : les alertes se réarment.
    if (d > _seuilProche * 2) {
      _alerteProcheFaite = false;
      _alerteArriveFaite = false;
    }
  }

  // -------------------------------------------------------------------
  //  Calcul du trajet (OSRM)
  // -------------------------------------------------------------------
  Future<void> _calculerTrajet() async {
    final depart = _moi;
    final arrivee = _arrivee?.point;
    if (depart == null || arrivee == null || _calculEnCours) return;

    // On ménage le serveur public : une pause entre deux calculs.
    final dernier = _dernierCalcul;
    if (dernier != null &&
        DateTime.now().difference(dernier) < _pauseEntreCalculs) {
      return;
    }

    _calculEnCours = true;
    _dernierCalcul = DateTime.now();
    final trajet = await RoutageOsm.calculerTrajet(depart, arrivee);
    _calculEnCours = false;

    if (!mounted) return;
    setState(() {
      if (trajet != null) {
        _trajet = trajet;
        _suivi = SuiviTrajet(trajet);
        _etat = _suivi!.evaluer(_moi ?? depart);
      }
      _trajetEchoue = trajet == null && _trajet == null;
    });
    _alertes();
    _ajusterCarte();
  }

  /// Cadre la carte sur tout le trajet, une seule fois.
  void _ajusterCarte() {
    if (!_carteListe || _dejaAjuste) return;

    final points = <LatLng>[
      if (_trajet != null) ..._trajet!.points,
      if (_trajet == null && _moi != null) _moi!,
      if (_arrivee != null) _arrivee!.point,
    ];
    if (points.isEmpty) return;

    _dejaAjuste = true;
    if (points.length == 1) {
      _controleur.move(points.first, 15);
      return;
    }
    _controleur.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints(points),
        padding: const EdgeInsets.fromLTRB(48, 120, 48, 48),
      ),
    );
  }

  void _basculerSuivi() {
    final moi = _moi;
    setState(() => _suivre = !_suivre);
    if (_suivre && moi != null && _carteListe) _controleur.move(moi, 17);
  }

  // -------------------------------------------------------------------
  //  Mise en forme
  // -------------------------------------------------------------------
  String _distance(double metres) => metres < 1000
      ? '${metres.round()} m'
      : '${(metres / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';

  /// « Dans 250 m » : arrondi à 10 m pour ne pas faire clignoter.
  String _distanceArrondie(double metres) => metres < 1000
      ? '${((metres / 10).round() * 10).clamp(10, 990)} m'
      : _distance(metres);

  String _duree(double secondes) {
    final minutes = (secondes / 60).round();
    if (minutes < 60) return '${minutes < 1 ? 1 : minutes} min';
    return '${minutes ~/ 60} h ${(minutes % 60).toString().padLeft(2, '0')}';
  }

  String _heureArrivee(double secondes) {
    final t = DateTime.now().add(Duration(seconds: secondes.round()));
    return '${t.hour.toString().padLeft(2, '0')}:'
        '${t.minute.toString().padLeft(2, '0')}';
  }

  IconData _icone(EtapeTrajet e) {
    if (e.type == 'arrive') return Icons.flag;
    if (e.type.contains('roundabout') || e.type == 'rotary') {
      return Icons.roundabout_right;
    }
    return switch (e.modificateur) {
      'left' => Icons.turn_left,
      'right' => Icons.turn_right,
      'slight left' => Icons.turn_slight_left,
      'slight right' => Icons.turn_slight_right,
      'sharp left' => Icons.turn_sharp_left,
      'sharp right' => Icons.turn_sharp_right,
      'uturn' => Icons.u_turn_left,
      _ => Icons.straight,
    };
  }

  // -------------------------------------------------------------------
  //  Affichage
  // -------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.titre)),
      body: Column(
        children: [
          Expanded(child: _carte()),
          _panneau(context),
        ],
      ),
    );
  }

  Widget _carte() {
    return Stack(
      children: [
        FlutterMap(
          mapController: _controleur,
          options: MapOptions(
            initialCenter:
                widget.destination ?? widget.commune?.centre ?? _centreAbidjan,
            initialZoom: 13,
            onMapReady: () {
              _carteListe = true;
              _ajusterCarte();
            },
            // Si le livreur déplace la carte avec le doigt : on arrête de
            // la recentrer automatiquement.
            onPositionChanged: (camera, aUnGeste) {
              if (aUnGeste && _suivre) setState(() => _suivre = false);
            },
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'ci.marcheconnect.marche_connect',
            ),
            if (_trajet != null)
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: _trajet!.points,
                    strokeWidth: 6,
                    color: AppColors.bouton,
                    borderStrokeWidth: 2,
                    borderColor: Colors.white,
                  ),
                ],
              ),
            MarkerLayer(
              markers: [
                if (_arrivee != null)
                  Marker(
                    point: _arrivee!.point,
                    width: 48,
                    height: 48,
                    alignment: Alignment.topCenter,
                    child: const Icon(
                      Icons.location_on,
                      color: AppColors.erreur,
                      size: 48,
                    ),
                  ),
                if (_moi != null)
                  Marker(
                    point: _moi!,
                    width: 44,
                    height: 44,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                      child: const Icon(
                        Icons.delivery_dining,
                        color: AppColors.surAccent,
                      ),
                    ),
                  ),
              ],
            ),
            // Mention obligatoire des contributeurs OpenStreetMap.
            RichAttributionWidget(
              attributions: [
                TextSourceAttribution(
                  'Contributeurs OpenStreetMap',
                  onTap: () => launchUrl(
                    Uri.https('www.openstreetmap.org', '/copyright'),
                  ),
                ),
              ],
            ),
          ],
        ),
        // Bandeau du haut : consigne, « presque arrivé » ou « arrivé ».
        Positioned(
          top: AppSpacing.s,
          left: AppSpacing.s,
          right: AppSpacing.s,
          child: _bandeau(),
        ),
        // Bouton « suivre ma position ».
        Positioned(
          right: AppSpacing.m,
          bottom: AppSpacing.xl + AppSpacing.m,
          child: FloatingActionButton.small(
            heroTag: 'suivre_itineraire',
            tooltip: _suivre ? 'Arrêter le suivi' : 'Suivre ma position',
            backgroundColor: _suivre ? AppColors.bouton : null,
            foregroundColor: _suivre ? Colors.white : null,
            onPressed: _basculerSuivi,
            child: Icon(_suivre ? Icons.navigation : Icons.my_location),
          ),
        ),
      ],
    );
  }

  Widget _bandeau() {
    final d = _distanceRestante();
    if (d == null) return const SizedBox.shrink();

    final textes = Theme.of(context).textTheme;

    Widget carte({
      required Color fond,
      required Color texte,
      required IconData icone,
      required String titre,
      String? sousTitre,
    }) {
      return Material(
        color: fond,
        elevation: 6,
        borderRadius: BorderRadius.circular(AppRadius.moyen),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.m),
          child: Row(
            children: [
              Icon(icone, color: texte, size: 36),
              const SizedBox(width: AppSpacing.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      titre,
                      style: textes.titleMedium?.copyWith(
                        color: texte,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (sousTitre != null)
                      Text(
                        sousTitre,
                        style: textes.bodyMedium?.copyWith(color: texte),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (d < _seuilArrive) {
      return carte(
        fond: AppColors.succes,
        texte: Colors.white,
        icone: Icons.check_circle,
        titre: 'Vous êtes arrivé',
        sousTitre: widget.adresse,
      );
    }
    if (d < _seuilProche) {
      return carte(
        fond: AppColors.accent,
        texte: AppColors.surAccent,
        icone: Icons.notifications_active,
        titre: 'Vous êtes presque arrivé',
        sousTitre: 'Encore ${_distanceArrondie(d)}',
      );
    }

    final etat = _etat;
    final prochaine = etat?.prochaine;
    if (etat == null || prochaine == null) return const SizedBox.shrink();

    return carte(
      fond: AppColors.primaireFonce,
      texte: Colors.white,
      icone: _icone(prochaine),
      titre: prochaine.instruction,
      sousTitre: 'Dans ${_distanceArrondie(etat.distanceProchaine)}',
    );
  }

  /// Bandeau du bas : durée, distance, heure d'arrivée, messages utiles.
  Widget _panneau(BuildContext context) {
    final textes = Theme.of(context).textTheme;

    // Valeurs en direct si on les a, sinon celles du trajet complet.
    final distance = _etat?.distanceRestante ?? _trajet?.distanceMetres;
    final duree = _etat?.dureeRestante ?? _trajet?.dureeSecondes;

    String? message;
    var peutReessayer = false;
    if (_erreurGps != null) {
      message = _erreurGps;
      peutReessayer = true;
    } else if (!_rechercheEnCours && _arrivee == null) {
      message = 'Adresse introuvable. Appelez le client pour la préciser.';
    } else if (_trajetEchoue) {
      message = 'Itinéraire indisponible pour le moment (réseau ?).';
      peutReessayer = true;
    } else if (_arrivee?.approximative ?? false) {
      message =
          'Adresse précise introuvable : repère placé au centre de '
          '${widget.commune?.libelle ?? 'la commune'}. '
          'Demandez le point de repère au client.';
    }

    return Material(
      color: AppColors.surface,
      elevation: 8,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.m),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (distance != null && duree != null) ...[
                Text(
                  '${_duree(duree)} · ${_distance(distance)}',
                  style: textes.titleLarge,
                ),
                Text(
                  'Arrivée vers ${_heureArrivee(duree)}',
                  style: textes.bodyMedium?.copyWith(
                    color: AppColors.texteSecondaire,
                  ),
                ),
              ] else if (_rechercheEnCours ||
                  (_moi == null && _erreurGps == null))
                Row(
                  children: [
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    ),
                    const SizedBox(width: AppSpacing.s),
                    Expanded(
                      child: Text(
                        _rechercheEnCours
                            ? "Recherche de l'adresse…"
                            : 'Recherche de votre position…',
                        style: textes.titleMedium,
                      ),
                    ),
                  ],
                ),
              if ((widget.adresse ?? '').trim().isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(widget.adresse!, style: textes.bodyMedium),
              ],
              if (message != null) ...[
                const SizedBox(height: AppSpacing.s),
                Text(
                  message,
                  style: textes.bodySmall?.copyWith(
                    color: AppColors.texteSecondaire,
                  ),
                ),
              ],
              if (peutReessayer) ...[
                const SizedBox(height: AppSpacing.s),
                OutlinedButton.icon(
                  onPressed: _demarrer,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Réessayer'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
