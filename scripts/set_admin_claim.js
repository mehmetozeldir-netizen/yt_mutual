const { initializeApp, applicationDefault } = require("firebase-admin/app");
const { getAuth } = require("firebase-admin/auth");

async function main() {
  const uid = process.argv[2];
  if (!uid) throw new Error("Usage: node scripts/set_admin_claim.js FIREBASE_AUTH_UID");
  initializeApp({ credential: applicationDefault() });
  await getAuth().setCustomUserClaims(uid, { admin: true });
  process.stdout.write("Admin claim assigned to " + uid + ". Ask the user to sign out and sign in again.\n");
}
main().catch((error) => { process.stderr.write(String(error) + "\n"); process.exit(1); });
