# Apply for Job Sheet — Full Implementation Plan

**Reference**: Website codebase at `job_web/nidus-job-frontend/src/pages/Dashboard/JobSeeker/JobApplication/`  
**Target file**: `nidusjobapp/lib/src/features/jobs/view/job_apply_sheet.dart`

---

## Current State vs. Required State

| Feature | Website | App (current) | Gap |
|---|---|---|---|
| Skip resume (profile only) | ✅ | ❌ No skip option | Add "Skip / Use Profile" card |
| Saved resume (primary auto-select) | ✅ | ✅ Done | — |
| Upload resume from device | ✅ | ✅ Done | — |
| AI tailored resume | ✅ | ✅ Done | — |
| **Edit AI resume before submit** | ✅ Full editor | ❌ Missing | Add AI Resume Editor screen |
| View PDF after generation | ✅ | ✅ Done | — |
| Download AI PDF | ✅ | ✅ Done | — |
| Cover letter — skip | ✅ | ✅ (default) | — |
| Cover letter — write manually | ✅ | ✅ Done | — |
| Cover letter — AI from profile | ✅ | ✅ Done | — |
| **Cover letter — upload file** | ✅ | ❌ Missing | Add upload option |
| **Cover letter — AI from uploaded resume** | ✅ | ❌ Missing | Add generate variant |
| **Cover letter — AI from primary resume** | ✅ | ❌ Missing | Add generate variant |
| Screening questions | ✅ | ❌ Not started | Separate ticket |
| Submit: no resume + no cover letter | ✅ | ❌ Always needs resume | Fix submit logic |

---

## 1. Skip Resume ("Use Profile")

### What the website does
- Info box: *"You can submit without a resume or cover letter — your profile information will be used."*
- Both resume and cover letter are completely optional.
- If neither `resume_id` nor `resume_file` is sent, the backend uses the user's profile.

### What to add in the app
- **New card**: "Skip — Use My Profile" as the first option (above AI, above Saved).
- Card header text: **"Use My Profile"** / subtitle: *"Your profile info will be used for this application"*
- Icon: `Icons.person_outline_rounded`
- Selecting it sets `_resumeChoice = _ResumeChoice.none` (repurpose existing `none` value or rename to `skip`).
- `_canProceed` for step 0: always `true` when `_resumeChoice == _ResumeChoice.skip` (or none).
- On submit: sends neither `resume_id` nor `resume_file`.

### Enum change
```dart
// rename existing 'none' → 'skip' for clarity
enum _ResumeChoice { skip, ai, saved, upload }
// initial value: _resumeChoice = _ResumeChoice.skip
```

### _canProceed change
```dart
if (_step == 0) {
  if (_resumeChoice == _ResumeChoice.skip) return true;  // NEW
  if (_resumeChoice == _ResumeChoice.ai)   return _aiResumeBytes != null;
  if (_resumeChoice == _ResumeChoice.saved) return _selectedResume != null;
  if (_resumeChoice == _ResumeChoice.upload) return _uploadedResumeBytes != null;
  return false;
}
```

---

## 2. Edit AI Resume Before Submitting

### What the website does
Full-page AI Resume Builder with:
- **Left panel** — `ResumeEditor.tsx`: editable form for all 13 resume sections
- **Right panel** — `ResumePreview.tsx`: live PDF preview (iframe showing rendered PDF)
- After initial AI generation, user edits any field freely
- "Generate Resume" button re-renders PDF from current data → updates preview
- "Select Resume" converts blob → File, stores in memory, navigates back
- "Download" saves PDF to disk (does not auto-select)

### Sections editable (all 13)
1. Personal Information (name, email, phone, location, links)
2. Professional Summary
3. Work Experience (add/remove entries)
4. Skills (categories + items)
5. Education
6. Projects
7. Certifications / Licenses
8. Publications
9. Awards & Honors
10. Languages
11. Volunteer Experience
12. Research Experience
13. Additional Info & Metadata

### What to add in the app

#### New screen: `AiResumeEditorScreen`
- Route: `Navigator.push` from the done state of the AI card (full-screen page)
- Receives: `Map<String, dynamic> resumeData` (the cached `_aiResumeData`)
- Returns: `Map<String, dynamic>?` (edited data, null if cancelled)

#### Two-panel layout (mobile adaptation)
Since mobile can't do side-by-side, use **two tabs**:
- **Tab 1 "Edit"** — scrollable form with all 13 sections as expandable tiles
- **Tab 2 "Preview"** — shows the current PDF (same `PDFView` widget we already have)

#### AppBar actions
- **"Regenerate PDF"** button (top-right) — calls `renderResumePdf(editedData)`, updates preview tab
- **"Use This Resume"** button (primary bottom button) — pops back with updated data

#### Data flow
```
AiResumeEditorScreen receives: _aiResumeData (Map)
User edits → local state copy of map updated
"Regenerate PDF" → POST /ai/resume-builder/generate-pdf/ → new bytes
"Use This Resume" → Navigator.pop(context, {data: editedData, bytes: newBytes})

Back in _JobApplySheetState:
  _aiResumeData = result.data
  _aiResumeBytes = result.bytes
  _aiResumeState = done
```

#### "Edit" button placement
In the AI card done state, alongside View/Download:
```
[✓] AI Resume Ready
    Will be submitted with your application
[  View Resume  ]  [edit icon]  [download icon]
```
The edit icon opens `AiResumeEditorScreen`.

#### Which fields to implement for MVP
Minimum viable editor (covers 80% of use cases):
- Personal info (name, email, phone, city, country, LinkedIn, GitHub)
- Professional summary (multiline text)
- Work experience (list: org, title, dates, description — add/remove)
- Skills (list of categories — add/remove items)
- Education (list: institution, degree, dates — add/remove)

Full implementation can add remaining sections iteratively.

---

## 3. Cover Letter — Upload from Device

### What the website does
- Sub-option within cover letter collapsible: **"Upload Cover Letter"**
- Accepts `.pdf,.doc,.docx` (max 5 MB)
- Stored as `uploadedCoverLetter` (File object)
- Clears manual/generated text when file selected
- On submit: appended as `cover_letter_file` in FormData

### What to add in the app
New `_CoverChoice.upload` enum value.

#### New card in `_CoverLetterStep`
Position: between "Skip" and "AI Generate" existing cards.
- Label: **"Upload Cover Letter"** / subtitle: "PDF, DOC or DOCX"
- Icon: `Icons.upload_file_outlined`
- When selected/expanded: same `_UploadResumeCard` pattern — "Choose File" button → file picker → shows filename + clear button

#### State
```dart
Uint8List? _uploadedCoverBytes;
String?    _uploadedCoverFilename;
```

#### Submit change
```dart
coverLetterFileBytes: _coverChoice == _CoverChoice.upload ? _uploadedCoverBytes : null,
coverLetterFileName:  _coverChoice == _CoverChoice.upload ? _uploadedCoverFilename : null,
```

#### Repository change
```dart
FutureEither<void> applyToJob({
  ...
  Uint8List? coverLetterFileBytes,  // NEW
  String?    coverLetterFileName,   // NEW
  ...
}) {
  if (coverLetterFileBytes != null)
    formData['cover_letter_file'] = MultipartFile.fromBytes(
      coverLetterFileBytes, filename: coverLetterFileName ?? 'cover_letter.pdf');
}
```

---

## 4. Cover Letter — Additional AI Generation Modes

### What the website does (3 AI modes)
| Mode | API | Source data |
|---|---|---|
| Generate from uploaded resume | `POST /ai/cover-letter/generate/` (multipart with `resume_file`) | User uploads a resume file |
| Generate from profile | `POST /ai/cover-letter/generate-from-profile/` (JSON `{job_id}`) | User's saved profile |
| Generate from primary resume | `POST /ai/cover-letter/generate-from-resume/` (JSON `{job_id}`) | User's primary saved resume |

All three modes:
1. Open a modal/bottom sheet
2. Optional "Additional Information" textarea
3. Call API → show result in editable textarea
4. "Done" accepts the text back into the cover letter field

### Current app state
Only "Generate from profile" is implemented (calls `POST /ai/cover-letter/generate/`).

### What to add

#### New `_CoverChoice` enum values
```dart
enum _CoverChoice { skip, upload, manual, aiProfile, aiUpload, aiPrimary }
// rename existing 'ai' → 'aiProfile'
```

#### Three AI option sub-cards
Inside the AI cover letter card (when selected, expanded):
1. **"From My Profile"** — existing, just renamed
2. **"From Uploaded Resume"** — shows file picker within the expanded area; on "Generate", sends file to API
3. **"From My Primary Resume"** — single button; on "Generate", calls API (no extra input needed)

#### API endpoints to add in `JobRepository`
```dart
// Already exists (used for 'aiProfile'):
FutureEither<String> generateCoverLetter(String jobId)
// POST /ai/cover-letter/generate/ — uses profile

// NEW:
FutureEither<String> generateCoverLetterFromPrimaryResume(String jobId)
// POST /ai/cover-letter/generate-from-resume/  body: {job_id}

FutureEither<String> generateCoverLetterWithFile(String jobId, Uint8List fileBytes, String filename)
// POST /ai/cover-letter/generate/  multipart: job_id + resume_file
```

---

## 5. Revised Step Flow

### Current (3 steps)
```
Step 0: Resume       → choose AI / Saved / Upload
Step 1: Cover Letter → Skip / AI / Manual
Step 2: Review       → confirm and submit
```

### Proposed (3 steps, same count but expanded choices)
```
Step 0: Resume
  ├── [Card] Use My Profile (skip)       ← NEW
  ├── [Card] Generate AI Tailored Resume  (expanded: generate → edit → view/download)
  ├── [Card] Use a Saved Resume           (expanded: list, primary pre-selected)
  └── [Card] Upload from Device           (expanded: file picker)

Step 1: Cover Letter
  ├── [Card] Skip                         (default)
  ├── [Card] Upload Cover Letter          ← NEW
  ├── [Card] Write Manually               (existing)
  └── [Card] Generate with AI             (expanded: 3 sub-options)
        ├── From My Profile               (existing)
        ├── From Uploaded Resume          ← NEW
        └── From My Primary Resume        ← NEW

Step 2: Review + Submit
  (no change)
```

---

## 6. Review Screen Updates

When resume choice is `skip`:
- Show: *"Using profile information"* (no resume name shown)

When cover letter choice is `upload`:
- Show: filename of uploaded cover letter

---

## 7. Backend API Summary

All endpoints already exist on the backend (confirmed from website):

| Endpoint | Method | Payload | Used for |
|---|---|---|---|
| `/jobs/applications/apply/` | POST | multipart | Submit application |
| `/ai/resume-builder/generate/` | POST | `{job_id}` | Generate AI resume data |
| `/ai/resume-builder/generate-pdf/` | POST | `{data: ResumeData}` | Render PDF bytes |
| `/ai/cover-letter/generate/` | POST | multipart or JSON `{job_id}` | Cover letter from profile |
| `/ai/cover-letter/generate-from-resume/` | POST | JSON `{job_id}` | Cover letter from primary resume |
| `/ai/cover-letter/generate-from-profile/` | POST | JSON `{job_id}` | Cover letter from profile (alias) |

Apply endpoint FormData fields:
```
job              int      required
resume_id        int      optional — saved resume slot ID
resume_file      File     optional — uploaded or AI-generated PDF
cover_letter     string   optional — plain text or HTML
cover_letter_file File    optional — uploaded cover letter file
```

---

## 8. Files to Create / Modify

### New files
| File | Purpose |
|---|---|
| `lib/src/features/jobs/view/ai_resume_editor_screen.dart` | Full-screen editor for AI resume data |

### Modified files
| File | Changes |
|---|---|
| `job_apply_sheet.dart` | Skip card, cover letter upload, AI cover letter sub-modes, edit button in done state |
| `job_repository.dart` | `generateCoverLetterFromPrimaryResume()`, `generateCoverLetterWithFile()`, `coverLetterFileBytes` in `applyToJob()` |

### Untouched (already correct)
- `pdf_viewer_screen.dart`
- `resume_repository.dart`
- `resume_model.dart`

---

## 9. Implementation Order (Recommended)

1. **Skip Resume card** — tiny change, highest UX impact
2. **Cover letter upload** — mirrors existing upload resume pattern, low effort
3. **AI cover letter sub-modes** — medium effort, needs 2 new repo methods
4. **AI Resume Editor screen** — largest effort, needs new screen + form sections
5. **Review screen copy updates** — trivial, last
