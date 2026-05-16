# NidusJob Mobile - Development Progress & Roadmap

This document tracks the current status of the NidusJob mobile application in relation to the existing web platform. It serves as a guide for what has been implemented and what remains to be built.

---

## 🚀 High-Level Status
- **Authentication:** 100% Complete
- **Profile Management:** 95% Complete (CV Parsing + Resume Management integrated)
- **Job Feed:** 100% Complete (Recommended Jobs implemented)
- **Job Search & Details:** 90% Complete (Detail View with Match Score implemented)
- **Application Flow:** 5% Complete (Button UI exists, functionality pending)
- **Messaging/Chat:** 0% Complete
- **Employer Features:** 0% Complete
- **Settings & Legal:** 100% Complete

---

## ✅ Completed Features

### 1. Authentication System
- [x] **User Registration:** Signup flow with role selection.
- [x] **Login:** Email/Password based login.
- [x] **OTP Verification:** Email-based OTP for account verification.
- [x] **Forgot/Reset Password:** Complete 3-step flow.
- [x] **Session Persistence:** Persistent login using `PersistCookieJar`.

### 2. Profile & Resume Management
- [x] **Profile Overview:** Displaying personal info, experience, education, etc.
- [x] **One-Click Profile Creation:** AI-powered CV parsing.
- [x] **Resume Management:** 3-slot PDF upload system with "Set Primary" and delete functionality.
- [x] **CRUD Sections:** Work Experience, Education, Skills, Projects, Certifications.

### 3. Job Discovery
- [x] **Recommended Jobs:** Vertical feed of matched jobs with "Save" toggle.
- [x] **Job Details:** Detailed view including company info, requirements, and AI match score breakdown.
- [x] **Saved Jobs (Partial):** Ability to toggle save state on jobs (dedicated list view pending).

### 4. Settings & Legal
- [x] **Settings View:** Account overview and navigation to legal pages.
- [x] **Legal Pages:** Terms of Service and Privacy Policy.

---

## 🚧 In-Progress / Next Steps

### 1. Job Application Flow (High Priority)
- [ ] **Apply Logic:** Implement the `/applications/` API call in `JobRepository`.
- [ ] **Resume Selection:** Allow users to choose which of their 3 resumes to use during application.
- [ ] **Application Tracking:** Create a view to see status of applied jobs.

### 2. Saved Jobs List
- [ ] **Bookmarks View:** Dedicated screen to view all jobs marked as "Saved".
- [ ] **Empty States:** UI for when no jobs are saved or recommended.


### 3. Messaging & Chat
- [ ] **Chat System:** Real-time messaging between employers and job seekers.
- [ ] **Chat List:** Overview of all active conversations.

---

## ⏳ Pending Features (Roadmap)

### Employer Features
- [ ] **Employer Dashboard:** Stats on job postings and applications.
- [ ] **Job Posting:** Flow to create and manage job listings.
- [ ] **Candidate Management:** View applications, move candidates through the pipeline.

### Advanced AI Features (Sync with Web)
- [ ] **AI Resume Builder:** Full flow to generate resumes based on job descriptions.
- [ ] **AI Interview Preparation:** Generate questions per job.
- [ ] **AI Job Matcher:** Match score and feedback for specific jobs.
- [ ] **AI Cover Letter Generator:** Based on profile or uploaded resume.

### Payment & Credits
- [ ] **Pricing Plans:** View available plans for Employers and Job Seekers.
- [ ] **Credit System:** View balance and purchase history.
- [ ] **Payment Integration:** Integrating checkout flow (SSLCommerz/Stripe as per web).

---

## 🛠 Technical Notes & Guidelines

- **Architecture:** Continue following the `model -> repository -> provider -> view` pattern.
- **UI Consistency:** Always refer to `NidusJob-App\Extrenal Assets\UI.dart` for design specifications.
- **State Management:** Use Riverpod `AsyncNotifier` for all features to ensure consistency with the Auth/Profile implementation.
- **API Base:** `https://backend.nidusjob.com/api/v1`
- **Trailing Slashes:** Remember that all Django endpoints require a trailing slash (e.g., `/jobs/`, not `/jobs`).
- **Error Handling:** Use the `Failure` model and `FutureEither` pattern for all repository calls.

---

## 📝 Long-term Considerations
- **Notifications:** Push notifications for new jobs and messages.
- **Animations:** Enhance the UX with Framer-like animations using `animations` or `flutter_animate` packages.
- **Performance:** Optimize image loading and list scrolling for large feeds.
- **Testing:** Implement widget and unit tests for core logic (especially Auth and Profile).
