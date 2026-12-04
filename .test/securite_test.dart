
// =====================================================================
//  securite_test.dart : garde-fous SÉCURITÉ, HTTPS et LIENS
//
//  Ces tests lisent les fichiers du projet. Ils échouent si quelqu'un
//  ajoute par erreur une clé secrète, une adresse http:// ou un lien
//  vers un fichier qui n'existe pas.
// =====================================================================

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:marche_connect/core/config.dart';
import 'package:marche_connect/core/router/routes.dart';

/// Tous les fichiers Dart de lib/ (chemin → contenu).
Map<String, String> fichiersLib() => {
      for (final f in Directory('lib')
          .listSync(recursive: true)
          .whereType<File>())
        if (f.path.endsWith('.dart')) f.path: f.readAsStringSync(),
    };

void main() {
  group('Clés secrètes', () {
    test('Aucune clé, aucun jeton ni mot de passe dans le front', () {
      // Motifs de clés connus : Stripe, Google, AWS, jetons « Bearer »,
      // clés privées, variables « secret = ... ».
      final motifs = [
        RegExp(r'sk_(live|test)_[0-9A-Za-z]{10,}'),
        // Les clés API Firebase (AIza...) sont publiques dans une application cliente.
        RegExp(r'AKIA[0-9A-Z]{16}'),
        RegExp(r'Bearer\s+[A-Za-z0-9\-_.]{20,}'),
        RegExp(r'-----BEGIN [A-Z ]*PRIVATE KEY-----'),
        RegExp(
          r'''(api[_-]key|secret|password|token)\s*[:=]\s*['"][^'"]{8,}['"]''',
          caseSensitive: false,
        ),
      ];

      final dossiers = ['lib', 'web', 'android/app/src', 'ios/Runner'];

      for (final dossier in dossiers) {
        for (final f
            in Directory(dossier).listSync(recursive: true).whereType<File>()) {
          if (!RegExp(r'\.(dart|html|json|xml|plist|js)$').hasMatch(f.path)) {
            continue;
          }

          final texte = f.readAsStringSync();

          for (final m in motifs) {
            expect(
              m.hasMatch(texte),
              isFalse,
              reason: 'Clé suspecte dans ${f.path} (${m.pattern})',
            );
          }
        }
      }
    });
test('L’ancien code OTP de démonstration est absent du code de l’application', () {
  final texte = fichiersLib().values.join('\n');

  expect(texte, isNot(contains('CODE_OTP_DEMO')));
  expect(texte, isNot(contains('codeOtpDemo')));
});

    test('.gitignore bloque les fichiers de secrets', () {
      final ignore = File('.gitignore').readAsStringSync();

      for (final motif in [
        '.env',
        '*.jks',
        'android/key.properties',
        'google-services.json',
      ]) {
        expect(ignore, contains(motif));
      }
    });
  });

  group('HTTPS', () {
    test('Adresses configurées en https', () {
      expect(estHttps(urlPubliqueApp), isTrue);
      expect(estHttps(urlApi), isTrue);
      expect(verifierConfigurationSecurisee, returnsNormally);
      expect(estHttps('http://exemple.ci'), isFalse);
    });

    test('Aucune adresse http:// dans le code', () {
      fichiersLib().forEach((chemin, texte) {
        expect(
          texte.contains('http://'),
          isFalse,
          reason: 'http:// dans $chemin',
        );
        expect(
          RegExp(r"Uri\.http\(").hasMatch(texte),
          isFalse,
          reason: 'Uri.http dans $chemin',
        );
      });
    });

    test('Android refuse le trafic non chiffré', () {
      expect(
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
        contains('android:usesCleartextTraffic="false"'),
      );
    });

    test('iOS : aucune exception à App Transport Security', () {
      expect(
        File('ios/Runner/Info.plist').readAsStringSync(),
        isNot(contains('NSAllowsArbitraryLoads')),
      );
    });

    test('PWA : upgrade-insecure-requests et en-tête HSTS', () {
      expect(
        File('web/index.html').readAsStringSync(),
        contains('upgrade-insecure-requests'),
      );
      expect(
        File('web/_headers').readAsStringSync(),
        contains('Strict-Transport-Security'),
      );
    });
  });

  group('Liens', () {
    test('Chaque adresse de Routes a son écran dans le routeur', () {
      final routeur = File('lib/core/router/app_router.dart').readAsStringSync();
      final routes = File('lib/core/router/routes.dart').readAsStringSync();

      final noms = RegExp(r'static const (\w+) = ')
          .allMatches(routes)
          .map((m) => m.group(1)!);

      for (final nom in noms) {
        expect(
          routeur,
          contains('Routes.$nom'),
          reason: 'Routes.$nom n\'a pas d\'écran',
        );
      }

      expect(Routes.conditions, '/conditions');
    });

    test('index.html et manifest.json : tous les fichiers référencés existent',
        () {
      final html = File('web/index.html').readAsStringSync();
      final manifeste = File('web/manifest.json').readAsStringSync();

      final locaux = [
        ...RegExp(r'(?:href|src)="([^"#:]+\.(?:png|ico|json))"')
            .allMatches(html)
            .map((m) => m.group(1)!),
        ...RegExp(r'"src": "([^"]+)"')
            .allMatches(manifeste)
            .map((m) => m.group(1)!),
        // Images de partage : adresse publique → fichier local web/icons/…
        ...RegExp(r'content="https://marche-connect\.ci/([^"]+\.png)"')
            .allMatches(html)
            .map((m) => m.group(1)!),
      ];

      expect(locaux, isNotEmpty);

      for (final chemin in locaux) {
        expect(
          File('web/$chemin').existsSync(),
          isTrue,
          reason: 'Fichier manquant : web/$chemin',
        );
      }
    });

    test('Favicon et image d\'aperçu présentes', () {
      for (final f in [
        'web/favicon.ico',
        'web/favicon.png',
        'web/icons/partage.png',
        'web/icons/apple-touch-icon.png',
      ]) {
        expect(File(f).existsSync(), isTrue, reason: f);
      }
    });
  });
}
