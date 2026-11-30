# YT Mutual trusted backend

## What it does
- Sends an in-app notification when a campaign is submitted.
- Notifies the creator when a moderator approves or rejects a campaign.
- Grants **5 points for an approved creator contribution**, once per campaign (idempotent transaction).
- Supports administrator-only, audited point adjustments through a callable function.
- Never rewards or automates YouTube views, likes, comments, or subscriptions.

## Deploy
Requires Firebase CLI authentication and a Firebase project on a plan that supports Cloud Functions:
```bash
cd functions
npm install
npm run lint
cd ..
firebase deploy --project yt-mutual --only firestore:rules,functions
```

## Assign administrator access
Use a trusted machine with Firebase Admin credentials. Never commit a service-account key:
```bash
export GOOGLE_APPLICATION_CREDENTIALS="/secure/path/service-account.json"
node scripts/set_admin_claim.js FIREBASE_AUTH_UID
```
The administrator must sign out and sign back in to refresh the ID token. Firestore rules and callable functions verify the signed custom claim; a client-editable `role` field is not trusted.
