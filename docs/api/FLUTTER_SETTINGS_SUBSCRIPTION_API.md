# Flutter App — Settings: Subscription & History API

**Audience:** Flutter (Android/iOS) team
**Scope:** Every backend endpoint behind the two Settings screens:
- `settings?tab=subscription` — current plan, plans, credits, buy/upgrade/downgrade/cancel, coupons
- `settings?tab=history` — subscription activity + payment receipts

**User type:** `job_seeker` (examples use job-seeker plans).
**Payment SDK flow (Path A / `flutter_sslcommerz`):** see `SSLCOMMERZ_FLUTTER_INTEGRATION_GUIDE.md`. This doc covers the data/API around it.
**Field-level plan SSOT:** `JOBSEEKER_SUBSCRIPTION_PLANS_FLUTTER_README.md`.

---

## 0. Conventions

- **Base URL:** `{API_BASE_URL}` = `https://<host>/api/v1`. All payment routes are under `/payment/`.
- **Auth:** every endpoint here needs `Authorization: Bearer <jwt>` unless marked Public.
- **Money fields are STRINGS** (DRF `DecimalField`) — `"99.00"`, not `99.0`. Parse with `double.parse` / `Decimal`.
- **Dates** are ISO-8601 strings; some omit the `Z` — treat as UTC.
- **Response envelope:** every response has `success: bool`. On error, either `errors` (field map) or `message` (string) — see §9.
- **`-1` means unlimited, `0` means feature disabled** across all `*_uses_*` fields.

---

## 1. Endpoint map

| Screen | Method | Path | Purpose |
|--------|--------|------|---------|
| both | GET | `/payment/subscription/current/` | Current plan + credits + feature usage |
| subscription | GET | `/payment/subscription/plans/?user_type=job_seeker` | List purchasable plans (Public) |
| subscription | GET | `/payment/subscription/credit-packages/?user_type=job_seeker` | List credit packages (Public) |
| subscription | POST | `/payment/subscription/upgrade/preview/` | Preview cost before switching |
| subscription | POST | `/payment/coupon/apply/` | Discounted price preview |
| subscription | POST | `/payment/subscription/initiate/` | Start plan payment (Path A) |
| subscription | POST | `/payment/subscription/verify/` | Confirm after SDK success |
| subscription | POST | `/payment/subscription/credits/purchase/` | Buy a credit package |
| subscription | POST | `/payment/subscription/downgrade/` | Schedule downgrade at period end |
| subscription | POST | `/payment/subscription/cancel-downgrade/` | Cancel a scheduled downgrade |
| subscription | POST | `/payment/subscription/cancel/` | Cancel → back to Free |
| history | GET | `/payment/subscription/history/` | Subscription activity (transactions) |
| history | GET | `/payment/history/` | Payment receipts |

---

## 2. Subscription tab

### 2.1 `GET /payment/subscription/current/`

The main call for the subscription screen — current plan, credits, feature usage.

```json
{
  "success": true,
  "subscription": {
    "id": 1279,
    "user_email": "user@example.com",
    "plan": { "...": "SubscriptionPlan object — see SSOT §4.1" },
    "status": "active",
    "status_display": "Active",
    "is_active": true,
    "is_in_grace_period": false,
    "start_date": "2026-07-28T06:52:03Z",
    "end_date": "2026-08-28T06:52:03Z",
    "grace_period_end": "2026-09-04T06:52:03Z",
    "scheduled_plan": null,
    "remaining_days": 30,
    "remaining_value": "95.30",
    "jobs_remaining": 150,
    "jobs_used": 0,
    "amount_paid": "99.00",
    "created_at": "2026-07-28T06:52:03Z",
    "updated_at": "2026-07-28T06:52:03Z"
  },
  "credits": {
    "user_email": "user@example.com",
    "subscription_credits": 5,
    "purchased_credits": 0,
    "stored_credits": 0,
    "available_credits": 5,
    "total_credits_used": 0,
    "skill_gap_analysis": 0,
    "interview_question_generation_credits": 0,
    "external_job_save_credits": 0,
    "direct_message_credits": 0,
    "application_boost_credits": 0,
    "job_boost_credits": 0
  },
  "feature_usage": { "...": "per-feature quota summary" },
  "employer_model": null
}
```

- **No subscription** (free user): `subscription: null`, `feature_usage: {}`, `message: "No active subscription. You are on Free plan."` — still `success: true`. Render Free state.
- `scheduled_plan` non-null = a downgrade is pending at `end_date` (show a "Scheduled: → X" banner + a "Cancel downgrade" action → §2.9).

### 2.2 `GET /payment/subscription/plans/?user_type=job_seeker` — Public

Returns `{ success, user_type, plans: [ SubscriptionPlan… ] }`. Full field list in SSOT §4.1. Render `final_price` (already discount-adjusted), not `base_price`.

### 2.3 `GET /payment/subscription/credit-packages/?user_type=job_seeker` — Public

`{ success, packages: [ { id, credits, bonus_credits, total_credits, base_price, discount_percentage, final_price, is_active } ] }`.

### 2.4 `POST /payment/subscription/upgrade/preview/`

Preview the cost/kind of a plan switch before charging.

Request: `{ "plan_id": 57 }`
Response includes the computed `action` (`upgrade` / `downgrade` / `new_subscription`) and price. Use it to label the confirm button. (See SSOT §4.5.)

### 2.5 `POST /payment/coupon/apply/`

Request: `{ "coupon_code": "WELCOME20", "plan_id": 51, "plan_type": "subscription" }`
Returns a `pricing` block with `original_price`, `discount_percentage`, `discount_amount`, `final_price`. Show `final_price`. If `final_price` is `"0.00"`, buying will be free (no SDK — see §2.6).

### 2.6 `POST /payment/subscription/initiate/` (Path A)

Request:
```json
{ "plan_id": 51, "create_session": false, "discount_id": 2 }
```
- `create_session: false` → **mobile Path A** (SDK builds the session on-device). Required for the app.
- `discount_id` optional — the coupon's `DiscountCoupon.id`, not the code.

**Response — payment required (params for the SDK):**
```json
{
  "success": true,
  "requires_payment": true,
  "store_id": "moner6a649898ae325",
  "sandbox": true,
  "tran_id": "SUB…",
  "amount": "99.00",
  "currency": "BDT",
  "product_category": "Subscription",
  "product_name": "Subscription: Job Seeker - Basic (Monthly)",
  "plan": { "...": "plan object" }
}
```
No `gateway_url` / `session_key` (those are web-only). Feed `store_id`, `sandbox`, `amount`, `currency`, `tran_id`, `product_*` into the SDK. See the integration guide.

**Response — no payment needed (`requires_payment: false`):** Free plan, a **scheduled downgrade**, or a 100%-coupon zero-cost activation. Do **not** launch the SDK — just refresh via §2.1.
```json
{ "success": true, "requires_payment": false, "message": "…", "tran_id": "FREE…" }
```
**Always check `requires_payment` first.** If missing, treat as `true` (fail-safe — never skip a charge).

**Change types (what the backend does with your `plan_id`):**

| Your current plan → requested plan | Backend result | Charged? |
|-----------------------------------|----------------|----------|
| Lower tier → higher tier | **upgrade** (prorated) | Yes (prorated) |
| Same tier + same cycle | **renewal** (extend period) | Yes (full price) |
| Same tier + different cycle | **cycle_change** (prorated) | Yes (prorated; may be `0`) |
| Higher tier → lower tier | **downgrade** | No → `requires_payment:false`, scheduled at period end |
| No/Free plan → any paid | **new** | Yes (full price) |

Coupon 400: `{ "success": false, "message": "Coupon usage limit reached for this account" }` → clear coupon, retry at full price.

### 2.7 `POST /payment/subscription/verify/`

After the SDK returns success, confirm activation (IPN is the real signal; poll with backoff). Request `{ "tran_id": "SUB…" }`.
```json
{ "success": true, "status": "success" | "pending" | "failed",
  "subscription_activated": true, "message": "…" }
```
Idempotent. On `pending`, retry (1,2,4,8,16s) then show "processing". Details in the integration guide §3.3.

### 2.8 `POST /payment/subscription/credits/purchase/`

Request: `{ "package_id": 3, "create_session": false }` → same Path A params-only response as §2.6 with `product_category: "Credits"`. Confirm via §2.7.

### 2.9 Downgrade / cancel actions

| Action | Request | Response |
|--------|---------|----------|
| `POST /payment/subscription/downgrade/` | `{ "plan_id": 51 }` | `{ success, message, effective_date }` — scheduled at period end |
| `POST /payment/subscription/cancel-downgrade/` | *(none)* | `{ success, message }` |
| `POST /payment/subscription/cancel/` | `{ "reason": "optional" }` | `{ success, message }` → back to Free |

---

## 3. History tab

### 3.1 `GET /payment/subscription/history/` — Subscription Activity

```json
{
  "success": true,
  "subscriptions": { "count": 1, "data": [ UserSubscription… (see §2.1) ] },
  "transactions": {
    "count": 4,
    "data": [
      {
        "id": 12,
        "transaction_type": "renewal",
        "transaction_type_display": "Renewal",
        "from_plan": { "...": "plan object or null" },
        "to_plan": { "...": "plan object or null" },
        "amount": "99.00",
        "proration_credit": "0.00",
        "notes": "renewal: Basic (Monthly) -> Basic (Monthly)",
        "created_at": "2026-07-29T09:20:00Z"
      }
    ]
  }
}
```

**`transaction_type` enum — drive the card label/icon off THIS field, never off comparing tiers yourself:**

| Value | Display | Meaning |
|-------|---------|---------|
| `new` | New Subscription | First paid plan |
| `upgrade` | Upgrade | Moved to a higher tier |
| `downgrade` | Downgrade | Scheduled move to a lower tier (`amount` `0.00`) |
| `renewal` | Renewal | Re-bought the same tier + cycle |
| `cycle_change` | Billing Cycle Change | Same tier, different billing cycle |
| `cancellation` | Cancellation | User cancelled → Free |
| `expiry` | Expired | Lapsed at period end |
| `admin_assign` | Admin Assigned | Set by admin |
| `admin_cancel` | Admin Cancelled | Cancelled by admin |

> Same-tier purchases are `renewal` / `cycle_change` — **not** upgrade/downgrade. If your UI sees `from == to` tier it must still trust `transaction_type`. (Older test rows may show legacy mislabels; new data is correct.)

### 3.2 `GET /payment/history/` — Payment Receipts

```json
{
  "success": true,
  "count": 3,
  "payments": [
    {
      "id": 45,
      "user_email": "user@example.com",
      "tran_id": "SUBB16B64E695584325",
      "val_id": "…",
      "amount": "99.00",
      "currency": "BDT",
      "status": "VALID",
      "bank_tran_id": "…",
      "card_type": "BKash Mobile Banking",
      "card_no": "…",
      "card_issuer": "…",
      "card_brand": "…",
      "store_amount": "97.00",
      "payment_purpose": "Subscription: Job Seeker - Basic (Monthly)",
      "created_at": "2026-07-29T07:02:00Z",
      "updated_at": "2026-07-29T07:02:00Z",
      "tran_date": "2026-07-29T07:02:00Z"
    }
  ]
}
```

**`status` enum:** `PENDING` (initiated, not paid), `VALID` (paid + validated), `FAILED`, `CANCELLED`. Show the receipt card from `amount` + `status` + `payment_purpose` + `card_type` + `tran_id` + `tran_date`. Mask `card_no` if you display it.

---

## 4. Suggested Flutter models

| Model | Source |
|-------|--------|
| `SubscriptionPlan` | §2.2 / SSOT §4.1 |
| `UserSubscription` | §2.1 `subscription` |
| `UserCredits` | §2.1 `credits` |
| `PaymentSessionModel` | §2.6 initiate response |
| `VerifyResult` | §2.7 |
| `SubscriptionTransaction` | §3.1 `transactions.data[]` |
| `PaymentReceipt` | §3.2 `payments[]` |

---

## 5. Screen data flow

**Subscription tab load:** `GET current/` (+ `GET plans/`, `GET credit-packages/` for the buy sheet).
**Buy/upgrade:** (optional `coupon/apply/`) → `initiate/ {create_session:false}` → check `requires_payment` → SDK (if true) → `verify/` → refresh `current/`.
**Downgrade:** `downgrade/` → refresh. **Cancel:** `cancel/` → refresh.
**History tab load:** `GET subscription/history/` (Subscription Activity) + `GET history/` (Payment Receipts), in parallel.

---

## 9. Error shapes

Validation (400): `{ "success": false, "errors": { "plan_id": ["This field is required."] } }`
Business logic (400/403/404/500): `{ "success": false, "message": "Plan not found" }`

Branch on `success` first, then on whether `errors` (field map) or `message` (string) is present.

---

## 10. References
- Payment SDK flow: `SSLCOMMERZ_FLUTTER_INTEGRATION_GUIDE.md`
- Plan/credits field SSOT: `JOBSEEKER_SUBSCRIPTION_PLANS_FLUTTER_README.md`
- Backend requirements (Path A): `SSLCOMMERZ_BACKEND_REQUIREMENTS.md`
