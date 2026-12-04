// =====================================================================
//  meta_navigateur_web.dart : version NAVIGATEUR (PWA)
//  Modifie les balises <meta> de la page (description, partage).
//  Choisie automatiquement par meta_page.dart quand l'app tourne sur le web.
// =====================================================================

import 'package:web/web.dart' as web;

void ecrireMeta({
  required String description,
  required String titre,
  String? urlCanonique,
}) {
  _meta('name', 'description', description);
  _meta('property', 'og:title', titre);
  _meta('property', 'og:description', description);
  _meta('name', 'twitter:title', titre);
  _meta('name', 'twitter:description', description);
  if (urlCanonique != null) {
    _meta('property', 'og:url', urlCanonique);
    final lien = web.document.querySelector('link[rel="canonical"]');
    lien?.setAttribute('href', urlCanonique);
  }
}

/// Met à jour (ou crée) la balise <meta attribut="nom" content="valeur">.
void _meta(String attribut, String nom, String valeur) {
  var balise = web.document.querySelector('meta[$attribut="$nom"]');
  if (balise == null) {
    balise = web.document.createElement('meta')..setAttribute(attribut, nom);
    web.document.head?.append(balise);
  }
  balise.setAttribute('content', valeur);
}
