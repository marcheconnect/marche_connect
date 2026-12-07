// =====================================================================
//  confidentialite_screen.dart : page POLITIQUE DE CONFIDENTIALITÉ
//
//  Adresse publique : /confidentialite (sans compte).
//  Sur la PWA : https://marche-connect.ci/confidentialite — c'est aussi
//  l'adresse à donner au Play Store et à l'App Store, qui exigent une
//  politique de confidentialité accessible en ligne.
//
//  Mise en page : page_legale.dart ; texte : texte_confidentialite.dart.
// =====================================================================

import 'package:flutter/material.dart';

import 'page_legale.dart';
import 'texte_confidentialite.dart';

class ConfidentialiteScreen extends StatelessWidget {
  const ConfidentialiteScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PageLegale(
      titreBarre: 'Confidentialité',
      titre: 'Politique de confidentialité',
      dateMiseAJour: dateMiseAJourConfidentialite,
      introduction: introConfidentialite,
      sections: sectionsConfidentialite,
    );
  }
}
