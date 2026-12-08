// =====================================================================
//  main.dart : POINT D'ENTRÉE de l'application
//
//  C'est le premier fichier exécuté quand on lance l'application.
//  Il démarre MarcheConnectApp à l'intérieur d'un ProviderScope.
//
//  Objectif : AUCUNE attente avant l'écran de lancement. `main()` ne fait
//  que l'indispensable en local (stockage du téléphone), puis affiche
//  immédiatement la photo de chargement. Firebase démarre en parallèle,
//  pendant que l'écran de lancement est visible.
// =====================================================================

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'core/config.dart';
import 'core/design/ecran_demarrage.dart';
import 'core/design/fond_decoratif.dart';
import 'core/firebase_pret.dart';
import 'core/images_disponibles.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/identite.dart';
import 'data/local/stockage_local.dart';
import 'data/repositories/providers.dart';
import 'features/legal/bandeau_cookies.dart';
import 'features/legal/consentement_provider.dart';

/// `main()` est la toute première fonction appelée par Dart.
Future<void> main() async {
  // Obligatoire avant tout appel au système (stockage…) fait avant runApp.
  WidgetsFlutterBinding.ensureInitialized();

  // POLICE du site (Manrope). Les tests ne passent pas par main() : ils
  // gardent la police par défaut et n'ont pas besoin d'Internet.
  AppPolice.googleFonts = true;

  // SÉCURITÉ : refuse de démarrer si une adresse n'est pas en HTTPS.
  verifierConfigurationSecurisee();

  // PWA : adresses « propres » dans le navigateur, sans « # ».
  //   avec    : https://marche-connect.ci/etal/e-1
  //   sans    : https://marche-connect.ci/#/etal/e-1
  // Important pour les QR plastifiés : l'adresse imprimée doit être simple.
  // (Sans effet sur Android et iOS.)
  usePathUrlStrategy();

  // MODE HORS LIGNE (étape 15) : ouvre le stockage du téléphone (Hive).
  // Lecture locale, quasi instantanée.
  final stockage = await StockageHive.ouvrir();

  runApp(
    // ProviderScope = le « réservoir » de Riverpod. Tous les providers
    // (session, repositories, routeur…) vivent à l'intérieur.
    // Il doit envelopper TOUTE l'application.
    ProviderScope(
      // On remplace le stockage en mémoire (par défaut) par le vrai.
      overrides: [stockageLocalProvider.overrideWithValue(stockage)],
      child: const MarcheConnectApp(),
    ),
  );

  // APRÈS la première image seulement : Firebase et le manifeste d'images
  // se préparent pendant que la photo de lancement est affichée.
  unawaited(assurerFirebase());
  unawaited(ImagesDisponibles.charger());
}

/// Le widget « racine » : il enveloppe toute l'application.
///
/// ConsumerWidget = StatelessWidget qui peut lire des providers (`ref`).
class MarcheConnectApp extends ConsumerWidget {
  const MarcheConnectApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // `.router` : c'est go_router qui décide quel écran afficher.
    return MaterialApp.router(
      title: 'MARCHÉ_CONNECT',
      debugShowCheckedModeBanner: false,

      // ---------- NAVIGATION (étape 7) ----------
      routerConfig: ref.watch(routerProvider),

      // ---------- THÈME (étape 3) ----------
      theme: AppTheme.clair,

      // ---------- LANGUE FRANÇAISE (UX-02) ----------
      locale: const Locale('fr', 'CI'),
      supportedLocales: const [Locale('fr', 'CI'), Locale('fr')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],

      // ---------- IDENTITÉ : bande du drapeau en haut de TOUS les écrans ----------
      // `builder` enveloppe chaque écran. On place :
      //   1. la zone de la barre d'état du téléphone (heure, batterie) en vert ;
      //   2. la bande orange | blanc | vert ;
      //   3. l'écran, sans la marge du haut (déjà occupée par 1 et 2).
      //   4. en bas, le BANDEAU DE CONSENTEMENT aux cookies, tant que
      //      l'utilisateur n'a pas choisi (l'écran remonte au-dessus).
      builder: (context, ecran) {
        final margeHaut = MediaQuery.paddingOf(context).top;
        final bandeauVisible =
            ref.watch(consentementProvider) == ChoixConsentement.aDemander;
        // BackdropGroup : tous les panneaux de verre partagent UN calcul de
        // flou (performances sur les petits téléphones).
        // Le démarrage se fait en DEUX temps seulement :
        //   1. la photo du marché, PLEIN ÉCRAN, avec une barre de chargement ;
        //   2. l'application, en fondu (pas de page intermédiaire).
        return AvecEcranDemarrage(
          child: BackdropGroup(
            child: ColoredBox(
              color: couleurFondVert,
              child: Column(
                children: [
                  Container(height: margeHaut, color: AppColors.primaireFonce),
                  const BandeDrapeau(),
                  Expanded(
                    child: MediaQuery.removePadding(
                      context: context,
                      removeTop: true,
                      // Le bandeau occupe déjà le bas (barre de gestes du téléphone).
                      removeBottom: bandeauVisible,
                      child: ecran!,
                    ),
                  ),
                  const BandeauCookies(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
