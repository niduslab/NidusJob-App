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