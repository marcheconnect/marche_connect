// =====================================================================
//  texte_confidentialite.dart : le TEXTE de la politique de confidentialité
//
//  Le texte est séparé de l'écran : pour le modifier, on ne touche
//  qu'à ce fichier (titres et paragraphes).
//
//  ⚠️ PROJET DE TEXTE, rédigé d'après le fonctionnement réel de
//  l'application et le cahier des charges (loi n° 2013-450 relative à la
//  protection des données à caractère personnel, ARTCI). Il DOIT être :
//   1. complété : tous les passages entre crochets [À COMPLÉTER] ;
//   2. relu par un juriste avant la mise en ligne publique ;
//   3. aligné sur les formalités faites auprès de l'ARTCI
//      (déclaration ou autorisation du traitement).
// =====================================================================

import 'page_legale.dart';

/// Date de la dernière mise à jour, affichée en haut de la page.
const String dateMiseAJourConfidentialite = '22 novembre 2026';

const String introConfidentialite =
    'MARCHÉ_CONNECT relie les commerçants des marchés d\'Abidjan à leurs clients, '
    'y compris les personnes sans smartphone. Pour fonctionner, l\'application '
    'utilise certaines informations vous concernant. Cette page explique, en '
    'termes simples, lesquelles, pourquoi, avec qui elles sont partagées et '
    'quels sont vos droits.';

const List<SectionLegale> sectionsConfidentialite = [
  SectionLegale('1. Qui est responsable de vos données ?', [
    'Le responsable du traitement est [À COMPLÉTER : raison sociale], '
        '[À COMPLÉTER : forme juridique et numéro RCCM], dont le siège est situé '
        '[À COMPLÉTER : adresse], Abidjan, Côte d\'Ivoire.',
    'Contact pour toute question sur vos données : [À COMPLÉTER : adresse e-mail] '
        'ou [À COMPLÉTER : numéro WhatsApp du support].',
  ]),
  SectionLegale('2. Quelles données utilisons-nous ?', [
    '• Compte : numéro de téléphone, nom, commune et profil (client, commerçant, '
        'livreur). Il n\'y a pas de mot de passe : un code à usage unique est '
        'envoyé par SMS.',
    '• Commandes : produits, quantités, montants, étal choisi, date et heure, '
        'mode de retrait ou de livraison, heure de retrait.',
    '• Livraison : adresse ou point de repère, commune de livraison.',
    '• Paiement : moyen choisi (Wave, Orange Money, MTN MoMo, Moov Money ou '
        'paiement à la remise) et état du paiement. MARCHÉ_CONNECT ne voit ni ne '
        'conserve jamais votre code secret Mobile Money ni aucune donnée bancaire : '
        'le paiement est réalisé par un agrégateur de paiement agréé.',
    '• Position du livreur : uniquement pendant une livraison, entre le moment '
        'où le livreur a récupéré le colis et la remise. Les clients et les '
        'commerçants ne sont jamais localisés.',
    '• Commerçants : nom de l\'étal, marché, emplacement, téléphone, produits, '
        'prix et photos publiés.',
    '• Mode assisté : lorsqu\'un commerçant ou un relais passe commande pour '
        'une personne sans smartphone, il saisit son nom et, si elle le souhaite, '
        'son numéro de téléphone.',
    '• Avis et signalements : motif et description d\'un problème signalé sur '
        'une commande.',
  ]),
  SectionLegale('3. Pourquoi les utilisons-nous ?', [
    '• Créer et sécuriser votre compte (code de vérification par SMS).',
    '• Afficher les étals, les produits et les prix.',
    '• Enregistrer, préparer, payer et livrer vos commandes.',
    '• Vous permettre de suivre le livreur en direct pendant la livraison.',
    '• Traiter les signalements et les litiges (réponse sous 48 heures).',
    '• Calculer les commissions et produire des statistiques globales, '
        'sans identifier les personnes.',
    '• Respecter nos obligations légales (comptabilité, demandes des autorités).',
    'Nous ne vendons pas vos données et ne les utilisons pas pour de la '
        'publicité ciblée.',
  ]),
  SectionLegale('4. Avec qui sont-elles partagées ?', [
    '• Le commerçant de l\'étal où vous commandez : votre nom, votre téléphone '
        'et le contenu de la commande, pour la préparer.',
    '• Le livreur qui prend votre commande : votre nom, votre téléphone et '
        'l\'adresse de livraison.',
    '• Le client : pendant la livraison seulement, la position du livreur.',
    '• Nos prestataires techniques, chacun pour sa seule mission : agrégateur de '
        'paiement agréé [À COMPLÉTER], envoi des SMS [À COMPLÉTER], hébergement '
        '[À COMPLÉTER : nom et pays], fonds de carte [À COMPLÉTER].',
    '• Les autorités, lorsque la loi l\'exige.',
    'Si certaines données sont hébergées hors de Côte d\'Ivoire, ce transfert se '
        'fait dans les conditions prévues par la loi n° 2013-450 et, le cas '
        'échéant, avec l\'autorisation de l\'ARTCI.',
  ]),
  SectionLegale('5. Combien de temps les gardons-nous ?', [
    '• Compte : tant qu\'il est actif, puis [À COMPLÉTER : durée] après sa '
        'dernière utilisation ou sa suppression.',
    '• Commandes et paiements : [À COMPLÉTER : durée légale de conservation des '
        'pièces comptables].',
    '• Position du livreur : effacée dès que la commande est remise ou annulée.',
    '• Signalements : [À COMPLÉTER : durée] après leur traitement.',
  ]),
  SectionLegale('6. Cookies et données enregistrées sur votre appareil', [
    '• Essentiels (toujours actifs, nécessaires au service) : copie du catalogue '
        'pour fonctionner avec une connexion faible, contenu de votre panier, '
        'session de connexion et votre choix concernant les cookies.',
    '• Mesure d\'audience anonyme (facultative) : uniquement si vous cliquez sur '
        '« Tout accepter » dans le bandeau. Elle sert à savoir quels écrans sont '
        'utilisés, sans vous identifier. [À COMPLÉTER : outil utilisé, le cas échéant.]',
    'L\'application n\'utilise aucun cookie publicitaire.',
    'Vous pouvez changer d\'avis à tout moment avec le lien « Gérer les cookies » '
        'en bas de la page d\'accueil, ou effacer ces données en vidant les données '
        'de l\'application ou du navigateur.',
  ]),
  SectionLegale('7. Autorisations demandées par l\'application', [
    '• Caméra : pour scanner les QR codes (étals, tickets). Utilisée seulement '
        'quand vous ouvrez le scanner.',
    '• Position : pour les livreurs uniquement, pendant une livraison.',
    'Vous pouvez retirer ces autorisations à tout moment dans les réglages de '
        'votre téléphone. Certaines fonctions ne seront alors plus disponibles.',
  ]),
  SectionLegale('8. Sécurité', [
    'Les échanges entre l\'application et nos serveurs sont chiffrés (HTTPS). '
        'L\'accès aux données est limité aux personnes qui en ont besoin, et la '
        'connexion se fait par un code à usage unique.',
  ]),
  SectionLegale('9. Vos droits', [
    'Conformément à la loi n° 2013-450 du 19 juin 2013, vous pouvez à tout moment :',
    '• savoir quelles données nous avons sur vous et en obtenir une copie ;',
    '• faire corriger des données inexactes ;',
    '• demander leur suppression, sauf si la loi nous oblige à les garder ;',
    '• vous opposer à certaines utilisations.',
    'Pour exercer ces droits, écrivez-nous à [À COMPLÉTER : adresse e-mail] ou '
        'par WhatsApp au [À COMPLÉTER : numéro], en indiquant le numéro de '
        'téléphone de votre compte. Nous répondons dans un délai de '
        '[À COMPLÉTER : délai].',
    'Si vous estimez que vos droits ne sont pas respectés, vous pouvez saisir '
        'l\'Autorité de Régulation des Télécommunications/TIC de Côte d\'Ivoire '
        '(ARTCI).',
  ]),
  SectionLegale('10. Mineurs', [
    'L\'application est destinée aux personnes majeures. [À COMPLÉTER : âge '
        'minimum et règles éventuelles pour les mineurs.]',
  ]),
  SectionLegale('11. Modifications de cette politique', [
    'Nous pouvons modifier cette politique, par exemple lors de l\'ajout d\'une '
        'fonction. La date de mise à jour figure en haut de la page. En cas de '
        'changement important, vous en serez informé dans l\'application.',
  ]),
];
