// =====================================================================
//  statut_livreur.dart : EN LIGNE / HORS LIGNE (comme Glovo)
//
//   ┌──────────────────────────────────────────┐
//   │ 🟢 Vous êtes en ligne            [ ● ──] │
//   │ Vous recevez les courses près de vous.    │
//   └──────────────────────────────────────────┘
//
//  - EN LIGNE  : le livreur voit les courses disponibles et le serveur peut
//    lui proposer en priorité les courses proches de lui.
//  - HORS LIGNE : il ne voit plus les courses disponibles et ne reçoit rien.
//  - Sa position est enregistrée (collection « livreurs_en_ligne ») tant
//    qu'il est en ligne ET que l'appli est ouverte. Sans nouvelle depuis
//    10 minutes, le serveur le considère comme absent.
// =====================================================================

import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_sizes.dart';
import '../../data/models/models.dart';
import '../auth/session_provider.dart';

// ---------------------------------------------------------------------
//  Service (Firestore)
// ---------------------------------------------------------------------
class StatutLivreurService {
  const StatutLivreurService._();

  static DocumentReference<Map<String, dynamic>> _document(String uid) =>
      FirebaseFirestore.instance.collection('livreurs_en_ligne').doc(uid);

  /// Mon statut, en direct (vrai = en ligne).
  static Stream<bool> enLigneEnDirect(String uid) {
    // Mode démonstration / tests : le livreur est considéré en ligne.
    if (Firebase.apps.isEmpty) return Stream.value(true);
    return _document(uid).snapshots().map((d) => d.data()?['enLigne'] == true);
  }

  /// Passe en ligne ou hors ligne, avec ma position si on la connaît.
  static Future<void> definir({
    required Utilisateur livreur,
    required bool enLigne,
    LatLng? position,
  }) {
    return _document(livreur.id).set({
      'livreurId': livreur.id,
      'nom': livreur.nom,
      'commune': livreur.commune?.name,
      'enLigne': enLigne,
      'latitude': position?.latitude,
      'longitude': position?.longitude,
      'misAJourLe': FieldValue.serverTimestamp(),
    });
  }

  /// « Je suis toujours là » : rafraîchit l'heure (et la position).
  static Future<void> pulser([LatLng? position]) async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;
      await _document(uid).update({
        'misAJourLe': FieldValue.serverTimestamp(),
        if (position != null) 'latitude': position.latitude,
        if (position != null) 'longitude': position.longitude,
      });
    } catch (_) {}
  }

  /// Passe hors ligne sans rien demander d'autre (changement de profil…).
  static Future<void> mettreHorsLigne() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;
      await _document(uid).update({
        'enLigne': false,
        'misAJourLe': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
  }
}

/// Suis-je en ligne ?
final enLigneProvider = StreamProvider.autoDispose<bool>((ref) {
  final id = ref.watch(sessionProvider.select((u) => u?.id));
  if (id == null) return Stream.value(false);
  return StatutLivreurService.enLigneEnDirect(id);
});

/// Position actuelle du téléphone, ou null (GPS éteint, refusé, trop long…).
Future<LatLng?> positionActuelle() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) return null;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }
    final p = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 8),
      ),
    );
    return LatLng(p.latitude, p.longitude);
  } catch (_) {
    return null;
  }
}

// ---------------------------------------------------------------------
//  L'interrupteur « En ligne / Hors ligne »
// ---------------------------------------------------------------------
class InterrupteurEnLigne extends ConsumerStatefulWidget {
  const InterrupteurEnLigne({super.key});

  @override
  ConsumerState<InterrupteurEnLigne> createState() =>
      _InterrupteurEnLigneState();
}

class _InterrupteurEnLigneState extends ConsumerState<InterrupteurEnLigne> {
  bool _enCours = false;

  Future<void> _changer(bool enLigne) async {
    final livreur = ref.read(sessionProvider);
    if (livreur == null) return;
    final messages = ScaffoldMessenger.of(context);

    setState(() => _enCours = true);
    try {
      final position = enLigne ? await positionActuelle() : null;
      await StatutLivreurService.definir(
        livreur: livreur,
        enLigne: enLigne,
        position: position,
      );
      if (enLigne && position == null) {
        messages.showSnackBar(
          const SnackBar(
            content: Text(
              'Vous êtes en ligne, mais votre position est inconnue : '
              'activez le GPS pour recevoir les courses proches.',
            ),
          ),
        );
      }
    } catch (_) {
      messages.showSnackBar(
        const SnackBar(
          content: Text('Changement impossible. Vérifiez votre connexion.'),
        ),
      );
    }
    if (mounted) setState(() => _enCours = false);
  }

  @override
  Widget build(BuildContext context) {
    final enLigne = ref.watch(enLigneProvider).value ?? false;

    return Card(
      child: SwitchListTile(
        value: enLigne,
        onChanged: _enCours ? null : _changer,
        secondary: Icon(
          Icons.circle,
          size: 20,
          color: enLigne ? AppColors.succes : AppColors.texteSecondaire,
        ),
        title: Text(
          enLigne ? 'Vous êtes en ligne' : 'Vous êtes hors ligne',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          enLigne
              ? 'Vous recevez les courses près de vous.'
              : 'Passez en ligne pour voir et recevoir des courses.',
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------
//  Suivi invisible de la position, tant qu'on est en ligne
// ---------------------------------------------------------------------
class SuiveurPositionEnLigne extends ConsumerStatefulWidget {
  const SuiveurPositionEnLigne({super.key});

  @override
  ConsumerState<SuiveurPositionEnLigne> createState() =>
      _SuiveurPositionEnLigneState();
}

class _SuiveurPositionEnLigneState
    extends ConsumerState<SuiveurPositionEnLigne> {
  StreamSubscription<Position>? _abonnement;
  Timer? _rythme;
  LatLng? _derniere;
  DateTime _dernierEnvoi = DateTime.fromMillisecondsSinceEpoch(0);

  Future<void> _demarrer() async {
    if (_abonnement != null) return;
    // Demande la permission si besoin (et vérifie que le GPS est allumé).
    if (await positionActuelle() == null || !mounted) return;
    if (_abonnement != null) return;

    _abonnement =
        Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 120, // on n'envoie qu'après 120 m de déplacement
          ),
        ).listen((p) {
          _derniere = LatLng(p.latitude, p.longitude);
          // Pas plus d'un envoi toutes les 45 secondes.
          if (DateTime.now().difference(_dernierEnvoi).inSeconds >= 45) {
            _dernierEnvoi = DateTime.now();
            StatutLivreurService.pulser(_derniere);
          }
        }, onError: (_) {});

    // Même à l'arrêt, on signale « je suis là » toutes les 3 minutes.
    _rythme = Timer.periodic(
      const Duration(minutes: 3),
      (_) => StatutLivreurService.pulser(_derniere),
    );
  }

  void _arreter() {
    _abonnement?.cancel();
    _abonnement = null;
    _rythme?.cancel();
    _rythme = null;
  }

  @override
  void dispose() {
    _arreter();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enLigne = ref.watch(enLigneProvider).value ?? false;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (enLigne) {
        _demarrer();
      } else {
        _arreter();
      }
    });
    return const SizedBox.shrink();
  }
}

/// Petit rappel visuel utilisé dans les listes (point vert / gris).
class PastilleStatut extends StatelessWidget {
  const PastilleStatut({super.key, required this.enLigne});

  final bool enLigne;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppSpacing.s,
      height: AppSpacing.s,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: enLigne ? AppColors.succes : AppColors.texteSecondaire,
      ),
    );
  }
}
