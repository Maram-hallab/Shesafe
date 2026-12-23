# SheSafe 🛡️

**SheSafe** est une application mobile Android qui aide les femmes à se sentir en sécurité quand elles se déplacent en Tunisie : alerte SOS (même sans internet), suivi de trajet en direct par un proche, carte des signalements de la communauté et faux appel.

Projet de développement mobile — SUP'COM, 2025/2026.

## Liens du rendu

| Livrable | Lien |
| --- | --- |
| Vidéo 1 — Présentation du projet | *(ajouter le lien)* |
| Vidéo 2 — Démonstration technique | *(ajouter le lien)* |
| APK Android | [Releases](../../releases) |
| Présentations (slides) | [`docs/presentations/`](docs/presentations/) |

---

## Sommaire

1. [Fonctionnalités](#fonctionnalités)
2. [Technologies](#technologies)
3. [Architecture](#architecture)
4. [Structure du dépôt](#structure-du-dépôt)
5. [Backend : API et base de données](#backend--api-et-base-de-données)
6. [Prérequis](#prérequis)
7. [Installation et exécution du backend](#installation-et-exécution-du-backend-firebase)
8. [Installation et exécution du frontend](#installation-et-exécution-du-frontend-flutter)
9. [Générer l'APK](#générer-lapk)
10. [Tests](#tests)
11. [Problèmes fréquents](#problèmes-fréquents)
12. [Limites connues](#limites-connues)

---

## Fonctionnalités

| Écran | Fonction | État |
| --- | --- | --- |
| Connexion | Inscription et connexion (nom, téléphone, e-mail, mot de passe) | ✅ |
| Carte | Position en direct sur OpenStreetMap, signalements de la communauté | ✅ |
| SOS | Appui long, 5 s pour annuler, puis SMS avec la position aux contacts (**marche sans internet**) + notification push aux contacts qui ont SheSafe. Position mise à jour chaque minute. Appel rapide 197 / 190 | ✅ |
| Trajet (Walk With Me) | Le contact suit le trajet en direct sur une page web, sans installer l'application. Mode taxi / louage (numéro de la voiture). « Ça va ? » à l'heure prévue, alerte au contact sans réponse après 5 min | ✅ |
| Contacts | Jusqu'à 5 contacts de confiance | ✅ |
| Faux appel | Faux appel entrant pour quitter une situation gênante | ✅ |
| Réglages | Langue (FR / AR / EN, arabe de droite à gauche), numéros d'urgence (197, 190, 198, 1899), déconnexion, suppression du compte et des données | ✅ |
| Lieux sûrs partenaires | Cafés et boutiques qui acceptent d'aider | 🔜 prévu |
| SOS par boutons de volume, version iPhone | | 🔜 prévu |

---

## Technologies

| Partie | Technologie | Rôle |
| --- | --- | --- |
| Frontend | **Flutter 3.27+ / Dart** | Application Android |
| Carte | **flutter_map** + **OpenStreetMap** | Carte gratuite, sans clé API |
| Localisation | **geolocator** | Position GPS, suivi en arrière-plan |
| SMS / appels | **url_launcher** | Ouvre l'application SMS et le téléphone |
| Authentification | **Firebase Authentication** | Comptes e-mail / mot de passe |
| Base de données | **Cloud Firestore** | Contacts, trajets, alertes, signalements (temps réel, hors ligne) |
| Notifications | **Firebase Cloud Messaging (FCM)** | Alertes push aux contacts |
| Logique serveur | **Cloud Functions (Node.js 20)** | Notification SOS, contrôle des trajets en retard |
| Page de suivi | **Firebase Hosting** + **Leaflet** | Page web où le contact suit le trajet |
| Outils | VS Code, Android Studio, Firebase CLI, FlutterFire CLI, Git / GitHub | |

---

## Architecture

```
┌──────────────────────────┐        ┌──────────────────────────────────────┐
│  Application Flutter      │        │  Firebase (backend)                   │
│  (Android)                │        │                                        │
│                           │  SDK   │  Authentication ── comptes             │
│  Views ─► Controllers ────┼───────►│  Cloud Firestore ── données temps réel │
│              │            │        │        │                               │
│              ▼            │        │        ▼ (déclencheurs)                │
│           Services        │        │  Cloud Functions ── notifySos          │
│   GPS · SMS · appels      │        │                    checkLateTrips      │
└──────────┬────────────────┘        │        │                               │
           │ SMS (sans internet)      │        ▼                               │
           ▼                          │  Cloud Messaging ── push aux contacts  │
     Contact de confiance ◄───────────┤  Hosting ── page de suivi du trajet    │
     (SMS, push, lien web)            └──────────────────────────────────────┘
```

L'application suit le modèle **MVC** :

- **Models** (`shesafe/lib/models/`) : les données — `TrustedContact`, `Trip`, `SafetyReport`.
- **Views** (`shesafe/lib/views/`) : les écrans.
- **Controllers** (`shesafe/lib/controllers/`) : la logique métier — authentification, contacts, SOS, trajet, signalements, langue, notifications.
- **Services** (`shesafe/lib/services/`) : accès au téléphone — GPS, SMS / appels, formatage des numéros.

**Communication frontend ↔ backend :**

1. L'application lit et écrit dans Firestore avec le SDK Firebase. Les écrans s'abonnent aux données (`snapshots()`) et se mettent à jour en temps réel.
2. Quand une alerte SOS est créée dans `alerts`, la Cloud Function `notifySos` se déclenche et envoie une notification push (FCM) aux contacts qui utilisent SheSafe.
3. Toutes les minutes, la Cloud Function `checkLateTrips` cherche les trajets en retard, les marque `late` et prévient le contact par push.
4. La page web de suivi (Hosting) lit le trajet dans Firestore en temps réel.
5. Sans internet, le SOS part quand même par SMS ; Firestore garde l'écriture et l'envoie au retour du réseau.

---

## Structure du dépôt

Le dépôt est séparé en trois parties : l'application (frontend), Firebase (backend) et la documentation.

```
SheSafe/
├── README.md                     Ce fichier
├── shesafe/                      Application mobile Flutter (frontend)
│   ├── lib/
│   │   ├── main.dart             Point d'entrée (initialise Firebase)
│   │   ├── app.dart              MaterialApp, langue, connexion ou accueil
│   │   ├── theme.dart            Couleurs et style
│   │   ├── firebase_options.dart Généré par `flutterfire configure`
│   │   ├── models/               Données
│   │   ├── views/                Écrans
│   │   ├── controllers/          Logique métier
│   │   ├── services/             GPS, SMS, appels, numéros
│   │   └── l10n/strings.dart     Textes FR / AR / EN
│   ├── test/                     Tests unitaires
│   ├── android/                  Projet Android
│   ├── tool/setup_android.ps1    Script Windows : permissions Android
│   └── pubspec.yaml              Dépendances Flutter
├── backend/                      Firebase
│   ├── firebase.json             Configuration Firebase CLI
│   ├── firestore.rules           Règles de sécurité de la base de données
│   ├── firestore.indexes.json    Index Firestore
│   ├── functions/                Cloud Functions (Node.js)
│   └── hosting/                  Page web de suivi du trajet
└── docs/                         Présentations, captures d'écran, diagrammes
```

---

## Backend : API et base de données

SheSafe utilise **Firebase** comme backend (Backend-as-a-Service) : pas de serveur à héberger soi-même.

### Collections Firestore (les « endpoints » de données)

| Collection | Opérations | Accès (firestore.rules) |
| --- | --- | --- |
| `users/{uid}` | lire / écrire son profil (nom, téléphone, jeton FCM) | la propriétaire seulement |
| `users/{uid}/contacts/{id}` | ajouter, lister, supprimer un contact | la propriétaire seulement |
| `trips/{id}` | créer un trajet, mettre à jour la position et le statut | écriture : la propriétaire ; lecture : toute personne qui a le lien |
| `alerts/{id}` | créer une alerte SOS, mettre à jour la position, terminer | la propriétaire seulement |
| `reports/{id}` | créer un signalement anonyme, signaler un abus (1 fois par compte) | utilisateurs connectés |

### Cloud Functions

| Fonction | Déclencheur | Rôle |
| --- | --- | --- |
| `notifySos` | création d'un document dans `alerts` | Envoie une notification push aux contacts qui ont SheSafe |
| `checkLateTrips` | toutes les minutes | Marque les trajets en retard (+5 min) et prévient le contact et l'utilisatrice |

### API externes

| API | Utilisation |
| --- | --- |
| Firebase Authentication | `createUserWithEmailAndPassword`, `signInWithEmailAndPassword`, `signOut`, `delete` |
| Firebase Cloud Messaging | jeton de l'appareil, réception des notifications |
| OpenStreetMap tiles | `https://tile.openstreetmap.org/{z}/{x}/{y}.png` (fond de carte) |
| Page de suivi | `https://<projet>.web.app/?trip=<id>` |

---

## Prérequis

- **Flutter 3.27 ou plus récent** (`flutter --version`)
- **Android Studio** avec : Android SDK, Command-line Tools, **NDK (Side by side)**, CMake
- **Node.js 20 LTS** (pour Firebase CLI et les Cloud Functions)
- **Git**
- Un compte Google
- Un téléphone Android ou un émulateur (SMS et appels réels : téléphone uniquement)

Vérifier : `flutter doctor` doit afficher un ✓ vert pour **Flutter** et **Android toolchain**.

---

## Installation et exécution du backend (Firebase)

### 1. Créer le projet Firebase

1. [console.firebase.google.com](https://console.firebase.google.com) → **Créer un projet** (plan gratuit Spark).
2. **Sécurité → Authentication** → Commencer → activer **E-mail/Mot de passe**.
3. **Bases de données → Firestore Database** → Créer → région `europe-west1` → mode production.
4. **Vue d'ensemble → Ajouter une application → Web (`</>`)** : nécessaire pour la page de suivi.

### 2. Installer les outils

```bash
npm install -g firebase-tools
firebase login
```

### 3. Déployer les règles, les index et la page de suivi

Depuis le dossier `backend` :

```bash
cd backend
firebase use <ID_DU_PROJET>
firebase deploy --only firestore,hosting
```

La page de suivi est alors disponible sur `https://<ID_DU_PROJET>.web.app`.

### 4. (Optionnel) Déployer les Cloud Functions

Les Cloud Functions demandent le plan **Blaze** (carte bancaire), mais restent dans le quota gratuit pour ce projet. Ajoutez une **alerte budget à 1 $** dans Google Cloud.

```bash
cd backend/functions
npm install
cd ..
firebase deploy --only functions
```

Sans cette étape, l'application fonctionne quand même (SOS par SMS, suivi du trajet, alerte de retard depuis le téléphone) ; seules les notifications push et le contrôle des retards côté serveur manquent.

---

## Installation et exécution du frontend (Flutter)

### 1. Cloner le dépôt

```bash
git clone https://github.com/<votre-compte>/shesafe.git
cd shesafe/shesafe
```

### 2. Créer le dossier Android (si absent)

```bash
flutter create . --org tn.supcom --platforms android --project-name shesafe
```

Puis, sous Windows (PowerShell) :

```powershell
powershell -ExecutionPolicy Bypass -File tool\setup_android.ps1
```

Le script ajoute les permissions (localisation, notifications) et nomme l'application « SheSafe ».

### 3. Relier l'application à Firebase

```bash
dart pub global activate flutterfire_cli
flutterfire configure --project=<ID_DU_PROJET> --platforms=android
```

Cela crée `lib/firebase_options.dart` et `android/app/google-services.json`.
Si `flutterfire` n'est pas reconnu sous Windows : `$env:Path += ";$env:LOCALAPPDATA\Pub\Cache\bin"`.

### 4. Installer les dépendances et lancer

```bash
flutter pub get
flutter devices          # vérifier que le téléphone ou l'émulateur apparaît
flutter run
```

Dans VS Code : choisir l'appareil en bas à droite, puis **F5**.

---

## Générer l'APK

```bash
flutter build apk --release
```

Depuis le dossier `shesafe`. Fichier généré : `shesafe/build/app/outputs/flutter-apk/app-release.apk`. Copiez-le sur un téléphone Android et installez-le (autoriser les « sources inconnues »).

---

## Tests

```bash
cd shesafe
flutter test
```

- `shesafe/test/phone_utils_test.dart` : formatage des numéros tunisiens, arrondi des positions, format de l'heure.
- `shesafe/test/strings_test.dart` : chaque texte existe en français, arabe et anglais avec les mêmes variables.

Scénario de test manuel (2 téléphones ou 1 téléphone + 1 émulateur) :

1. Créer 2 comptes (A = utilisatrice, B = contact). Sur A, ajouter le numéro de B.
2. **SOS** sur A : appui long → 5 s → l'application SMS s'ouvre avec la position → Envoyer.
3. **Trajet** sur A : choisir B, une destination, 10 min, mode taxi → B reçoit le lien et suit A en direct.
4. Laisser passer l'heure : A voit « Ça va ? ». Sans réponse 5 min → SMS de retard (et push si Functions déployées).
5. **Carte** : ajouter un signalement, le signaler comme abus depuis 3 comptes → il disparaît.
6. **Réglages** : passer en arabe → l'interface passe de droite à gauche.

---

## Problèmes fréquents

| Erreur | Solution |
| --- | --- |
| `flutter` n'est pas reconnu | Ajouter `...\flutter\bin` au **Path** de Windows, puis redémarrer VS Code |
| `Unable to locate Android SDK` | Installer Android Studio, l'ouvrir une fois, ou `flutter config --android-sdk <chemin>` |
| `NDK ... did not install` / `Package ndk not found` | Android Studio → **SDK Manager → SDK Tools** → cocher **Show Package Details** → **NDK (Side by side)** → cocher la version demandée dans l'erreur → Apply. Puis `flutter clean` et `flutter run` |
| `No supported devices connected` | Brancher un téléphone (débogage USB) ou lancer un émulateur Android |
| `firebase_options.dart` introuvable | Lancer `flutterfire configure` |
| Erreurs de versions de paquets | `flutter pub upgrade --major-versions` puis `flutter pub get` |

---

## Limites connues

- Le SMS s'ouvre prêt à envoyer : l'utilisatrice appuie sur « Envoyer » (Google Play interdit l'envoi automatique de SMS pour ce type d'application).
- Le contact ne confirme pas encore qu'il accepte d'être contact de confiance.
- Android uniquement pour l'instant.
- SheSafe n'appelle pas la police automatiquement. En cas de danger : **197**.
