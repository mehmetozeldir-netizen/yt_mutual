# Android release signing and Google login

The CI build uses a temporary Android debug key only when no upload keystore is configured. That APK can be installed for UI testing, but Google sign-in will fail unless its signing SHA-1 is registered in Firebase. Do not use the temporary CI key for a production release.

## Prefer the existing signing key
The current `android/app/google-services.json` contains Android OAuth SHA-1:

`9BBB3186B2189EF16D8F272BDAB59362C395CBB4`

If you already have the keystore whose SHA-1 is this value, use that same keystore. Check it with:

```bat
keytool -list -v -keystore "C:\path\to\your-upload-key.jks" -alias YOUR_ALIAS
```

The SHA-1 must match the Firebase value exactly. Also add the matching SHA-256 fingerprint in Firebase Console → Project settings → Your Android app → SHA certificate fingerprints, then download the refreshed `google-services.json` if Firebase asks for it.

## Add GitHub Actions secrets
In the repository's Settings → Secrets and variables → Actions, create these repository secrets:

- `ANDROID_KEYSTORE_BASE64`: Base64 text of the JKS/keystore file
- `ANDROID_KEYSTORE_PASSWORD`: keystore password
- `ANDROID_KEY_ALIAS`: key alias
- `ANDROID_KEY_PASSWORD`: key password

Windows PowerShell can create the Base64 value with:

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("C:\path\to\your-upload-key.jks"))
```

Paste the printed Base64 value into `ANDROID_KEYSTORE_BASE64`. Never commit the keystore or passwords to Git.

After these secrets are present, the workflow signs the APK with that key and reports whether the APK SHA-1 matches the Firebase Android OAuth entry. The same keystore must be retained for future updates to the published Android app.
