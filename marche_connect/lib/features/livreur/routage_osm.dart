// =====================================================================
//  routage_osm.dart : ITINÉRAIRE INTELLIGENT avec OpenStreetMap
//
//  Remplace Google Maps. Trois briques gratuites basées sur OSM :
//   - OSRM   : calcule le trajet et les consignes (« tournez à droite »)
//   - Photon : transforme une adresse écrite en coordonnées GPS
//   - Centre de chaque commune : secours si l'adresse n'est pas trouvée
//
//  + SuiviTrajet : à chaque position GPS, calcule SANS réseau ce qui
//    reste à parcourir (distance, durée), la prochaine consigne, et si
//    le livreur s'est écarté de la route.
//
//  ⚠ Les serveurs ci-dessous sont des serveurs PUBLICS : très bien pour
//  développer et tester, mais pas pour la production (usage limité).
//  Pour le lancement : un fournisseur à base d'OSM (Geoapify, ORS,
//  MapTiler…) ou un serveur à vous. On change alors seulement l'adresse :
//    flutter run --dart-define=URL_ROUTAGE=https://...
//
//  ⚠ La durée est une estimation SANS circulation (embouteillages).
// =====================================================================

import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../../data/models/models.dart';
import '../../data/repositories/points_livraison_service.dart';

const String urlRoutage = String.fromEnvironment(
  'URL_ROUTAGE',
  defaultValue: 'https://router.project-osrm.org',
);

const String urlGeocodage = String.fromEnvironment(
  'URL_GEOCODAGE',
  defaultValue: 'https://photon.komoot.io',
);

// ---------------------------------------------------------------------
//  Centre approximatif de chaque commune (à affiner si besoin)
// ---------------------------------------------------------------------
extension CentreCommune on Commune {
  LatLng get centre => switch (this) {
    Commune.cocody => const LatLng(5.3544, -3.9877),
    Commune.abobo => const LatLng(5.4167, -4.0167),
    Commune.adjame => const LatLng(5.3667, -4.0267),
    Commune.treichville => const LatLng(5.2920, -4.0050),
    Commune.anyama => const LatLng(5.4944, -4.0514),
    Commune.attecoube => const LatLng(5.3333, -4.0333),
    Commune.bingerville => const LatLng(5.3556, -3.8886),
    Commune.koumassi => const LatLng(5.2993, -3.9505),
    Commune.marcory => const LatLng(5.3000, -3.9833),
    Commune.plateau => const LatLng(5.3236, -4.0194),
    Commune.portBouet => const LatLng(5.2536, -3.9272),
    Commune.songon => const LatLng(5.3167, -4.2667),
    Commune.yopougon => const LatLng(5.3333, -4.0833),
  };
}

// ---------------------------------------------------------------------
//  Résultats
// ---------------------------------------------------------------------

/// Une consigne : « Tournez à droite sur Boulevard X ».
class EtapeTrajet {
  const EtapeTrajet({
    required this.instruction,
    required this.type,
    required this.modificateur,
    required this.point,
  });

  final String instruction;

  /// Type OSRM : turn, roundabout, arrive, depart…
  final String type;

  /// Direction OSRM : left, right, slight left, uturn…
  final String? modificateur;

  /// Endroit où la manœuvre a lieu.
  final LatLng point;
}

/// Un trajet : les points à tracer, la distance, la durée, les consignes.
class Trajet {
  const Trajet({
    required this.points,
    required this.distanceMetres,
    required this.dureeSecondes,
    this.etapes = const [],
  });

  final List<LatLng> points;
  final double distanceMetres;
  final double dureeSecondes;
  final List<EtapeTrajet> etapes;
}

/// Une adresse trouvée.
class AdresseTrouvee {
  const AdresseTrouvee({
    required this.libelle,
    required this.point,
    this.approximative = false,
  });

  final String libelle;
  final LatLng point;

  /// Vrai si on a seulement trouvé le centre de la commune.
  final bool approximative;
}

// ---------------------------------------------------------------------
//  Suivi du livreur sur son trajet (calcul local, sans réseau)
// ---------------------------------------------------------------------

/// Où en est le livreur, à un instant donné.
class EtatSuivi {
  const EtatSuivi({
    required this.distanceRestante,
    required this.dureeRestante,
    required this.ecartRoute,
    required this.prochaine,
    required this.distanceProchaine,
  });

  /// Mètres restant à parcourir jusqu'à l'arrivée.
  final double distanceRestante;

  /// Secondes restantes (estimation proportionnelle, sans circulation).
  final double dureeRestante;

  /// Distance entre le livreur et la route prévue (mètres).
  /// Grande valeur = il s'est trompé de chemin → recalculer.
  final double ecartRoute;

  /// Prochaine consigne à venir (null si le trajet n'a pas de consignes).
  final EtapeTrajet? prochaine;

  /// Mètres jusqu'à cette prochaine consigne.
  final double distanceProchaine;
}

class SuiviTrajet {
  SuiviTrajet(this.trajet) {
    final p = trajet.points;
    _cumul = List<double>.filled(p.length, 0);
    for (var i = 1; i < p.length; i++) {
      _cumul[i] = _cumul[i - 1] + _distance.distance(p[i - 1], p[i]);
    }
    _longueur = _cumul.isEmpty ? 0 : _cumul.last;
    _abscissesEtapes = [
      for (final e in trajet.etapes) _abscisse(_projeter(e.point)),
    ];
  }

  final Trajet trajet;

  static const _distance = Distance();

  late final List<double> _cumul; // distance cumulée le long de la route
  late final double _longueur;
  late final List<double> _abscissesEtapes;

  /// Projette un point sur la route : segment le plus proche, position
  /// sur ce segment (0 à 1) et distance au segment (mètres).
  ({int segment, double t, double ecart}) _projeter(LatLng q) {
    final p = trajet.points;
    if (p.length < 2) return (segment: 0, t: 0, ecart: 0);

    // Mètres par degré, à la latitude du point.
    const metresParDegreLat = 110574.0;
    final metresParDegreLon = 111320.0 * cos(q.latitude * pi / 180);

    var meilleurSegment = 0;
    var meilleurT = 0.0;
    var meilleurEcart = double.infinity;

    for (var i = 0; i < p.length - 1; i++) {
      final ax = (p[i].longitude - q.longitude) * metresParDegreLon;
      final ay = (p[i].latitude - q.latitude) * metresParDegreLat;
      final bx = (p[i + 1].longitude - q.longitude) * metresParDegreLon;
      final by = (p[i + 1].latitude - q.latitude) * metresParDegreLat;

      final dx = bx - ax;
      final dy = by - ay;
      final longueurCarre = dx * dx + dy * dy;

      // Le point q est à l'origine (0,0) dans ce repère.
      var t = longueurCarre == 0 ? 0.0 : -(ax * dx + ay * dy) / longueurCarre;
      t = max(0.0, min(1.0, t));

      final px = ax + t * dx;
      final py = ay + t * dy;
      final ecart = sqrt(px * px + py * py);

      if (ecart < meilleurEcart) {
        meilleurEcart = ecart;
        meilleurSegment = i;
        meilleurT = t;
      }
    }
    return (segment: meilleurSegment, t: meilleurT, ecart: meilleurEcart);
  }

  /// Distance parcourue depuis le départ pour une projection donnée.
  double _abscisse(({int segment, double t, double ecart}) pr) {
    if (_cumul.length < 2) return 0;
    final longueurSegment = _cumul[pr.segment + 1] - _cumul[pr.segment];
    return _cumul[pr.segment] + pr.t * longueurSegment;
  }

  EtatSuivi evaluer(LatLng moi) {
    final pr = _projeter(moi);
    final parcouru = _abscisse(pr);
    final restante = max(0.0, _longueur - parcouru);
    final duree = _longueur > 0
        ? trajet.dureeSecondes * restante / _longueur
        : 0.0;

    // Prochaine consigne : la première (hors départ) encore devant nous.
    EtapeTrajet? prochaine;
    var distanceProchaine = restante;
    for (var k = 1; k < trajet.etapes.length; k++) {
      if (_abscissesEtapes[k] > parcouru + 5) {
        prochaine = trajet.etapes[k];
        distanceProchaine = _abscissesEtapes[k] - parcouru;
        break;
      }
    }

    return EtatSuivi(
      distanceRestante: restante,
      dureeRestante: duree,
      ecartRoute: pr.ecart,
      prochaine: prochaine,
      distanceProchaine: distanceProchaine,
    );
  }
}

// ---------------------------------------------------------------------
//  Service
// ---------------------------------------------------------------------
class RoutageOsm {
  const RoutageOsm._();

  /// Trajet en voiture/moto de [depart] à [arrivee], avec les consignes.
  /// Renvoie null si le calcul échoue (pas de réseau, serveur en panne…).
  static Future<Trajet?> calculerTrajet(LatLng depart, LatLng arrivee) async {
    try {
      final url = Uri.parse(
        '$urlRoutage/route/v1/driving/'
        '${depart.longitude},${depart.latitude};'
        '${arrivee.longitude},${arrivee.latitude}'
        '?overview=full&geometries=geojson&steps=true',
      );
      final reponse = await http.get(url).timeout(const Duration(seconds: 15));
      if (reponse.statusCode != 200) return null;

      final donnees = jsonDecode(reponse.body) as Map<String, dynamic>;
      final routes = donnees['routes'] as List?;
      if (routes == null || routes.isEmpty) return null;

      final route = routes.first as Map<String, dynamic>;
      final points = (route['geometry']['coordinates'] as List)
          .map(
            (c) => LatLng(
              (c[1] as num).toDouble(),
              (c[0] as num).toDouble(),
            ),
          )
          .toList();

      // Consignes de conduite.
      final etapes = <EtapeTrajet>[];
      for (final leg in (route['legs'] as List? ?? const [])) {
        for (final s in (leg['steps'] as List? ?? const [])) {
          final manoeuvre = s['maneuver'] as Map<String, dynamic>;
          final lieu = manoeuvre['location'] as List;
          final type = manoeuvre['type'] as String? ?? 'continue';
          final modificateur = manoeuvre['modifier'] as String?;
          final rue = (s['name'] as String?) ?? '';
          etapes.add(
            EtapeTrajet(
              instruction: _instruction(type, modificateur, rue),
              type: type,
              modificateur: modificateur,
              point: LatLng(
                (lieu[1] as num).toDouble(),
                (lieu[0] as num).toDouble(),
              ),
            ),
          );
        }
      }

      return Trajet(
        points: points,
        distanceMetres: (route['distance'] as num).toDouble(),
        dureeSecondes: (route['duration'] as num).toDouble(),
        etapes: etapes,
      );
    } catch (_) {
      return null;
    }
  }

  /// Traduit une manœuvre OSRM en français.
  static String _instruction(String type, String? modificateur, String rue) {
    final sur = rue.isEmpty ? '' : ' sur $rue';

    String direction() => switch (modificateur) {
      'left' => 'à gauche',
      'right' => 'à droite',
      'slight left' => 'légèrement à gauche',
      'slight right' => 'légèrement à droite',
      'sharp left' => 'franchement à gauche',
      'sharp right' => 'franchement à droite',
      _ => 'tout droit',
    };

    if (modificateur == 'uturn') return 'Faites demi-tour$sur';

    return switch (type) {
      'depart' => 'Partez$sur',
      'arrive' => 'Vous arrivez à destination',
      'roundabout' ||
      'rotary' ||
      'roundabout turn' ||
      'exit roundabout' ||
      'exit rotary' => 'Prenez le rond-point$sur',
      'fork' => 'À la bifurcation, serrez ${direction()}',
      'turn' ||
      'end of road' ||
      'on ramp' ||
      'off ramp' ||
      'merge' =>
        (modificateur == null || modificateur == 'straight')
            ? 'Continuez tout droit$sur'
            : 'Tournez ${direction()}$sur',
      _ => 'Continuez ${direction()}$sur',
    };
  }

  /// Cherche une adresse DANS une commune. Si Photon ne trouve rien (ou
  /// n'est pas joignable), on renvoie le centre de la commune, marqué
  /// « approximatif ». Ne renvoie null que s'il n'y a ni adresse
  /// exploitable ni commune.
  static Future<AdresseTrouvee?> chercherAdresse(
    String? texte,
    Commune? commune,
  ) async {
    final saisie = texte?.trim() ?? '';

    if (saisie.isNotEmpty) {
      // 1. Le client a déjà choisi le point exact (proposition ou carte) :
      //    on le retrouve tel quel.
      final exact = await PointsLivraison.chercher(saisie, commune);
      if (exact != null) {
        return AdresseTrouvee(libelle: saisie, point: exact);
      }

      // 2. Sinon : recherche d'adresse OpenStreetMap.
      final resultats = await suggestions(saisie, commune, limite: 1);
      if (resultats.isNotEmpty) return resultats.first;
    }

    if (commune != null) {
      return AdresseTrouvee(
        libelle: commune.libelle,
        point: commune.centre,
        approximative: true,
      );
    }
    return null;
  }

  /// Propositions d'adresses pendant la saisie (pour l'étape « champ
  /// d'adresse avec liste de suggestions »).
  static Future<List<AdresseTrouvee>> suggestions(
    String texte,
    Commune? commune, {
    int limite = 6,
  }) async {
    try {
      final parametres = <String, String>{
        // Le nom de la commune oriente la recherche vers la bonne zone.
        'q': [
          texte,
          if (commune != null) commune.libelle,
          'Abidjan',
        ].join(', '),
        'limit': '$limite',
        'lang': 'fr',
        if (commune != null) ...{
          // Biais de proximité : les résultats proches passent en premier.
          'lat': '${commune.centre.latitude}',
          'lon': '${commune.centre.longitude}',
        },
        // Zone de recherche : région d'Abidjan (ouest, sud, est, nord).
        'bbox': '-4.35,5.15,-3.80,5.55',
      };

      final url = Uri.parse(
        '$urlGeocodage/api/',
      ).replace(queryParameters: parametres);
      final reponse = await http.get(url).timeout(const Duration(seconds: 10));
      if (reponse.statusCode != 200) return const [];

      final donnees = jsonDecode(reponse.body) as Map<String, dynamic>;
      final elements = (donnees['features'] as List?) ?? const [];

      return [
        for (final e in elements)
          if (e is Map<String, dynamic>) _versAdresse(e),
      ];
    } catch (_) {
      return const [];
    }
  }

  static AdresseTrouvee _versAdresse(Map<String, dynamic> element) {
    final proprietes = (element['properties'] as Map<String, dynamic>?) ?? {};
    final c = (element['geometry']['coordinates'] as List);
    final libelle = [
      proprietes['name'],
      proprietes['street'],
      proprietes['district'],
      proprietes['city'],
    ].whereType<String>().where((s) => s.isNotEmpty).join(', ');

    return AdresseTrouvee(
      libelle: libelle.isEmpty ? 'Adresse trouvée' : libelle,
      point: LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()),
    );
  }
}