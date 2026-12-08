// =====================================================================
//  champ_adresse_osm.dart : ADRESSE DE LIVRAISON AVEC PROPOSITIONS
//
//   Adresse ou point de repère
//   ┌──────────────────────────────────────────┐
//   │ Angré 8e tr…                             │
//   └──────────────────────────────────────────┘
//    📍 Angré 8e tranche, Cocody
//    📍 Angré Château, Cocody
//    [🗺 Placer sur la carte]  (✓ Position enregistrée)
//
//  - Les propositions viennent d'OpenStreetMap (Photon) et dépendent de la
//    COMMUNE de livraison choisie juste au-dessus.
//  - Elles apparaissent dès 3 lettres, après une courte pause de frappe.
//  - À Abidjan, OpenStreetMap est encore incomplet : si rien n'est trouvé,
//    le client garde son point de repère écrit, ou place le point sur la
//    carte. Ce point est enregistré avec la commande pour le livreur.
// =====================================================================

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../data/models/models.dart';
import '../../livreur/routage_osm.dart';

class ChampAdresseOsm extends StatefulWidget {
  const ChampAdresseOsm({
    super.key,
    required this.commune,
    required this.valeurInitiale,
    required this.point,
    required this.onTexte,
    required this.onChoisie,
    required this.onRetirerPoint,
    this.messageErreur,
  });

  /// Commune de livraison : oriente les propositions.
  final Commune? commune;

  /// Texte déjà saisi (quand on revient sur l'écran).
  final String valeurInitiale;

  /// Point GPS déjà choisi (proposition ou carte), s'il y en a un.
  final LatLng? point;

  /// Le client tape du texte.
  final ValueChanged<String> onTexte;

  /// Le client choisit une proposition ou place un point sur la carte.
  final void Function(String libelle, LatLng point) onChoisie;

  /// Le client retire la position enregistrée.
  final VoidCallback onRetirerPoint;

  final String? messageErreur;

  @override
  State<ChampAdresseOsm> createState() => _ChampAdresseOsmState();
}

class _ChampAdresseOsmState extends State<ChampAdresseOsm> {
  late final TextEditingController _texte = TextEditingController(
    text: widget.valeurInitiale,
  );
  Timer? _pause;
  List<AdresseTrouvee> _propositions = const [];
  bool _recherche = false;
  bool _rechercheFaite = false;
  int _numeroRecherche = 0; // pour ignorer les réponses arrivées en retard

  @override
  void didUpdateWidget(covariant ChampAdresseOsm ancien) {
    super.didUpdateWidget(ancien);
    // Commune changée : les anciennes propositions ne valent plus.
    if (ancien.commune != widget.commune) {
      _pause?.cancel();
      _numeroRecherche++;
      _propositions = const [];
      _recherche = false;
      _rechercheFaite = false;
    }
  }

  @override
  void dispose() {
    _pause?.cancel();
    _texte.dispose();
    super.dispose();
  }

  /// Lance la recherche 0,45 s après la dernière frappe.
  void _chercherPlusTard(String texte) {
    _pause?.cancel();
    final saisie = texte.trim();

    if (widget.commune == null || saisie.length < 3) {
      _numeroRecherche++;
      _propositions = const [];
      _recherche = false;
      _rechercheFaite = false;
      return;
    }

    _pause = Timer(const Duration(milliseconds: 450), () async {
      final numero = ++_numeroRecherche;
      if (mounted) setState(() => _recherche = true);

      final resultats = await RoutageOsm.suggestions(
        saisie,
        widget.commune,
        limite: 5,
      );

      if (!mounted || numero != _numeroRecherche) return;
      setState(() {
        _propositions = resultats;
        _recherche = false;
        _rechercheFaite = true;
      });
    });
  }

  void _choisir(AdresseTrouvee adresse) {
    _pause?.cancel();
    _numeroRecherche++;
    _texte.text = adresse.libelle;
    _texte.selection = TextSelection.collapsed(offset: _texte.text.length);
    setState(() {
      _propositions = const [];
      _recherche = false;
      _rechercheFaite = false;
    });
    widget.onChoisie(adresse.libelle, adresse.point);
  }

  Future<void> _placerSurCarte() async {
    final point = await Navigator.of(context, rootNavigator: true).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => ChoisirPointScreen(
          commune: widget.commune,
          pointInitial: widget.point,
        ),
      ),
    );
    if (point == null || !mounted) return;

    // On garde le texte déjà écrit (point de repère) s'il y en a un.
    final actuel = _texte.text.trim();
    final libelle = actuel.length >= 5 ? actuel : 'Point placé sur la carte';
    _texte.text = libelle;
    setState(() => _propositions = const []);
    widget.onChoisie(libelle, point);
  }

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    final saisie = _texte.text.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _texte,
          onChanged: (texte) {
            widget.onTexte(texte);
            setState(() => _chercherPlusTard(texte));
          },
          maxLines: 2,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: 'Adresse ou point de repère',
            hintText: 'Ex. : Angré 8e tranche, derrière la pharmacie',
            prefixIcon: const Icon(Icons.home),
            errorText: widget.messageErreur,
            helperText: widget.commune == null
                ? 'Choisissez d’abord la commune pour voir des propositions.'
                : null,
            helperMaxLines: 2,
          ),
        ),
        if (_recherche)
          const Padding(
            padding: EdgeInsets.only(top: AppSpacing.xs),
            child: LinearProgressIndicator(),
          ),
        if (_propositions.isNotEmpty)
          Card(
            margin: const EdgeInsets.only(top: AppSpacing.xs),
            child: Column(
              children: [
                for (final a in _propositions)
                  ListTile(
                    dense: true,
                    leading: const Icon(Icons.place_outlined),
                    title: Text(
                      a.libelle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () => _choisir(a),
                  ),
              ],
            ),
          ),
        if (_rechercheFaite &&
            !_recherche &&
            _propositions.isEmpty &&
            saisie.length >= 3)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              'Aucune adresse trouvée. Gardez votre point de repère écrit, '
              'ou placez le point sur la carte.',
              style: textes.bodySmall?.copyWith(
                color: AppColors.texteSecondaire,
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.s,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TextButton.icon(
              onPressed: _placerSurCarte,
              icon: const Icon(Icons.map_outlined),
              label: Text(
                widget.point == null
                    ? 'Placer sur la carte'
                    : 'Modifier sur la carte',
              ),
            ),
            if (widget.point != null)
              InputChip(
                avatar: const Icon(
                  Icons.check_circle,
                  size: 18,
                  color: AppColors.succes,
                ),
                label: const Text('Position enregistrée'),
                onDeleted: widget.onRetirerPoint,
              ),
          ],
        ),
      ],
    );
  }
}

// =====================================================================
//  ChoisirPointScreen : « Touchez la carte à l'endroit de la livraison »
// =====================================================================
class ChoisirPointScreen extends StatefulWidget {
  const ChoisirPointScreen({super.key, this.commune, this.pointInitial});

  final Commune? commune;
  final LatLng? pointInitial;

  @override
  State<ChoisirPointScreen> createState() => _ChoisirPointScreenState();
}

class _ChoisirPointScreenState extends State<ChoisirPointScreen> {
  static const _centreAbidjan = LatLng(5.3600, -4.0083);

  final _controleur = MapController();
  LatLng? _point;

  @override
  void initState() {
    super.initState();
    _point = widget.pointInitial;
  }

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  void _message(String texte) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texte)));
  }

  /// Place le repère sur la position actuelle du téléphone.
  Future<void> _maPosition() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _message('Activez la localisation (GPS) du téléphone.');
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _message('Autorisez la localisation pour utiliser votre position.');
        return;
      }
      final position = await Geolocator.getCurrentPosition();
      final point = LatLng(position.latitude, position.longitude);
      if (!mounted) return;
      setState(() => _point = point);
      _controleur.move(point, 17);
    } catch (_) {
      if (mounted) _message('Position indisponible pour le moment.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    final depart =
        widget.pointInitial ?? widget.commune?.centre ?? _centreAbidjan;

    return Scaffold(
      appBar: AppBar(title: const Text('Placer le point de livraison')),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _controleur,
                  options: MapOptions(
                    initialCenter: depart,
                    initialZoom: widget.pointInitial != null ? 17 : 14,
                    onTap: (_, point) => setState(() => _point = point),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'ci.marcheconnect.marche_connect',
                    ),
                    if (_point != null)
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: _point!,
                            width: 48,
                            height: 48,
                            alignment: Alignment.topCenter,
                            child: const Icon(
                              Icons.location_on,
                              color: AppColors.erreur,
                              size: 48,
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
                Positioned(
                  right: AppSpacing.m,
                  bottom: AppSpacing.xl + AppSpacing.m,
                  child: FloatingActionButton.small(
                    heroTag: 'ma_position_point',
                    tooltip: 'Ma position',
                    onPressed: _maPosition,
                    child: const Icon(Icons.my_location),
                  ),
                ),
              ],
            ),
          ),
          Material(
            elevation: 8,
            color: AppColors.surface,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.m),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _point == null
                          ? 'Touchez la carte à l’endroit exact de la livraison.'
                          : 'Point placé. Touchez ailleurs pour le déplacer.',
                      style: textes.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.s),
                    FilledButton.icon(
                      onPressed: _point == null
                          ? null
                          : () => Navigator.of(context).pop(_point),
                      icon: const Icon(Icons.check),
                      label: const Text('Confirmer ce point'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}