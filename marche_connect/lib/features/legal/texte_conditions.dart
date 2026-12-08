// =====================================================================
//  texte_conditions.dart : le TEXTE des conditions générales
//  (conditions générales d'utilisation ET de vente)
//
//  ⚠️ PROJET DE TEXTE, rédigé d'après le fonctionnement réel de
//  l'application et le cahier des charges. Il DOIT être :
//   1. complété : tous les passages entre crochets [À COMPLÉTER] ;
//   2. relu par un juriste avant la mise en ligne publique, notamment
//      au regard du droit ivoirien de la consommation et des
//      transactions électroniques (les textes cités sont à vérifier) ;
//   3. cohérent avec les contrats signés avec l'agrégateur de paiement,
//      les commerçants et les livreurs (commission, rémunération…).
// =====================================================================

import 'page_legale.dart';

/// Date de la dernière mise à jour, affichée en haut de la page.
const String dateMiseAJourConditions = '22 novembre 2026';

const String introConditions =
    'Les présentes conditions générales expliquent comment fonctionne '
    'MARCHÉ_CONNECT et ce que chacun s\'engage à faire : clients, commerçants, '
    'livreurs et MARCHÉ_CONNECT. En créant un compte ou en passant une commande, '
    'vous les acceptez. Lisez-les attentivement.';

const List<SectionLegale> sectionsConditions = [
  SectionLegale('1. Qui sommes-nous ?', [
    'MARCHÉ_CONNECT est un service édité par [À COMPLÉTER : raison sociale], '
        '[À COMPLÉTER : forme juridique, capital, numéro RCCM], dont le siège est situé '
        '[À COMPLÉTER : adresse], Abidjan, Côte d\'Ivoire.',
    'Contact : [À COMPLÉTER : adresse e-mail] · WhatsApp : [À COMPLÉTER : numéro].',
  ]),
  SectionLegale('2. Le rôle de MARCHÉ_CONNECT', [
    'MARCHÉ_CONNECT est une plateforme de mise en relation. Elle permet aux '
        'commerçants des marchés de présenter leurs produits, aux clients de les '
        'commander et de les payer, et aux livreurs partenaires de les livrer.',
    'La vente est conclue directement entre le client et le commerçant. '
        'MARCHÉ_CONNECT n\'achète ni ne revend les produits et n\'en est pas le '
        'vendeur. Elle ne détient pas l\'argent des clients : les paiements passent '
        'par un agrégateur de paiement agréé.',
    'Le service est d\'abord ouvert dans les communes de Cocody, Abobo, Adjamé et '
        'Treichville.',
  ]),
  SectionLegale('3. Votre compte', [
    '• Le compte se crée avec un numéro de téléphone ivoirien et un code reçu par '
        'SMS. Il n\'y a pas de mot de passe : ne communiquez jamais ce code.',
    '• Vous pouvez consulter les étals sans compte. Un compte est nécessaire pour '
        'payer et suivre une commande.',
    '• Clients et livreurs créent eux-mêmes leur compte. Les comptes commerçants '
        'sont créés par l\'équipe MARCHÉ_CONNECT, après vérification de l\'étal.',
    '• Les informations du compte (nom, commune) doivent être exactes. Vous êtes '
        'responsable de ce qui est fait depuis votre compte.',
    '• Il faut être majeur pour créer un compte. [À COMPLÉTER : âge minimum.]',
  ]),
  SectionLegale('4. Prix et produits', [
    '• Les prix sont affichés en francs CFA, toutes taxes comprises, avec la date '
        'de leur dernière mise à jour. Ils sont fixés librement par chaque commerçant.',
    '• Le prix affiché au moment de la commande est garanti : si le commerçant le '
        'modifie ensuite, votre commande n\'est pas concernée.',
    '• Certains produits sont vendus au poids, au lot ou à la pièce. Pour les '
        'produits frais, le poids et l\'aspect peuvent légèrement varier.',
    '• Les produits épuisés ne peuvent pas être commandés.',
  ]),
  SectionLegale('5. Passer une commande', [
    '• Une commande regroupe des produits d\'un seul étal.',
    '• Avant de valider, vous voyez le récapitulatif : produits, frais de '
        'livraison éventuels et total.',
    '• Le commerçant confirme la commande dans un délai de 10 minutes. S\'il la '
        'refuse ou ne répond pas, elle est annulée et, si vous avez déjà payé, '
        'vous êtes remboursé.',
    '• Après validation, vous recevez un ticket avec un QR code et un code à '
        '6 chiffres. Gardez-les : ils servent à récupérer la commande.',
    '• Mode assisté : un commerçant ou un relais peut passer commande pour une '
        'personne sans smartphone. Cette personne reçoit un ticket imprimé ou un code.',
  ]),
  SectionLegale('6. Paiement', [
    '• Moyens acceptés : Wave, Orange Money, MTN MoMo, Moov Money, ou paiement à '
        'la remise (espèces ou Mobile Money au livreur ou au commerçant).',
    '• Le paiement Mobile Money est validé sur votre téléphone, auprès de votre '
        'opérateur. MARCHÉ_CONNECT ne connaît jamais votre code secret.',
    '• Un reçu est disponible dans l\'application pour chaque commande.',
  ]),
  SectionLegale('7. Retrait et livraison', [
    '• Retrait : vous passez à l\'étal à l\'heure choisie et présentez votre ticket. '
        'Le retrait est gratuit.',
    '• Livraison : par un livreur partenaire, à l\'adresse ou au point de repère '
        'indiqué. Les frais (actuellement 500 F dans la même commune que l\'étal, '
        '1 000 F dans une autre commune) et le délai estimé sont affichés avant '
        'validation.',
    '• Pendant la livraison, vous pouvez suivre la position du livreur dans '
        'l\'application.',
    '• La remise est validée quand le livreur scanne votre ticket ou saisit votre '
        'code à 6 chiffres. Vérifiez votre commande à ce moment-là.',
    '• Si vous êtes absent ou injoignable, [À COMPLÉTER : règle applicable '
        '(nouvel essai, frais, annulation)].',
  ]),
  SectionLegale('8. Annulation', [
    '• Vous pouvez annuler gratuitement tant que le commerçant n\'a pas confirmé '
        'la commande. Après confirmation, [À COMPLÉTER : conditions d\'annulation].',
    '• Les produits frais, périssables ou préparés à la demande (plats cuisinés, '
        'viande, poisson…) ne peuvent être ni repris ni échangés, sauf produit non '
        'conforme (article 9).',
  ]),
  SectionLegale('9. Problème avec une commande', [
    '• Produit manquant, abîmé, non conforme ou de mauvaise qualité : signalez-le '
        'depuis le ticket de la commande, avec le bouton « Signaler un problème », '
        'dans un délai de [À COMPLÉTER : délai, ex. 24 heures] après la remise.',
    '• L\'équipe MARCHÉ_CONNECT traite chaque signalement sous 48 heures. Selon le '
        'cas, elle peut décider un remboursement total ou partiel.',
    '• Les remboursements sont faits sur le moyen de paiement utilisé, dans un '
        'délai de [À COMPLÉTER : délai].',
  ]),
  SectionLegale('10. Engagements des commerçants', [
    '• Publier des photos réelles, des prix exacts et des produits disponibles ; '
        'passer un produit en « Épuisé » dès qu\'il manque.',
    '• Confirmer ou refuser chaque commande sous 10 minutes, et la préparer à '
        'l\'heure prévue.',
    '• Vendre des produits licites, frais, conformes aux règles d\'hygiène et '
        'correctement emballés.',
    '• Payer à MARCHÉ_CONNECT la commission prévue dans leur contrat '
        '[À COMPLÉTER : taux et modalités], ainsi que les options de mise en avant '
        'éventuellement choisies.',
  ]),
  SectionLegale('11. Engagements des livreurs', [
    '• Récupérer les commandes acceptées, les transporter avec soin et les remettre '
        'uniquement contre scan du ticket ou saisie du code.',
    '• Garder l\'application ouverte pendant la course : la position est partagée '
        'avec le client pendant la livraison.',
    '• Encaisser exactement le montant affiché pour les paiements à la remise, et '
        'le reverser selon les règles convenues [À COMPLÉTER].',
    '• Respecter le code de la route et disposer des documents obligatoires '
        '[À COMPLÉTER : permis, assurance, pièce d\'identité…].',
  ]),
  SectionLegale('12. Utilisation interdite', [
    'Il est interdit d\'utiliser MARCHÉ_CONNECT pour : vendre des produits '
        'illégaux ou dangereux, publier des informations fausses, passer de fausses '
        'commandes, tenter d\'accéder au compte d\'une autre personne, ou perturber '
        'le fonctionnement du service.',
    'En cas de manquement, MARCHÉ_CONNECT peut suspendre ou fermer le compte '
        'concerné, après avoir prévenu son titulaire sauf urgence.',
  ]),
  SectionLegale('13. Responsabilités', [
    '• Chaque commerçant est responsable des produits qu\'il vend (qualité, '
        'conformité, prix affichés).',
    '• MARCHÉ_CONNECT fait de son mieux pour que le service soit disponible et '
        'fiable, mais ne peut pas garantir l\'absence de coupure, notamment en cas '
        'de problème de réseau mobile ou chez un opérateur de paiement.',
    '• MARCHÉ_CONNECT n\'est pas responsable des dommages causés par une mauvaise '
        'utilisation du service ou par une information inexacte fournie par un '
        'utilisateur.',
  ]),
  SectionLegale('14. Propriété intellectuelle', [
    'Le nom, le logo, l\'application et ses contenus appartiennent à '
        'MARCHÉ_CONNECT. Les commerçants restent propriétaires des photos qu\'ils '
        'publient et autorisent MARCHÉ_CONNECT à les afficher dans le service.',
  ]),
  SectionLegale('15. Données personnelles', [
    'L\'utilisation de vos données est expliquée dans notre politique de '
        'confidentialité, accessible depuis l\'application.',
  ]),
  SectionLegale('16. Modification des conditions', [
    'Ces conditions peuvent évoluer. La date de mise à jour figure en haut de la '
        'page. En cas de changement important, vous en serez informé dans '
        'l\'application avant son entrée en vigueur.',
  ]),
  SectionLegale('17. Droit applicable et litiges', [
    'Les présentes conditions sont soumises au droit ivoirien, notamment à la loi '
        'n° 2013-546 du 30 juillet 2013 relative aux transactions électroniques et '
        'à la loi n° 2016-412 du 15 juin 2016 relative à la consommation.',
    'En cas de désaccord, contactez d\'abord notre service client : nous '
        'chercherons une solution amiable. À défaut, le litige sera porté devant '
        'les juridictions compétentes d\'Abidjan.',
  ]),
];
