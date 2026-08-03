# SSLCOMMERZ Sandbox Test Plan — Backend (Django)

**Audience:** Backend (Django REST, `payment_model` app) team
**Scope:** Sandbox verification that the backend supports the mobile native-SDK flow (Path A) — session creation, the extra SDK fields, `verify`, and a correct IPN handler.
**Related:** `SSLCOMMERZ_MOBILE_BACKEND_CONTRACT.md` (requirements spec), and the mobile test plan `SSLCOMMERZ_SANDBOX_TEST_FRONTEND.md`.

The IPN handler is the only trustworthy signal that money moved. SDK success return and `success_url` hits are UI feedback only. Everything below exists to prove the IPN path is correct and reachable.

---

## 1. Environment preconditions

| # | Item | How to confirm |
|---|------|----------------|
| 1 | `SSLCOMMERZ_IS_SANDBOX=True` | `initiate` response returns `"sandbox": true` |
| 2 | Sandbox `SSLCOMMERZ_STORE_ID` / `SSLCOMMERZ_STORE_PASSWORD` in `.env` (never in code) | `manage.py check` clean; session-init succeeds |
| 3 | `SSLCOMMERZ_BASE_URL` points at a reachable host (not `localhost`) | Session-init returns a real `GatewayPageURL` |
| 4 | `PAYMENT_REDIRECT_URL` set (success/fail callbacks) | Redirect after payment lands somewhere valid |
| 5 | IPN URL public + HTTPS + no auth middleware | §2 below |

---

## 2. IPN reachability — the one hard gate

SSLCOMMERZ servers must be able to `POST` the backend `ipn_url`. If they can't, activation never fires and every mobile test is invalid.

1. **Public HTTPS.** IPN endpoint (`/api/v1/payment/ipn/` — no `sslcommerz/` segment) must be reachable from the public internet, no VPN, no JWT/session auth (HMAC is the auth).
2. **Local dev:** expose via ngrok (or a reachable staging host) and set `SSLCOMMERZ_BASE_URL` / the registered `ipn_url` to that host — never `localhost`.
3. **Sandbox whitelisting:** SSLCOMMERZ sandbox sometimes requires IPN to be enabled/whitelisted in the merchant panel. Confirm it is on.
4. **Reachability check:** from an external host, `POST` a dummy payload to the IPN URL and confirm it returns (a `400` from HMAC rejection is fine — it proves reachability; a timeout/connection-refused means it is NOT reachable).

```bash
curl -i -X POST https://<host>/api/v1/payment/ipn/ -d 'tran_id=TEST&status=VALID'
# Expect an HTTP response (likely 400 invalid signature), NOT a hang or connection refused.
```

---

## 3. Endpoint response verification

### 3.1 initiate returns SDK-ready fields

`POST /api/v1/payment/subscription/initiate/` body `{"plan_id": <id>}` (auth: `Bearer <jwt>`) must return:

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
  "product_name": "…"
}
```

- [ ] `store_id` present (public sandbox store id)
- [ ] `sandbox: true`
- [ ] `tran_id` present and persisted on the pending Payment row
- [ ] `currency`, `product_category`, `product_name` present
- [ ] `amount` is the coupon-**adjusted** price (SDK charges exactly this)
- [ ] `session_key` / `gateway_url` **NOT** required — Path A ignores them (backend must not call `createSession`)
- [ ] `store_password` **NOT** present anywhere in the response
- [ ] Same fields on `POST /subscription/credits/purchase/` (`product_category: "credits"`) and `POST /subscription/per-job/purchase/` (`product_category: "per_job"`)

### 3.2 zero-cost branch

Force price to 0 (free plan / scheduled downgrade / 100% coupon):

```json
{ "success": true, "requires_payment": false, "message": "…" }
```

- [ ] `requires_payment: false` returned; no SSLCOMMERZ session created; activation done server-side.

### 3.3 verify endpoint

`POST /api/v1/payment/subscription/verify/` body `{"tran_id": "SUB…"}`:

```json
{ "success": true, "status": "success" | "pending" | "failed", "subscription_activated": true, "message": "…" }
```

- [ ] While IPN not yet processed → `status: "pending"`
- [ ] After IPN activates → `status: "success"`, `subscription_activated: true`
- [ ] Idempotent — calling repeatedly does not double-activate
- [ ] Internally queries SSLCOMMERZ `validationserverAPI.php` as a second factor (not purely the local record)

---

## 4. IPN handler correctness

Simulate IPNs against the sandbox endpoint. Each `[ ]` is a required pass.

### 4.1 Happy path
- [ ] Complete a sandbox payment → IPN fires → transaction marked paid, subscription/credits/per-job activated in a **single DB transaction**.
- [ ] HMAC (`verify_sign` / `verify_key`) validated using `store_password`; recomputed hash matches.
- [ ] `tran_id`, `amount`, `currency`, `status` all validated against the pending transaction record.
- [ ] `status` must be `VALID`/`VALIDATED`; `PENDING`/`FAILED`/`CANCELLED` rejected.

### 4.2 Duplicate IPN (idempotency)
- [ ] Re-post the identical valid IPN payload → second one is a no-op, returns 200, no double-credit / double-activation.

### 4.3 Tampered IPN
- [ ] Change `amount` (or `tran_id`) then post → rejected with `400`, logged, no activation.
- [ ] Invalid/absent HMAC → rejected, logged (repeated failures = probe → alert).

### 4.4 Delayed IPN
- [ ] Activate manually via admin, then post the real IPN → idempotent, no error, no double-activation.

### 4.5 Refunded tran
- [ ] IPN for a refunded `tran_id` → does not re-activate.

### 4.6 Second-factor validation
- [ ] Forged IPN with a valid-looking body but a bad `val_id` → `validationserverAPI.php` call rejects it → no activation.

---

## 5. Coupon-adjusted flow

- [ ] `POST /coupon/apply/` returns coupon-adjusted `final_price` (precedence: coupon > user-specific > plan-wide > base).
- [ ] `initiate` with `discount_id` sends the **discounted** amount to SSLCOMMERZ session-init (not base price). Verify the `total_amount` in the session-init call.
- [ ] `discount_id` bound to the pending transaction; on IPN, `DiscountCoupon.used_count` increments **atomically** with activation.
- [ ] Per-user / `max_uses` caps enforced at `initiate` → `400` `"Coupon usage limit reached for this account"`.
- [ ] Coupon landing `final_price == 0` → `requires_payment: false`, zero-cost branch, no SDK.
- [ ] Policy: honor the price quoted at session-creation time even if the coupon expires between apply and IPN.

---

## 6. Security / logging

- [ ] `store_password` and `store_id` never appear in any client response, log, or error trace.
- [ ] All callback + IPN endpoints HTTPS-only.
- [ ] IPN endpoint has no auth middleware (HMAC is the auth).
- [ ] IPN rate-limited by source IP (SSLCOMMERZ documented ranges) as defense-in-depth.
- [ ] Full HMAC failures logged for alerting.
- [ ] IPN body logged for audit, PII masked (card numbers).

---

## 7. Sign-off checklist (hand to mobile when all green)

- [ ] §2 IPN reachability confirmed (external POST reaches the handler)
- [ ] §3.1 initiate returns all SDK fields, no `store_password`
- [ ] §3.2 zero-cost branch returns `requires_payment: false`
- [ ] §3.3 verify: pending → success, idempotent, second-factor
- [ ] §4.1 happy-path IPN activates atomically
- [ ] §4.2 duplicate IPN no-ops
- [ ] §4.3 tampered IPN rejected + logged
- [ ] §4.4 delayed IPN idempotent
- [ ] §4.6 second-factor validation rejects forged IPN
- [ ] §5 coupon charges discounted amount, caps enforced
- [ ] §6 no secrets leak; IPN unauthenticated but HMAC-guarded
- [ ] Sandbox `store_id` (public) + sandbox `store_passwd` handed to mobile team

---

## 8. References

- SSLCOMMERZ testing env: https://developer.sslcommerz.com/docs/getting-started/testing-environment.html
- Native SDK model (Android reference, same session-driven flow): https://developer.sslcommerz.com/docs/native-app/mobile-sdk-android.html
- Backend contract: `SSLCOMMERZ_MOBILE_BACKEND_CONTRACT.md`
- Mobile test plan: `SSLCOMMERZ_SANDBOX_TEST_FRONTEND.md`
