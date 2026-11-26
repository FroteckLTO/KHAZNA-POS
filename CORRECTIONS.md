# Correctif React/Capacitor — APK compilé et vérifié

L’archive `KHAZNA-POS-correctif.zip` a été importée dans ce dépôt.

## Corrections incluses depuis l’archive

- Désactivation du faux déverrouillage biométrique ; connexion par PIN conservée.
- Écriture synchrone avant publication de l’état, avec erreur de stockage visible.
- Validation des quantités cumulées, des prix et du stock à la vente et à la modification.
- Contrôles structurels supplémentaires à la restauration, propriétaire requis et reconnexion.
- Contenu mixte et sauvegarde Android désactivés.

## Corrections de compilation

- Résolution du conflit entre Vite 8 et esbuild : esbuild 0.28.2.
- Ajout de `package-lock.json` et installation reproductible avec `npm ci`.
- Ajout des couleurs Android manquantes utilisées par le thème.
- SDK 36, Java 21 et remplacement du paquet Android obsolète `tools` par `platform-tools`.
- Régénération des assets embarqués depuis le code corrigé avec `npm run build` et `npx cap sync android`.
- Conservation de l’implémentation Flutter alternative, avec workflow manuel séparé.

## Vérifications réussies le 26 novembre 2026

- TypeScript : `npm run lint`.
- Bundle web : `npm run build`.
- Android : `assembleDebug`, `lintDebug`, `testDebugUnitTest`.
- Signature APK v2 valide et contrôle du manifeste, du DEX et des fichiers web embarqués.
- Installation réelle et lancement sur émulateur Android API 35 ; écran de configuration affiché, sans erreur de démarrage détectée.
- Simulation locale : création de boutique, refus d’une vente dépassant le stock cumulé, total de vente, persistance immédiate, refus de publication en cas d’échec du stockage et rechargement.

Build vérifié : https://github.com/FroteckLTO/KHAZNA-POS/actions/runs/45904737503

Commit compilé : `8a93c53cefa12ded7dda498437d6bccda387e9e9`.

APK `KHAZNA-POS.apk` : 4 889 860 octets, application `com.khazna.pos`, version 1.0, Android 8.0 minimum, signature de test Android.

SHA-256 : `5c67dd7f8b29141a071c21fe564427b49f84d195dff532b4494a5c896280cdf8`.

## Limites fonctionnelles conservées

Le PIN reste stocké en clair, les données utilisent localStorage et la validation de sauvegarde reste partielle. Le matériel caméra et imprimante Bluetooth nécessite une vérification sur appareil réel. L’implémentation Flutter alternative n’a pas été compilée dans ce build.
