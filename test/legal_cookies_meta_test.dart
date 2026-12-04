// =====================================================================
//  legal_cookies_meta_test.dart : conditions générales, bandeau de
//  consentement aux cookies, titres de page, photos manquantes
// =====================================================================

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:marche_connect/core/images_disponibles.dart';
import 'package:marche_connect/core/meta/meta_page.dart';
import 'package:marche_connect/core/router/app_router.dart';
import 'package:marche_connect/core/router/redirection.dart';
import 'package:marche_connect/core/router/routes.dart';
import 'package:marche_connect/core/widgets/photo_produit.dart';
import 'package:marche_connect/data/repositories/providers.dart';
import 'package:marche_connect/features/legal/consentement_provider.dart';
import 'package:marche_connect/features/legal/texte_conditions.dart';

import 'helpers.dart';

void main() {
  group('Conditions générales', () {
    test('Page publique et texte complet', () {
      expect(calculerRedirection(null, Uri.parse(Routes.conditions)), isNull);
      final titres = sectionsConditions.map((s) => s.titre).join(' ');
      for (final mot in ['commande', 'Paiement', 'livraison', 'Annulation', 'Problème', 'Droit']) {
        expect(titres.toLowerCase(), contains(mot.toLowerCase()));
      }
    });

    testWidgets('Adresse directe /conditions', (tester) async {
      final c = conteneurDeTest();
      await lancerApp(tester, c);
      c.read(routerProvider).go(Routes.conditions);
      await tester.pumpAndSettle();
      expect(find.text("Conditions générales d'utilisation et de vente"), findsOneWidget);
    });

    testWidgets('Lien depuis la connexion', (tester) async {
      final c = conteneurDeTest();
      await lancerApp(tester, c);
      c.read(routerProvider).go(Routes.connexion);
      await tester.pumpAndSettle();
      await tester.tapOnText(find.textRange.ofSubstring('conditions générales'));
      await tester.pumpAndSettle();
      expect(find.text('1. Qui sommes-nous ?'), findsOneWidget);
    });
  });

  group('Bandeau de consentement aux cookies', () {
    testWidgets('Affiché au premier lancement ; « Essentiels uniquement » le ferme et est mémorisé',
        (tester) async {
      final c = conteneurDeTest(avecBandeauCookies: true);
      await lancerApp(tester, c);
      expect(find.text('Vos données sur cet appareil'), findsOneWidget);

      await tester.tap(find.text('Essentiels uniquement'));
      await tester.pumpAndSettle();
      expect(find.text('Vos données sur cet appareil'), findsNothing);
      expect(c.read(consentementProvider), ChoixConsentement.essentielsSeulement);
      expect(c.read(mesureAudienceAutoriseeProvider), isFalse);
      // Choix enregistré sur l'appareil (preuve du consentement).
      expect(c.read(stockageLocalProvider).lire(cleConsentement), contains('essentielsSeulement'));
    });

    testWidgets('« Tout accepter » autorise la mesure d\'audience', (tester) async {
      final c = conteneurDeTest(avecBandeauCookies: true);
      await lancerApp(tester, c);
      await tester.tap(find.text('Tout accepter'));
      await tester.pumpAndSettle();
      expect(c.read(mesureAudienceAutoriseeProvider), isTrue);
    });

    testWidgets('« Gérer les cookies » fait réapparaître le bandeau', (tester) async {
      final c = conteneurDeTest(); // choix déjà fait
      await lancerApp(tester, c);
      expect(find.text('Vos données sur cet appareil'), findsNothing);
      // Le lien est tout en bas de l'accueil : on fait défiler jusqu'à lui.
      await tester.scrollUntilVisible(
        find.textContaining('Gérer les cookies', findRichText: true),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      // … puis on l'amène ENTIÈREMENT à l'écran avant de le toucher.
      await tester.ensureVisible(find.textContaining('Gérer les cookies', findRichText: true));
      await tester.pumpAndSettle();
      await tester.tapOnText(find.textRange.ofSubstring('Gérer les cookies'));
      await tester.pumpAndSettle();
      expect(find.text('Vos données sur cet appareil'), findsOneWidget);
    });
  });

  group('Titres et descriptions meta', () {
    test('Titre complet et description limitée à 155 caractères', () {
      expect(titreComplet('Mon panier'), 'Mon panier | MARCHÉ_CONNECT');
      expect(limiterTexte('a' * 300, 155).length, 155);
    });

    testWidgets('Chaque page a son propre titre (onglet du navigateur)', (tester) async {
      final c = conteneurDeTest();
      await lancerApp(tester, c);
      String titre() => tester.widget<Title>(find.byType(Title).last).title;

      expect(titre(), "Étals des marchés d'Abidjan | MARCHÉ_CONNECT");
      c.read(routerProvider).push(Routes.etal('e-1'));
      await tester.pumpAndSettle();
      expect(titre(), 'Étal de Mariam · Adjamé | MARCHÉ_CONNECT');
      expect(find.byType(MetaPage), findsWidgets);
    });
  });

  group('Liens cassés : photos pas encore ajoutées', () {
    tearDown(() => ImagesDisponibles.definirPourTests(null));

    testWidgets('Une photo absente n\'est pas demandée : icône directement', (tester) async {
      ImagesDisponibles.definirPourTests({'assets/images/produits/existe.jpg'});
      await tester.pumpWidget(const MaterialApp(
        home: PhotoProduit(url: 'assets/images/produits/absente.jpg', iconeRemplacement: Icons.eco),
      ));
      expect(find.byType(Image), findsNothing); // aucune requête → pas de 404
      expect(find.byIcon(Icons.eco), findsOneWidget);
    });
  });
}
