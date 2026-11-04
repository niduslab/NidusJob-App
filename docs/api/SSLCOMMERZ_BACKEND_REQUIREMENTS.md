# SSLCOMMERZ Mobile — Backend Requirements (Path A / client-driven)

**Audience:** Backend (Django REST, `payment_model` app)
**Owner (mobile):** Shahriar
**Status:** AUTHORITATIVE. Supersedes `SSLCOMMERZ_MOBILE_BACKEND_CONTRACT.md` (which described a session-driven model the chosen package cannot do).
**Package (fixed):** `flutter_sslcommerz ^3.0.2` — official SSLCOMMERZ Flutter SDK, Android + iOS.

---

## 0. TL;DR — what changed and what you must do

The mobile SDK **creates the SSLCOMMERZ session on-device** (client-driven, "Path A"). This is not a choice — `flutter_sslcommerz 3.0.2` has no API to render a backend-created session (verified against the package source: its only entry is `SSLCommerzInitialization{store_id, store_passwd, total_amount, tran_id, currency, product_category, sdkType}` → native `initiateSSLCommerz`, which builds the session itself; `sessionkey` exists only as an **output** field on the result). So the previous "backend creates the session, app renders it" contract is dead.

Because the **app** creates the only session, the backend must change on three points or payments will silently fail to activate:

1. **STOP creating a session in `initiate` / `credits/purchase` / `per-job/purchase`.** Two sessions with the same `tran_id` → SSLCOMMERZ rejects the duplicate ("Transaction ID already used"). Backend must only create the pending `Payment` row and return parameters. **(CRITICAL 1)**
2. **Resolve activation from the `Payment` row by `tran_id`, not from `value_a/b/c/d`.** The SDK-created session may not echo those fields; if IPN/verify branch on them, the user pays and the subscription **never activates, silently**. **(CRITICAL 2)**
3. **Fix the IPN URL path.** The app posts `ipn_url = https://backend.nidusjob.com/api/v1/payment/ipn/` into the session. If the live route differs, SSLCOMMERZ POSTs a 404 → no IPN → no activation. Confirm the exact path. **(HIGH)**

Everything else (HMAC, validation API, idempotency, atomic activation) stays as in the old contract.

---

## 1. Flow (Path A — what actually happens)

```
Flutter App                     Django                    SSLCOMMERZ
    |  (1) POST initiate/          |                          |
    |----------------------------->|                          |
    |                              | (2) create PENDING        |
    |                              |     Payment row (tran_id, |
    |                              |     plan_id, type, user,  |
    |                              |     job_id, amount)       |
    |  (3) {requires_payment,      |     — NO createSession    |
    |      store_id, sandbox,      |                          |
    |      tran_id, amount,        |                          |
    |      currency, product_*}    |                          |
    |<-----------------------------|                          |
    |                              |                          |
    |  (4) SDK builds session on-device with store_id +        |
    |      store_passwd + amount + tran_id + ipn_url --------->| (5) session + pay
    |                              |                          | (6) user pays
    |                              |  (7) IPN POST /payment/ipn/|
    |                              |<-------------------------|
    |                              | (8) match Payment by      |
    |                              |     tran_id → validate    |
    |                              |     (HMAC + validationAPI)|
    |                              |     → activate atomically  |
    |  (9) SDK returns VALID        |                          |
    |<--- (to Dart) ---------------|                          |
    |  (10) POST verify/ {tran_id} | (11) confirm by tran_id   |
    |----------------------------->|      (poll until IPN lands)|
    |<-----------------------------|                          |
```

Steps 7 and 9 race. The app does **not** trust the SDK's VALID alone — it calls `verify` and polls with backoff (1,2,4,8,16s). IPN is the sole source of truth. `verify` and IPN must be idempotent so they don't collide.

---

## 2. `initiate` / `credits/purchase` / `per-job/purchase` — response contract

**Backend must NOT call `sslcz.createSession()` here.** Just create the pending `Payment` and return params the SDK needs.

Request (unchanged):
```
POST /api/v1/payment/subscription/initiate/     body { "plan_id": <id>, "discount_id": <id?> }   (Bearer JWT)
POST /api/v1/payment/subscription/credits/purchase/  body { "package_id": <id> }
POST /api/v1/payment/subscription/per-job/purchase/  body { "plan_id": <id> }
```

Required response (paid case):
```json
{
  "success": true,
  "requires_payment": true,
  "store_id": "nidusjob_sandbox",
  "sandbox": true,
  "tran_id": "SUB1234567890ABCDEF",
  "amount": "99.00",
  "currency": "BDT",
  "product_category": "subscription",
  "product_name": "NidusJob Basic Monthly"
}
```

| Field | Type | Required | Notes |
|-------|------|----------|-------|
| `requires_payment` | bool | ✅ | `false` → zero-cost branch (see §3). App defaults missing to `true` (fail-safe). |
| `store_id` | string | ✅ | Public sandbox/live store id — SDK needs it to build the session. |
| `sandbox` | bool | ✅ | `true` → SDK uses TESTBOX, `false` → LIVE. Must reflect `SSLCOMMERZ_IS_SANDBOX`. |
| `tran_id` | string | ✅ | The **only** tran id. Persist it on the Payment row. SDK reuses it verbatim; do not expect the SDK to generate one. |
| `amount` | string | ✅ | Coupon-**adjusted** final price (see §6). SDK charges exactly this. Sent as a string; app parses to double. |
| `currency` | string | ✅ | `"BDT"`. |
| `product_category` | string | ✅ | `"subscription"` / `"credits"` / `"per_job"`. SDK requires it. |
| `product_name` | string | ✅ | Human line item, e.g. `"NidusJob Basic Monthly"`, `"10 AI Credits"`. |
| `session_key` | string | ❌ | **No longer used** — app ignores it. Do not spend work creating a session to produce it. |
| `gateway_url` | string | ❌ | **No longer used** — app ignores it. |

> `store_password` is **not** returned. In Path A it lives in the app `.env` (see §7).

The app maps this to `PaymentSessionModel` (`features/subscription/model/subscription_model.dart`).

---

## 3. Zero-cost branch (unchanged, must still work)

Free plan / scheduled downgrade / 100%-coupon → price resolves to 0. Return:
```json
{ "success": true, "requires_payment": false, "message": "You are now on the Basic plan." }
```
App skips the SDK entirely and refreshes subscription state. **Confirm this still fires when a coupon discount lands the total at exactly 0.**

---

## 4. Persist activation context on the Payment row (CRITICAL 2 fix)

Today the pending `Payment` reportedly stores only `payment_purpose` text + a coupon FK, and activation is driven off `value_a/b/c/d` that SSLCOMMERZ echoes back. In Path A those value fields are only present if the **on-device** SDK put them in the session — and it may not. **Stop depending on them.**

At `initiate` time, persist on the Payment row (keyed by `tran_id`) everything needed to activate later:

- `user_id` (the buyer)
- `product_category` / payment type (`subscription` | `credits` | `per_job`)
- `plan_id` (subscription or per-job plan)
- `package_id` (credit package, when applicable)
- `job_id` (per-job, when applicable)
- `discount_id` (coupon, when applicable) — bound so `used_count++` is atomic with activation
- `amount`, `currency`

Then **IPN and `verify` resolve everything from this row via `tran_id`.** They must not read `value_a/b/c/d` and must not require them to be present.

---

## 5. IPN handler + URL path (HIGH fix)

### 5.1 Path
The app registers, inside the SDK session, `ipn_url = {baseUrl}/payment/ipn/` → `https://backend.nidusjob.com/api/v1/payment/ipn/` (baseUrl already ends in `/api/v1`). The real backend route has **no `sslcommerz/` segment** — the old docs' `/payment/sslcommerz/ipn/` is wrong and 404s.

**Backend must confirm:**
- [ ] The live IPN route is exactly `POST /api/v1/payment/ipn/` (or tell mobile the correct path so we change the app constant `SubscriptionEndpoints.sslcommerzIpn`).
- [ ] It is public HTTPS, no auth middleware (HMAC is the auth), returns fast, idempotent.
- [ ] Sandbox IPN is enabled/whitelisted in the SSLCOMMERZ merchant panel.

Reachability probe (a `400` from HMAC rejection is a PASS — proves reachable; a hang/refused is a FAIL):
```bash
curl -i -X POST https://backend.nidusjob.com/api/v1/payment/ipn/ -d 'tran_id=TEST&status=VALID'
```

> success/fail/cancel URLs: in Path A the native SDK owns these internally and hands the result back to Dart — the app does **not** post them and backend must **not** depend on them being hit. IPN is the only activation signal. Keep your `{success,fail,cancel}` routes for SSLCOMMERZ's server posts, but activation logic lives in IPN.

### 5.2 Handler requirements (resolve by tran_id)
- [ ] Look up the pending Payment by `tran_id`; reject unknown ids.
- [ ] Validate HMAC (`verify_sign` / `verify_key`) with `store_password`; reject mismatch.
- [ ] Validate `amount`, `currency`, `status` (`VALID`/`VALIDATED` only) against the Payment row.
- [ ] Second-factor call to SSLCOMMERZ `validationserverAPI.php` on `val_id`.
- [ ] **Activate from the Payment row fields (§4), not from `value_a/b/c/d`.**
- [ ] Idempotent — a re-fired IPN for an already-activated `tran_id` no-ops with 200.
- [ ] Atomic: Payment status update + subscription/credit/per-job grant + coupon `used_count++` in one DB transaction.
- [ ] Log full body (PII masked) + validation result + outcome.

---

## 6. `verify` endpoint (resolve by tran_id)

```
POST /api/v1/payment/subscription/verify/    body { "tran_id": "SUB…" }
```
```json
{ "success": true, "status": "success" | "pending" | "failed", "subscription_activated": true, "message": "…" }
```
- [ ] Resolve the Payment by `tran_id`. **Do not gate on `value_b`** (old code returns "pending" forever if `value_b` is absent → stuck pending on every Path A payment).
- [ ] While IPN not yet processed → `status: "pending"` (app polls with backoff).
- [ ] After activation → `status: "success"`, `subscription_activated: true`.
- [ ] Idempotent; second-factor via `validationserverAPI.php` recommended.

---

## 7. Coupon (charge the discounted price)

Because the **SDK** charges whatever `amount` the app got from `initiate`, the coupon math must be applied server-side **before** the response:

- [ ] `POST /coupon/apply/` returns coupon-adjusted `final_price` (precedence: coupon > user-specific > plan-wide > base).
- [ ] `initiate` with `discount_id` returns the **discounted** `amount` in the response body (this is what the SDK charges). If it returns the base price, the user is overcharged.
- [ ] `discount_id` bound to the Payment row; on IPN, `DiscountCoupon.used_count++` atomically with activation.
- [ ] Per-user / `max_uses` caps enforced at `initiate` → `400 "Coupon usage limit reached for this account"`.
- [ ] `final_price == 0` → `requires_payment: false` (zero-cost branch, no SDK).
- [ ] Policy: honor the price quoted at initiate time even if the coupon expires before IPN.

(Note: the coupon UI is not wired in `PlansView` yet; the app already sends `discount_id` on `initiate` when present. Server behavior must be correct for when the UI lands.)

---

## 8. Security tradeoff — `store_passwd` on the client

Path A **requires** the store password on the device (the SDK signs the session request itself). This is inherent to `flutter_sslcommerz` and unavoidable with this package — it is the explicit reversal of the old "store_password never leaves backend" contract.

- Sandbox: hand mobile the **sandbox** `store_id` + `store_passwd` to put in `.env` (`SSLCOMMERZ_STORE_PASSWD`).
- Live: decide policy before go-live. Options if client-side live creds are unacceptable: (a) accept it (most SSLCOMMERZ mobile apps do), (b) switch to a webview/redirect flow that keeps the session server-side (different package/approach, larger change). **Flag your preference.**

---

## 9. Open questions for backend (please answer)

1. Does `initiate` currently call `sslcz.createSession()`? If yes, remove it for the mobile path (CRITICAL 1). Is `initiate` shared with web? If web needs the session created, branch on client type.
2. Confirm the live IPN route is `POST /api/v1/payment/ipn/` (or give the correct path).
3. Can the pending `Payment` row store `plan_id / type / user_id / job_id / package_id / discount_id`, or is a small migration needed?
4. Do IPN + `verify` currently branch on `value_a/b/c/d`? Move them to resolve by `tran_id` (CRITICAL 2).
5. Does `initiate` return the coupon-**discounted** amount, or the base price?
6. Live-credentials policy (§8): accept `store_passwd` on client, or require a server-side-session flow?
7. Sandbox `store_id` + `store_passwd` values for the mobile `.env`.

---

## 10. Effort

Web SSLCOMMERZ IPN plumbing already exists, so this is mostly: drop `createSession` on the mobile path, persist plan context on the Payment row, and repoint IPN/verify activation from `value_*` to `tran_id`. Estimate ~half a day if the IPN validation/activation core is already solid.

---

## 11. References
- SSLCOMMERZ testing env: https://developer.sslcommerz.com/docs/getting-started/testing-environment.html
- Flutter package: https://pub.dev/packages/flutter_sslcommerz
- Mobile test plan: `SSLCOMMERZ_SANDBOX_TEST_FRONTEND.md`
- Backend test plan: `SSLCOMMERZ_SANDBOX_TEST_BACKEND.md`
