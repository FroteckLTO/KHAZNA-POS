# KHAZNA-POS

Application de caisse Android React/Capacitor, avec stock, factures, dettes et clôture.
Le projet est importé depuis `KHAZNA-POS-correctif.zip`.

## Compiler l'APK

Avec Node.js 22, Java 21 et Android SDK 36 :

```sh
npm ci
npm run lint
npm run build
npx cap sync android
cd android
./gradlew assembleDebug lintDebug testDebugUnitTest
```

L'APK signé de test se trouve dans `android/app/build/outputs/apk/debug/app-debug.apk`.
Il utilise l'identifiant `com.khazna.pos` et nécessite Android 8.0 ou plus récent.

Chaque push sur `main` déclenche **Build Android APK** dans GitHub Actions :
compilation, vérification de la signature et du contenu, installation et lancement
sur un émulateur Android. L'artefact **KHAZNA-POS-Android** contient l'APK et son SHA-256.

Les fichiers web embarqués sont régénérés depuis `src/` pendant la compilation.
Le dossier `flutter_app/` est une implémentation alternative conservée depuis
l'archive ; son workflow distinct se lance manuellement et ne produit pas l'APK principal.

Le stockage reste local à l'appareil. Les fonctions matérielles, dont l'impression
Bluetooth, nécessitent une validation sur le matériel utilisé.
