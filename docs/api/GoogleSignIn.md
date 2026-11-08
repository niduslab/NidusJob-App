The Flutter app isn't in this workspace, so here's exactly what to change:

Step 1 — Fix GoogleSignIn initialization
dart
final GoogleSignIn _googleSignIn = GoogleSignIn(
  serverClientId: '97087565057-04hd9aboga5uo56urqnisj7thf47se6g.apps.googleusercontent.com', // was 276909568469-… (stale, inaccessible project)
  scopes: ['email', 'profile'],
);
serverClientId must be the Web Application client ID (same value as the backend's GOOGLE_CLIENT_ID). This is what ties the serverAuthCode to the correct backend client.

Step 2 — Get serverAuthCode, not idToken
dart
final GoogleSignInAccount? account = await _googleSignIn.signIn();
final GoogleSignInAuthentication auth = await account!.authentication;
 
final String? serverAuthCode = account.serverAuthCode; // ← use this
Do not send auth.idToken or auth.accessToken to the backend — those are client-side tokens. Only serverAuthCode can be exchanged server-side.

Step 3 — Send to backend with is_mobile: true
dart
final response = await http.post(
  Uri.parse('https://api.nidusjob.com/api/v1/auth/social/google/exchange-token/'),
  headers: {'Content-Type': 'application/json'},
  body: jsonEncode({
    'code': serverAuthCode,
    'state': 'job_seeker',
    'is_mobile': true,      // ← required — omits redirect_uri on backend
  }),
);
Checklist before testing
serverClientId value matches GOOGLE_CLIENT_ID in .env exactly
The client in Google Cloud Console is type "Web application" (not Android)
Your app's SHA-1 is registered under the Android OAuth client in Cloud Console (fixes ApiException: 10)
serverAuthCode is non-null after sign-in (it's null if serverClientId is missing/wrong)

## OAuth clients (GCP project "NidusJob", 97087565057) — as of 2026-11-08

One Android client per signing key (package `com.nidusjob.nidusjob_mobile`). The app never uses the Android client IDs — Google matches package + SHA-1. The app only uses the Web client ID.

| Name | Type | SHA-1 | Used by |
|---|---|---|---|
| Nidusjob OAuth | Web | — | `GOOGLE_WEB_CLIENT_ID` / backend token exchange |
| NidusJob Android | Android | `D0:56:…:AB:E2` (debug key, maintainer's PC) | `flutter run` from that PC |
| NidusJob Android (Play signing) | Android (`97087565057-kg8dcsuab1uitr08amsctldpml40v9nf`) | `83:6A:FD:F2:88:29:99:EA:D4:5D:B2:5E:26:8A:55:2D:EA:08:35:09` (Google Play app signing key) | App installed from Google Play |
| *(to add)* NidusJob Android (upload key) | Android | `96:D3:88:D7:57:7C:24:22:0A:D9:51:41:8C:B2:4B:3D:FC:05:39:81` (new upload key) | Release APKs installed by hand |

Upload key: old developer's `BB:24:D9:…:13:73` was never handed over. New upload key created 2026-11-08 (`D:\2026\NidusLab\Nidus Job\keys\nidusjob-upload.jks`, alias `upload`, password only in git-ignored `android/key.properties` + company backup). Play Console upload-key reset requested 2026-11-08 (reason: developer left) — pending Google approval.