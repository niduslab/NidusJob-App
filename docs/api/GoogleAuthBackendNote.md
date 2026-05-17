# Google Auth — Backend Requirements for Mobile

## What the mobile app sends

```
POST /auth/social/google/exchange-token/
{
  "code": "<serverAuthCode from native Google Sign-In SDK>",
  "state": "job_seeker",
  "is_mobile": true
}
```

## The one thing that needs to change

When exchanging the code with Google's token endpoint, the `redirect_uri` must be **omitted or empty** when `is_mobile: true`.

**Web flow (keep as is):**
```
redirect_uri = "https://nidusjob.com/google/callback"
```

**Mobile flow (new branch):**
```
if is_mobile:
    redirect_uri = ""   # or omit entirely
```

**Why:** Web OAuth codes are tied to a specific redirect URI. Mobile `serverAuthCode` from the native Android SDK is not — Google rejects the exchange with `redirect_uri_mismatch` if you include one.

## Summary

- No new endpoint needed
- No change to request/response format
- One `if is_mobile` check in the existing token exchange logic
