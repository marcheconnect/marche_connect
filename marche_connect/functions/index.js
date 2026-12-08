/**
 * =====================================================================
 *  Marché Connect : SERVEUR (Cloud Functions)
 *
 *  1. DISPATCH : quand une livraison devient disponible (confirmée par le
 *     commerçant), le serveur la PROPOSE EN PRIORITÉ au livreur EN LIGNE
 *     le plus proche de l'étal (notification 🔔 + e-mail).
 *       - s'il REFUSE, la course passe au livreur suivant ;
 *       - s'il ne répond pas dans 2 minutes, elle passe au suivant ;
 *       - après 5 tentatives, ou si personne n'est en ligne, le commerçant
 *         est prévenu. La course reste visible dans la liste de TOUS les
 *         livreurs en ligne : n'importe lequel peut l'accepter.
 *
 *  2. E-MAILS : chaque notification créée (nouvelle commande, livraison
 *     refusée par [nom], course proposée…) est aussi envoyée par e-mail
 *     avec Brevo (gratuit : 300 e-mails par jour).
 *
 *  ⚠ À MODIFIER AVANT LE DÉPLOIEMENT : EMAIL_EXPEDITEUR (ligne ci-dessous).
 * =====================================================================
 */

const { onDocumentWritten, onDocumentCreated } = require('firebase-functions/v2/firestore');
const { onSchedule } = require('firebase-functions/v2/scheduler');
const { setGlobalOptions } = require('firebase-functions/v2');
const { defineSecret } = require('firebase-functions/params');
const { logger } = require('firebase-functions');
const admin = require('firebase-admin');

admin.initializeApp();
const db = admin.firestore();

// Région des fonctions (proche de l'Afrique de l'Ouest : Europe).
setGlobalOptions({ region: 'europe-west1', maxInstances: 5 });

// Clé secrète Brevo (voir les étapes d'installation). Mettre « aucune » pour
// désactiver les e-mails.
const BREVO_API_KEY = defineSecret('BREVO_API_KEY');

// ⚠ L'adresse e-mail validée comme « expéditeur » dans votre compte Brevo.
const EMAIL_EXPEDITEUR = 'VOTRE.EMAIL@gmail.com';
const NOM_EXPEDITEUR = 'Marché Connect';

const DELAI_REPONSE_MS = 2 * 60 * 1000; // temps laissé au livreur proposé
const MAX_TENTATIVES = 5; // nombre de livreurs contactés au maximum
const FRAICHEUR_MS = 10 * 60 * 1000; // un livreur sans nouvelle depuis 10 min est ignoré

// Centre de chaque commune (même liste que dans l'appli).
const CENTRES = {
  cocody: [5.3544, -3.9877],
  abobo: [5.4167, -4.0167],
  adjame: [5.3667, -4.0267],
  treichville: [5.292, -4.005],
  anyama: [5.4944, -4.0514],
  attecoube: [5.3333, -4.0333],
  bingerville: [5.3556, -3.8886],
  koumassi: [5.2993, -3.9505],
  marcory: [5.3, -3.9833],
  plateau: [5.3236, -4.0194],
  portBouet: [5.2536, -3.9272],
  songon: [5.3167, -4.2667],
  yopougon: [5.3333, -4.0833],
};

const LIBELLES = {
  cocody: 'Cocody',
  abobo: 'Abobo',
  adjame: 'Adjamé',
  treichville: 'Treichville',
  anyama: 'Anyama',
  attecoube: 'Attécoubé',
  bingerville: 'Bingerville',
  koumassi: 'Koumassi',
  marcory: 'Marcory',
  plateau: 'Plateau',
  portBouet: 'Port-Bouët',
  songon: 'Songon',
  yopougon: 'Yopougon',
};

// ---------------------------------------------------------------------
//  Outils
// ---------------------------------------------------------------------

/** Distance en km entre deux points [latitude, longitude]. */
function distanceKm(a, b) {
  const rad = (x) => (x * Math.PI) / 180;
  const dLat = rad(b[0] - a[0]);
  const dLon = rad(b[1] - a[1]);
  const h =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(rad(a[0])) * Math.cos(rad(b[0])) * Math.sin(dLon / 2) ** 2;
  return 6371 * 2 * Math.asin(Math.sqrt(h));
}

/** Une livraison est « disponible » : sans livreur, confirmée ou prête. */
function estDisponible(c) {
  return (
    !!c &&
    c.modeLivraison === 'livraison' &&
    !c.livreurId &&
    ['confirmee', 'prete'].includes(c.statut)
  );
}

async function creerNotification(destinataireId, titre, message, type, commandeId) {
  if (!destinataireId) return;
  await db.collection('notifications').add({
    destinataireId,
    expediteurId: 'systeme',
    titre,
    message,
    type,
    commandeId: commandeId || null,
    lu: false,
    creeLe: admin.firestore.FieldValue.serverTimestamp(),
  });
}

// ---------------------------------------------------------------------
//  Le dispatch : proposer la course au livreur le plus proche
// ---------------------------------------------------------------------
async function proposerAuSuivant(commandeId) {
  const ref = db.collection('commandes').doc(commandeId);
  const snap = await ref.get();
  if (!snap.exists) return;
  const c = snap.data();

  // Déjà prise, annulée…: on arrête.
  if (!estDisponible(c)) {
    if (c.dispatchActif) await ref.update({ dispatchActif: false });
    return;
  }

  const dejaPropose = c.dispatchDejaPropose || [];
  const tentatives = c.dispatchTentatives || 0;

  // Livreurs qui ont déjà refusé cette course.
  const refus = await db.collection('refus_livraisons').where('commandeId', '==', commandeId).get();
  const refuseurs = new Set(refus.docs.map((d) => d.data().livreurId));

  // Où est l'étal ? (centre de sa commune)
  const etal = await db.collection('etals').doc(c.etalId).get();
  const donneesEtal = etal.exists ? etal.data() : {};
  const centre = CENTRES[donneesEtal.commune] || CENTRES[c.communeLivraison] || CENTRES.cocody;

  // Livreurs en ligne, récents, pas encore contactés, qui n'ont pas refusé.
  const enLigne = await db.collection('livreurs_en_ligne').where('enLigne', '==', true).get();
  const candidats = [];
  for (const d of enLigne.docs) {
    const l = d.data();
    if (dejaPropose.includes(d.id) || refuseurs.has(d.id)) continue;

    const maj = l.misAJourLe && l.misAJourLe.toMillis ? l.misAJourLe.toMillis() : 0;
    if (Date.now() - maj > FRAICHEUR_MS) continue;

    const position =
      typeof l.latitude === 'number' && typeof l.longitude === 'number'
        ? [l.latitude, l.longitude]
        : CENTRES[l.commune] || null;
    if (!position) continue;

    candidats.push({ id: d.id, nom: l.nom, km: distanceKm(centre, position) });
  }
  candidats.sort((a, b) => a.km - b.km);

  // Personne à contacter : on prévient le commerçant (une seule fois).
  if (tentatives >= MAX_TENTATIVES || candidats.length === 0) {
    await ref.update({ dispatchActif: false });
    if (!c.dispatchAlerteEnvoyee) {
      await creerNotification(
        donneesEtal.proprietaireUid,
        'Aucun livreur disponible',
        `Commande N° ${c.numero} : aucun livreur n'a encore accepté. Elle reste visible par tous les livreurs en ligne.`,
        'aucun_livreur',
        commandeId
      );
      await ref.update({ dispatchAlerteEnvoyee: true });
    }
    return;
  }

  const choisi = candidats[0];
  await ref.update({
    dispatchActif: true,
    dispatchLivreurId: choisi.id,
    dispatchExpireLe: admin.firestore.Timestamp.fromMillis(Date.now() + DELAI_REPONSE_MS),
    dispatchTentatives: tentatives + 1,
    dispatchDejaPropose: admin.firestore.FieldValue.arrayUnion(choisi.id),
  });

  const destination = LIBELLES[c.communeLivraison] || 'votre zone';
  await creerNotification(
    choisi.id,
    'Nouvelle course près de vous',
    `${c.nomEtal} → ${destination} · ${c.fraisLivraison} F. Ouvrez l'appli pour accepter (vous avez 2 minutes).`,
    'course_proposee',
    commandeId
  );
  logger.info(`Course ${commandeId} proposée à ${choisi.nom} (${choisi.km.toFixed(1)} km).`);
}

// 1. Une livraison devient disponible → première proposition.
exports.demarrerDispatch = onDocumentWritten('commandes/{commandeId}', async (event) => {
  const avant = event.data.before.exists ? event.data.before.data() : null;
  const apres = event.data.after.exists ? event.data.after.data() : null;
  if (!apres) return;

  if (estDisponible(apres) && !estDisponible(avant) && !apres.dispatchTentatives) {
    await proposerAuSuivant(event.params.commandeId);
  }
});

// 2. Le livreur proposé REFUSE → livreur suivant.
exports.refusEnregistre = onDocumentCreated('refus_livraisons/{refusId}', async (event) => {
  const refus = event.data.data();
  const snap = await db.collection('commandes').doc(refus.commandeId).get();
  if (!snap.exists) return;
  const c = snap.data();

  // On ne relance que si c'est bien LE livreur auquel la course était proposée.
  if (c.dispatchActif && c.dispatchLivreurId === refus.livreurId) {
    await proposerAuSuivant(refus.commandeId);
  }
});

// 3. Toutes les minutes : le livreur proposé n'a pas répondu → suivant.
exports.verifierDelais = onSchedule('every 1 minutes', async () => {
  const actives = await db.collection('commandes').where('dispatchActif', '==', true).get();
  const maintenant = Date.now();

  for (const d of actives.docs) {
    const c = d.data();
    const expire = c.dispatchExpireLe && c.dispatchExpireLe.toMillis ? c.dispatchExpireLe.toMillis() : 0;
    if (expire <= maintenant) await proposerAuSuivant(d.id);
  }
});

// ---------------------------------------------------------------------
//  E-mails : une notification créée → un e-mail (Brevo)
// ---------------------------------------------------------------------
function echapper(texte) {
  return String(texte)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;');
}

exports.emailNotification = onDocumentCreated(
  { document: 'notifications/{notificationId}', secrets: [BREVO_API_KEY] },
  async (event) => {
    const cle = BREVO_API_KEY.value();
    if (!cle || cle === 'aucune') return; // e-mails désactivés

    const n = event.data.data();
    let email;
    try {
      email = (await admin.auth().getUser(n.destinataireId)).email;
    } catch (e) {
      return;
    }
    if (!email) return;

    const reponse = await fetch('https://api.brevo.com/v3/smtp/email', {
      method: 'POST',
      headers: {
        'api-key': cle,
        'content-type': 'application/json',
        accept: 'application/json',
      },
      body: JSON.stringify({
        sender: { name: NOM_EXPEDITEUR, email: EMAIL_EXPEDITEUR },
        to: [{ email }],
        subject: n.titre,
        htmlContent:
          `<div style="font-family:Arial,sans-serif;font-size:16px;color:#032819">` +
          `<h3 style="margin:0 0 8px">${echapper(n.titre)}</h3>` +
          `<p style="margin:0 0 16px">${echapper(n.message)}</p>` +
          `<p style="color:#526458;font-size:13px">Marché Connect · Achetez, vendez, connectez-vous.</p>` +
          `</div>`,
      }),
    });

    if (!reponse.ok) {
      logger.warn(`Brevo a refusé l'e-mail (${reponse.status}) : ${await reponse.text()}`);
    }
  }
);
