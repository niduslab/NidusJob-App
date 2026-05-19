# Settings API Documentation

**Verified against live backend on 2026-05-19.**  
All endpoints require cookie-based auth (`nidus_access` cookie). Base URL: `https://backend.nidusjob.com/api/v1`

---

## 1. Notification Preferences

### GET /jobs/notifications/preferences/
```json
{
  "success": true,
  "data": {
    "id": 43,
    "receive_push_notifications": true,
    "receive_email_notifications": true,
    "disallowed_notification_types": [],
    "quiet_hours_enabled": false,
    "quiet_hours_start": "22:01:00",
    "quiet_hours_end": "07:03:00",
    "updated_at": "2026-03-15T12:09:37.148823+06:00"
  }
}
```

**Notes:**
- `disallowed_notification_types`: array of type strings. Types IN array = disabled. Types ABSENT = enabled.
- `quiet_hours_start` / `quiet_hours_end` retain their last-set values even when `quiet_hours_enabled` is `false`.
- Time format: `"HH:MM:SS"` (24-hour)

**Available notification types:**
`new_applicant`, `application_status_update`, `application_accepted`, `application_rejected`,
`interview_scheduled_notification`, `job_closed`, `job_deadline_reminder`, `profile_viewed`,
`recommended_job`, `discount_coupon`

### POST /jobs/notifications/preferences/
Request body: any subset of the fields above. Response: same shape as GET.

---

## 2. Password & Security

### POST /auth/update-password/
```json
{ "old_password": "...", "new_password": "...", "new_password_confirm": "..." }
```

---

## 3. Current Subscription

### GET /payment/subscription/current/
```json
{
  "success": true,
  "subscription": {
    "id": 184,
    "user_email": "sourdico@gmail.com",
    "plan": {
      "id": 10,
      "tier": "free",
      "tier_display": "Free",
      "billing_cycle": "monthly",
      "billing_cycle_display": "Monthly",
      "base_price": "0.00",
      "discount_percentage": 0.0,
      "final_price": 0.0,
      "job_limit": 100,
      "total_ai_credits": 1,
      "boost_limit": 0,
      "features": [
        "Monthly application limit: 100 jobs",
        "One-click profile creation (resume import/upload)",
        "AI job search engine (basic accuracy)",
        "AI-powered resume builder (1-uses)",
        "AI-powered cover letter builder (1-uses)",
        "Personalized job feed with daily updates & Job recommendations",
        "Application tracking dashboard"
      ],
      "is_active": true
    },
    "status": "active",
    "status_display": "Active",
    "is_active": true,
    "is_in_grace_period": false,
    "start_date": "2026-04-22T01:00:00.254620+06:00",
    "end_date": "2026-05-22T01:00:00.254620+06:00",
    "grace_period_end": null,
    "remaining_days": 2,
    "jobs_remaining": 98,
    "jobs_used": 2,
    "amount_paid": "0.00"
  },
  "credits": {
    "available_credits": 0,
    "stored_credits": 19,
    "skill_gap_analysis": 0,
    "interview_question_generation_credits": 0,
    "external_job_save_credits": 0,
    "direct_message_credits": 0,
    "application_boost_credits": 0,
    "job_boost_credits": 0
  },
  "feature_usage": { "period_start": "...", "features": {} },
  "employer_model": null
}
```

**Notes:**
- `subscription` is always an object (never null) — even free plan returns a subscription record.
- `amount_paid: "0.00"` = free plan. Show "Free" in UI.
- `features` in plan is `string[]`.

---

## 4. Billing History

### GET /payment/history/
```json
{ "success": true, "count": 0, "payments": [] }
```

(When payments exist: `payments` array contains `{ id, tran_id, amount, status, payment_purpose, card_issuer, tran_date, created_at }`)

### GET /payment/subscription/history/
```json
{
  "success": true,
  "subscriptions": { "count": 1, "data": [ ...subscription_objects... ] },
  "transactions": {
    "count": 2,
    "data": [
      {
        "id": 78,
        "transaction_type": "cancellation",
        "transaction_type_display": "Cancellation",
        "from_plan": { "tier_display": "Standard", ...full_plan_object },
        "to_plan": { "tier_display": "Free", ...full_plan_object },
        "amount": "0.00",
        "proration_credit": "0.00",
        "notes": "Grace period expired",
        "created_at": "2026-04-22T01:00:00.258968+06:00"
      }
    ]
  }
}
```

**Notes:**
- Response has both `subscriptions` (subscription records) and `transactions` (plan change events).
- We display `transactions.data` in the "Plan Activity" section.
- `from_plan` and `to_plan` are full plan objects — we only read `tier_display`.
