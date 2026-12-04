// =====================================================================
//  conditions_screen.dart : page CONDITIONS GÉNÉRALES
//
//  Adresse publique : /conditions (sans compte).
//  Mise en page : page_legale.dart ; texte : texte_conditions.dart.
// =====================================================================

import 'package:flutter/material.dart';

import 'page_legale.dart';
import 'texte_conditions.dart';

class ConditionsScreen extends StatelessWidget {
  const ConditionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PageLegale(
      titreBarre: 'Conditions',
      titre: 'Conditions générales d\'utilisation et de vente',
      dateMiseAJour: dateMiseAJourConditions,
      introduction: introConditions,
      sections: sectionsConditions,
    );
  }
}
