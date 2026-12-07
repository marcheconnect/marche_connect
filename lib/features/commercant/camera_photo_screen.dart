// =====================================================================
//  camera_photo_screen.dart : la CAMÉRA pour photographier un article
//
//   ┌──────────────────────────────┐
//   │ ✕                        🔄  │   ← fermer / changer de caméra
//   │                              │
//   │        aperçu en direct      │
//   │                              │
//   │            ( ◯ )             │   ← déclencheur
//   └──────────────────────────────┘
//   Après la prise : [ Reprendre ] [ Utiliser cette photo ]
//
//  Marche sur téléphone ET sur ordinateur (navigateur : le navigateur
//  demande d'abord l'autorisation d'utiliser la caméra).
//  Si la caméra est refusée ou absente : message clair + bouton « Galerie ».
//  La photo est renvoyée au format « data:image/jpeg;base64,… ».
// =====================================================================

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/app_sizes.dart';

class CameraPhotoScreen extends StatefulWidget {
  const CameraPhotoScreen({super.key});

  @override
  State<CameraPhotoScreen> createState() => _CameraPhotoScreenState();
}

class _CameraPhotoScreenState extends State<CameraPhotoScreen> {
  List<CameraDescription> _cameras = const [];
  CameraController? _controleur;
  int _index = 0;
  String? _erreur;
  Uint8List? _octets; // photo prise (aperçu avant validation)
  bool _flash = false; // petit éclair blanc quand on déclenche
  bool _enCours = false;

  @override
  void initState() {
    super.initState();
    _demarrer();
  }

  @override
  void dispose() {
    _controleur?.dispose();
    super.dispose();
  }

  /// Ouvre la caméra (par défaut celle de l'arrière, sinon la première).
  Future<void> _demarrer({int? index}) async {
    setState(() => _erreur = null);
    try {
      if (_cameras.isEmpty) _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        if (mounted) {
          setState(() => _erreur = "Aucune caméra n'a été trouvée sur cet appareil.");
        }
        return;
      }
      _index =
          index ??
          _cameras.indexWhere((c) => c.lensDirection == CameraLensDirection.back);
      if (_index < 0) _index = 0;

      final ancien = _controleur;
      final nouveau = CameraController(
        _cameras[_index],
        ResolutionPreset.medium,
        enableAudio: false,
      );
      if (mounted) setState(() => _controleur = null);
      await ancien?.dispose();
      await nouveau.initialize();
      if (!mounted) {
        await nouveau.dispose();
        return;
      }
      setState(() => _controleur = nouveau);
    } on CameraException catch (e) {
      if (mounted) setState(() => _erreur = _messageErreur(e));
    } catch (_) {
      if (mounted) setState(() => _erreur = "Impossible d'ouvrir la caméra.");
    }
  }

  String _messageErreur(CameraException e) {
    if (e.code.startsWith('CameraAccessDenied') ||
        e.code == 'CameraAccessRestricted') {
      return "L'accès à la caméra est refusé. Autorisez-le dans les réglages du navigateur ou du téléphone, puis réessayez.";
    }
    return "Impossible d'ouvrir la caméra.";
  }

  Future<void> _prendre() async {
    final c = _controleur;
    if (c == null || !c.value.isInitialized || _enCours) return;
    setState(() {
      _enCours = true;
      _flash = true;
    });
    try {
      final fichier = await c.takePicture();
      final octets = await fichier.readAsBytes();
      if (!mounted) return;
      setState(() => _octets = octets);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('La photo a échoué. Réessayez.')),
        );
      }
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
    await Future<void>.delayed(const Duration(milliseconds: 160));
    if (mounted) setState(() => _flash = false);
  }

  /// Secours : choisir une photo déjà enregistrée.
  Future<void> _galerie() async {
    try {
      final fichier = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 900,
        maxHeight: 900,
        imageQuality: 75,
      );
      if (fichier == null || !mounted) return;
      final octets = await fichier.readAsBytes();
      if (!mounted) return;
      Navigator.of(context).pop('data:image/jpeg;base64,${base64Encode(octets)}');
    } catch (_) {
      // Rien : l'écran reste ouvert.
    }
  }

  void _utiliser() {
    Navigator.of(
      context,
    ).pop('data:image/jpeg;base64,${base64Encode(_octets!)}');
  }

  @override
  Widget build(BuildContext context) {
    final rond = IconButton.styleFrom(
      backgroundColor: Colors.black54,
      foregroundColor: Colors.white,
    );

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // ---------- Image : aperçu en direct, photo prise, ou attente ----------
            Positioned.fill(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: _contenu(),
              ),
            ),

            // ---------- Éclair blanc au déclenchement ----------
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedOpacity(
                  opacity: _flash ? 0.85 : 0,
                  duration: const Duration(milliseconds: 120),
                  child: const ColoredBox(color: Colors.white),
                ),
              ),
            ),

            // ---------- Barre du haut ----------
            Positioned(
              top: AppSpacing.s,
              left: AppSpacing.s,
              right: AppSpacing.s,
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Fermer',
                    style: rond,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                  const Spacer(),
                  if (_octets == null && _cameras.length > 1)
                    IconButton(
                      tooltip: 'Changer de caméra',
                      style: rond,
                      onPressed: () => _demarrer(index: (_index + 1) % _cameras.length),
                      icon: const Icon(Icons.cameraswitch),
                    ),
                ],
              ),
            ),

            // ---------- Bas : déclencheur, ou validation ----------
            if (_erreur == null)
              Positioned(
                left: 0,
                right: 0,
                bottom: AppSpacing.l,
                child: _octets == null
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            "Cadrez l'article, puis touchez le bouton",
                            style: TextStyle(color: Colors.white, fontSize: 15),
                          ),
                          const SizedBox(height: AppSpacing.m),
                          _Declencheur(onTap: _prendre, occupe: _enCours),
                        ],
                      )
                    : Wrap(
                        alignment: WrapAlignment.center,
                        spacing: AppSpacing.m,
                        runSpacing: AppSpacing.s,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => setState(() => _octets = null),
                            icon: const Icon(Icons.refresh),
                            label: const Text('Reprendre'),
                          ),
                          FilledButton.icon(
                            onPressed: _utiliser,
                            icon: const Icon(Icons.check),
                            label: const Text('Utiliser cette photo'),
                          ),
                        ],
                      ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _contenu() {
    final c = _controleur;
    if (_erreur != null) {
      return Center(
        key: const ValueKey('erreur'),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.l),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.videocam_off, color: Colors.white70, size: 56),
              const SizedBox(height: AppSpacing.m),
              Text(
                _erreur!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 16),
              ),
              const SizedBox(height: AppSpacing.m),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: AppSpacing.s,
                runSpacing: AppSpacing.s,
                children: [
                  FilledButton.icon(
                    onPressed: () => _demarrer(),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Réessayer'),
                  ),
                  OutlinedButton.icon(
                    onPressed: _galerie,
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Galerie'),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }
    if (_octets != null) {
      return Center(
        key: const ValueKey('photo'),
        child: Image.memory(_octets!, fit: BoxFit.contain),
      );
    }
    if (c != null && c.value.isInitialized) {
      return Center(key: const ValueKey('direct'), child: CameraPreview(c));
    }
    return const Center(
      key: ValueKey('attente'),
      child: CircularProgressIndicator(color: Colors.white),
    );
  }
}

/// Le gros bouton rond : il « s'enfonce » quand on appuie.
class _Declencheur extends StatefulWidget {
  const _Declencheur({required this.onTap, required this.occupe});

  final VoidCallback onTap;
  final bool occupe;

  @override
  State<_Declencheur> createState() => _DeclencheurState();
}

class _DeclencheurState extends State<_Declencheur> {
  bool _appuye = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Prendre la photo',
      child: GestureDetector(
        onTapDown: (_) => setState(() => _appuye = true),
        onTapCancel: () => setState(() => _appuye = false),
        onTapUp: (_) => setState(() => _appuye = false),
        onTap: widget.occupe ? null : widget.onTap,
        child: AnimatedScale(
          scale: _appuye ? 0.88 : 1,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: Container(
            width: 78,
            height: 78,
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 4),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.occupe ? Colors.white54 : Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
