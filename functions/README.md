# Motikeep remote notifications

`notifyNewNayami` sends a push notification for a new document under `nayami` to every signed-in device except the author. `notifyNayamiReply` sends a reply notification only to the author of the original post. Both functions suppress notifications from blocked users.

## Firebase setup

1. Upgrade the Firebase project to the Blaze plan if Cloud Functions is not already available.
2. In Firebase Console > Project settings > Cloud Messaging, upload the APNs authentication key for `app.tanigawa.ayaneru.Motikeep`.
3. Merge `firestore-push-token.rules` into the existing Firestore rules. Do not deploy that snippet as a standalone ruleset because it does not contain the app's existing rules.
4. From the directory containing `firebase.json`, select the existing project and deploy:

   ```sh
   firebase use --add
   cd functions
   pnpm install
   pnpm run build
   cd ..
   firebase deploy --only functions
   ```

Push delivery must be tested on a signed physical device. The iOS Simulator does not receive ordinary APNs remote notifications for this app configuration.
