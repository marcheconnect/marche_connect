// =====================================================================
//  consentement_provider.dart : le CHOIX de l'utilisateur sur les cookies
//  et le stockage local
//
//  Ce que l'application enregistre sur l'appareil :
//   - ESSENTIEL (toujours, nécessaire au service) : panier, catalogue
//     hors ligne, session de connexion. Pas besoin d'accord, mais on
//     l'explique dans le bandeau et la politique de confidentialité.
//   - FACULTATIF (seulement avec accord) : mesure d'audience anonyme.
//     ⚠ Aucun outil de mesure n'est encore installé : le jour où on en
//     ajoute un, il ne doit démarrer que si mesureAudienceAutoriseeProvider
//     vaut vrai.
//
//  Le choix est gardé sur l'appareil (StockageLocal), avec la version du
//  texte : si le texte change (versionConsentement + 1), on redemande.
// =====================================================================

import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/providers.dart';

/// À augmenter quand on ajoute un nouveau type de cookie : le bandeau
/// réapparaît alors pour tout le monde.
const int versionConsentement = 1;

/// Clé utilisée dans le stockage de l'appareil.
const String cleConsentement = 'consentement_cookies';

enum ChoixConsentement {
  /// Pas encore répondu → le bandeau s'affiche.
  aDemander,

  /// « Essentiels uniquement » : aucun cookie facultatif.
  essentielsSeulement,

  /// « Tout accepter » : essentiels + mesure d'audience anonyme.
  toutAccepte,
}

class ConsentementNotifier extends Notifier<ChoixConsentement> {
  @override
  ChoixConsentement build() {
    final texte = ref.watch(stockageLocalProvider).lire(cleConsentement);
    if (texte == null) return ChoixConsentement.aDemander;
    try {
      final json = jsonDecode(texte) as Map<String, dynamic>;
      // Choix fait sur une ancienne version du texte : on redemande.
      if (json['version'] != versionConsentement) {
        return ChoixConsentement.aDemander;
      }
      return ChoixConsentement.values.byName(json['choix'] as String);
    } catch (_) {
      return ChoixConsentement.aDemander;
    }
  }

  void toutAccepter() => _enregistrer(ChoixConsentement.toutAccepte);

  void essentielsSeulement() =>
      _enregistrer(ChoixConsentement.essentielsSeulement);

  /// Lien « Gérer les cookies » : efface le choix, le bandeau réapparaît.
  void revoir() {
    ref.read(stockageLocalProvider).effacer(cleConsentement);
    state = ChoixConsentement.aDemander;
  }

  void _enregistrer(ChoixConsentement choix) {
    ref
        .read(stockageLocalProvider)
        .ecrire(
          cleConsentement,
          jsonEncode({
            'choix': choix.name,
            'version': versionConsentement,
            // Date du choix : preuve du consentement.
            'date': DateTime.now().toIso8601String(),
          }),
        );
    state = choix;
  }
}

final consentementProvider =
    NotifierProvider<ConsentementNotifier, ChoixConsentement>(
      ConsentementNotifier.new,
    );

/// Vrai seulement si l'utilisateur a accepté les cookies facultatifs.
final mesureAudienceAutoriseeProvider = Provider<bool>(
  (ref) => ref.watch(consentementProvider) == ChoixConsentement.toutAccepte,
);
