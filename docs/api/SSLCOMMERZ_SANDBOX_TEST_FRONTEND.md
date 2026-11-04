# SSLCOMMERZ Sandbox Test Plan — Frontend (Mobile)

**Audience:** Flutter (mobile) team
**Scope:** End-to-end sandbox verification of the `flutter_sslcommerz` native SDK integration (Path A) that replaced RevenueCat for job-seeker purchases.
**Related:** `SSLCOMMERZ_MOBILE_BACKEND_CONTRACT.md`, `SSLCOMMERZ_FLUTTER_INTEGRATION_GUIDE.md`, and the backend test plan `SSLCOMMERZ_SANDBOX_TEST_BACKEND.md`.

> Package note: the pub.dev package actually in use is **`flutter_sslcommerz ^3.0.2`** (Android + iOS, Dart 3). The integration guide's `sslcommerz_flutter` name refers to a dead, Android-only package — do not add it.

---

## 1. Preconditions (must be true before any test)

| # | Item | Owner | How to confirm |
|---|------|-------|----------------|
| 1 | `SSLCOMMERZ_STORE_PASSWD` set in `.env` to the **sandbox** store password | Mobile (value from backend) | `.env` contains real value, not `REPLACE_WITH_SANDBOX_STORE_PASSWD` |
| 2 | Backend running with sandbox enabled (`SSLCOMMERZ_IS_SANDBOX=True`) | Backend | `initiate` response returns `"sandbox": true` |
| 3 | Backend IPN URL publicly reachable by SSLCOMMERZ servers | Backend | See backend test plan §2 |
| 4 | `initiate` / `credits` / `per-job` responses include `store_id`, `sandbox`, `tran_id`, `amount`, `currency`, `product_category`, `product_name` (`session_key`/`gateway_url` not required — Path A ignores them) | Backend | Inspect a live response (§3) |
| 5 | App points at the staging/sandbox backend | Mobile | `API_BASE_URL` in `.env` |

If #1–#4 are not all true, activation will never fire and the test is invalid. Stop and resolve first.

---

## 2. Config

`.env` (mobile):

```
API_BASE_URL=https://<sandbox-backend-host>/api/v1
SSLCOMMERZ_STORE_PASSWD=<sandbox store password from backend>
```

`store_id` and the `sandbox` flag are **not** in `.env` — they arrive per-session from the backend `initiate` response and are read at runtime. Only the store password lives in the app (Path A).

Run:

```bash
cd nidusjobapp
flutter pub get
flutter run           # on a real device or emulator (Android) / simulator (iOS 13.0+)
```

---

## 3. What a correct `initiate` response looks like

`POST /payment/subscription/initiate/` body `{ "plan_id": <id> }` → the app expects:

```json
{
  "success": true,
  "requires_payment": true,
  "store_id": "…",
  "sandbox": true,
  "tran_id": "SUB…",
  "amount": "99.00",
  "currency": "BDT",
  "product_category": "subscription",
  "product_name": "NidusJob Basic Monthly"
}
```

> `session_key` / `gateway_url` are not used in Path A — the SDK builds the
> session on-device from `store_id` + `store_passwd` + `amount` + `tran_id`.
> `PaymentSessionModel` tolerates them if present but the app ignores them.

Zero-cost branch (free plan / scheduled downgrade / 100% coupon):

```json
{ "success": true, "requires_payment": false, "message": "…" }
```

Field mapping lives in `PaymentSessionModel` (`features/subscription/model/subscription_model.dart`). `amount` is a **string** and is parsed to double. `requires_payment` defaults to `true` if the field is missing (fail-safe — never silently skip a charge).

---

## 4. Sandbox test instruments

Get current values from SSLCOMMERZ docs:
https://developer.sslcommerz.com/docs/getting-started/testing-environment.html

- Test **cards** (Visa / Mastercard sandbox numbers, any future expiry, any CVV, OTP `111111` or `1234` per SSLCOMMERZ).
- Test **mobile wallets** (bKash / Nagad / Rocket sandbox numbers).
- On the sandbox gateway a "Success / Fail / Cancel" simulation panel is usually available — use it to force each outcome deterministically.

---

## 5. Test matrix

Run each case on **subscription plan**, **credit package**, and **per-job plan** (three entry points in `PlansView`). All three share the same checkout code path (`_runCheckout`), so a pass on one is strong signal, but confirm all three at least once because their `initiate` endpoints differ.

| # | Case | Steps | Expected app behaviour |
|---|------|-------|------------------------|
| 5.1 | **Happy path** | Buy a paid plan → complete payment with a test card on the sandbox sheet | SDK returns VALID → app calls `verify` → on `success + subscription_activated` shows success snackbar → `subscriptionProvider` refreshes → new plan visible |
| 5.2 | **User cancels** | Tap Buy → on the SDK sheet, cancel / press back | SDK returns CANCELLED/CLOSED → **no error snackbar**, no verify call, purchasing spinner clears |
| 5.3 | **Payment fails** | Force a failed payment on the sandbox panel | SDK returns FAILED → "Payment failed. Please try again." snackbar |
| 5.4 | **IPN lag (race)** | Complete payment; backend IPN delayed a few seconds | `verify` polls with backoff (1,2,4,8,16s). Either resolves to success mid-poll, or after 5 tries shows "Payment received — we'll update your plan shortly." then a later refresh reflects the plan |
| 5.5 | **Zero-cost plan** | Buy a plan whose price resolves to 0 (free / full coupon) | `requires_payment == false` → SDK **not** launched → immediate success + refresh |
| 5.6 | **Kill app mid-pay** | Start payment, background/kill the app before completing | On relaunch, `verify` is not auto-called, but reopening `PlansView` refreshes `subscriptionProvider`; if the IPN landed the plan shows active |
| 5.7 | **Double tap Buy** | Rapidly tap Buy twice | Second tap is ignored (`_purchasing` guard) — only one session created |
| 5.8 | **Wrong store_passwd** | Temporarily set a bad `SSLCOMMERZ_STORE_PASSWD` | SDK sheet errors → `SslcPaymentOutcome.error` → "Payment failed" snackbar (proves the password path is exercised) — restore the correct value after |

---

## 6. Coupon check (when coupon UI is wired)

Coupon plumbing exists in the repo (`initiatePayment(planId, discountId:)`) but there is no coupon input in `PlansView` yet. When added:

1. `POST /payment/coupon/apply/` `{coupon_code, plan_id, plan_type: "subscription"}` → shows discounted `final_price`.
2. Pass the coupon's `discount_id` (a `DiscountCoupon.id`, **not** the code string) into `initiate`.
3. Confirm the **SDK sheet shows the discounted amount** — the user must be charged the discounted price, not the base price.
4. `400` `"Coupon usage limit reached for this account"` → clear the coupon, let the user proceed at full price.
5. `final_price == 0` → `requires_payment: false` → no SDK (case 5.5).

---

## 7. Verification points per test

For every paid test, confirm all of:

- [ ] `tran_id` used by the SDK **equals** the backend's `tran_id` (never SDK-generated). Check logs (`talker_dio_logger` prints the initiate response).
- [ ] `verify` was called with that same `tran_id`.
- [ ] `GET /payment/subscription/current/` (via `subscriptionProvider`) reflects the new state after success.
- [ ] No secret leaks: `store_passwd` never appears in any log line or error snackbar.

---

## 8. Troubleshooting

| Symptom | Likely cause | Fix |
|---------|--------------|-----|
| SDK sheet opens then instantly errors | Bad/placeholder `store_passwd`, or `sandbox` flag wrong (LIVE creds against TESTBOX) | Set correct sandbox `store_passwd`; confirm `sandbox: true` in initiate |
| Payment succeeds on sheet but plan never activates | IPN not reaching backend | Backend test plan §2 — IPN reachability. This is the #1 real gate |
| `verify` always returns `pending` | IPN never arrived / backend didn't record the pending tran | Check backend logs for the `tran_id` |
| "requires_payment" branch charges anyway | Field missing in response (defaults to `true`) | Backend must send `requires_payment: false` for zero-cost |
| iOS build fails | Deployment target < 13.0 | Package needs iOS 13.0 (project already at 13.0) |
| Android build fails on 16KB devices | Old NDK/AGP | `flutter_sslcommerz 3.0.2` supports 16KB pages; update AGP/NDK if needed |

---

## 9. Sign-off checklist

- [ ] 5.1 happy path passes on subscription, credits, and per-job
- [ ] 5.2 cancel shows no error
- [ ] 5.3 fail shows error
- [ ] 5.4 IPN-lag poll behaves
- [ ] 5.5 zero-cost skips SDK
- [ ] 5.7 double-tap guarded
- [ ] tran_id reuse confirmed
- [ ] no secret in logs
- [ ] backend sign-off received (see backend test plan §7)
