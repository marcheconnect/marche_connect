# Images des produits et des étals — prompts pour IA

Ce fichier donne **un prompt par image** à coller dans un générateur d'images
par IA. Les 20 images partagent le **même style**, pour que l'application ait
un rendu homogène et professionnel.

## 1. Où générer les images

Au choix (vérifiez les conditions d'utilisation commerciale de l'outil choisi) :

- **ChatGPT** (génération d'images)
- **Microsoft Designer / Bing Image Creator** (gratuit avec un compte Microsoft)
- **Google Gemini**
- **Ideogram**, **Leonardo.ai**, **Midjourney**

Les prompts sont en **anglais** : la plupart des générateurs donnent de
meilleurs résultats en anglais. Le nom du produit est rappelé en français.

## 2. Format à respecter

| Réglage | Valeur |
|---|---|
| Format | **carré 1:1** |
| Taille finale | **800 × 800 px** |
| Fichier | **JPG**, qualité 80 %, **moins de 150 Ko** |
| Nom | **exactement** celui du tableau (minuscules, sans accent) |

Pour réduire le poids d'une image : <https://squoosh.app> (gratuit, dans le
navigateur). Des images légères gardent l'application sous 30 Mo et rapide en
4G (exigences UX-03 et « Légèreté » du cahier des charges).

## 3. Où déposer les fichiers

```
marche_connect/assets/images/produits/   ← les 15 images de produits
marche_connect/assets/images/etals/      ← les 5 images d'étals
```

Ensuite, **arrêtez et relancez** l'application (`q` puis `flutter run -d chrome`) :
une nouvelle image n'apparaît pas avec un simple rechargement (`r`/`R`).

Tant qu'une image manque, l'application affiche l'icône de la catégorie :
rien ne casse.

## 4. Style commun (déjà inclus dans chaque prompt)

> Realistic food/product photography, square 1:1, shot at a 45° angle,
> natural warm morning light, vibrant colors, shallow depth of field,
> softly blurred Ivorian open-air market stall in the background,
> warm orange and green tones, clean composition, product centered,
> no text, no logo, no watermark, no people.

---

## 5. Produits (dossier `assets/images/produits/`)

| Fichier | Produit | Prompt |
|---|---|---|
| `tomates.jpg` | Tomates (1 kg) | Realistic product photography of a pile of fresh ripe red tomatoes in a colorful enamel basin, on a wooden market table, square 1:1, 45° angle, natural warm morning light, vibrant colors, shallow depth of field, softly blurred Ivorian open-air market stall in the background, warm orange and green tones, no text, no logo, no people |
| `piment.jpg` | Piment frais (lot) | Realistic product photography of a small heap of fresh red and green African chili peppers on a banana leaf, on a wooden market table, square 1:1, 45° angle, natural warm morning light, vibrant colors, shallow depth of field, softly blurred Ivorian open-air market in the background, no text, no logo, no people |
| `oignons.jpg` | Oignons (1 kg) | Realistic product photography of a pile of red and yellow onions in a woven basket, square 1:1, 45° angle, natural warm morning light, vibrant colors, shallow depth of field, softly blurred Ivorian market stall in the background, warm orange and green tones, no text, no logo, no people |
| `gombo.jpg` | Gombo (tas de 10) | Realistic product photography of a neat heap of ten fresh green okra pods on a banana leaf, square 1:1, 45° angle, natural warm morning light, vibrant green, shallow depth of field, softly blurred Ivorian market stall in the background, no text, no logo, no people |
| `huile_rouge.jpg` | Huile rouge 1 L | Realistic product photography of a clear 1 liter plastic bottle filled with bright red palm oil, unlabeled, standing on a wooden market table, square 1:1, 45° angle, natural warm light, shallow depth of field, softly blurred Ivorian market stall in the background, no text, no logo, no people |
| `attieke_poisson.jpg` | Attiéké poisson (portion) | Realistic food photography of an Ivorian plate of attiéké (cassava couscous) with a whole grilled fish, sliced tomatoes, onions and chili, on a colorful plate, square 1:1, 45° angle, natural warm light, appetizing, shallow depth of field, softly blurred street food stall in Abidjan in the background, no text, no logo, no people |
| `garba.jpg` | Garba (portion) | Realistic food photography of Ivorian garba: attiéké with fried tuna pieces, chopped onions and chili, served on paper in a takeaway style, square 1:1, 45° angle, natural warm light, appetizing, shallow depth of field, softly blurred Abidjan street food stall in the background, no text, no logo, no people |
| `alloco.jpg` | Alloco (portion) | Realistic food photography of a portion of alloco (fried ripe plantain cubes), golden and caramelized, with a small side of chili sauce, on a plate, square 1:1, 45° angle, natural warm light, appetizing, shallow depth of field, softly blurred Abidjan street food stall in the background, no text, no logo, no people |
| `pagnes_wax.jpg` | Pagnes wax (6 yards) | Realistic product photography of neatly folded colorful African wax print fabrics stacked on a market table, bold orange, green and blue patterns, square 1:1, 45° angle, natural warm light, vibrant colors, shallow depth of field, softly blurred Treichville fabric market in the background, no text, no logo, no people |
| `savon_karite.jpg` | Savon karité | Realistic product photography of handmade natural shea butter soap bars, cream colored, rustic, stacked on a wooden board with a few shea nuts, square 1:1, 45° angle, natural warm light, shallow depth of field, softly blurred Ivorian market stall in the background, no text, no logo, no people |
| `beurre_cacao.jpg` | Beurre de cacao | Realistic product photography of raw cocoa butter in a small unlabeled glass jar next to cocoa pods and cocoa beans, on a wooden table, square 1:1, 45° angle, natural warm light, shallow depth of field, softly blurred Ivorian market stall in the background, no text, no logo, no people |
| `igname.jpg` | Igname (1 kg) | Realistic product photography of whole fresh West African yams, brown rough skin, one cut showing white flesh, on a market table, square 1:1, 45° angle, natural warm light, shallow depth of field, softly blurred Abobo market stall in the background, no text, no logo, no people |
| `banane_plantain.jpg` | Banane plantain (régime de 6) | Realistic product photography of a hand of six ripe yellow plantains with some black spots, on a wooden market table, square 1:1, 45° angle, natural warm morning light, vibrant colors, shallow depth of field, softly blurred Ivorian market stall in the background, no text, no logo, no people |
| `mangues.jpg` | Mangues (pièce) | Realistic product photography of ripe Ivorian mangoes, green, yellow and orange skin, one sliced showing juicy orange flesh, in a woven basket, square 1:1, 45° angle, natural warm light, vibrant colors, shallow depth of field, softly blurred market stall in the background, no text, no logo, no people |
| `carpe.jpg` | Carpe fraîche (1 kg) | Realistic product photography of fresh whole tilapia/carp fish on crushed ice on a market fish stall, shiny scales, square 1:1, 45° angle, natural light, clean and appetizing, shallow depth of field, softly blurred Adjamé fish market in the background, no text, no logo, no people |

## 6. Étals (dossier `assets/images/etals/`)

| Fichier | Étal | Prompt |
|---|---|---|
| `etal_mariam.jpg` | Étal de Mariam (légumes, Adjamé) | Realistic photography of a colorful vegetable stall in an Ivorian open-air market: neat piles of tomatoes, onions, okra and chili in enamel basins under an orange parasol, square 1:1, eye level, natural warm morning light, vibrant colors, inviting and clean, no readable text, no logo, no identifiable faces |
| `tantie_awa.jpg` | Chez Tantie Awa (plats cuisinés, Cocody) | Realistic photography of a clean Ivorian street food stall (maquis style) displaying attiéké, grilled fish and alloco in large pots and trays, warm light, square 1:1, eye level, appetizing, inviting, no readable text, no logo, no identifiable faces |
| `pagnes_akissi.jpg` | Pagnes Akissi (pagnes et beauté, Treichville) | Realistic photography of a small fabric shop in an Abidjan market: shelves of folded colorful wax print fabrics and a few shea butter products, square 1:1, eye level, natural light, vibrant colors, tidy and professional, no readable text, no logo, no identifiable faces |
| `vivriers_koffi.jpg` | Vivriers Koffi (vivriers et fruits, Abobo) | Realistic photography of a market stall with stacked yams, plantain bunches, cassava and mangoes, under a green parasol, square 1:1, eye level, natural warm morning light, vibrant colors, abundant and tidy, no readable text, no logo, no identifiable faces |
| `poissonnerie_yao.jpg` | Poissonnerie Yao (poisson, Adjamé) | Realistic photography of a clean fish stall in an Ivorian market: fresh fish on ice in metal trays, under a parasol, square 1:1, eye level, natural light, fresh and hygienic look, no readable text, no logo, no identifiable faces |

## 6 bis. Nouveaux produits et étals (ajoutés plus tard)

Même style que plus haut. Pour chaque ligne, collez le **modèle** ci-dessous en remplaçant `[SUJET]` par la colonne « Sujet ».

**Modèle produit :** `Realistic product photography of [SUJET], on a wooden market table, square 1:1, 45° angle, natural warm light, vibrant colors, shallow depth of field, softly blurred Ivorian market stall in the background, no text, no logo, no people`

**Modèle étal :** `Realistic photography of [SUJET] in an Abidjan open-air market, square 1:1, eye level, natural warm light, vibrant colors, tidy and inviting, no readable text, no logo, no identifiable faces`

### Produits (`assets/images/produits/`)

| Fichier | Produit | Sujet |
|---|---|---|
| `aubergines.jpg` | Aubergines | glossy purple eggplants |
| `carottes.jpg` | Carottes | fresh orange carrots in a bunch |
| `chou.jpg` | Chou | a fresh green cabbage |
| `riz_parfume.jpg` | Riz parfumé 5 kg | a plain unlabeled 5 kg sack of white rice, some grains spilled |
| `sel.jpg` | Sel fin 1 kg | a plain unlabeled bag of fine white salt |
| `placali_sauce_graine.jpg` | Placali sauce graine | a bowl of placali with orange palm-nut sauce |
| `foutou_sauce_claire.jpg` | Foutou banane sauce claire | plantain foutou with light tomato soup and fish |
| `poulet_braise.jpg` | Poulet braisé | half a grilled chicken with attiéké |
| `jus_bissap.jpg` | Jus de bissap | a plain bottle of deep red hibiscus juice |
| `jus_gingembre.jpg` | Jus de gingembre | a plain bottle of ginger juice with ginger roots |
| `pagne_kita.jpg` | Pagne kita | a folded handwoven kente-style kita cloth |
| `bazin_brode.jpg` | Bazin brodé | folded shiny embroidered bazin fabric |
| `huile_coco.jpg` | Huile de coco | an unlabeled small bottle of coconut oil with half coconut |
| `manioc.jpg` | Manioc | fresh cassava roots |
| `patate_douce.jpg` | Patate douce | sweet potatoes, one cut |
| `avocats.jpg` | Avocats (tas de 3) | three ripe avocados, one halved |
| `papaye.jpg` | Papaye | a ripe papaya cut in half |
| `capitaine.jpg` | Capitaine | fresh whole Nile perch (capitaine) on ice |
| `poisson_fume.jpg` | Poisson fumé | three smoked fish on a woven tray |
| `crevettes.jpg` | Crevettes | fresh raw shrimp on ice |
| `viande_boeuf.jpg` | Viande de bœuf | fresh beef cuts on a butcher block |
| `viande_mouton.jpg` | Viande de mouton | fresh lamb cuts on a butcher block |
| `poulet_bicyclette.jpg` | Poulet bicyclette | a whole local free-range chicken, plucked and clean |
| `foie_boeuf.jpg` | Foie de bœuf | fresh beef liver on a butcher block |
| `abats.jpg` | Abats | clean beef offal in an enamel basin |
| `ananas.jpg` | Ananas pain de sucre | a ripe sugarloaf pineapple, one slice cut |
| `oranges.jpg` | Oranges (tas de 5) | five green-yellow Ivorian oranges |
| `bananes_douces.jpg` | Bananes douces | a hand of ripe yellow bananas |
| `pasteque.jpg` | Pastèque | a watermelon cut showing red flesh |
| `citrons.jpg` | Citrons verts (tas de 10) | a pile of fresh green limes |
| `corossol.jpg` | Corossol | a whole soursop and a cut piece |
| `riz_local.jpg` | Riz local | loose local rice in a woven basket with a measuring bowl |
| `haricots.jpg` | Haricots rouges | red beans in a basin |
| `huile_arachide.jpg` | Huile d'arachide 1 L | an unlabeled 1 L bottle of peanut oil with peanuts |
| `farine_mais.jpg` | Farine de maïs | maize flour in a bowl with corn cobs |
| `sucre.jpg` | Sucre en poudre 1 kg | a plain unlabeled bag of white sugar |
| `lait_poudre.jpg` | Lait en poudre | an unlabeled tin of powdered milk |
| `beurre_karite.jpg` | Beurre de karité 250 g | raw shea butter in an unlabeled jar with shea nuts |
| `savon_noir.jpg` | Savon noir | handmade African black soap |
| `huile_palmiste.jpg` | Huile de palmiste | an unlabeled small bottle of dark palm kernel oil |
| `henne.jpg` | Henné en poudre | green henna powder in a small bowl |
| `kaolin.jpg` | Argile blanche (kaolin) | white kaolin clay pieces in a bowl |
| `kedjenou.jpg` | Kédjénou de poulet | chicken kedjenou stew in a clay pot with attiéké |
| `riz_sauce_arachide.jpg` | Riz sauce arachide | white rice with peanut sauce and meat |
| `poisson_braise.jpg` | Poisson braisé attiéké | grilled fish with attiéké, onions and tomato |
| `foutou_sauce_aubergine.jpg` | Foutou sauce aubergine | foutou with eggplant sauce |
| `degue.jpg` | Dêguê | a bowl of millet dêguê with curdled milk |
| `feuilles_manioc.jpg` | Feuilles de manioc | bunches of fresh cassava leaves |
| `aubergines_locales.jpg` | Aubergines locales | small round bitter African eggplants |
| `tomates_ahou.jpg` | Tomates | ripe red tomatoes in an enamel basin |
| `piment_ahou.jpg` | Piment frais | a pile of fresh red and green chilies |
| `laitue.jpg` | Laitue | fresh green lettuce heads |

### Étals (`assets/images/etals/`)

| Fichier | Étal | Sujet |
|---|---|---|
| `boucherie_moussa.jpg` | Boucherie Moussa (viande, Abobo) | a clean butcher stall in an Ivorian market, meat cuts on a tiled counter |
| `fruits_fanta.jpg` | Les Fruits de Fanta (fruits, Treichville) | a colorful fruit stall with pineapples, oranges, bananas and watermelons |
| `epicerie_bintou.jpg` | Épicerie Bintou (épicerie, Cocody) | a small tidy grocery stall with rice sacks, oil bottles and dry goods (no brands) |
| `cosmetiques_adjoua.jpg` | Beauté Naturelle Adjoua (beauté, Adjamé) | a stall of natural cosmetics: shea butter jars, black soap, oils (no brands) |
| `maquis_ladji.jpg` | Maquis Chez Ladji (plats cuisinés, Treichville) | a clean maquis food stall with kedjenou pots, grilled fish and attiéké |
| `legumes_ahou.jpg` | Légumes de Mama Ahou (légumes, Abobo) | a vegetable stall with cassava leaves, tomatoes, chilies and small eggplants in basins |

---

## 7. Avant le pilote terrain

Ces images servent pour la **démo**. En production, les vitrines devront
montrer les **photos réelles** des produits du commerçant (exigence ACH-01 :
« photos réelles visibles avant commande ») : c'est ce qui crée la confiance.
