# NidusJob App — Documentation Index

## Start Here
- [LocalSetup.md](setup/LocalSetup.md) — Run the app on a new machine (JDK, .env, emulator, troubleshooting)
- [WorkLog.md](WorkLog.md) — Session-by-session log of work done

## Architecture
- [Architecture.md](architecture/Architecture.md) — Layered architecture diagram (View → Provider → Repository → Network)
- [NewFeatureGuide.md](architecture/NewFeatureGuide.md) — Step-by-step guide for adding new features
- [UseGuide.md](architecture/UseGuide.md) — Auth system architecture, Dio setup and injection
- [PaginatedListPattern.md](architecture/PaginatedListPattern.md) — Shared client-side paginated list base class used by Saved/Applied/External Jobs

## API & Backend Integration
- [API_DOCUMENTATION.md](api/API_DOCUMENTATION.md) — Full backend API reference (auth, jobs, profile endpoints)
- [WebAPI_Reference.md](api/WebAPI_Reference.md) — Complete API surface derived from web frontend service files (axios config, all endpoints, request/response shapes)
- [GoogleAuthBackendNote.md](api/GoogleAuthBackendNote.md) — Backend notes on Google OAuth (mobile vs web flow)
- [GoogleSignIn.md](api/GoogleSignIn.md) — Flutter Google Sign-In implementation guide
- [SSLCOMMERZ_MOBILE_BACKEND_CONTRACT.md](api/SSLCOMMERZ_MOBILE_BACKEND_CONTRACT.md) — Backend requirements for switching mobile payments from RevenueCat to the SSLCOMMERZ native Flutter SDK

## Testing
- [AuthTestingGuide.md](testing/AuthTestingGuide.md) — Manual test cases for auth flows (register, OTP, login, reset)
- [JobsTestingGuide.md](testing/JobsTestingGuide.md) — Manual test cases for jobs feed, detail, save, apply
- [ResumeTestingGuide.md](testing/ResumeTestingGuide.md) — Manual test cases for resume slots, PDF generation from profile, and nav bar responsiveness
- [AllJobsTestingGuide.md](testing/AllJobsTestingGuide.md) — Manual test cases for All Jobs screen (search, pagination, save, nav bar)
- [EmulatorGuide.md](testing/EmulatorGuide.md) — Running the Android emulator standalone without Android Studio

## Guides
- [ErrorHandlingGuide.md](guides/ErrorHandlingGuide.md) — API error parsing and local error message patterns
- [AllJobsFeature.md](guides/AllJobsFeature.md) — All Jobs screen: architecture, state, API, shared job card, nav bar changes
