# Smart Guide — Interview Prep (API & Logic)

## Scope
Documentation for the **Smart Guide** feature (Interview Questions Generation). This AI-powered tool generates tailored interview questions and suggested answers based on the job description and the candidate's profile.

Covers:
- REST API endpoints and cURL examples
- Response shapes & Data Models
- Credit management (`interview_question_generation_credits`)
- Caching behavior and Latency handling
- Internal flow and UI logic

---

## Backend API

### 1) Generate Interview Questions
- **Method:** `POST`
- **Path:** `/ai/interview-questions/generate/`
- **Auth:** Required (Job Seeker)
- **Body:** `{ "job_id": <number> }`

**cURL Example:**
```bash
curl -X POST "${BASE_URL}/ai/interview-questions/generate/" \
  -H "Content-Type: application/json" \
  -b "sessionid=<cookie>" \
  -d '{ "job_id": 12345 }'
```

**Success Response (200 OK):**
```json
{
  "success": true,
  "message": "Questions generated",
  "data": {
    "questions": [
      {
        "number": 1,
        "question": "How do you handle state management in large Flutter apps?",
        "answer": "I use Riverpod/Bloc because..."
      }
    ],
    "model_used": "groq-llm-v1"
  },
  "response_source": "cache" // "cache" or "live"
}
```

**Error Responses:**
- `402 Payment Required`: `{ "error": "insufficient_credits" }` — User has 0 interview prep credits.
- `400 Bad Request`: `{ "error": "job_id_required" }`
- `500/504`: Generation failed or AI service timeout.

---

## Internal Stuffs & Logic

### 1) Credit Management
- The feature consumes **Interview Prep Credits**.
- Field in User Profile / Subscription: `interview_question_generation_credits`.
- Mobile app should check if `credits > 0` before allowing the "Generate" action, or handle the `402` error gracefully by showing an upgrade prompt.

### 2) Caching Logic (Client-Side)
To avoid redundant AI costs and latency:
- **Query Key:** `["interviewQuestions", jobId]`
- **Stale Time:** 10 Minutes (Data is considered fresh).
- **GC Time:** 15 Minutes (Cache removed if unused).
- **Trigger:** Manual. Do NOT auto-fetch on mount. Fetch only when the user taps "Generate Questions" or "Smart Guide".

### 3) Latency Handling
- AI generation typically takes **3–6 seconds**.
- UI **MUST** show a loading state (e.g., "AI is preparing your guide...") to prevent multiple clicks and inform the user.

---

## User POV Flow (Mobile)

1. **Discovery:** User opens an applied job card. A "Smart Guide" button with a Sparkles icon is visible.
2. **Action:** User taps "Smart Guide".
3. **Check:**
   - If cached data exists for this `jobId`, show it immediately.
   - If no cache, show a "Generate Questions" button.
4. **Generation:** User taps "Generate".
   - App shows a loading overlay/spinner.
   - App calls `POST /ai/interview-questions/generate/`.
5. **Success:** App displays a list of questions and expandable answers.
6. **Error:** If 402, show "Insufficient Credits" dialog with a link to plans.

---

## Data Models (Flutter Hint)

```dart
class InterviewQuestion {
  final int number;
  final String question;
  final String answer;
}

class SmartGuideResponse {
  final bool success;
  final List<InterviewQuestion> questions;
  final String? responseSource;
}
```

---

## Source References (Web)
- **Service:** `src/services/ai/interviewQuestions.ts`
- **Hook:** `src/hooks/jobseeker/applications/useInterviewQuestions.ts`
- **UI Component:** `src/pages/Dashboard/JobSeeker/AppliedJobs/InterviewPrepModal.tsx`
- **Icon:** `Sparkles` (Lucide/Feather)

