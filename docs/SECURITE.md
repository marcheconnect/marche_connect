# Sécurité du front MARCHÉ_CONNECT

## 1. Règle d'or : aucune clé secrète dans le front

Tout ce qui est dans l'application (Android, iOS ou PWA) **peut être lu** par
n'importe qui : il suffit de télécharger l'application ou d'ouvrir les outils
du navigateur. Une clé cachée dans le code n'est donc **jamais** secrète.

| Secret | Où il doit vivre |
|---|---|
| Clés de l'agrégateur de paiement (Wave, Orange, MTN, Moov…) | **Serveur** uniquement |
| Clé du fournisseur de SMS (codes OTP) | **Serveur** uniquement |
| Génération et vérification des codes OTP | **Serveur** uniquement |
| Mot de passe de la base de données PostgreSQL | **Serveur** uniquement |
| Clé de signature Android (`.jks`) et certificats iOS | Ordinateur de publication, **hors de Git** |

Le front ne connaît que des informations **publiques** : l'adresse de l'API,
l'adresse de la PWA. Il s'authentifie auprès du serveur avec le **jeton de
session** reçu après le code OTP, propre à chaque utilisateur.

### État actuel (vérifié)

- Aucune clé d'API, aucun jeton, aucun mot de passe dans `lib/`, `web/`,
  `android/` ou `ios/`. Un test automatique (`test/securite_test.dart`)
  échoue si un motif de clé connu y apparaît.
- Le seul code « sensible » était le **code OTP de démo** `123456`. Il n'est
  plus écrit en dur pour les versions publiées :
  - `flutter run` (développement) : `123456` ;
  - `flutter build … --release` : **désactivé** par défaut ;
  - pour publier une démo : `--dart-define=CODE_OTP_DEMO=<code>`.
- `.gitignore` bloque les fichiers de secrets (`.env`, `*.jks`,
  `key.properties`, `google-services.json`…).

### Configuration fournie à la compilation

```bash
flutter build web --release --dart-define=API_URL=https://api.marche-connect.ci --dart-define=CODE_OTP_DEMO=<code de démo>
```

`--dart-define` sert pour des réglages **publics** (adresse de l'API) ou de
démo. Ce n'est pas un coffre-fort : la valeur se retrouve dans l'application.

## 2. HTTPS obligatoire

| Où | Ce qui est fait |
|---|---|
| Code Dart | Toutes les adresses sont en `https://`. `verifierConfigurationSecurisee()` (dans `main.dart`) refuse de démarrer si l'adresse de l'API n'est pas en HTTPS. Un test échoue si `http://` apparaît dans `lib/`. |
| Android | `android:usesCleartextTraffic="false"` : le système bloque toute connexion non chiffrée. |
| iOS | App Transport Security actif par défaut (aucune exception `NSAllowsArbitraryLoads`). |
| PWA (navigateur) | Balise `upgrade-insecure-requests` dans `web/index.html`. |
| Hébergement de la PWA | Fichier `web/_headers` : en-tête **HSTS** et règles de sécurité (format Netlify / Cloudflare Pages). |

### À faire chez l'hébergeur (impossible depuis le code)

1. Activer le certificat HTTPS (souvent automatique, Let's Encrypt).
2. **Rediriger** toutes les requêtes `http://` vers `https://` (redirection 301).
3. Vérifier que l'en-tête `Strict-Transport-Security` est bien envoyé. Si
   l'hébergeur ne lit pas `web/_headers`, recopier ces en-têtes dans sa
   configuration (Nginx, Apache, Firebase Hosting, Vercel…).
4. Faire de même pour le serveur de l'API.
