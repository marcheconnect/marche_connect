// =====================================================================
//  page_legale.dart : MODÈLE COMMUN des pages juridiques
//
//  Utilisé par la politique de confidentialité ET par les conditions
//  générales : même mise en page, seul le texte change.
//
//   Titre
//   Dernière mise à jour : …
//   Introduction
//   1. Titre de section
//      Paragraphe…
//      • Puce…
// =====================================================================

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_sizes.dart';

/// Une section : un titre et ses paragraphes.
/// Un paragraphe qui commence par « • » est affiché comme une puce.
class SectionLegale {
  const SectionLegale(this.titre, this.paragraphes);

  final String titre;
  final List<String> paragraphes;
}

class PageLegale extends StatelessWidget {
  const PageLegale({
    super.key,
    required this.titreBarre,
    required this.titre,
    required this.dateMiseAJour,
    required this.introduction,
    required this.sections,
  });

  /// Texte court de la barre du haut (ex. « Conditions »).
  final String titreBarre;

  /// Grand titre de la page.
  final String titre;
  final String dateMiseAJour;
  final String introduction;
  final List<SectionLegale> sections;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(titreBarre),
        leading: IconButton(
          tooltip: 'Retour',
          icon: const Icon(Icons.arrow_back),
          // Ouverte depuis un lien direct (pas de page précédente) : accueil.
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(Routes.etals),
        ),
      ),
      body: SafeArea(
        // Texte limité à ~720 px de large : plus confortable à lire sur ordinateur.
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            // SelectionArea : le texte peut être sélectionné et copié.
            child: SelectionArea(
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.l),
                children: [
                  Text(titre, style: textes.headlineSmall),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Dernière mise à jour : $dateMiseAJour',
                    style: textes.bodySmall?.copyWith(
                      color: AppColors.texteSecondaire,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.l),
                  Text(introduction, style: textes.bodyLarge),
                  const SizedBox(height: AppSpacing.l),
                  for (final section in sections) _Section(section: section),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.section});

  final SectionLegale section;

  @override
  Widget build(BuildContext context) {
    final textes = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Semantics(header) : annoncé comme un titre par les lecteurs d'écran.
          Semantics(
            header: true,
            child: Text(section.titre, style: textes.titleLarge),
          ),
          const SizedBox(height: AppSpacing.s),
          for (final paragraphe in section.paragraphes)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s),
              child: paragraphe.startsWith('• ')
                  ? _Puce(texte: paragraphe.substring(2))
                  : Text(paragraphe, style: textes.bodyMedium),
            ),
        ],
      ),
    );
  }
}

/// Paragraphe en liste à puces, avec un retrait propre sur plusieurs lignes.
class _Puce extends StatelessWidget {
  const _Puce({required this.texte});

  final String texte;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '•  ',
          style: style?.copyWith(
            color: AppColors.primaireFonce,
            fontWeight: FontWeight.w800,
          ),
        ),
        Expanded(child: Text(texte, style: style)),
      ],
    );
  }
}
