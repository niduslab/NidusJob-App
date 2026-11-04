# NidusJob Mobile App — Features Pending / Not Yet Implemented
**Last Updated:** July 8, 2026 (updated after verifying Withdraw Application already implemented)  
**Compared against:** NidusJob Web (`nidus-job-frontend`) — features present on web but missing from mobile

---

## Priority: HIGH (Breaks core user flows)

### 1. LinkedIn Sign-In ❌
- **Web has it:** Full LinkedIn OAuth at `/linkedin/callback`
- **App status:** Not implemented at all — no service, no button, no backend call
- **Impact:** Users who registered via LinkedIn on web cannot log in on mobile
- **Fix needed:** Add LinkedIn OAuth, add button on Login screen, call `/auth/social/linkedin/exchange-token/`

### 2. Apple Sign-In ❌
- **Web has it:** Apple OAuth supported
- **App status:** Not implemented — no service, no button
- **Impact:** iOS App Store guidelines require Apple Sign-In when any other social login is offered — this may block App Store submission
- **Fix needed:** `sign_in_with_apple` package + backend token exchange

### 3. Screening Questions in Apply Flow ❌
- **Web has it:** Dedicated step in the apply flow for answering employer screening questions
- **App status:** The API call to `/jobs/posts/{jobId}/screening-questions/` exists and is fetched, but the step is **never shown in the UI**. Answers are never collected or submitted
- **Impact:** Employers who require screening Q&A get applications with no answers
- **Fix needed:** Insert a Step 2.5 (or Step 1.5) in the apply sheet that displays and collects screening question answers, then includes them in the final submission payload

### 4. Firebase Push Notifications (FCM) ❌
- **Web has it:** Browser push notifications
- **App status:** Full FCM infrastructure is in place (`fcm_service.dart`, `notification_router.dart`, background handlers) but **Firebase credentials are placeholder/empty**. Push notifications do not fire on real devices
- **Impact:** Users get no push alerts for new job matches, application updates, interview schedules, or messages when the app is in background/closed
- **Fix needed:** Replace placeholder `google-services.json` (Android) and `GoogleService-Info.plist` (iOS) with real Firebase project credentials, then test end-to-end

---

## Priority: MEDIUM (Noticeable gaps vs. web experience)

### 5. AI Interview Prep ❌
- **Web has it:** Full AI Interview Questions modal in the job seeker dashboard — generates questions tailored to the job
- **App status:** API endpoint `/ai/interview-questions/generate/` is defined in the repository layer but there is no UI screen, button, or entry point exposed to the user
- **Fix needed:** Add "Prep for Interview" button on Job Detail or Applied Jobs screen, wire to existing endpoint, show generated questions

### 6. Application Detail View ❌
- **Web has it:** Full single application detail page showing conversation history, status timeline, screening answers, interview info
- **App status:** Applied Jobs shows a list only — there is no tap-to-view detail screen for a single application
- **Fix needed:** Add application detail screen at `/jobs/applications/{id}`

### 7. Dashboard Home Stats ❌
- **Web has it:** Job Seeker dashboard landing page with stats (applied count, saved count, interview count, profile match score)
- **App status:** `dashboard_model.dart`, `dashboard_repository.dart`, and `dashboard_provider.dart` exist as skeleton files. The `/dashboard/jobseeker/` endpoint is available but nothing is displayed to the user
- **Fix needed:** Build a stats card section on the Feed screen or a dedicated Dashboard tab using the existing provider

---

## Priority: LOW (Polish / completeness)

### 8. Profile Completion Breakdown ❌
- **Web has it:** Detailed breakdown showing which specific sections are complete and which are missing (tooltip-style guidance)
- **App status:** Profile completion ring shows the overall percentage visually but no section-by-section breakdown or "complete this to improve your score" guidance
- **Fix needed:** Call `GET /auth/profile/jobseeker/completion-breakdown/` and display itemized checklist

### 9. Return / Refund Policy Page ❌
- **Web has it:** Dedicated `/return-refund-policy` page
- **App status:** Only Terms and Privacy Policy are linked in Settings > Legal
- **Fix needed:** Add Return/Refund Policy link in Settings > Legal section

### 10. Add External Job (Manual Entry) ❌
- **Web has it:** Job seekers can manually add externally sourced jobs they found outside the platform
- **App status:** External Jobs screen shows the list but has no "Add" button to create a new entry
- **Fix needed:** Add FAB calling `POST /auth/profile/external-saved-jobs/`

---

## Out of Scope for Mobile (Web-only — not planned for app)

These features exist on the web but are employer/admin facing and are not planned for the mobile app:

| Feature | Why Not on Mobile |
|---------|-----------------|
| Employer Portal (post jobs, pipeline, hiring) | Mobile app is job seeker only |
| Admin Panel (user management, moderation, analytics) | Internal admin tool |
| Employer Analytics & Groq Dashboards | Internal only |
| Content Moderation & Reports (admin) | Internal only |
| Landing / About / Career College pages | Web marketing pages |
| Return/Refund Policy page | Low priority (legal web page) |

---

## Quick Summary

| Pending Item | Priority | Effort Estimate |
|---|---|---|
| LinkedIn Sign-In | 🔴 High | Medium |
| Apple Sign-In | 🔴 High | Medium |
| Screening Questions in Apply | 🔴 High | Medium–High |
| Firebase Push Notifications (FCM) | 🔴 High | Low (config only) |
| AI Interview Prep UI | 🟡 Medium | Medium |
| Application Detail Screen | 🟡 Medium | Medium |
| Dashboard Home Stats | 🟡 Medium | Medium |
| Profile Completion Breakdown | 🟢 Low | Low |
| Return/Refund Policy link | 🟢 Low | Very Low |
| Add External Job (manual) | 🟢 Low | Low |
