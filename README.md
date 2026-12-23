# Noujoum

Application mobile de réservation et de gestion de maisons d'hôtes, développée avec **Flutter** et **Dart**.

Le client consulte les chambres disponibles et en réserve une ou plusieurs. L'administrateur gère les maisons et les chambres, approuve ou refuse les demandes et suit le planning.

L'APK prêt à installer se trouve dans la page **Releases**.

<p>
  <img src="docs/accueil.png" width="200" alt="accueil">
  <img src="docs/chambre.png" width="200" alt="chambre">
  <img src="docs/reservation.png" width="200" alt="reservation">
  <img src="docs/sejours.png" width="200" alt="sejours">
  <img src="docs/admin.png" width="200" alt="admin">
  <img src="docs/demandes.png" width="200" alt="demandes">
</p>

## Technologies

Flutter, Dart, shared_preferences, image_picker, intl, crypto, url_launcher.

## Ouvrir le projet

1. Clonez le dépôt : `git clone https://github.com/Elbahraouy-Raja/noujoum.git`
2. Android Studio : **Open**, puis choisissez le dossier `noujoum` (celui qui contient `pubspec.yaml`).
3. Si Android Studio le propose, cliquez sur **Pub get**.
4. Branchez le téléphone (débogage USB activé), choisissez-le dans la barre du haut, puis **Run**.

Le premier lancement télécharge des composants Android et dure plusieurs minutes. Les suivants sont rapides.

Pour l'essayer en version fluide (sans les outils de débogage) :

    flutter run --release

Pour obtenir un APK à installer ou à envoyer :

    flutter build apk --release

Le fichier est créé dans `build/app/outputs/flutter-apk/app-release.apk`.

Projet créé avec Flutter 3.50.2. Il faut une version égale ou plus récente.

## Comptes de démonstration

Sur l'écran de connexion, les boutons **Client** et **Admin** connectent en un geste.
Les accès sont écrits dans `lib/data/seed.dart`.

## Ce que fait l'application

Client
- Visiter les maisons, choisir ses dates et voir les chambres libres
- Réserver une ou plusieurs chambres d'une même maison, avec des services
- Suivre la réponse, annuler avant l'arrivée, laisser un avis après le séjour
- Garder des favoris, recevoir des notifications dans l'application

Administrateur
- Voir les chambres occupées ce soir, les arrivées, les départs et les revenus
- Approuver ou refuser une demande (boutons, ou geste vers la droite ou la gauche)
- Suivre le planning et ajouter une réservation prise par téléphone
- Ajouter, modifier, fermer ou supprimer chambres et maisons, avec photos de la galerie

Règles de réservation
- Une demande en attente garde la chambre jusqu'à la réponse.
- Le jour du départ, la chambre peut accueillir une nouvelle arrivée.
- Une demande sans réponse avant la date d'arrivée expire et libère la chambre.

## Personnaliser

| Quoi | Où |
| --- | --- |
| Nom, devise, mode démonstration | `lib/config.dart` |
| Nom sous l'icône | `android/app/src/main/AndroidManifest.xml` (`android:label`) |
| Couleurs et typographie | `lib/theme.dart` |
| Maisons, chambres, photos | Dans l'application, compte administrateur |
| Services et prix (petit-déjeuner, hammam...) | `Extra` dans `lib/data/models.dart` |

## Avant de publier

- **Les données sont enregistrées sur le téléphone.** Deux téléphones ne partagent pas encore
  les réservations. Il faut pour cela une base en ligne (Firebase par exemple).
  `lib/data/storage.dart` et `lib/data/store.dart` sont les deux fichiers concernés.
- Passez `demoMode` à `false` dans `lib/config.dart`. Au premier lancement, l'application
  demandera alors de créer le compte administrateur.
- Les noms de maisons, adresses, téléphones, prix, clients et avis d'exemple sont inventés.
- Les photos viennent d'Unsplash et illustrent l'exemple : ce ne sont pas les chambres de ces maisons.
  Auteurs dans `assets/photos/CREDITS.md`. Remplacez-les par celles de vos chambres avant d'ouvrir l'application au public.
- Pour Google Play, il faut une clé de signature à vous et un identifiant d'application définitif
  (`applicationId` dans `android/app/build.gradle.kts`).

## Tests

    flutter test

## Polices

Fraunces, DM Sans et les icônes Ionicons, livrées avec leurs licences dans `assets/fonts/licences`.
