# Correctif React/Capacitor — non compilé
- Désactivation du faux déverrouillage biométrique (PIN conservé).
- Écriture synchrone avant publication de l'état, erreur de stockage visible.
- Validation des quantités cumulées, prix et stock à la vente et à la modification.
- Contrôles structurels supplémentaires à la restauration, propriétaire requis et reconnexion.
- Contenu mixte et sauvegarde Android désactivés.
- Workflow Android : SDK 36, retrait du cache npm sans lock npm, retrait du workflow concurrent incorrect.

Limites : PIN toujours en clair, stockage localStorage toujours utilisé, validation de sauvegarde partielle, Flutter non modifié. Les assets Android précompilés d'origine ne contiennent pas les correctifs : exécuter npm install, npm run build, npx cap sync android, puis cd android && ./gradlew assembleDebug. Aucun APK ni test de compilation disponible dans cet environnement.
