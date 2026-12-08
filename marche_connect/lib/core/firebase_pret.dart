// =====================================================================
//  firebase_pret.dart : DÉMARRAGE DE FIREBASE, HORS DU CHEMIN CRITIQUE
//
//  Firebase n'est plus initialisé AVANT l'affichage : l'écran de
//  lancement apparaît immédiatement (aucune page sombre d'attente).
//  L'initialisation démarre juste après la première image et les
//  dépôts Firestore attendent `assurerFirebase()` avant de lire.
// =====================================================================

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';

Future<void>? _pret;

/// Initialise Firebase une seule fois (les appels suivants réutilisent
/// le même travail). Un échec (hors ligne…) ne bloque pas l'application :
/// le mode démonstration prend le relais.
Future<void> assurerFirebase() => _pret ??= _initialiser();

/// Vrai dès que Firebase est réellement disponible (serveur configuré et
/// initialisé). Faux en mode démonstration et dans les tests.
bool get firebasePrete => Firebase.apps.isNotEmpty;

Future<void> _initialiser() async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (erreur) {
    // On oublie l'échec pour qu'un prochain écran puisse réessayer.
    _pret = null;
    debugPrint('[Firebase] Initialisation impossible : $erreur');
  }
}
