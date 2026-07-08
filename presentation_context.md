# NidusJob Mobile — Presentation Context

> This document provides structured context for building marketing presentation slides.
> Audience: Marketing team. Focus: value proposition, features, and AI differentiators.

---

## 1. App Identity

| Field | Value |
|---|---|
| **App Name** | NidusJob |
| **Type** | Mobile app (iOS & Android) |
| **Tagline (suggested)** | Find Your Dream Job — Powered by AI |
| **Primary Color** | #2CB977 (Green) |
| **Secondary Color** | #184840 (Deep Green) |
| **Accent Color** | #25D97C (Bright Green) |
| **Premium Accent** | Gold gradient (#AE8625 → #EDD67) |

---

## 2. What Is NidusJob?

NidusJob is an AI-powered job marketplace mobile app that connects job seekers with employers. It goes beyond a traditional job board by using artificial intelligence to match candidates to the right roles, evaluate their profile fit with a percentage score, and help them build and tailor resumes — all from their phone.

**Two sides of the marketplace:**
- **Job Seekers** — discover, apply, and track jobs; build AI-optimized resumes
- **Employers / Recruiters** — post jobs, reach matched candidates, message applicants directly

---

## 3. Core Problem It Solves

| Pain Point | NidusJob's Answer |
|---|---|
| "I don't know which jobs fit me" | AI recommends jobs based on your profile with a match score |
| "My resume isn't getting noticed" | AI generates ATS-optimized resumes tailored to each job |
| "I apply everywhere and hear nothing" | Track all applications with live status updates |
| "I don't know if I'm ready for this role" | Skill gap analysis and AI-generated interview questions |
| "Job searching is scattered across 5 apps" | Everything — search, apply, chat, track — in one app |
currently our app us corely for job seekers 
later we will build for employers too
---

## 4. Key Features

### 4.1 Personalized Feed / Home Dashboard
The home screen is the user's command center. It shows:
- **Rotating job category carousel** — highlights hot categories
- **My Activity stats** — applications submitted, interviews scheduled, profile views, rejections
- **Quick Actions** — Suggested Jobs, Saved, Applied, External Jobs
- **AI Resume banner** — one-tap access to AI resume builder
- **Recommended Jobs strip** — horizontal scroll of AI-matched jobs
- **Hiring Companies** — curated list of companies actively hiring

### 4.2 AI Job Recommendations
The app's AI engine analyzes the user's full profile (skills, experience, education, preferences) and returns a ranked list of jobs with:
- A **match percentage** (e.g., 87% match)
- A **score breakdown** by category: skills match, education fit, experience level
- Visual badges: **Hot**, **New**, **Boosted**

### 4.3 Job Search & Discovery
- Full-text search with semantic AI understanding (not just ordinary keyword matching)
- Filters: location, job type (full-time/part-time/remote/contract), experience level, salary range
- Save jobs to a personal bookmark list
- Browse **external partner jobs** with direct links

### 4.4 Detailed Job View
Each job listing shows:
- Title, company, location, salary range, job type
- Application deadline and number of open positions
- Required skills, education, and experience level
- Full job description and special instructions
- Applicant count and time since posting
- **Match Insight card** with per-category scores (visible only when AI has scored the job)

### 4.5 Job Application (3-Step Wizard)
Applying to a job is a guided experience:
1. **Choose Resume** — pick from up to 3 uploaded resumes
2. **Cover Letter** — write manually or use AI generation (coming soon)
3. **Review & Submit** — confirm details before sending

### 4.6 Resume Management
- Upload and manage **up to 3 resume versions**
- Set a primary resume for quick applications
- ATS (Applicant Tracking System) optimization info built in
- **AI Resume Builder** — generates a resume from the user's profile in one tap
- **AI Resume Editor** — customizes an existing resume for a specific job posting, with live PDF preview and download

### 4.7 Professional Profile
A rich, LinkedIn-style profile that directly fuels AI matching:
- Personal info, headline, and professional summary
- Work experience and education history
- Skills, certifications, projects
- Portfolio links (LinkedIn, GitHub, personal site)
- **Profile Completion Ring** — visual progress indicator showing % complete and which sections to fill

### 4.8 Application Tracker
Track every job application in one place:
- Status: **Pending → Interview → Accepted / Rejected**
- Interview details when scheduled
- **Smart Guide** — AI-powered interview prep tips per application

### 4.9 Company Directory
- Browse all hiring companies with logos and open position counts
- **Follow companies** to prioritize their jobs in recommendations
- Search by company name

### 4.10 Direct Messaging
- Real-time chat with recruiters and employers
- One-on-one conversations searchable by contact name
- Live WebSocket-based updates (no refresh needed)

### 4.11 Notifications
- Real-time alerts for: new job matches, application status changes, interview invitations
- Mark as read individually or all at once
- Notification routing: tapping a notification opens the relevant screen

---

## 5. AI-Powered Features Summary

| Feature | What It Does |
|---|---|
| **AI Job Matching** | Scores and ranks jobs against the user's profile; shows % match |
| **AI Job Search** | Semantic search — understands intent, not just keywords |
| **AI Resume Builder** | One-click resume generation from profile data |
| **AI Resume Tailor** | Rewrites resume sections to match a specific job description |
| **AI Cover Letter** | Generates a personalized cover letter (coming soon) |
| **Skill Gap Analysis** | Shows which skills are missing for target roles (uses credits) |
| **AI Interview Questions** | Generates likely interview questions for applied positions (uses credits) |
| **Profile Completion AI** | Guides users to fill missing profile sections that improve match scores |

---

## 6. Subscription Tiers

NidusJob operates on a **freemium model** with four tiers:

| Tier | Who It's For | Highlights |
|---|---|---|
| **Free** | First-time users | Limited applications per month, basic job feed |
| **Basic** | Active job seekers | More applications, standard AI recommendations |
| **Standard** | Serious candidates | Higher application limit, AI resume tools, skill gap analysis |
| **Professional** | Power users | Unlimited applications, full AI credits, priority matching |

Users can view their remaining application quota, AI credits used, and upgrade from within the app. Payments are handled via in-app purchase (RevenueCat).

---

## 7. Onboarding Experience

New users are welcomed with a **3-slide animated onboarding carousel** highlighting:
1. **AI-Powered Job Matching** — Find roles that truly fit you
2. **Instant Profile Setup** — Build your professional profile in minutes
3. **Smart Job Hunting** — Let AI do the heavy lifting

Auto-advances on idle; users can swipe or tap to navigate.

---

## 8. Current Status (as of June 2026)

| Area | Status |
|---|---|
| Authentication (email + OTP + Google) | Live |
| Job Feed & Recommended Jobs | Live |
| Job Search & Filters | Live |
| Job Detail & Apply | Live |
| Resume Upload & Management | Live |
| AI Resume Builder (from profile) | Live |
| Profile (all sections) | Live |
| Application Tracking | Live |
| Company Directory | Live |
| Messaging (real-time) | Live |
| Notifications | Live |
| Subscription & Billing | Live |
| AI Resume Tailor (per job) | In development |
| AI Cover Letter Generator | Planned |

---

## 9. Platform & Reach

- **Platforms:** iOS and Android (built with Flutter — single codebase)
- **Backend:** Django REST Framework at `https://backend.nidusjob.com`
- **Real-time:** WebSocket for messaging; Firebase Cloud Messaging (FCM) for push notifications
- **Authentication:** Cookie-based sessions + Google OAuth

---

## 10. Suggested Slide Structure

1. **Cover** — App name, tagline, logo/brand colors
2. **The Problem** — Job searching is broken (pain points table)
3. **Our Solution** — NidusJob in one paragraph
4. **Key Features Overview** — Visual grid of 6–8 top features
5. **AI Capabilities Deep Dive** — AI features table with icons
6. **The User Journey** — Onboard → Build Profile → Get Matched → Apply → Track
7. **Subscription Model** — Freemium tier comparison table
8. **Current Status** — What's live, what's coming
9. **Platform & Scale** — iOS, Android, live backend
10. **Call to Action** — Download / Demo / Contact
