> ⚠️ **SUPERSEDED — do not implement from this document.**
> This spec describes a **session-driven** model (backend creates the SSLCOMMERZ
> session, app renders it) that the chosen package `flutter_sslcommerz ^3.0.2`
> **cannot do** — it has no API to render a backend-created session. The app
> creates the session on-device (client-driven / "Path A").
> **Authoritative spec:** [`SSLCOMMERZ_BACKEND_REQUIREMENTS.md`](./SSLCOMMERZ_BACKEND_REQUIREMENTS.md).
> Known errors below, kept for history: wrong package name `sslcommerz_flutter`
> (dead), wrong IPN/callback paths with a `sslcommerz/` segment, and the
> "backend creates the session / store_password never leaves backend" premise.

# SSLCOMMERZ Mobile Integration — Backend Contract

**Audience:** Backend (Django REST) team
**Owner (mobile):** Shahriar
**Status:** Requirements spec — mobile app is migrating away from RevenueCat to the SSLCOMMERZ Flutter native SDK (`sslcommerz_flutter`)
**Related mobile SSOT:** `JOBSEEKER_SUBSCRIPTION_PLANS_FLUTTER_README.md`

---

## 1. Why this doc exists

The Flutter app currently uses **RevenueCat** for subscription and credit purchases. We are dropping it because:

1. Apple IAP (which RC wraps) does not support Bangladeshi payment methods (bKash / Nagad / Rocket / local cards).
2. The backend already exposes SSLCOMMERZ (`POST /subscription/initiate/` returns a `gateway_url`) — RC was bolted on top and never actually used it.
3. RevenueCat cannot honor backend coupons (`POST /coupon/apply/`) — Apple/Google set the price, not us.
4. Higher fees (Apple 15–30% + RC 1%) on already thin BDT margins.

The mobile app will now use the **`sslcommerz_flutter` native SDK** in **session-driven mode**: backend creates the SSLCOMMERZ session, mobile app hands the session credentials to the SDK, the SDK renders a native payment sheet, and SSLCOMMERZ IPN activates the subscription server-side. Store credentials (`store_id`, `store_password`) must never leave the backend.

This document lists what the backend must provide, verify, or adjust to support the native mobile flow.

---

## 2. High-level payment flow

```
┌─────────────┐        ┌───────────┐        ┌──────────────┐        ┌─────────┐
│ Flutter App │        │  Django   │        │ SSLCOMMERZ   │        │  Bank   │
└─────┬───────┘        └─────┬─────┘        └──────┬───────┘        └────┬────┘
      │                      │                     │                     │
      │ (1) POST             │                     │                     │
      │ /subscription/       │                     │                     │
      │ initiate/            │                     │                     │
      │─────────────────────▶│                     │                     │
      │                      │ (2) Session Init    │                     │
      │                      │ API call            │                     │
      │                      │────────────────────▶│                     │
      │                      │                     │                     │
      │                      │ (3) sessionkey +    │                     │
      │                      │ GatewayPageURL      │                     │
      │                      │◀────────────────────│                     │
      │ (4) Response with    │                     │                     │
      │ session_key,         │                     │                     │
      │ gateway_url, tran_id │                     │                     │
      │◀─────────────────────│                     │                     │
      │                      │                     │                     │
      │ (5) SDK opens native │                     │                     │
      │ payment UI using     │                     │                     │
      │ session data ────────┼────────────────────▶│                     │
      │                      │                     │ (6) User pays ─────▶│
      │                      │                     │                     │
      │                      │ (7) IPN POST        │                     │
      │                      │◀────────────────────│                     │
      │                      │ (8) Validate,       │                     │
      │                      │ activate            │                     │
      │                      │ subscription        │                     │
      │                      │                     │                     │
      │ (9) SDK returns      │                     │                     │
      │ success to Dart      │                     │                     │
      │◀─────────────────────┼─────────────────────│                     │
      │                      │                     │                     │
      │ (10) GET             │                     │                     │
      │ /subscription/       │                     │                     │
      │ current/ (poll until │                     │                     │
      │ IPN has landed)      │                     │                     │
      │─────────────────────▶│                     │                     │
      │◀─────────────────────│                     │                     │
```

Steps 7 and 9 race — the SDK may return `success` before the IPN has been processed. The mobile app handles this by polling `/subscription/current/` for a short window after the SDK returns success. Backend must ensure IPN is processed idempotently so the poll and the IPN write don't collide.

---

## 3. Endpoint contract changes

### 3.1 `POST /subscription/initiate/` — must return SDK-ready session data

**Current response (per SSOT §4.6):**
```json
{
  "success": true,
  "gateway_url": "https://sandbox.sslcommerz.com/EasyCheckOut/xxxxx",
  "tran_id": "SUBABCDEF1234567890",
  "amount": "99.00",
  "plan": { "...": "plan object" },
  "requires_payment": true,
  "target_model": "subscription",
  "model_switch_pending": false
}
```

**Required for native SDK — add these fields:**

| Field | Type | Notes |
|-------|------|-------|
| `session_key` | string | SSLCOMMERZ `sessionkey` from the session-init response |
| `store_id` | string | The **live** or **sandbox** store ID (public — SSLCOMMERZ requires it in SDK init; not a secret) |
| `sandbox` | boolean | `true` for sandbox environment, `false` for live — mobile passes this to `SSLCommerzInitialization.sdkType` |
| `currency` | string | ISO code (e.g. `"BDT"`) — needed by SDK |
| `product_category` | string | Short label (e.g. `"subscription"`, `"credits"`, `"per_job"`) — SDK requires it |
| `product_name` | string | Human-readable line item (e.g. `"NidusJob Basic Monthly"`) |

**Must NOT be sent:**
- `store_password` — remains server-side only. If the SDK asks for it, we use the session-key-only flow instead.

**Example target response:**
```json
{
  "success": true,
  "session_key": "5F...ABC",
  "store_id": "nidusjob_live",
  "sandbox": false,
  "gateway_url": "https://securepay.sslcommerz.com/EasyCheckOut/testcdefabc...",
  "tran_id": "SUB1234567890ABCDEF",
  "amount": "99.00",
  "currency": "BDT",
  "product_category": "subscription",
  "product_name": "NidusJob Basic Monthly",
  "plan": { "...": "plan object" },
  "requires_payment": true
}
```

Same additions apply to **`POST /subscription/credits/purchase/`** and **`POST /subscription/per-job/purchase/`**.

### 3.2 Zero-cost / free-plan branch — unchanged

When the resulting price is 0 (Free plan, scheduled downgrade, full coupon discount), keep returning:
```json
{ "success": true, "requires_payment": false, "message": "..." }
```
Mobile must not call the SDK in this case. This part of the response is already correct — just verify it still triggers when the coupon discount lands the total at 0.

### 3.3 `POST /coupon/apply/` — must actually reduce the SSLCOMMERZ session amount

Currently: coupon apply returns a discounted price preview, but on RevenueCat the discount was cosmetic. In the new flow:

1. Mobile calls `POST /coupon/apply/` with `{ coupon_code, plan_id, plan_type: "subscription" }` → gets `final_price` after discount.
2. Mobile calls `POST /subscription/initiate/` with **`discount_id`** (or coupon code — see below).
3. Backend must use the coupon-adjusted price when creating the SSLCOMMERZ session — `total_amount` sent to SSLCOMMERZ session-init must be the discounted amount.
4. Backend links the coupon usage to the pending transaction so that on IPN, the coupon `used_count` is incremented atomically with subscription activation.

**Confirm:** Does `POST /subscription/initiate/`'s `discount_id` parameter (SSOT §4.6) actually apply the coupon to the amount sent to SSLCOMMERZ? If yes, we're done. If it only records the coupon but sends the full price to SSLCOMMERZ, that's a bug — the user will be charged the pre-discount amount.

### 3.4 New endpoint (optional but recommended): `POST /subscription/verify/`

```
POST /subscription/verify/
Body: { "tran_id": "SUB1234567890ABCDEF" }
```

Purpose: after the SDK returns `success` to the mobile app, mobile calls this to force a synchronous status check (backend queries SSLCOMMERZ's `validationserverAPI.php` to confirm) instead of purely relying on the async IPN.

**Response:**
```json
{
  "success": true,
  "status": "success" | "pending" | "failed",
  "subscription_activated": true,
  "message": "..."
}
```

**Why it matters:** Handles the race between SDK success return and IPN arrival, and gives us a fallback when IPN is delayed or lost. If you don't want to add this endpoint, mobile will poll `GET /subscription/current/` instead, which is fine but noisier.

---

## 4. SSLCOMMERZ callback URLs

SSLCOMMERZ requires four URLs registered when initiating a session. For the native mobile flow, these are backend URLs, **not** deep links back into the app — the SDK closes itself and hands result back to Dart directly. The URLs are only used by SSLCOMMERZ's server for status posts.

| SSLCOMMERZ field | Backend URL (production) | Behavior |
|------------------|--------------------------|----------|
| `success_url` | `https://backend.nidusjob.com/api/v1/payment/success/` | SSLCOMMERZ POSTs form-encoded transaction data. Return a minimal HTTP 200 HTML page. Do NOT rely on this for activation — IPN is source of truth. |
| `fail_url` | `https://backend.nidusjob.com/api/v1/payment/fail/` | Marks tran as failed. |
| `cancel_url` | `https://backend.nidusjob.com/api/v1/payment/cancel/` | Marks tran as cancelled. |
| `ipn_url` | `https://backend.nidusjob.com/api/v1/payment/ipn/` | **Server-to-server. Source of truth for activation.** (Corrected — no `sslcommerz/` segment.) |

The exact paths above are placeholders — backend team owns naming. Whatever the paths are, they must:
- Be **publicly accessible** (SSLCOMMERZ servers must reach them; no auth middleware, no VPN)
- Be **HTTPS**
- Return quickly (SSLCOMMERZ will retry on timeout)
- Be **idempotent**

---

## 5. IPN handler — the critical piece

The IPN handler is the only trustworthy signal that money moved. **Everything else (SDK success return, `success_url` hit) is just UI feedback.**

### 5.1 Requirements

- [ ] **Validate HMAC** — SSLCOMMERZ sends `verify_sign` and `verify_key`. Recompute the hash using your `store_password` and reject on mismatch. Never activate a subscription on unverified IPN.
- [ ] **Validate `tran_id`** — must match an existing pending transaction created by `/subscription/initiate/`. Reject unknown tran_ids.
- [ ] **Validate `amount` and `currency`** — must match what the transaction record says. Reject on mismatch (fraud attempt / SSLCOMMERZ misconfig).
- [ ] **Validate `status`** — must be `VALID` or `VALIDATED`. Reject `PENDING`, `FAILED`, `CANCELLED`.
- [ ] **Call SSLCOMMERZ validation API** — the `validationserverAPI.php` endpoint — as a second-factor check on `val_id` before activation. Some fraud vectors involve forged IPNs; the validation API rules them out.
- [ ] **Idempotency** — if this `tran_id` has already been activated, return 200 without re-activating. IPN can fire multiple times; a duplicate must not double-credit the user.
- [ ] **Atomic activation** — the transaction record status update, subscription creation/upgrade, coupon `used_count++`, and credit grant must all happen in a single DB transaction. Otherwise a crash mid-flow leaves the user paid but not activated.
- [ ] **Log everything** — full IPN body, validation API response, activation outcome — for support/refund cases.

### 5.2 Testing checklist for IPN

- [ ] Sandbox transaction end-to-end: IPN fires, subscription activates.
- [ ] Duplicate IPN (fire the same payload twice): second one no-ops, no double-activation.
- [ ] Tampered IPN (change amount or tran_id): rejected with 400 and logged.
- [ ] Delayed IPN (activate manually via admin, then IPN arrives): idempotent, no error.
- [ ] IPN for a `tran_id` that was refunded: does not re-activate.

---

## 6. Coupon integration checklist

- [ ] `POST /coupon/apply/` returns `final_price` after discount — verify it accounts for user-specific discounts + coupon in the correct precedence order (coupon > user-specific > plan-wide > base).
- [ ] `POST /subscription/initiate/` with `discount_id` sends the **discounted** amount to SSLCOMMERZ session-init, not the base price.
- [ ] The `discount_id` is bound to the pending transaction so IPN can increment `DiscountCoupon.used_count` atomically with activation.
- [ ] If the coupon expires or hits `max_uses` between apply and IPN, decide the policy — most gateways would still honor it (user was quoted that price); this needs a product decision, but recommend: **honor the price the user was quoted at session creation time**.
- [ ] Coupons with `final_price = 0` skip the SDK entirely and go through the zero-cost activation branch.

---

## 7. Credit purchase (`POST /subscription/credits/purchase/`)

Same requirements as subscription initiate:

- [ ] Response must include `session_key`, `store_id`, `sandbox`, `currency`, `product_category: "credits"`, `product_name` (e.g., `"10 AI Credits"`).
- [ ] IPN handler must grant `total_credits` (credits + bonus) atomically to `UserCredits`.
- [ ] Credits granted must be logged with source (`purchase`) so support can audit.

---

## 8. Per-job purchase (`POST /subscription/per-job/purchase/`)

Same as above; `product_category: "per_job"`, `product_name` from the plan.

---

## 9. Sandbox vs live

- [ ] `SSLCOMMERZ_SANDBOX = true` in Django settings for staging environment.
- [ ] `/subscription/initiate/` response must expose the `sandbox` flag so mobile knows which SDK mode to use.
- [ ] Sandbox `store_id` / `store_password` are separate credentials — do not mix.
- [ ] Provide the mobile team with:
  - Sandbox test cards / test bKash numbers from SSLCOMMERZ docs
  - Sandbox `store_id` value (public, for confirmation only)
  - Confirmation that IPN can be received in sandbox (SSLCOMMERZ sandbox IPN sometimes requires whitelisting)

---

## 10. Security requirements

- [ ] `store_password` and `store_id` never appear in any client response, log message, or error trace visible to mobile.
- [ ] All callback and IPN endpoints are HTTPS-only.
- [ ] IPN endpoint has no auth middleware (SSLCOMMERZ can't send JWT) — HMAC validation is the auth.
- [ ] Rate limit IPN endpoint by source IP (SSLCOMMERZ IP ranges are documented) as defense-in-depth.
- [ ] Log full HMAC failures for monitoring / alerting — repeated failures indicate a probe.
- [ ] Never log full IPN body with PII to accessible logs (mask card numbers if present).

---

## 11. Backend team checklist (deliverables)

Copy this checklist into a ticket:

### Endpoint changes
- [ ] Add `session_key`, `store_id`, `sandbox`, `currency`, `product_category`, `product_name` to `POST /subscription/initiate/` response
- [ ] Same additions to `POST /subscription/credits/purchase/` response
- [ ] Same additions to `POST /subscription/per-job/purchase/` response
- [ ] Verify `POST /coupon/apply/` returns coupon-adjusted `final_price` correctly
- [ ] Verify `POST /subscription/initiate/` with `discount_id` sends the **discounted** amount to SSLCOMMERZ (not base price)
- [ ] (Optional) Add `POST /subscription/verify/` for synchronous status verification

### IPN robustness
- [ ] HMAC verification on every IPN
- [ ] `tran_id`, `amount`, `currency`, `status` validation
- [ ] Second-factor call to SSLCOMMERZ `validationserverAPI.php`
- [ ] Idempotent activation (safe to re-fire)
- [ ] Atomic DB transaction spanning: transaction update + subscription creation + coupon usage + credit grant
- [ ] Full audit logging

### Environment / config
- [ ] Sandbox and live SSLCOMMERZ credentials in Django settings (never in code)
- [ ] `sandbox` flag exposed to mobile in initiate response
- [ ] Callback URLs registered with SSLCOMMERZ (or set dynamically per session)
- [ ] Provide mobile team sandbox test data + `store_id`

### Testing
- [ ] Sandbox end-to-end: initiate → SDK-style session → simulated IPN → subscription activated
- [ ] Duplicate IPN test
- [ ] Tampered IPN rejection test
- [ ] Coupon-adjusted end-to-end test
- [ ] Credit purchase end-to-end test
- [ ] Per-job purchase end-to-end test

---

## 12. Timeline & coordination

Mobile side estimate: ~1 week to swap RevenueCat for `sslcommerz_flutter` and wire the new response fields.

Backend side estimate:
- If IPN handler + coupon-price integration already work for the existing web SSLCOMMERZ flow: **1–2 days** to add the extra response fields and confirm behavior.
- If IPN handling is incomplete or coupon-price flow doesn't actually reach SSLCOMMERZ: **~1 week**.

Please confirm your estimate and flag any of the checklist items that don't currently exist so we can sequence the mobile migration behind them.

---

## 13. References

- SSLCOMMERZ Server Docs: https://developer.sslcommerz.com/docs/getting-started/testing-environment.html
- SSLCOMMERZ Native SDK integration guide (Android reference — same session-driven model): https://developer.sslcommerz.com/docs/native-app/mobile-sdk-android.html
- Flutter package: https://pub.dev/packages/sslcommerz_flutter
- Mobile SSOT: `JOBSEEKER_SUBSCRIPTION_PLANS_FLUTTER_README.md`
