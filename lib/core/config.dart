// =====================================================================
//  config.dart : réglages généraux de l'application
//
//  🔒 Ce fichier ne contient QUE des informations publiques.
//  Aucune clé secrète ici (ni nulle part dans le front) : voir
//  docs/SECURITE.md. Les adresses peuvent être changées à la compilation :
//    flutter build web --dart-define=API_URL=https://api.exemple.ci
// =====================================================================

/// Adresse publique de la PWA (à remplacer par le vrai nom de domaine).
/// C'est le début des liens imprimés dans les QR des étals.
const String urlPubliqueApp = String.fromEnvironment(
  'URL_APP',
  defaultValue: 'https://marche-connect.ci',
);

/// Adresse de l'API REST (utilisée quand le vrai serveur remplacera les
/// données simulées). Publique : la sécurité vient du jeton de session
/// de chaque utilisateur, pas d'une clé cachée dans l'application.
const String urlApi = String.fromEnvironment(
  'API_URL',
  defaultValue: 'https://api.marche-connect.ci',
);

/// Commission de la plateforme sur le montant des produits vendus.
/// ⚠️ HYPOTHÈSE de travail (5 %) : le cahier des charges prévoit une
/// commission sans en fixer le taux. À confirmer avant le pilote.
const double tauxCommission = 0.05;

/// Lien complet encodé dans le QR plastifié d'un étal (MAR-05) :
/// le scanner avec l'appareil photo ouvre directement la vitrine.
String lienPublicEtal(String etalId) => '$urlPubliqueApp/etal/$etalId';

/// Vrai si l'adresse est en HTTPS (connexion chiffrée).
bool estHttps(String adresse) => Uri.tryParse(adresse)?.scheme == 'https';

/// HTTPS OBLIGATOIRE : appelée au démarrage (main.dart).
/// Refuse de lancer l'application si une adresse configurée n'est pas
/// chiffrée, par exemple après une erreur dans --dart-define.
void verifierConfigurationSecurisee() {
  for (final (nom, adresse) in [
    ('URL_APP', urlPubliqueApp),
    ('API_URL', urlApi),
  ]) {
    if (!estHttps(adresse)) {
      throw StateError('$nom doit commencer par https:// (reçu : $adresse).');
    }
  }
}
