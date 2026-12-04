// =====================================================================
//  meta_page.dart : TITRE et DESCRIPTION de chaque page (référencement)
//
//  À placer autour d'un écran :
//    MetaPage(
//      titre: 'Étal de Mariam · Adjamé',
//      description: 'Tomates, oignons, gombo… Commandez en ligne.',
//      child: Scaffold(...),
//    )
//
//  Effets dans la PWA :
//   - titre de l'onglet : « Étal de Mariam · Adjamé | MARCHÉ_CONNECT » ;
//   - balise <meta name="description"> et balises de partage mises à jour.
//  Sur Android/iOS : seul le titre (gestionnaire de tâches) est utilisé.
//
//  Règles : titre court (≤ 60 caractères avec le nom du site),
//  description ≤ 155 caractères, différente pour chaque page.
// =====================================================================

import 'package:flutter/material.dart';

import '../config.dart';
import '../design/fond_decoratif.dart';
// Import CONDITIONNEL : la version web n'est compilée que pour le
// navigateur ; sur téléphone, c'est la version vide qui est utilisée.
import 'meta_navigateur_stub.dart'
    if (dart.library.js_interop) 'meta_navigateur_web.dart';

/// Nom du site, ajouté à la fin de chaque titre.
const String nomSite = 'MARCHÉ_CONNECT';

/// Description utilisée quand une page n'en donne pas.
const String descriptionParDefaut =
    'Commandez auprès des étals des marchés de Cocody, Abobo, Adjamé et Treichville : '
    'prix affichés, paiement Wave ou Mobile Money, livraison ou retrait.';

/// Coupe un texte trop long pour les moteurs de recherche (… final).
String limiterTexte(String texte, int max) =>
    texte.length <= max ? texte : '${texte.substring(0, max - 1).trimRight()}…';

/// « Étal de Mariam » → « Étal de Mariam | MARCHÉ_CONNECT ».
String titreComplet(String titre) =>
    titre.isEmpty ? nomSite : '$titre | $nomSite';

class MetaPage extends StatefulWidget {
  const MetaPage({
    super.key,
    required this.titre,
    required this.child,
    this.description = descriptionParDefaut,
    this.chemin,
    this.avecSacs = false,
  });

  final String titre;
  final String description;

  /// Adresse de la page (ex. « /etal/e-1 ») pour le lien canonique.
  final String? chemin;
  final bool avecSacs;
  final Widget child;

  @override
  State<MetaPage> createState() => _MetaPageState();
}

class _MetaPageState extends State<MetaPage> {
  @override
  void initState() {
    super.initState();
    _appliquer();
  }

  @override
  void didUpdateWidget(MetaPage ancien) {
    super.didUpdateWidget(ancien);
    // Ex. : la vitrine reçoit le nom de l'étal après chargement.
    if (ancien.titre != widget.titre ||
        ancien.description != widget.description) {
      _appliquer();
    }
  }

  void _appliquer() {
    ecrireMeta(
      titre: titreComplet(widget.titre),
      description: limiterTexte(widget.description, 155),
      urlCanonique: widget.chemin == null
          ? null
          : '$urlPubliqueApp${widget.chemin}',
    );
  }

  @override
  Widget build(BuildContext context) {
    // Title (widget Flutter) : titre de l'onglet du navigateur et du
    // gestionnaire de tâches du téléphone.
    return Title(
      title: titreComplet(widget.titre),
      color: Theme.of(context).colorScheme.primary,
      // DESIGN « VERRE » : chaque page est posée sur le fond décoratif
      // (taches de couleur que les panneaux de verre floutent). Le fond
      // est opaque : pendant les transitions, deux pages ne se mélangent pas.
      child: FondDecoratif(child: widget.child, avecSacs: widget.avecSacs),
    );
  }
}
