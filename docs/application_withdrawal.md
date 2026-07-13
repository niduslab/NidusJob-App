# Application Withdrawal Functionality Analysis

This document details the implementation of the application withdrawal feature for job seekers across the **NidusJob Mobile App** and **NidusJob Web Frontend**. It outlines the API endpoints used, the specific UI files handling this flow, and the status stages during which a user is allowed to withdraw.

---

## 1. Allowed Stages for Withdrawal Comparison

While both clients use the same backend `DELETE` API to withdraw an application, they apply different constraints on when a user is allowed to trigger the action:

| Application Status | Web (AppliedJobs Page) | Web (Dashboard Table) | Mobile App (Applied Jobs) |
| :--- | :---: | :---: | :---: |
| **`submitted`** | ✅ Yes | ✅ Yes | ✅ Yes |
| **`under_review`** | ✅ Yes | ✅ Yes | ✅ Yes |
| **`shortlisted`** | ✅ Yes | ✅ Yes | ✅ Yes |
| **`interview_scheduled`** | ❌ No | ✅ Yes | ✅ Yes |
| **`accepted`** | ❌ No | ❌ No | ❌ No |
| **`rejected`** | ❌ No | ❌ No | ❌ No |
| **`withdrawn`** (Terminal) | ❌ No | ❌ No | ❌ No |

---

## 2. Web Application Implementation Details (`job_web`)

* **Service Layer**: 
  * File: [applications.ts](file:///D:/Shahriar/git/job/job_web/nidus-job-frontend/src/services/jobseeker/applications.ts)
  * Method: `withdrawApplication`
  ```typescript
  export const withdrawApplication = async (
    applicationId: number | string,
  ): Promise<{ success: boolean; message: string }> => {
    const response = await api.delete(`/jobs/applications/${applicationId}/`);
    return response.data;
  };
  ```

* **Main Applied Jobs Page**: 
  * File: [AppliedJobs.tsx](file:///D:/Shahriar/git/job/job_web/nidus-job-frontend/src/pages/Dashboard/JobSeeker/AppliedJobs/AppliedJobs.tsx)
  * Guard condition:
  ```typescript
  const canWithdraw = ["submitted", "under_review", "shortlisted"].includes(
    app.application_status,
  );
  ```

* **Dashboard Latest Applications Table**: 
  * File: [LatestApplicationsTable.tsx](file:///D:/Shahriar/git/job/job_web/nidus-job-frontend/src/pages/Dashboard/JobSeeker/JobSeekerDashboard/LatestApplicationsTable.tsx)
  * Guard condition:
  ```typescript
  {["withdrawn", "rejected", "accepted"].includes(
    job.application_status,
  ) ? (
    <Box w="28px" />
  ) : (
    // Render Withdraw Menu Item...
  )}
  ```

---

## 3. Mobile Application Implementation Details (`job_app`)

* **Endpoints Registration**: 
  * File: [endpoints.dart](file:///D:/Shahriar/git/job/job_app/NidusJob-App/nidusjobapp/lib/src/features/applications/repository/endpoints.dart)
  ```dart
  static String withdrawApplication(String id) => '/jobs/applications/$id/';
  ```

* **Repository Layer**: 
  * File: [applications_repository.dart](file:///D:/Shahriar/git/job/job_app/NidusJob-App/nidusjobapp/lib/src/features/applications/repository/applications_repository.dart)
  * Method: `withdrawApplication`
  ```dart
  FutureEither<String> withdrawApplication(String applicationId) async {
    // Performs DELETE request using dio and returns success message or error
  }
  ```

* **UI & View Layer**: 
  * File: [applied_jobs_view.dart](file:///D:/Shahriar/git/job/job_app/NidusJob-App/nidusjobapp/lib/src/features/applications/view/applied_jobs_view.dart)
  * Guard condition:
  ```dart
  final withdrawable =
      item.status == 'submitted' ||
      item.status == 'under_review' ||
      item.status == 'shortlisted' ||
      item.status == 'silver_candidate' ||
      item.status == 'interview_scheduled';
  ```
  * Confirm Dialog: Triggers `_WithdrawConfirmSheet` which calls `repo.withdrawApplication(app.id)`.
