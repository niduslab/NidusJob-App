# RevenueCat IAP Setup Guide — NidusJob

**App:** NidusJob Job Seeker Mobile App  
**Package / Bundle ID:** `com.niduslab.nidusjob`  
**Flutter package name:** `nidusjob_mobile`  
**Backend:** Django REST Framework at `https://backend.nidusjob.com/api/v1`  
**RevenueCat Flutter package:** [`purchases_flutter`](https://pub.dev/packages/purchases_flutter)

---

## Background & Scope

The app previously launched an external payment URL via `url_launcher` → Django payment API. That flow is being replaced with native in-app purchases through RevenueCat for App Store / Play Store compliance.

**What changes:**
- The **purchase flow** moves to RevenueCat SDK + Apple/Google native IAP sheet.

**What stays the same:**
- Subscription status display (current plan, billing history) still calls the Django backend via `GET /payment/subscription/current/`.
- All plan display logic, UI, and provider code remains intact.

---

## 1. Architecture Overview

```
┌─────────────────────────────────────────────────────────────────┐
│                         PURCHASE FLOW                           │
└─────────────────────────────────────────────────────────────────┘

  [User taps "Get Started"]
         │
         ▼
  [Flutter App]
  Purchases.getOfferings()  ──────────────────────────────┐
  Packages from RC offering: job_seeker_plans              │
         │                                                 │
         ▼                                                 │
  [Native IAP Sheet]                                       │
  (Apple Sheet / Google Play Sheet)                        │
         │ User confirms purchase                          │
         ▼                                                 │
  [App Store / Play Store]                                 │
  Validates payment, charges user                          │
         │                                                 │
         ▼                                                 │
  [RevenueCat SDK]  ◄──────────────────────────────────────┘
  Receives receipt, validates with Store
         │
         ▼
  [RevenueCat Backend]
  Processes entitlement: job_seeker_premium
         │
         │  HTTP POST (webhook)
         ▼
  [Django Backend]
  POST /api/v1/payment/iap/verify-revenuecat/
  • Finds user by app_user_id
  • Verifies HMAC-SHA256 signature
  • Grants / revokes subscription
         │
         ▼
  [Flutter App]
  Calls GET /api/v1/payment/subscription/current/
  subscriptionProvider refreshes → UI updates
```

**Data flow summary (bullet chain):**

1. App initialises RC SDK with `app_user_id` = Django user ID (as string)
2. App fetches `job_seeker_plans` offering from RC
3. User selects a package → RC calls native `purchasePackage()`
4. Apple/Google charges user and returns receipt to RC SDK
5. RC validates receipt server-side and marks entitlement `job_seeker_premium` as active
6. RC fires webhook `INITIAL_PURCHASE` → Django backend
7. Django verifies signature, grants subscription in its own database
8. App observes `CustomerInfo` update from RC SDK OR polls `GET /payment/subscription/current/`
9. UI shows active plan

---

## 2. Prerequisites

Before starting, ensure you have:

- [ ] A **RevenueCat account** (free tier sufficient for development) — [app.revenuecat.com](https://app.revenuecat.com)
- [ ] **Apple Developer Program membership** (USD 99/year) — [developer.apple.com](https://developer.apple.com/programs/)
- [ ] **Google Play Developer account** (USD 25 one-time) — [play.google.com/console](https://play.google.com/console)
- [ ] Access to **App Store Connect** — [appstoreconnect.apple.com](https://appstoreconnect.apple.com)
- [ ] Access to **Google Play Console** — [play.google.com/console](https://play.google.com/console)
- [ ] The Flutter app building successfully for both platforms (`flutter build ios` / `flutter build appbundle`)
- [ ] Django backend accessible and deployable (for webhook endpoint)
- [ ] `.env` file in the `nidusjobapp/` directory (or your secrets management solution)

> **NOTE:** In-app purchase products on both platforms require the app to be in a **submitted / at least draft** state before products can be created or tested end-to-end. You can create products before submitting, but sandbox testing on Android requires at least one uploaded APK/AAB to the Internal Testing track.

---

## 3. Step 1 — RevenueCat Dashboard

### 3.1 Create Your RC Account and Project

1. Go to [https://app.revenuecat.com/signup](https://app.revenuecat.com/signup) and create an account.
2. After signing in, click **"Create new project"**.
3. Enter project name:
   ```
   NidusJob
   ```
4. Click **"Create project"**.

### 3.2 Add the iOS App

1. Inside the NidusJob project, click **"+ Add app"** in the left sidebar under **Apps**.
2. Select **"App Store"**.
3. Fill in:
   - **App name:** `NidusJob iOS`
   - **Bundle ID:**
     ```
     com.niduslab.nidusjob
     ```
4. Click **"Save changes"**.
5. On the iOS app page, find the **"Public app-specific shared secret"** section:
   - Go to [App Store Connect → Apps → NidusJob → App Information → App-Specific Shared Secret](https://appstoreconnect.apple.com)
   - Click **"Generate"** if no secret exists, then copy it.
   - Paste it into the RevenueCat iOS app settings under **"App Store Connect App-Specific Shared Secret"**.
6. Copy the **iOS SDK API Key** (starts with `appl_`). You will need this shortly.

### 3.3 Add the Android App

1. Click **"+ Add app"** again.
2. Select **"Google Play"**.
3. Fill in:
   - **App name:** `NidusJob Android`
   - **Package name:**
     ```
     com.niduslab.nidusjob
     ```
4. Click **"Save changes"**.
5. Copy the **Android SDK API Key** (starts with `goog_`).

### 3.4 Add API Keys to .env

Open `nidusjobapp/.env` and add:

```dotenv
RC_IOS_API_KEY=appl_REPLACE_WITH_YOUR_KEY
RC_ANDROID_API_KEY=goog_REPLACE_WITH_YOUR_KEY
```

> **WARNING:** Never commit `.env` to version control. Ensure `.env` is listed in `.gitignore`.

### 3.5 Where to Find API Keys Later

- RevenueCat Dashboard → **NidusJob project** → left sidebar **Apps** → click the iOS or Android app → **"API keys"** section at the top of the app settings page.
- The **Public** key (shown as `appl_...` / `goog_...`) is what the Flutter SDK uses.
- The **Secret** key (shown as `sk_...`) is for server-side calls only — never put this in the app.

---

## 4. Step 2 — App Store Connect: Subscription Products

### 4.1 Create a Subscription Group

1. Sign in to [https://appstoreconnect.apple.com](https://appstoreconnect.apple.com).
2. Navigate to **Apps → NidusJob → Monetization → Subscriptions**.
3. Click **"+"** next to **Subscription Groups**.
4. Enter the group reference name:
   ```
   NidusJob Job Seeker Plans
   ```
5. Click **"Create"**.

> **NOTE:** All auto-renewable subscription products for the same logical group must belong to the same Subscription Group. Users can only hold one active subscription within a group at a time (upgrade/downgrade switches within the group).

### 4.2 Create Subscription Products

For each combination below, create one subscription product inside the group. Use the **exact product identifiers** — these are case-sensitive and must match the identifiers you enter in RevenueCat and in the Flutter code.

#### Product Identifier Convention

```
nidusjob_js_{tier}_{cycle}
```

#### Products to Create

| Display Name | Product Identifier | Tier | Cycle | Suggested Price |
|---|---|---|---|---|
| Basic Monthly | `nidusjob_js_basic_monthly` | basic | monthly | USD 4.99 |
| Basic Yearly | `nidusjob_js_basic_yearly` | basic | yearly | USD 49.99 |
| Standard Monthly | `nidusjob_js_standard_monthly` | standard | monthly | USD 9.99 |
| Standard Yearly | `nidusjob_js_standard_yearly` | standard | yearly | USD 99.99 |
| Professional Monthly | `nidusjob_js_professional_monthly` | professional | monthly | USD 19.99 |
| Professional Yearly | `nidusjob_js_professional_yearly` | professional | yearly | USD 199.99 |

> **NOTE:** Quarterly plans are supported by the identifier convention (`nidusjob_js_{tier}_quarterly`) but are optional. Create them only if your product roadmap requires them. RevenueCat maps them to the `THREE_MONTH` package type.

#### Steps to Create Each Product

1. Inside the **"NidusJob Job Seeker Plans"** group, click **"+"** next to subscriptions.
2. Enter the **Product ID** exactly as shown in the table above (e.g., `nidusjob_js_basic_monthly`).
3. Enter the **Reference Name** (internal label, e.g., "Basic Monthly").
4. Click **"Create"**.
5. Fill in the product details:
   - **Subscription Duration:** Select the appropriate duration (1 Month, 1 Year, etc.).
   - **Subscription Prices:** Click **"+"** under Subscription Prices, select your base territory (USD), enter the price. App Store Connect will auto-fill prices for other territories.
   - **Localizations:** Add at least one localization (English). Fill in:
     - **Subscription Display Name:** e.g., `Basic Plan – Monthly`
     - **Description:** e.g., `Access to Basic job seeker features, billed monthly.`
6. Under **"Review Information"**, you must upload a **screenshot** (1284×2778 px recommended) showing the subscription purchase UI in the app. This is required for App Review.
7. Click **"Save"**.
8. Repeat for all products in the table.

> **WARNING:** Product IDs **cannot be changed or deleted** once they have been submitted to App Review. Double-check the identifiers before submitting.

### 4.3 Set Up Sandbox Test Accounts

Sandbox accounts let you test purchases without being charged.

1. In App Store Connect, go to **Users and Access** (top navigation).
2. Select the **Sandbox** tab on the left.
3. Click **"+"** to create a new Sandbox Apple ID.
4. Use an email address that is **not** a real Apple ID (e.g., `sandbox_test_nidusjob@yourdomain.com`).
5. Fill in all fields and click **"Invite"**.

**To use sandbox on a physical iOS device:**
1. On the device, go to **Settings → App Store**.
2. Scroll down to **"Sandbox Account"**.
3. Sign in with the sandbox credentials.
4. Do NOT sign out of your real Apple ID in **Settings → [Your Name]** — only change the App Store sandbox account.

---

## 5. Step 3 — Google Play Console: Subscription Products

### 5.1 Create Subscription Products

1. Sign in to [https://play.google.com/console](https://play.google.com/console).
2. Select your **NidusJob** app.
3. In the left sidebar, go to **Monetize → Products → Subscriptions**.
4. Click **"Create subscription"**.
5. Enter the **Product ID** exactly as shown in the table in Section 4.2 (same identifiers, e.g., `nidusjob_js_basic_monthly`).
6. Enter a **Name** (e.g., "Basic Monthly") and **Description**.
7. Click **"Save"**.

### 5.2 Add Base Plans

After creating each subscription product:

1. Click on the subscription product.
2. Under **"Base plans and offers"**, click **"Add base plan"**.
3. Set:
   - **Base plan ID:** `monthly` or `yearly` (a short label for your reference).
   - **Billing period:** 1 month or 1 year.
   - **Price:** Set for each relevant territory.
   - **Renewal type:** Auto-renewing.
4. Click **"Save"** and then **"Activate"** the base plan.

> **NOTE:** Google Play requires at least one base plan per subscription. You can have multiple base plans (e.g., monthly + yearly) under a single subscription product ID.

### 5.3 Create a Service Account for RevenueCat

RevenueCat needs a Google service account to validate purchases server-side.

#### 5.3.1 Link Play Console to Google Cloud

1. In Play Console, go to **Setup → API access**.
2. Under **"Google Cloud project"**, click **"Link to an existing Google Cloud project"** (or create a new one if not already linked).
3. Follow the prompts to link.

#### 5.3.2 Create the Service Account

1. Once linked, click **"Create new service account"**. This opens the Google Cloud Console.
2. Click **"+ Create Service Account"**.
3. Fill in:
   - **Service account name:** `revenuecat-validator`
   - **Service account ID:** auto-generated
4. Click **"Create and continue"**.
5. For **"Grant this service account access to project"**, no role is required here — click **"Continue"**.
6. Click **"Done"**.

#### 5.3.3 Create and Download a JSON Key

1. In Google Cloud Console, find the service account you just created.
2. Click on it, then go to the **"Keys"** tab.
3. Click **"Add Key → Create new key"**.
4. Select **JSON** format and click **"Create"**.
5. The JSON file downloads automatically. Keep it secure — treat it like a password.

#### 5.3.4 Grant Financial Data Permission in Play Console

1. Return to **Play Console → Setup → API access**.
2. Find the service account in the list.
3. Click **"Grant access"**.
4. Under **"App permissions"**, select your NidusJob app.
5. Set the role to **"Financial data"** (minimum required for purchase validation).
6. Click **"Apply"** then **"Invite user"**.

> **WARNING:** Changes to service account permissions can take up to 24 hours to propagate in Google's systems.

#### 5.3.5 Upload JSON Key to RevenueCat

1. Go to RevenueCat Dashboard → **NidusJob project → Apps → NidusJob Android**.
2. Under **"Google Play"**, find the **"Service Account credentials JSON"** field.
3. Upload the JSON key file you downloaded.
4. Click **"Save changes"**.

### 5.4 Android Testing Notes

- For real purchase testing on Android, you must upload at least one **AAB** to the **Internal Testing** track in Play Console.
- Add test accounts under **Play Console → Setup → License testing** — these accounts will not be charged.
- Internal testers must opt in to the Internal Testing track by visiting the opt-in URL provided in Play Console.

---

## 6. Step 4 — RevenueCat: Entitlements, Products & Offerings

### 6.1 Create the Entitlement

1. In RevenueCat Dashboard, go to **NidusJob project → Entitlements**.
2. Click **"+ New"**.
3. Fill in:
   - **Identifier:**
     ```
     job_seeker_premium
     ```
   - **Description:** `Access to paid job seeker subscription features`
4. Click **"Add"**.

### 6.2 Add Products to RevenueCat

Before attaching products to an offering, you must import them into RC.

1. Go to **NidusJob project → Products**.
2. Click **"+ New"**.
3. For each subscription product:
   - **App:** Select "NidusJob iOS" or "NidusJob Android"
   - **Product identifier:** Enter exactly as created in the store (e.g., `nidusjob_js_basic_monthly`)
   - **Type:** Subscription
4. Click **"Import"** (RC will auto-fetch product details from the store if the app is configured correctly) or enter manually.
5. After adding, **attach each subscription product to the `job_seeker_premium` entitlement**:
   - Click on the product.
   - Under **"Entitlements"**, click **"Attach"** and select `job_seeker_premium`.

> **NOTE:** For iOS products to appear in RC's import, the products must be in **"Ready to Submit"** or **"Approved"** state in App Store Connect.

### 6.3 Create the Offering

1. Go to **NidusJob project → Offerings**.
2. Click **"+ New offering"**.
3. Fill in:
   - **Identifier:**
     ```
     job_seeker_plans
     ```
   - **Description:** `NidusJob Job Seeker subscription plans`
4. Click **"Add"**.

### 6.4 Add Packages to the Offering

Inside the `job_seeker_plans` offering, create packages for each billing cycle:

1. Click **"+ Add package"**.
2. Fill in:
   - **Identifier:** Use the RevenueCat predefined type identifier:
     - Monthly package → select type **`MONTHLY`**
     - Quarterly package → select type **`THREE_MONTH`** (if using quarterly)
     - Yearly package → select type **`ANNUAL`**
3. For each package, attach the correct iOS and Android products:
   - Monthly package → attach `nidusjob_js_standard_monthly` (or whichever tier is your "default" offering — typically Standard)
   - Yearly package → attach `nidusjob_js_standard_yearly`

> **NOTE:** An Offering Package maps to a single billing cycle and can hold one product per platform. If you want to show all three tiers (Basic, Standard, Professional), create **three separate offerings** or use custom package identifiers. The simplest approach is one offering showing the Standard tier by default, with an "upgrade" flow for Professional. Discuss with product/design which tiers to surface in the default `job_seeker_plans` offering.

### 6.5 Credit Consumable Products

Credits are one-time consumable purchases (not subscriptions).

#### App Store Connect (Consumables)
1. In App Store Connect → **NidusJob → Monetization → In-App Purchases**.
2. Click **"+"**.
3. Select type **"Consumable"**.
4. Create each credit product:

   | Product Identifier | Display Name | Suggested Price |
   |---|---|---|
   | `nidusjob_js_credits_10` | 10 Job Credits | USD 0.99 |
   | `nidusjob_js_credits_50` | 50 Job Credits | USD 3.99 |
   | `nidusjob_js_credits_100` | 100 Job Credits | USD 6.99 |

#### Google Play (Consumables)
1. In Play Console → **Monetize → Products → In-app products**.
2. Click **"Create product"**.
3. Use the same identifiers (`nidusjob_js_credits_10`, etc.).
4. Set pricing and click **"Save"** then **"Activate"**.

#### RevenueCat (Non-Subscription Products)
1. In RC Dashboard → **Products → "+ New"**.
2. Add each credit product ID for each platform.
3. Set **Type** to **"Non-subscription"**.
4. **Do NOT attach consumables to any entitlement** — they are fulfilled via webhook by incrementing a credit balance in Django.

---

## 7. Step 5 — Backend: RevenueCat Webhook

### 7.1 Configure Webhook in RevenueCat Dashboard

1. Go to RevenueCat Dashboard → **NidusJob project → Project Settings** (gear icon in the left sidebar).
2. Navigate to **Integrations → Webhooks**.
3. Click **"Add webhook"**.
4. Fill in:
   - **Webhook URL:**
     ```
     https://backend.nidusjob.com/api/v1/payment/iap/verify-revenuecat/
     ```
   - **Events to send:** Select the following:
     - `INITIAL_PURCHASE`
     - `RENEWAL`
     - `CANCELLATION`
     - `EXPIRATION`
     - `PRODUCT_CHANGE`
     - `NON_RENEWING_PURCHASE` (for credit consumables)
5. Click **"Save"**.
6. Copy the **"Shared secret"** displayed in the webhook settings. This is used to verify webhook authenticity.

### 7.2 Add Webhook Secret to Django Settings

Add to `settings.py` (and corresponding secrets manager / environment):

```python
RC_WEBHOOK_SECRET = os.environ.get("RC_WEBHOOK_SECRET", "")
```

Add to your server environment / `.env.server`:
```
RC_WEBHOOK_SECRET=<paste the shared secret from RC dashboard here>
```

### 7.3 Webhook Payload Structure

RevenueCat sends a JSON payload like this:

```json
{
  "api_version": "1.0",
  "event": {
    "aliases": ["$RCAnonymousID:abc123", "12345"],
    "app_id": "app_XXXXXXXX",
    "app_user_id": "12345",
    "commission_percentage": 0.3,
    "country_code": "US",
    "currency": "USD",
    "entitlement_id": "job_seeker_premium",
    "entitlement_ids": ["job_seeker_premium"],
    "environment": "PRODUCTION",
    "event_timestamp_ms": 1700000000000,
    "expiration_at_ms": 1732000000000,
    "id": "event_XXXXXXXX",
    "is_family_share": false,
    "offer_code": null,
    "original_app_user_id": "12345",
    "original_transaction_id": "XXXXXXXXXXXXXXXXXX",
    "period_type": "NORMAL",
    "presented_offering_id": "job_seeker_plans",
    "price": 9.99,
    "price_in_purchased_currency": 9.99,
    "product_id": "nidusjob_js_standard_monthly",
    "purchased_at_ms": 1700000000000,
    "store": "APP_STORE",
    "subscriber_attributes": {},
    "takehome_percentage": 0.7,
    "transaction_id": "XXXXXXXXXXXXXXXXXX",
    "type": "INITIAL_PURCHASE"
  }
}
```

Key fields:
- `event.type` — one of: `INITIAL_PURCHASE`, `RENEWAL`, `CANCELLATION`, `EXPIRATION`, `PRODUCT_CHANGE`, `NON_RENEWING_PURCHASE`
- `event.app_user_id` — the Django user ID as a string (set when initialising RC SDK in Flutter)
- `event.product_id` — e.g., `nidusjob_js_standard_monthly`
- `event.entitlement_ids` — list of entitlement identifiers; expect `["job_seeker_premium"]`
- `event.expiration_at_ms` — Unix timestamp in milliseconds for when the subscription expires
- `event.environment` — `"PRODUCTION"` or `"SANDBOX"` (ignore sandbox events in production, or handle separately)

### 7.4 Backend Endpoint: What to Implement

> **For the backend developer:** Implement the following endpoint in Django.

**Endpoint:** `POST /api/v1/payment/iap/verify-revenuecat/`

**Implementation requirements:**

1. **Signature verification (HMAC-SHA256):**
   RevenueCat sends the shared secret in the `Authorization` header as:
   ```
   Authorization: <shared_secret>
   ```
   Verify by comparing the value against `settings.RC_WEBHOOK_SECRET` using a constant-time comparison (`hmac.compare_digest`):
   ```python
   import hmac
   from django.conf import settings

   auth_header = request.headers.get("Authorization", "")
   if not hmac.compare_digest(auth_header, settings.RC_WEBHOOK_SECRET):
       return HttpResponse(status=401)
   ```

2. **Parse the payload:**
   ```python
   import json
   body = json.loads(request.body)
   event = body.get("event", {})
   event_type = event.get("type")
   app_user_id = event.get("app_user_id")
   product_id = event.get("product_id", "")
   entitlement_ids = event.get("entitlement_ids", [])
   expiration_at_ms = event.get("expiration_at_ms")
   environment = event.get("environment")
   ```

3. **Find the user:**
   ```python
   from django.contrib.auth import get_user_model
   User = get_user_model()
   try:
       user = User.objects.get(pk=int(app_user_id))
   except (User.DoesNotExist, ValueError):
       return HttpResponse(status=400)
   ```

4. **Handle event types:**
   - `INITIAL_PURCHASE` / `RENEWAL`: Grant subscription. Parse tier and cycle from `product_id` (split on `_`, e.g., `nidusjob_js_standard_monthly` → tier=`standard`, cycle=`monthly`). Set `expiration_at` from `expiration_at_ms`.
   - `CANCELLATION`: Mark subscription as cancelled (but keep active until `expiration_at_ms`).
   - `EXPIRATION`: Revoke subscription / downgrade user to free tier.
   - `PRODUCT_CHANGE`: Update tier and cycle, adjust `expiration_at`.
   - `NON_RENEWING_PURCHASE`: If `entitlement_ids` is empty and `product_id` matches `nidusjob_js_credits_*`, parse the credit amount from the product ID and add credits to the user's account.

5. **Ignore sandbox events in production:**
   ```python
   if environment == "SANDBOX" and not settings.DEBUG:
       return HttpResponse(status=200)  # Acknowledge but ignore
   ```

6. **Always return HTTP 200** after processing (even for ignored events). RevenueCat retries on non-2xx responses.

**Django URL configuration:**
```python
# in your payment app urls.py
path("iap/verify-revenuecat/", views.RevenueCatWebhookView.as_view(), name="rc_webhook"),
```

> **WARNING:** This endpoint must be **exempt from CSRF protection** since it is called by RevenueCat servers, not a browser. Use `@csrf_exempt` or a `CSRFExemptSessionAuthentication` class.

---

## 8. Step 6 — iOS Native Setup

### 8.1 Enable In-App Purchase Capability in Xcode

1. Open `nidusjobapp/ios/Runner.xcworkspace` in Xcode (always use `.xcworkspace`, not `.xcodeproj`).
2. In the Project Navigator, click **Runner** (the top-level project).
3. Select the **Runner** target (not the project).
4. Click the **"Signing & Capabilities"** tab.
5. Click **"+ Capability"** (top-left of the capabilities list).
6. Search for and double-click **"In-App Purchase"**.
7. Verify it appears in the capabilities list without any errors.

> **NOTE:** There are no `Info.plist` keys required for basic StoreKit IAP. The capability in Xcode is the only native iOS change needed.

### 8.2 Verify Bundle ID

In Xcode → Runner target → **General** tab:

- **Bundle Identifier** must be exactly:
  ```
  com.niduslab.nidusjob
  ```
- **Signing → Team** must be your Apple Developer team.

### 8.3 StoreKit Configuration File (Local Testing)

For testing without hitting the real App Store (Xcode Simulator or device with StoreKit testing):

1. In Xcode, go to **File → New → File** → search for **"StoreKit Configuration File"**.
2. Name it `NidusJob_StoreKit.storekit` and save in `ios/`.
3. Add your subscription products manually in the StoreKit config editor:
   - Click **"+"** → **"Add Auto-Renewable Subscription"**.
   - Enter the product ID (e.g., `nidusjob_js_standard_monthly`).
   - Set price, duration, and localization.
4. In Xcode, edit the **scheme** (Product → Scheme → Edit Scheme → Run → Options tab):
   - Under **"StoreKit Configuration"**, select `NidusJob_StoreKit.storekit`.
5. Now when running on Simulator, purchases use the local config (no App Store account needed).

> **NOTE:** RevenueCat SDK respects StoreKit testing environments automatically.

---

## 9. Step 7 — Android Native Setup

### 9.1 No AndroidManifest.xml Changes Required

RevenueCat's `purchases_flutter` package automatically declares the `com.android.vending.BILLING` permission via its own `AndroidManifest.xml`. You do not need to add anything manually.

### 9.2 Verify Application ID

Open `nidusjobapp/android/app/build.gradle`:

```groovy
android {
    defaultConfig {
        applicationId "com.niduslab.nidusjob"
        // ...
    }
}
```

Ensure `applicationId` is exactly `com.niduslab.nidusjob`.

### 9.3 Minimum SDK Version

RevenueCat requires `minSdkVersion` **21** (Android 5.0) or higher. In `android/app/build.gradle`:

```groovy
defaultConfig {
    minSdkVersion 21
    // ...
}
```

### 9.4 Android Testing Requirements

- Upload a signed AAB to the **Internal Testing** track in Play Console at least once. Without an upload, Google Play Billing will return errors even in test mode.
- Steps:
  1. Build: `flutter build appbundle --release`
  2. In Play Console → **Testing → Internal testing → Create new release**.
  3. Upload the `.aab` from `build/app/outputs/bundle/release/`.
  4. Add your tester email to the Internal Testing testers list.
  5. The tester must opt in via the Internal Testing opt-in URL.

---

## 10. Flutter Integration

### 10.1 Add Dependency

In `nidusjobapp/pubspec.yaml`, add under `dependencies`:

```yaml
purchases_flutter: ^8.0.0  # check pub.dev for the latest stable version
```

Run:
```bash
cd nidusjobapp
flutter pub get
```

### 10.2 Read API Keys from .env

Ensure your `.env` loading mechanism (e.g., `flutter_dotenv`) is already set up. If not:

1. Add `flutter_dotenv` to `pubspec.yaml`:
   ```yaml
   flutter_dotenv: ^5.1.0
   ```
2. Add `.env` to `flutter` assets in `pubspec.yaml`:
   ```yaml
   flutter:
     assets:
       - .env
   ```

### 10.3 Initialise RevenueCat SDK

In `nidusjobapp/lib/main.dart`, after the user is known to be authenticated (or at app startup with anonymous ID, then log in later):

```dart
import 'package:purchases_flutter/purchases_flutter.dart';
import 'dart:io';

// Call this once at startup (before any IAP calls):
Future<void> _initRevenueCat() async {
  final apiKey = Platform.isIOS
      ? dotenv.env['RC_IOS_API_KEY']!
      : dotenv.env['RC_ANDROID_API_KEY']!;

  await Purchases.setLogLevel(LogLevel.debug); // Remove in production
  final config = PurchasesConfiguration(apiKey);
  await Purchases.configure(config);
}

// Call this after the user logs in (use their Django user ID as string):
Future<void> _loginRevenueCat(String djangoUserId) async {
  await Purchases.logIn(djangoUserId);
}

// Call this on logout:
Future<void> _logoutRevenueCat() async {
  await Purchases.logOut();
}
```

> **CRITICAL:** The `app_user_id` passed to `Purchases.logIn()` **must be the Django user's integer ID converted to a string** (e.g., `"42"`). This is how the RC webhook's `event.app_user_id` field maps back to the Django user. Do not use email addresses or usernames — use the numeric ID.

### 10.4 Fetch Offerings

```dart
Future<Offerings?> fetchOfferings() async {
  try {
    final offerings = await Purchases.getOfferings();
    return offerings;
  } on PlatformException catch (e) {
    // Handle error
    debugPrint('RC getOfferings error: ${e.message}');
    return null;
  }
}

// Access the job seeker plans offering:
final offering = offerings.getOffering('job_seeker_plans');
final monthlyPackage = offering?.monthly;
final annualPackage = offering?.annual;
```

### 10.5 Purchase a Package

```dart
Future<bool> purchasePackage(Package package) async {
  try {
    final customerInfo = await Purchases.purchasePackage(package);
    final isSubscribed =
        customerInfo.entitlements.active.containsKey('job_seeker_premium');
    return isSubscribed;
  } on PlatformException catch (e) {
    final errorCode = PurchasesErrorHelper.getErrorCode(e);
    if (errorCode == PurchasesErrorCode.purchaseCancelledError) {
      // User cancelled — not an error
      return false;
    }
    rethrow;
  }
}
```

### 10.6 Restore Purchases (Required by Apple)

```dart
Future<void> restorePurchases() async {
  try {
    final customerInfo = await Purchases.restorePurchases();
    final isSubscribed =
        customerInfo.entitlements.active.containsKey('job_seeker_premium');
    // Refresh subscription status from Django backend
    // ref.read(subscriptionProvider.notifier).refresh();
  } on PlatformException catch (e) {
    debugPrint('Restore error: ${e.message}');
  }
}
```

### 10.7 Refresh Django Subscription After Purchase

After a successful `purchasePackage()` call, the RC webhook fires asynchronously. Poll the Django backend to refresh the local subscription state:

```dart
// In your subscriptionProvider notifier, after purchase succeeds:
await Future.delayed(const Duration(seconds: 2)); // brief wait for webhook
ref.read(subscriptionProvider.notifier).refresh();
```

> **NOTE:** Do not rely solely on RC's `CustomerInfo` for plan tier/features — Django is the source of truth for what plan the user is on, since Django maps the RC product ID to your internal plan model.

---

## 11. Testing Checklist

Work through this checklist before submitting to app stores:

### iOS Sandbox Testing
- [ ] Create a sandbox test account in App Store Connect (Section 4.3)
- [ ] On a physical iOS device, go to **Settings → App Store → Sandbox Account** and sign in
- [ ] Open the app, navigate to the subscription screen
- [ ] Tap a plan — verify the native Apple payment sheet appears with "Sandbox Environment" label
- [ ] Complete purchase with sandbox account
- [ ] Verify purchase appears in RC Dashboard → **Customers** → find by user ID
- [ ] Verify Django backend webhook log shows `INITIAL_PURCHASE` event received
- [ ] Verify `GET /payment/subscription/current/` returns the new plan
- [ ] Verify app UI updates to show active subscription

### Android Testing
- [ ] Upload AAB to Internal Testing track (Section 9.4)
- [ ] Add test email to Play Console → **Setup → License testing**
- [ ] Opt in to Internal Testing track on test device
- [ ] Open app, navigate to subscription screen
- [ ] Tap a plan — verify Google Play payment sheet appears
- [ ] Complete purchase (license testers are not charged)
- [ ] Verify in RC Dashboard and Django backend (same as iOS checklist above)

### Restore Purchases (iOS — Required)
- [ ] Uninstall app from iOS device
- [ ] Re-install app
- [ ] Sign in to account that has an active subscription
- [ ] Tap "Restore Purchases" button
- [ ] Verify subscription status is restored without charging the user again

### Cancellation Flow
- [ ] On iOS Sandbox: cancel subscription via **Settings → Apple ID → Subscriptions**
- [ ] Wait for sandbox subscription to expire (sandbox subscriptions expire quickly — a 1-month sub expires in ~5 minutes in sandbox)
- [ ] Verify RC sends `EXPIRATION` webhook
- [ ] Verify Django backend revokes subscription
- [ ] Verify app UI shows downgraded/free status

### RevenueCat Dashboard Checks
- [ ] RC → Customers: search by Django user ID, confirm subscription is visible
- [ ] RC → Charts: verify purchase counts appear
- [ ] Webhook → Test: use RC dashboard "Send test event" feature to verify endpoint responds HTTP 200

### General
- [ ] Set `LogLevel` to `info` or remove `setLogLevel` call before production build
- [ ] Confirm `.env` is not committed to git
- [ ] Confirm `RC_WEBHOOK_SECRET` is set in production server environment

---

## 12. Important App Store / Play Store Policies

Failure to comply with these can result in app rejection or removal.

### Apple App Store Requirements
- **Restore Purchases button:** Must be present and visible in the purchase UI. Apple reviewers actively check for this. Place it below the plan cards (already noted as implemented in the app).
- **Subscription terms display:** Before the user confirms a purchase, clearly display: subscription price, billing frequency, and how to cancel. This must be shown in the app, not just in the native payment sheet.
- **Cancellation instructions:** Must be accessible from within the app settings. Typically a link or text: *"To cancel, go to Settings → Apple ID → Subscriptions."*
- **No cross-platform pricing:** Do not mention that the subscription is cheaper on web or any other platform in the iOS app.
- **Free trial terms:** If offering a free trial, the trial duration and what happens after must be explicitly stated before the user subscribes.
- **Review screenshot:** Each subscription product requires at least one screenshot in App Store Connect (Section 4.2).

### Google Play Requirements
- **Subscription terms:** Display price, billing period, and cancellation terms before the user initiates purchase.
- **Cancellation instructions:** Tell users how to cancel: *"To cancel, open the Google Play app → Subscriptions."*
- **No referencing other stores:** Do not mention the App Store, iOS pricing, or external payment links in the Android build.
- **Data safety section:** If you are collecting any purchase-related data (even via RC), declare it in Play Console → **Data safety**.

### General
- All subscription prices shown in the app **must exactly match** the prices set in App Store Connect / Play Console. Displaying a different price is a policy violation.
- Do not use the words "free trial" if the user will be charged immediately.
- Consumable credits must be clearly described so the user understands they do not carry over if the app is deleted (platform policy for consumables).

---

## Appendix A: Product Identifier Quick Reference

```
Subscriptions (auto-renewable):
  nidusjob_js_free_monthly         (if needed — usually free tier has no IAP)
  nidusjob_js_basic_monthly
  nidusjob_js_basic_quarterly
  nidusjob_js_basic_yearly
  nidusjob_js_standard_monthly
  nidusjob_js_standard_quarterly
  nidusjob_js_standard_yearly
  nidusjob_js_professional_monthly
  nidusjob_js_professional_quarterly
  nidusjob_js_professional_yearly

Consumables (one-time):
  nidusjob_js_credits_10
  nidusjob_js_credits_50
  nidusjob_js_credits_100
```

## Appendix B: RevenueCat Entitlements & Offerings Summary

```
Entitlement:
  Identifier: job_seeker_premium
  Description: Access to paid job seeker subscription features
  Attached to: all nidusjob_js_{basic|standard|professional}_{monthly|quarterly|yearly} products

Offering:
  Identifier: job_seeker_plans
  Packages:
    MONTHLY  → nidusjob_js_standard_monthly  (iOS + Android)
    ANNUAL   → nidusjob_js_standard_yearly   (iOS + Android)
    (add more packages for other tiers as needed)
```

## Appendix C: Useful Links

| Resource | URL |
|---|---|
| RevenueCat Dashboard | https://app.revenuecat.com |
| RevenueCat Flutter SDK docs | https://www.revenuecat.com/docs/getting-started/installation/flutter |
| RevenueCat Webhook docs | https://www.revenuecat.com/docs/integrations/webhooks |
| purchases_flutter on pub.dev | https://pub.dev/packages/purchases_flutter |
| App Store Connect | https://appstoreconnect.apple.com |
| Google Play Console | https://play.google.com/console |
| StoreKit Testing guide | https://developer.apple.com/documentation/xcode/setting-up-storekit-testing-in-xcode |
| Google Play Billing Library | https://developer.android.com/google/play/billing |
