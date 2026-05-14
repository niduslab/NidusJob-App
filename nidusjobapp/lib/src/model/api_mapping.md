# NidusJob API Mapping Reference

## Base Config

| Key | Value |
|-----|-------|
| Production Base URL | `https://backend.nidusjob.com/api/v1` |
| Dev Base URL | `http://192.168.68.112:8001/api/v1` |
| Content-Type | `application/json` |
| Auth mechanism | HttpOnly cookies (access + refresh) — sent automatically by Dio with `CookieJar` |
| Token refresh endpoint | `POST /auth/login/token/refresh/` (no body needed, cookie sent automatically) |
| Logout endpoint | `POST /auth/logout/` |

> All endpoint URLs have **trailing slashes** (required by Django).

---

## 1. Auth

### 1.1 Register — Job Seeker
`POST /auth/register/`

**Request**
```
full_name          String  required
email              String  required
password           String  required
password_confirm   String  required
phone_number       String  required
user_type          String  "job_seeker"  (always send this)
referral_code      String? optional
```

**Response** → `AuthResponse` (see §1.6)

---

### 1.2 Register — Employer
`POST /auth/register/`

**Request**
```
company_name       String  required
email              String  required
password           String  required
password_confirm   String  required
phone_number       String  required
user_type          String  "employer"  (always send this)
referral_code      String? optional
```

**Response** → `AuthResponse` (see §1.6)

---

### 1.3 Login (both roles)
`POST /auth/login/`

**Request**
```
email     String  required
password  String  required
```

**Response** → `AuthResponse` (see §1.6)

---

### 1.4 Verify OTP
`POST /auth/verify-otp/`

**Registration OTP**
```
email    String  required
otp      String  required
purpose  String  "registration"
```

**Password Reset OTP**
```
email    String  required
otp      String  required
purpose  String  "password_reset"
```

**Response** → `AuthResponse` (see §1.6)

---

### 1.5 Resend OTP
`POST /auth/resend-otp/`

**Request**
```
email  String  required
```

---

### 1.6 AuthResponse fields
```
message        String?
access_token   String?
access         String?   (alias for access_token)
refresh_token  String?
refresh        String?   (alias for refresh_token)
session_id     String?
token_type     String?
reset_token    String?
user           UserModel?
data           { reset_token?, user? }?
```

---

### 1.7 UserModel fields
```
id           int
email        String
role         "employer" | "jobseeker" | "admin"
user_type    "employer" | "job_seeker" | "admin"
full_name    String?
first_name   String?
last_name    String?
display_name String?
company_name String?
phone_number String?
is_verified  bool?
referral_code String?
```

> Store `user` object in SharedPreferences. Tokens are cookies — do NOT store manually.

---

### 1.8 Forgot Password
`POST /auth/forgot-password/`

**Request**
```
email  String  required
```

**Response**
```
message  String
```

---

### 1.9 Reset Password
`POST /auth/update-password/`

**Request** (after OTP verified — use reset_token from verify-otp response)
```
email                String  required
reset_token          String  required  (from verify-otp response data.reset_token)
new_password         String  required
new_password_confirm String  required
```

---

### 1.10 Change Own Password (logged in)
`POST /auth/update-password/`

**Request**
```
old_password         String  required
new_password         String  required
new_password_confirm String  required
```

---

### 1.11 Token Refresh
`POST /auth/login/token/refresh/`

No body. Cookie sent automatically. Call this on 401 responses, then retry the original request.

---

## 2. Job Seeker Profile

### 2.1 Get Profile
`GET /auth/profile/jobseeker/`

**Response**
```
id                              String?
user_id                         int?
email                           String?
professional_headline           String?
professional_summary            String?
current_job_title               String?
current_company                 String?
years_of_experience             int?
current_salary                  double?
expected_salary                 double?
date_of_birth                   String?  (ISO date)
gender                          String?
address                         String?
country                         String?
city                            String?
state                           String?
zip_code                        String?
profile_urls                    List<String>?
preferred_job_types             List<String>?
preferred_locations             List<String>?
notice_period_days              int?
profile_image                   String?  (URL)
profile_completed               int?     (0–100)
one_click_profile_creation_done bool?
user                            { id, email, first_name, last_name, phone_number, full_name }?
created_at                      String?
updated_at                      String?
referral                        ReferralSummary?
```

> Response may be wrapped: `response.data.data ?? response.data`

---

### 2.2 Update Profile
`PATCH /auth/profile/jobseeker/`

**Request (JSON)** — send only changed fields
```
professional_headline   String?
professional_summary    String?
current_job_title       String?
current_company         String?
years_of_experience     int?
current_salary          double?
expected_salary         double?
date_of_birth           String?
gender                  String?
address                 String?
country                 String?
city                    String?
state                   String?
zip_code                String?
profile_urls            List<String>?   (send as JSON string in multipart)
preferred_job_types     List<String>?   (send as JSON string in multipart)
preferred_locations     List<String>?   (send as JSON string in multipart)
notice_period_days      int?
```

**Request (multipart/form-data)** — when uploading profile image
- Same fields as above, plus:
```
profile_image   File  (image file)
```
- Arrays must be JSON-encoded strings when using multipart: `"[\"value1\",\"value2\"]"`

---

### 2.3 Profile Completion Breakdown
`GET /auth/profile/jobseeker/completion-breakdown/`

**Response**
```
total_completion  int  (0–100)
breakdown:
  basic_info:            { score, max, percentage, label }
  personal_details:      { score, max, percentage, label }
  professional_profile:  { score, max, percentage, label }
  work_experience:       { score, max, percentage, label }
  education:             { score, max, percentage, label }
  skills:                { score, max, percentage, label }
```

---

### 2.4 Education

#### List
`GET /auth/profile/education/`
> Response: `response.data.data` (array) or `response.data` (array)

#### Create
`POST /auth/profile/education/`

**Request**
```
degree            String   required
institution_name  String   required
field_of_study    String   required
is_current        bool     required
start_date        String   required  (YYYY-MM-DD)
major             String?
end_date          String?  (null if is_current=true)
grade             String?
description       String?
```

#### Update
`PATCH /auth/profile/education/{education_id}/`

Same fields as Create, all optional.

#### Delete
`DELETE /auth/profile/education/{education_id}/`

**Response fields**
```
education_id      int
email             String
degree            String
major             String?
institution_name  String
field_of_study    String
is_current        bool
start_date        String
end_date          String?
grade             String?
description       String?
created_at        String?
updated_at        String?
```

---

### 2.5 Work Experience

#### List
`GET /auth/profile/work-experience/`
> Response: `response.data.data` (array) or `response.data` (array)

#### Create
`POST /auth/profile/work-experience/`

**Request**
```
job_title         String   required
company_name      String   required
employment_type   String   required  (e.g. "Full-time", "Part-time", "Contract", "Freelance", "Internship")
is_current        bool     required
start_date        String   required  (YYYY-MM-DD)
end_date          String?  (null if is_current=true)
description       String?
phone_number      String?
```

#### Update
`PATCH /auth/profile/work-experience/{experience_id}/`

Same fields as Create, all optional.

#### Delete
`DELETE /auth/profile/work-experience/{experience_id}/`

**Response fields**
```
experience_id    int
email            String
job_title        String
company_name     String
employment_type  String
is_current       bool
start_date       String
end_date         String?
description      String?
phone_number     String?
created_at       String?
updated_at       String?
```

---

### 2.6 Skills

#### List
`GET /auth/profile/skills/`
> Response: `response.data.data` (array) or `response.data` (array)

#### Create
`POST /auth/profile/skills/`

**Request**
```
skill_name           String   required
proficiency_level    String?  (e.g. "Beginner", "Intermediate", "Advanced", "Expert")
years_of_experience  int?
skills_category      String?
```

#### Update
`PATCH /auth/profile/skills/{skill_id}/`

Same fields, all optional.

#### Delete
`DELETE /auth/profile/skills/{skill_id}/`

**Response fields**
```
skill_id             int
email                String
skill_name           String
proficiency_level    String
years_of_experience  int
skills_category      String
created_at           String?
updated_at           String?
```

**Flutter model** — `SkillModel` (`model/skill_model.dart`)
| JSON key | Dart field | Type |
|----------|------------|------|
| `skill_id` | `skillId` | `int` |
| `skill_name` | `skillName` | `String` |
| `proficiency_level` | `proficiencyLevel` | `String?` |
| `years_of_experience` | `yearsOfExperience` | `int?` |
| `skills_category` | `skillsCategory` | `String?` |

> `SkillModel.proficiencyOptions` — `['Beginner', 'Intermediate', 'Advanced', 'Expert']`

**Flutter provider** — `skillProvider` (`provider/profile_provider.dart`)
- `SkillNotifier.create(skillName, proficiencyLevel?, yearsOfExperience?, skillsCategory?)` → `String?` error
- `SkillNotifier.edit(id, skillName, ...)` → `String?` error
- `SkillNotifier.delete(id)` → `String?` error

---

### 2.7 Certifications

#### List
`GET /auth/profile/certifications/`
> Response: `response.data.data.certifications` → `response.data.data` → `response.data`

#### Create
`POST /auth/profile/certifications/`

**Request**
```
certification_name    String   required
issuing_organization  String   required
issue_date            String   required  (YYYY-MM-DD)
does_not_expire       bool     required
expiration_date       String?  (null if does_not_expire=true)
credential_id         String?
credential_url        String?
```

#### Update
`PATCH /auth/profile/certifications/{certification_id}/`

Same fields, all optional.

#### Delete
`DELETE /auth/profile/certifications/{certification_id}/`

**Response fields**
```
certification_id      int
email                 String
certification_name    String
issuing_organization  String
issue_date            String
expiration_date       String?
does_not_expire       bool
credential_id         String?
credential_url        String?
created_at            String?
updated_at            String?
```

**Flutter model** — `CertificationModel` (`model/certification_model.dart`)
| JSON key | Dart field | Type |
|----------|------------|------|
| `certification_id` | `certificationId` | `int` |
| `certification_name` | `certificationName` | `String` |
| `issuing_organization` | `issuingOrganization` | `String` |
| `issue_date` | `issueDate` | `String` |
| `does_not_expire` | `doesNotExpire` | `bool` |
| `expiration_date` | `expirationDate` | `String?` |
| `credential_id` | `credentialId` | `String?` |
| `credential_url` | `credentialUrl` | `String?` |

**Flutter provider** — `certificationProvider` (`provider/profile_provider.dart`)
- `CertificationNotifier.create(certificationName, issuingOrganization, issueDate, doesNotExpire, expirationDate?, credentialId?, credentialUrl?)` → `String?` error
- `CertificationNotifier.edit(id, ...)` → `String?` error
- `CertificationNotifier.delete(id)` → `String?` error

---

### 2.8 Projects

#### List
`GET /auth/profile/projects/`
> Response: `response.data.data.projects` → `response.data.data` → `response.data`

#### Create
`POST /auth/profile/projects/`

**Request**
```
project_name         String         required
project_description  String         required
technologies_used    List<String>   required
is_ongoing           bool           required
start_date           String         required  (YYYY-MM-DD)
end_date             String?        (null if is_ongoing=true)
project_url          String?
github_url           String?
```

#### Update
`PATCH /auth/profile/projects/{project_id}/`

Same fields, all optional.

#### Delete
`DELETE /auth/profile/projects/{project_id}/`

**Response fields**
```
project_id           int
email                String
project_name         String
project_description  String
project_url          String?
github_url           String?
technologies_used    List<String>
is_ongoing           bool
start_date           String
end_date             String?
created_at           String?
updated_at           String?
```

**Flutter model** — `ProjectModel` (`model/project_model.dart`)
| JSON key | Dart field | Type |
|----------|------------|------|
| `project_id` | `projectId` | `int` |
| `project_name` | `projectName` | `String` |
| `project_description` | `projectDescription` | `String` |
| `technologies_used` | `technologiesUsed` | `List<String>` |
| `is_ongoing` | `isOngoing` | `bool` |
| `start_date` | `startDate` | `String` |
| `end_date` | `endDate` | `String?` |
| `project_url` | `projectUrl` | `String?` |
| `github_url` | `githubUrl` | `String?` |

**Flutter provider** — `projectProvider` (`provider/profile_provider.dart`)
- `ProjectNotifier.create(projectName, projectDescription, technologiesUsed, isOngoing, startDate, endDate?, projectUrl?, githubUrl?)` → `String?` error
- `ProjectNotifier.edit(id, ...)` → `String?` error
- `ProjectNotifier.delete(id)` → `String?` error

---

### 2.9 Resumes

#### List
`GET /auth/profile/resumes/`
> Response: `response.data.data` (array) or `response.data` (array)

#### Upload
`POST /auth/profile/resumes/`  (multipart/form-data)

**Request**
```
resume_file   File    required
display_name  String? optional
```

#### Delete
`DELETE /auth/profile/resumes/`

**Request body**
```
slot  int  required
```

#### Set as Primary
`PATCH /auth/profile/resumes/?resume_id={id}`

**Request body**
```
set_as_primary  bool  true
```

#### Update Title
`PATCH /auth/profile/resumes/`

**Request body**
```
resume_id     int     required
display_name  String  required
```

#### Download
`GET /jobs/download-resume/{slot}/`
> Returns binary file (responseType: blob)

**Response fields**
```
id                  int
user_id             int
email               String
resume_file         String  (URL)
original_filename   String
display_name        String
index               int
slot                int
is_profile_resume   bool
is_primary          bool
uploaded_at         String
```

---

### 2.10 Saved Jobs

#### List
`GET /auth/profile/saved-jobs/`

**Response**
```
success  bool
data     List<SavedJobResponse>
```

#### Toggle Save/Unsave
`POST /auth/profile/saved-jobs/toggle/`

**Request**
```
job_id  int  required
```

**Response**
```
success   bool
message   String
is_saved  bool
```

---

### 2.11 External Saved Jobs (jobs from other platforms)

#### List
`GET /auth/profile/external-saved-jobs/`

#### Save
`POST /auth/profile/external-saved-jobs/`

**Request**
```
job_title          String  required
company_name       String  required
original_job_url   String  required
job_description    String  required
```

#### Delete
`DELETE /auth/profile/external-saved-jobs/{id}/`

---

## 3. Employer / Company Profile

### 3.1 Get Company Profile
`GET /auth/profile/company/`

> Response: `response.data.data ?? response.data`
> Also includes `choices` key with dropdown options for `industry`, `company_type`, `company_size`

### 3.2 Update Company Profile
`PATCH /auth/profile/company/`

**Request (JSON)**
```
company_name             String?
industry                 String?
company_type             String?
company_url              String?   (note: frontend field is website_url → maps to company_url)
founded_year             String?
company_size             String?
company_description      String?
country                  String?
city                     String?
state                    String?
zipcode                  String?
headquarters_location    String?
social_linkedin          String?
social_facebook          String?
social_twitter           String?
social_others            List<{platform, url}>?
mission                  String?
benefits                 String?
applicant_instructions   String?
major_achievements       String?
memberships              String?
owner_contact_name       String?
owner_contact_address    String?
owner_contact_email      String?
owner_contact_phone      String?
owner_contact_is_public  bool?
hr_contact_name          String?
hr_contact_address       String?
hr_contact_email         String?
hr_contact_phone         String?
hr_contact_is_public     bool?
billing_name             String?
billing_email            String?
billing_phone            String?
billing_company_name     String?
billing_address          String?
billing_address_line2    String?
billing_city             String?
billing_state            String?
billing_zip              String?
billing_country          String?
```

**Request (multipart/form-data)** — when uploading images
- Same fields above as strings, plus:
```
company_logo         File?
company_cover_image  File?
```
- Arrays (`social_others`) must be JSON-encoded strings in multipart

### 3.3 Get Company Profile by ID or Slug
`GET /auth/profile/company/{id_or_slug}/`

---

## 4. Jobs — Public

### 4.1 Get Job Detail
`GET /jobs/posts/{id_or_slug}/`

> Response: `response.data.data ?? response.data`

**Response fields**
```
id                        int
job_title                 String
job_description           String
company_name              String
job_type                  String
contract_type             String?
category                  String
category_name             String?
location                  String
city                      String
country                   String
experience_min            int
experience_max            int
experience_level          String?
education_level           String
education_fields          List<String>?
gender                    String?
special_instructions      String?
salary_min                String
salary_max                String
salary_currency           String
salary_range              String?
required_skills           List<String>
number_of_positions       int
application_deadline      String
posted_date               String
total_applications        int
is_active                 bool
days_until_deadline       int
application_method        String
is_external_application   bool
accepts_internal_applications bool
external_application_url  String?
key_responsibilities      List<String>?
benefits                  List<String>?
requirements              List<String>?
company_logo              String?
screening_questions       List<ScreeningQuestion>?
is_applied                bool?
is_withdrawn              bool?
application_id            int?
company_id                int?
job_slug                  String?
company_slug              String?
```

### 4.2 List/Search Jobs
`GET /jobs/posts/`

**Query params**
```
page          int?
page_size     int?
search        String?
category      String?
company_id    int?
```

### 4.3 Job Categories
`GET /jobs/categories/`

> Response: `response.data.data.predefined` → `response.data.data.categories` → `response.data.categories` → `response.data`

**Each category**
```
id                int
name              String
slug              String
is_predefined     bool?
available_positions int?
```

### 4.4 Job Key Insights
`GET /jobs/posts/{jobId}/key-insights/`

> Response: `response.data.data ?? response.data`

### 4.5 Screening Questions for Job
`GET /jobs/posts/{jobId}/screening-questions/`

**Each question**
```
id                       int?
question_text            String
question_type            "text" | "yes_no" | "multiple_choice" | "checkbox"
is_required              bool
multiple_choice_options  List<String>?
order                    int
```

---

## 5. Job Applications (Job Seeker)

### 5.1 Apply for a Job
`POST /jobs/applications/apply/`  (multipart/form-data)

**Request**
```
job              String   required  (job ID as string)
resume_id        String?  (resume ID if using saved resume)
resume_file      File?    (file if uploading new resume)
cover_letter     String?
cover_letter_file File?
```

### 5.2 My Applications
`GET /jobs/applications/my-applications/`

**Query params**
```
sort_by  String  default: "-applied_date"
status   String?
```

**Response**
```
success  bool
data     List<JobApplication>
meta     { total_applications, submitted, under_review, shortlisted, rejected, accepted }
pagination { total_count, page, page_size, total_pages }
```

**JobApplication fields**
```
id                  int
job_title           String
company_name        String
company_logo        String?
contract_type       String
applied_date        String
application_status  String
location            String?
city                String?
country             String?
experience_level    String?
salary_range        String?
ats_match_score     double?
is_boosted          bool?
job_slug            String?
company_slug        String?
```

### 5.3 Application Detail
`GET /jobs/applications/{applicationId}/`

**Response**: `{ success, data: ApplicationDetails }`

### 5.4 Check Application Status
`GET /jobs/applications/check/?job_id={jobIdOrSlug}`

**Response**
```
success             bool
data:
  job_id            int
  job_slug          String?
  is_applied        bool
  application_id    int?
  application_status String?
  applied_date      String?
```

### 5.5 Withdraw Application
`DELETE /jobs/applications/{applicationId}/`

### 5.6 Boost Application
`POST /jobs/applications/{applicationId}/boost/`

### 5.7 Submit Screening Answers
`POST /jobs/applications/{applicationId}/screening-answers/submit/`

**Request**
```
answers: List<{
  question           int
  answer_text        String?
  answer_boolean     bool?
  answer_choice      String?
  answer_choices     List<String>?
}>
```

---

## 6. Employer — Job Posts

### 6.1 Create Job Post
`POST /jobs/posts/`

> Response: `response.data.data`

**Request**
```
job_title                 String          required
job_description           String          required
company_name              String          required
contract_type             String          required
category                  String          required
location                  String          required
education_level           String          required
salary_min                String          required
salary_max                String          required
experience_min            int             required
experience_max            int             required
required_skills           List<String>    required
application_deadline      String          required  (YYYY-MM-DD)
city                      String?
country                   String?
experience_level          String?
salary_currency           String?
number_of_positions       int?
status                    String?         ("active", "draft", "closed")
application_method        String?
external_application_url  String?
gender                    String?
special_instructions      String?
education_fields          List<String>?
```

### 6.2 Get Employer's Jobs
`GET /jobs/employer/posts`

**Query params**
```
page       int?
page_size  int?
search     String?
status     String?
category   String?
from_date  String?
to_date    String?
```

### 6.3 Update Job Post
`PATCH /jobs/posts/{id}/`

Same fields as Create, all optional. Response: `response.data.data`

### 6.4 Delete Job Post
`DELETE /jobs/employer/posts/{id}/`

### 6.5 Boost Job
`POST /jobs/posts/{jobId}/boost/`

### 6.6 Save Screening Questions
`POST /jobs/posts/{job_id}/screening-questions/`

Send one question at a time:
```
question_text             String                                           required
question_type             "text"|"yes_no"|"multiple_choice"|"checkbox"   required
is_required               bool                                            required
order                     int                                             required
multiple_choice_options   List<String>?
```

---

## 7. Employer — Applicants

### 7.1 All Applicants (across all jobs)
`GET /jobs/employer/all-applicants/`

**Query params**
```
page               int?
page_size          int?
search             String?
status             String?
job_category       String?
job_type           String?
has_evaluation     bool?
min_avg_evaluation double?
min_cultural_fit   double?
min_professionalism double?
```

### 7.2 Applicants for Specific Job
`GET /jobs/posts/{jobId}/applications/`

Same query params as above.

### 7.3 Update Application Status
`PATCH /jobs/applications/{id}/`

**Request**
```
application_status  String  required  (e.g. "under_review", "shortlisted", "interview_scheduled", "rejected", "accepted")
```

### 7.4 Application Detail
`GET /jobs/applications/{applicationId}/`

### 7.5 Top Candidates (AI)
`POST /ai/jobs/top-candidates/`

**Request**
```
job_id            int     required
search            String?
status            String?
experience_level  String?
page              int?
page_size         int?
```

### 7.6 Jobseeker Public Profile (viewed by employer)
`GET /auth/profile/jobseeker/{userId}/`

---

## 8. Employer — Interviews

### 8.1 Scheduled Interviews
`GET /jobs/employer/interview-scheduled-candidates/`

**Query params**
```
page          int?
page_size     int?
search        String?
status        String?
job_category  String?
job_type      String?
```

### 8.2 Interview Detail
`GET /jobs/interviews/{interviewId}/`

> Response: `response.data.data`

**Key fields**
```
id                  int
application         int
interview_title     String
interview_description String
scheduled_date      String  (ISO datetime)
end_datetime        String?
timezone            String
duration_minutes    int
meeting_platform    String
meeting_link        String?
meeting_id          String?
meeting_passcode    String?
location            String?
attendees_emails    List<String>
status              String?
applicant_response  String?
ics_file_url        String?
```

---

## 9. Companies

### 9.1 Browse Companies
`GET /auth/companies/`

**Query params**
```
search     String?
page       int?
page_size  int?
```

### 9.2 Company by ID or Slug
`GET /auth/profile/company/{id_or_slug}/`

> Response: `response.data.data ?? response.data`

**Key field mapping** (API may return either name):
```
API field           → Flutter field
company_id / user_id  → companyId
display_name          → companyName (fallback)
founded_year          → foundedYear
company_url           → websiteUrl
headquarters_location → headquartersLocation
```

### 9.3 Saved Companies

#### List
`GET /auth/profile/saved-companies/`

#### Toggle Save
`POST /auth/profile/saved-companies/toggle/`

**Request**
```
company_id  int  required
```

### 9.4 Follow / Unfollow Company

#### Follow
`POST /auth/companies/{companySlug}/follow/`

#### Unfollow
`DELETE /auth/companies/{companySlug}/follow/`

#### Following List
`GET /auth/profile/following/companies/?page=1&page_size=20`

#### Company Followers
`GET /auth/companies/{companyUserId}/followers/?page=1&page_size=20`

---

## 10. Notifications

### 10.1 Get Notifications
`GET /jobs/notifications/`

**Query params**
```
page      int    default: 1
page_size int    default: 20
ordering  String default: "-created_at"
is_read   bool?
type      String?
```

### 10.2 Mark as Read
`PATCH /jobs/notifications/{id}/`

**Request**
```
is_read  bool  true
```

### 10.3 Mark All as Read
`POST /jobs/notifications/mark-all-read/`

### 10.4 Delete One
`DELETE /jobs/notifications/{id}/`

### 10.5 Delete All
`DELETE /jobs/notifications/delete-all/`

### 10.6 Preferences
`GET /jobs/notifications/preferences/`
`POST /jobs/notifications/preferences/`  (update with partial fields)

---

## 11. Messages

### 11.1 Unread Count
`GET /jobs/messages/unread-count/`

### 11.2 Conversations
`GET /jobs/messages/conversations/?page=1&page_size=50`

**Response**: paginated `Conversation` list

### 11.3 Chat History
`GET /jobs/messages/history/{otherUserId}/?page=1&page_size=200`

**Response**: paginated `ChatMessage` list

---

## 12. Payment & Subscriptions

### 12.1 Subscription Plans
`GET /payment/subscription/plans/?user_type=job_seeker` (or `employer`)

> Note: frontend sends `"job_seeker"` not `"jobseeker"`

**Each plan**
```
id                   int
tier                 String
tier_display         String
description          String
base_price           String
discount_percentage  double
final_price          double
currency             String?
billing_cycle        String?
duration_days        int?
ai_credits           int?
total_ai_credits     int?
features             List<String>
is_popular           bool?
```

### 12.2 Per-Job Plans
`GET /payment/subscription/per-job-plans/`

### 12.3 Initiate Payment
`POST /payment/subscription/initiate/`

**Request**
```
plan_id  int  required
```

**Response**
```
success          bool
message          String
gateway_url      String?
transaction_id   String?
requires_payment bool?
```

### 12.4 Per-Job Purchase
`POST /payment/subscription/per-job/purchase/`

**Request**
```
plan_id  int  required
job_id   int  required
```

### 12.5 Current Subscription
`GET /payment/subscription/current/`

### 12.6 Payment History
`GET /payment/history/`

### 12.7 Subscription History
`GET /payment/subscription/history/`

### 12.8 Cancel Subscription
`POST /payment/subscription/cancel/`

**Request**
```
reason  String  (can be empty string)
```

---

## 13. Reports

### 13.1 Report a Job Post
`POST /auth/reports/job-post/`

**Request**
```
job_id       int     required
reason       String  required  ("spam"|"scam"|"inappropriate"|"duplicate"|"incorrect_info"|"discriminatory"|"harassment"|"copyright"|"other")
description  String  required
```

### 13.2 Report Employer Profile
`POST /auth/reports/employer-profile/`

**Request**
```
employer_id  int     required
reason       String  required  (same enum as above)
description  String  required
```

---

## 14. AI Features

### 14.1 Generate Job Description
`POST /ai/job-generator/generate/`

**Request**
```
job_title           String  required
company_name        String  required
category            String?
company_description String?
education_level     String?
experience_range    String?
experience_level    String?
salary_range        String?
contract_type       String?
required_skills     String?
preferred_skills    String?
```

### 14.2 Top Candidates Analysis
`POST /ai/jobs/top-candidates/` → see §7.5

### 14.3 Bulk Hiring Automation
`POST /ai/jobs/bulk-hiring/`

**Request**
```
job_id  int | String  required
```

---

## 15. Response Unwrapping Cheat Sheet

Most endpoints wrap data — check these patterns in order:

| Pattern | Endpoints |
|---------|-----------|
| `response.data.data` (object) | profile, company profile, job detail, interview detail |
| `response.data.data` (array) | education, work-experience, skills |
| `response.data.data.certifications` | certifications list |
| `response.data.data.projects` | projects list |
| `response.data` (direct array) | fallback for all list endpoints |
| `response.data` (direct object) | auth endpoints |

---

## 16. Common Enum Values

**application_status**
`submitted` | `under_review` | `shortlisted` | `interview_scheduled` | `rejected` | `accepted` | `withdrawn`

**employment_type**
`Full-time` | `Part-time` | `Contract` | `Freelance` | `Internship`

**contract_type** (job posts)
`Full-time` | `Part-time` | `Contract` | `Internship` | `Freelance` | `Temporary`

**proficiency_level**
`Beginner` | `Intermediate` | `Advanced` | `Expert`

**user_type** (API)
`job_seeker` | `employer` | `admin`

**role** (user object)
`jobseeker` | `employer` | `admin`
