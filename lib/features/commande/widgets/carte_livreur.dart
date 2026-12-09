// =====================================================================
//  carte_livreur.dart : LE SUIVI DU LIVREUR, EN DIRECT (façon Glovo)
//
//  Affiché sur le ticket dès que la commande est « En livraison ».
//  Chaque nouvelle position GPS du livreur (Firestore) est poussée au
//  client instantanément : la carte, la distance restante, le temps
//  estimé et la barre de progression avancent SANS actualiser.
//
//   ┌──────────────────────────────────────┐
//   │        (carte)  🛵 ─ ─ ─ ─ 📍        │
//   └──────────────────────────────────────┘
//   Votre livreur arrive          ● En direct
//   ████████████░░░░░░░░░░  62 %
//   Arrivée estimée dans ~4 min
//   1,3 km restants · position il y a 8 s
//
//  Carte : flutter_map + fonds OpenStreetMap (gratuits, sans clé).
//  ⚠ En production, utiliser un fournisseur de fonds de carte (ou un
//  serveur à soi) : les serveurs publics d'OpenStreetMap limitent l'usage.
// =====================================================================

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_sizes.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/models.dart';
import '../commande_providers.dart';

/// Vitesse moyenne d'un deux-roues en ville : sert à estimer l'arrivée.
const double _vitesseKmH = 22;

class CarteLivreur extends ConsumerStatefulWidget {
  const CarteLivreur({super.key, required this.commande});

  final Commande commande;

  @override
  ConsumerState<CarteLivreur> createState() => _CarteLivreurState();
}

class _CarteLivreurState extends ConsumerState<CarteLivreur> {
  /// Distance livreur → client au premier point reçu : la progression
  /// est calculée à partir de là (100 % = arrivé).
  double? _distanceInitiale;

  bool get _enLivraison => widget.commande.statut == StatutCommande.enLivraison;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;
    final position = ref.watch(positionLivreurProvider(widget.commande.id)).value;
    final destination = ref.watch(pointLivraisonProvider(widget.commande.id)).value;

    final livreur = position == null
        ? null
        : LatLng(position.latitude, position.longitude);

    // Progression et arrivée estimée, tant que livreur ET destination
    // sont connus.
    double? progression;
    double? restantKm;
    int? minutes;
    if (livreur != null && destination != null) {
      final distance = const Distance();
      final maintenant = distance.as(LengthUnit.Kilometer, livreur, destination);
      final initiale = _distanceInitiale ??= maintenant;
      restantKm = maintenant;
      minutes = (maintenant / _vitesseKmH * 60).ceil().clamp(1, 999);
      progression = initiale <= 0.05
          ? 1
          : (1 - maintenant / initiale).clamp(0, 1).toDouble();
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (livreur != null)
            _Carte(livreur: livreur, destination: destination)
          else
            Container(
              height: 120,
              color: AppColors.primaireClair,
              alignment: Alignment.center,
              padding: const EdgeInsets.all(AppSpacing.m),
              child: Text(
                'Position du livreur en attente…',
                textAlign: TextAlign.center,
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.m),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.delivery_dining,
                      color: AppColors.primaireFonce,
                    ),
                    const SizedBox(width: AppSpacing.s),
                    Expanded(
                      child: Text(
                        'Votre livreur arrive',
                        style: textes.titleMedium,
                      ),
                    ),
                    if (_enLivraison) const _PastilleDirect(),
                  ],
                ),
                if (progression != null) ...[
                  const SizedBox(height: AppSpacing.s),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.petit),
                    child: LinearProgressIndicator(
                      value: progression,
                      minHeight: 8,
                      backgroundColor: AppColors.primaireClair,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Arrivée estimée dans ~$minutes min',
                          style: textes.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        '${(progression * 100).round()} %',
                        style: textes.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaireFonce,
                        ),
                      ),
                    ],
                  ),
                ],
                if (position != null)
                  Text(
                    [
                      if (restantKm != null) _texteDistance(restantKm),
                      'position ${formaterDepuis(position.misAJourLe)}',
                    ].join(' · '),
                    style: textes.bodySmall?.copyWith(
                      color: AppColors.texteSecondaire,
                    ),
                  )
                else
                  Text(
                    'Le suivi démarre dès que le livreur a le colis.',
                    style: textes.bodySmall?.copyWith(
                      color: AppColors.texteSecondaire,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _texteDistance(double km) {
    if (km < 1) return '${(km * 1000).round()} m restants';
    return '${km.toStringAsFixed(1).replaceAll('.', ',')} km restants';
  }
}

/// Petite pastille « ● En direct » (position poussée par Firestore).
class _PastilleDirect extends StatelessWidget {
  const _PastilleDirect();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.succesClair,
        borderRadius: BorderRadius.circular(AppRadius.petit),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 8, color: AppColors.succes),
          SizedBox(width: 4),
          Text(
            'En direct',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.succes,
            ),
          ),
        ],
      ),
    );
  }
}

/// La carte : livreur + destination, reliés par un trait, recentrée à
/// chaque nouvelle position (MapController.move).
class _Carte extends StatefulWidget {
  const _Carte({required this.livreur, this.destination});

  final LatLng livreur;
  final LatLng? destination;

  @override
  State<_Carte> createState() => _CarteState();
}

class _CarteState extends State<_Carte> {
  final _controleur = MapController();
  bool _prete = false; // la carte doit être affichée avant de pouvoir bouger

  @override
  void didUpdateWidget(covariant _Carte ancien) {
    super.didUpdateWidget(ancien);
    // Nouvelle position : on recentre la carte, en gardant le zoom choisi.
    if (_prete && ancien.livreur != widget.livreur) {
      _controleur.move(widget.livreur, _controleur.camera.zoom);
    }
  }

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final destination = widget.destination;

    return SizedBox(
      height: 240,
      child: FlutterMap(
        mapController: _controleur,
        options: MapOptions(
          initialCenter: widget.livreur,
          initialZoom: 15,
          onMapReady: () => _prete = true,
        ),
        children: [
          // Fonds de carte OpenStreetMap.
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'ci.marcheconnect.marche_connect',
          ),
          // Trait livreur → destination : on voit d'un coup d'œil le
          // chemin restant.
          if (destination != null)
            PolylineLayer(
              polylines: [
                Polyline(
                  points: [widget.livreur, destination],
                  strokeWidth: 4,
                  color: AppColors.primaire.withValues(alpha: 0.6),
                ),
              ],
            ),
          MarkerLayer(
            markers: [
              // Le client (destination exacte, si elle est connue).
              if (destination != null)
                Marker(
                  point: destination,
                  width: 40,
                  height: 40,
                  child: const Icon(
                    Icons.location_on,
                    color: AppColors.erreur,
                    size: 40,
                  ),
                ),
              // Le livreur : rond orange avec un scooter.
              Marker(
                point: widget.livreur,
                width: 48,
                height: 48,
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
          // Mention obligatoire des contributeurs OpenStreetMap, sous forme
          // d'une petite icône ⓘ qui se déplie (tient sur un petit écran).
          RichAttributionWidget(
            attributions: [
              TextSourceAttribution(
                'Contributeurs OpenStreetMap',
                onTap: () =>
                    launchUrl(Uri.https('www.openstreetmap.org', '/copyright')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
