# East Africa University Flutter app

The app uses Firebase Authentication for email/password accounts and Cloud
Firestore for student profiles and the student portal. Passwords are handled
only by Firebase Authentication; they are never written to Firestore.

The Firebase project `tesk-abf92` is selected in `.firebaserc`, and
`firestore.rules` contains the intended access policy. **Firebase features are
not ready until you finish the Console setup below and publish those rules.**
The app does not grant administrator access by itself.

## Firebase Console setup

1. In [Firebase Authentication](https://console.firebase.google.com/project/tesk-abf92/authentication),
   enable **Email/Password** under **Sign-in method**.
2. In [Cloud Firestore](https://console.firebase.google.com/project/tesk-abf92/firestore),
   create the database if you have not already created it.
3. In **Project settings → Your apps**, register the Android app with package
   name `com.example.abdi`. Download `google-services.json` and put it at
   `android/app/google-services.json`. The Google Services Gradle plugin is
   already configured.
4. Install Firebase CLI, sign in, and publish the rules from the project root:

   ```powershell
   npm install --global firebase-tools
   firebase login
   firebase deploy --only firestore:rules
   ```

   The rules let a signed-in user create, read, update, and delete only their
   own profile. Only an authenticated user whose Firebase ID token has the
   server-set `admin: true` claim can list student profiles or update/delete
   other students. Students can read shared announcements and courses, but
   only their own class schedule. Administrators manage all three portal
   collections. Do not replace these with public/test-mode rules.

## Student portal data

The dashboard uses these Firestore collections. Add real records using the
Firebase Console or a trusted administrative tool; the app displays clear
empty states when a collection has no records.

- `announcements/{id}`: `title` (string), `body` (string), and `publishedAt`
  (timestamp).
- `courses/{id}`: `code`, `title`, `instructor`, and `description` (strings).
- `class_schedule/{id}`: `studentId` (the student's Firebase Authentication
  UID), `courseCode`, `courseTitle`, `day`, `startTime`, `endTime`, and `room`
  (strings). Each student can read only schedule documents whose `studentId`
  matches their own UID.

After changing `firestore.rules`, publish the updated policy with
`firebase deploy --only firestore:rules`.

For iOS, also register the iOS app in Firebase Console and add its
`GoogleService-Info.plist` to the Runner target in Xcode.

## Securely designate your administrator account

1. Deploy the rules above first. Register your own account through the app,
   then find that exact account under **Authentication → Users** and copy its
   **UID**. Verify the email belongs to you before proceeding.
2. Use a trusted computer and a Google identity that has permission to manage
   Firebase Authentication users in project `tesk-abf92`. Install Google Cloud
   CLI and authenticate with Application Default Credentials:

   ```powershell
   gcloud auth application-default login
   gcloud config set project tesk-abf92
   ```

3. From the project root, install the small Admin SDK helper and assign the
   claim to the verified UID from step 1:

   ```powershell
   npm install --prefix scripts/admin
   $env:GOOGLE_CLOUD_PROJECT = "tesk-abf92"
   npm --prefix scripts/admin run set-admin -- YOUR_AUTH_UID
   ```

   The helper uses Google Application Default Credentials; it does not put a
   service-account key or admin credential in the app. Never add service
   account keys to this repository. Only run it for your own verified UID.
4. Sign out and sign back in to refresh the ID token. The app checks the claim
   and only then shows **Manage registered students**. That opens a separate
   administrator-only list. **My profile** opens the Create Account form with
   only the signed-in user's profile below it. Firestore rules independently
   enforce access, so hiding buttons is not the security control.

If you need to revoke the role, remove the `admin` custom claim for that UID
using the Firebase Admin SDK from a trusted environment, then have that account
sign in again.

## Run the app

After adding the Android Firebase config file and enabling Email/Password:

```powershell
flutter pub get
flutter run
```

## Deploy the web app to Vercel

The GitHub Actions workflow builds Flutter with the project's pinned Flutter
version and deploys the web output to Vercel whenever a commit is pushed to
`main`. This avoids relying on a Flutter SDK being preinstalled in Vercel's
build environment.

1. Sign in at [Vercel](https://vercel.com), import this GitHub repository as a
   project, and note the project ID and team/account ID from the project's
   settings.
2. In the Vercel project's **Settings > Git**, set **Ignored Build Step** to
   `exit 0`. Vercel does not have Flutter installed in its build environment;
   the GitHub Actions workflow builds Flutter and deploys the result instead.
3. Create a Vercel access token in **Account Settings > Tokens**.
4. In the GitHub repository, open **Settings > Secrets and variables > Actions**
   and add these repository secrets:
   - `VERCEL_TOKEN`: the access token from step 3.
   - `VERCEL_ORG_ID`: the team/account ID.
   - `VERCEL_PROJECT_ID`: the Vercel project ID.
5. In **Settings > Secrets and variables > Actions > Variables**, add
   `VERCEL_DEPLOY_ENABLED` with value `true`.
6. Run **Deploy to Vercel** from the **Actions** tab, or push a commit to
   `main`. Future pushes to `main` deploy automatically.

Keep the token only in GitHub Secrets; do not commit it to the repository.
Firebase Authentication may also require the deployed Vercel domain to be
added under **Authentication > Settings > Authorized domains** in Firebase
Console.

Admin profile Update/Delete actions modify Firestore profile records only.
They do not change another user's Firebase Authentication email or delete the
Firebase Authentication account; those privileged account operations require a
trusted backend.

On the signed-in user's own profile, Update changes their Firestore name and
profile email; it does not change their Firebase Authentication sign-in email.
Delete asks for password confirmation, then removes their own Firestore profile
and Firebase Authentication account. The password is sent only to Firebase
Authentication, never stored in Firestore.
