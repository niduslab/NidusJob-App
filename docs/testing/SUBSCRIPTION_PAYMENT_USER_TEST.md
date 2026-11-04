# Subscription & Payment — User Testing Checklist (Flutter Android)

Tester-facing. Tap-by-tap, with the expected result for each step. Covers the full
subscription surface: plans, checkout page, upgrade/downgrade, coupons, credits,
per-job, cancel, scheduled-downgrade, and history.

---

## 0. Preconditions

| # | Item | How to confirm |
|---|------|----------------|
| 1 | Backend up on sandbox (`SSLCOMMERZ_IS_SANDBOX=True`), same store as the app | initiate returns `"sandbox": true` |
| 2 | App `.env`: `API_BASE_URL` → sandbox host, `SSLCOMMERZ_STORE_PASSWD` matches backend store | — |
| 3 | Phone/emulator on the **same network** as the backend host | app loads plans without network error |
| 4 | Logged in as a **job seeker** | — |
| 5 | Fresh build (`flutter run`) after any `.env`/manifest change | — |

**LAN note:** on a local IP, SSLCommerz cannot reach the IPN URL, so activation
comes from the in-app `verify` call, not the real IPN. That is expected locally.
For a true IPN test the backend must be on a public HTTPS host.

**Sandbox test instrument:** on the SSLCommerz sheet pick a test card / bKash;
OTP `111111` (or `1234`). Use the sheet's Success / Fail / Cancel panel to force
outcomes. Reference: https://developer.sslcommerz.com/docs/getting-started/testing-environment.html

**Entry points:** Settings → *My Subscription* (`/settings/subscription`),
*Plans & Credits* (`/settings/plans`), *Billing History* (`/settings/billing`).

---

## 1. Plans screen — current-plan awareness

| # | Steps | Expected |
|---|-------|----------|
| 1.1 | Open **Plans & Credits** while on the **Free** plan | Free plan card shows **"Current Plan"** (disabled). Paid plans show **"Get Started"**. |
| 1.2 | Open Plans while on a **paid** plan (e.g. Standard) | The plan you own shows **"Renew Plan"**; all other paid plans show **"Get Started"**; Free shows "Get Started". |
| 1.3 | Toggle **Monthly / Quarterly / Yearly** | Plan list swaps to that billing cycle; prices update. |
| 1.4 | Prices everywhere | Show **৳** (Taka), never `$`. |

---

## 2. New subscription (Free → paid)

| # | Steps | Expected |
|---|-------|----------|
| 2.1 | Tap **Get Started** on a paid plan | Opens the **Checkout page** (not a popup). |
| 2.2 | On checkout, read the header/summary | Shows plan name + a message like "New subscription will start immediately." Price breakdown shows the plan price as **Total**. |
| 2.3 | Confirm without ticking terms | **Pay** button is disabled until the **terms checkbox** is ticked. |
| 2.4 | Tick terms → tap **Pay ৳X** → complete on the SSLCommerz sheet with a test card | Sheet closes → brief spinner → **"Plan activated!"** → returns to Plans. |
| 2.5 | Open **My Subscription** | New plan + status "Active", days left, amount paid in **৳**. |

---

## 3. Upgrade (lower → higher tier)

| # | Steps | Expected |
|---|-------|----------|
| 3.1 | While on a lower plan, tap **Get Started** on a higher plan | Checkout opens; a short loading, then a preview. |
| 3.2 | Read the price breakdown | Shows **Price**, a **Proration credit** line ("- ৳X") for the unused time, and a reduced **Total** (the prorated amount, not full price). Message: "Upgrade will take effect immediately." |
| 3.3 | Tick terms → **Pay ৳X** → pay | Charges the **prorated** amount → "Plan activated!" → My Subscription shows the higher tier. |

---

## 4. Downgrade (higher → lower tier)

| # | Steps | Expected |
|---|-------|----------|
| 4.1 | While on a higher plan, tap **Get Started** on a lower paid plan | Checkout opens; summary shows a **"Downgrade"** badge. |
| 4.2 | Read the page | **No coupon field, no terms checkbox**; "Due now: ৳0"; a note "Takes effect {date} (end of current period). No refund." Button reads **"Schedule Downgrade"**. |
| 4.3 | Tap **Schedule Downgrade** | Dialog "Downgrade Scheduled" with the effective date → OK → returns to Plans. **No SSLCommerz sheet** (no charge). |
| 4.4 | Open **My Subscription** | Orange **"Downgrade to {plan} scheduled"** banner with the effective date. You are **still on the current (higher) plan** until then. |
| 4.5 | On the banner, tap **Cancel** | Snackbar "Scheduled downgrade cancelled" → banner disappears → plan unchanged. |

---

## 5. Coupons

| # | Steps | Expected |
|---|-------|----------|
| 5.1 | On checkout (new/upgrade), enter a valid coupon → **Apply** | Row switches to "Applied — you save ৳X"; **Coupon discount** line appears; **Total** drops. |
| 5.2 | Tap **Remove** | Coupon cleared; total returns to the pre-coupon amount. |
| 5.3 | Apply an **invalid / expired** code | Inline error under the field (e.g. "Coupon is not valid or has expired"); total unchanged. |
| 5.4 | Apply a code that hits the per-account limit | Error "Coupon usage limit reached for this account"; can still pay full price. |
| 5.5 | Pay with a coupon applied | The **SSLCommerz sheet shows the discounted amount** (not the base price). |
| 5.6 | 100%-off coupon (total ৳0) | No SSLCommerz sheet; immediate success + refresh. |

---

## 6. Credits

| # | Steps | Expected |
|---|-------|----------|
| 6.1 | Plans & Credits → **Credits** tab | Credit packages list; prices in **৳**. |
| 6.2 | Tap **Buy** on a package | Checkout page opens showing "{N} Credits" + any bonus. |
| 6.3 | (Optional) apply a coupon | Discount applies same as §5. |
| 6.4 | Tick terms → **Pay ৳X** → pay | "Credits purchased successfully!" → My Subscription credits count increased. |

---

## 7. Per-Job plans

| # | Steps | Expected |
|---|-------|----------|
| 7.1 | Plans (Pricing tab) → scroll to **Pay Per Job** → tap **Buy** | One-tap SSLCommerz sheet directly (no checkout page — by design). |
| 7.2 | Complete payment | "Per-job plan activated!" |
| 7.3 | Cancel on the sheet | No error snackbar. |

---

## 8. Cancel subscription

| # | Steps | Expected |
|---|-------|----------|
| 8.1 | My Subscription → **Cancel Subscription** | Confirm dialog: "…lose access at the end of the billing period." |
| 8.2 | Tap **Keep Subscription** | Dialog closes, nothing changes. |
| 8.3 | Tap **Cancel Subscription** (red) | "Subscription cancelled successfully"; plan reflects cancellation. |

---

## 9. Payment edge cases

| # | Steps | Expected |
|---|-------|----------|
| 9.1 | On the SSLCommerz sheet, **cancel / back** | Returns to checkout; **no error snackbar**; spinner clears. |
| 9.2 | Force a **failed** payment | "Payment failed. Please try again." |
| 9.3 | **Activation lag**: pay, plan doesn't flip instantly | App retries `verify` (~1,2,4,8s). Either flips mid-wait, or shows "Payment received — we'll update your plan shortly." then reflects later. |
| 9.4 | **Double-tap** Pay | Only one charge / sheet (guarded). |
| 9.5 | **Kill app** mid-payment, reopen | No crash. If it completed, My Subscription shows the plan; else unchanged. |

---

## 10. Dashboard & History

| # | Steps | Expected |
|---|-------|----------|
| 10.1 | After any successful purchase, go to the **dashboard/feed** | Plan label reflects the new tier (refreshes on open). |
| 10.2 | Settings → **Billing History** | **Payment Records** (amount ৳, status VALID/failed, purpose, tran id) + **Plan Activity** (from → to plan, proration credit in ৳). |
| 10.3 | Currency across history | All **৳**, never `$`. |

---

## 11. Sign-off

- [ ] 1.1–1.2 current-plan labels correct (Current / Renew / Get Started)
- [ ] 2 new subscription activates
- [ ] 3 upgrade charges prorated amount
- [ ] 4 downgrade schedules + banner + cancel works
- [ ] 5 coupon discounts the charged amount
- [ ] 6 credits purchase works
- [ ] 7 per-job works
- [ ] 8 cancel works
- [ ] 9 cancel/fail/lag/double-tap all handled
- [ ] 10 dashboard + history reflect changes, all in ৳
- [ ] No `$` anywhere in the subscription screens
