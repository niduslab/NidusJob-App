# NidusJob API Documentation

## Base URL
```
https://backend.nidusjob.com/api/v1
```

## Authentication Endpoints

### 1. User Registration

**Endpoint:** `POST /auth/register/`

**Description:** Register a new user account (employer or job seeker)

**Request Body:**
```json
{
  "email": "user@example.com",
  "password": "SecurePass123#",
  "password_confirm": "SecurePass123#",
  "user_type": "employer|job_seeker",
  "company_name": "Company Name", // Required for employers
  "phone_number": "+8801234567890",
  "full_name": "Full Name" // Required for job seekers
}
```

**Success Response (200 OK):**
```json
{
  "success": true,
  "message": "Registration successful! OTP has been sent to your email.",
  "email": "user@example.com",
  "user_id": 387,
  "user_slug": "user-slug",
  "note": "OTP will expire in 2 minutes. Please verify your email to login."
}
```

**Error Response (400 Bad Request):**
```json
{
  "type": "https://api.nidusjob.com/errors/validation-error",
  "title": "Validation Failed",
  "status": 400,
  "detail": "{'email': [ErrorDetail(string='User with this email already exists.', code='unique')]}",
  "errors": {
    "email": ["User with this email already exists."]
  }
}
```

### 2. OTP Verification

**Endpoint:** `POST /auth/verify-otp/`

**Description:** Verify OTP for email verification (registration or password reset)

**Request Body:**
```json
{
  "email": "user@example.com",
  "otp": "123456",
  "purpose": "registration|password_reset"
}
```

**Success Response (200 OK):**
```json
{
  "success": true,
  "message": "Email verified successfully! You can now login.",
  "data": {
    "user_id": 387,
    "user_slug": "user-slug",
    "email": "user@example.com",
    "purpose": "registration"
  }
}
```

**Error Response (400 Bad Request):**
```json
{
  "type": "https://api.nidusjob.com/errors/validation-error",
  "title": "Validation Error",
  "status": 400,
  "detail": "Invalid OTP. Please try again.",
  "_legacy": {
    "error": true,
    "message": "Invalid OTP. Please try again."
  }
}
```

### 3. User Login

**Endpoint:** `POST /auth/login/`

**Description:** Authenticate user and return access tokens via HTTP-only cookies

**Request Body:**
```json
{
  "email": "user@example.com",
  "password": "SecurePass123#"
}
```

**Success Response (200 OK):**

**Response Headers:**
```http
Set-Cookie: nidus_access=<access_token>; Domain=.nidusjob.com; expires=<expires>; HttpOnly; Max-Age=86400; Path=/; SameSite=Lax; Secure
Set-Cookie: nidus_refresh=<refresh_token>; Domain=.nidusjob.com; expires=<expires>; HttpOnly; Max-Age=604800; Path=/; SameSite=Lax; Secure
```

**Response Body:**
```json
{
  "token_type": "Bearer",
  "user": {
    "id": 387,
    "slug": "user-slug",
    "email": "user@example.com",
    "user_type": "employer|job_seeker",
    "display_name": "Display Name",
    "full_name": null,
    "company_name": "Company Name",
    "phone_number": "+8801234567890",
    "is_active": true,
    "is_email_verified": true,
    "referral_enabled": false,
    "referral_code": null,
    "registration_date": "2026-05-03T18:55:27.398719+00:00"
  }
}
```

**Token Details:**
- **Access Token:** Stored in `nidus_access` cookie, expires in 24 hours (86400 seconds)
- **Refresh Token:** Stored in `nidus_refresh` cookie, expires in 7 days (604800 seconds)
- **Security:** Both tokens are HTTP-only, Secure, and have SameSite=Lax protection
- **Domain:** `.nidusjob.com` (wildcard subdomain)

**Error Response (400 Bad Request) - Email Not Verified:**
```json
{
  "type": "https://api.nidusjob.com/errors/validation-error",
  "title": "Validation Failed",
  "status": 400,
  "detail": "Please verify your email before logging in. Check your inbox for the OTP code.",
  "errors": {
    "detail": ["Please verify your email before logging in. Check your inbox for the OTP code."],
    "EMAIL_NOT_VERIFIED": ["False"]
  }
}
```

### 4. Token Refresh

**Endpoint:** `POST /auth/login/token/refresh/`

**Description:** Refresh access token using refresh token

**Headers:**
```http
Cookie: nidus_access=<access_token>; nidus_refresh=<refresh_token>
Content-Type: application/json
```

**Request Body:**
```json
{
  "refresh": "refresh_token_here"
}
```

**Error Response (401 Unauthorized):**
```json
{
  "type": "https://api.nidusjob.com/errors/authentication-error",
  "title": "Authentication Failed",
  "status": 401,
  "detail": "Token is invalid",
  "code": "token_not_valid"
}
```

**Note:** This endpoint requires both the refresh token in the request body and valid cookies for authentication.

### 5. Logout

**Endpoint:** `POST /auth/logout/`

**Description:** Logout user and invalidate refresh token

**Headers:**
```http
Cookie: nidus_access=<access_token>; nidus_refresh=<refresh_token>
Content-Type: application/json
```

**Request Body:**
```json
{
  "refresh": "refresh_token_here"
}
```

**Success Response (200 OK):**

**Response Headers:**
```http
Set-Cookie: nidus_access=""; Domain=.nidusjob.com; expires=Thu, 01 Jan 1970 00:00:00 GMT; Max-Age=0; Path=/
Set-Cookie: nidus_refresh=""; Domain=.nidusjob.com; expires=Thu, 01 Jan 1970 00:00:00 GMT; Max-Age=0; Path=/
```

**Response Body:**
```json
{
  "success": true,
  "message": "Logout successful.",
  "email": "user@example.com",
  "user_id": 387,
  "user_slug": "user-slug",
  "auth_method": "email_password"
}
```

**Note:** The logout endpoint clears both access and refresh cookies by setting them to expire immediately (Jan 1, 1970).

## Password Recovery Endpoints

### 6. Forgot Password

**Endpoint:** `POST /auth/forgot-password/`

**Description:** Request password reset OTP

**Request Body:**
```json
{
  "email": "user@example.com"
}
```

**Success Response (200 OK):**
```json
{
  "success": true,
  "message": "Password reset OTP has been sent to your email.",
  "user_id": 379,
  "user_slug": "user-slug",
  "email": "user@example.com",
  "is_social_user": false,
  "note": "OTP will expire in 2 minutes. Please verify OTP to get reset token."
}
```

### 7. Update Password

**Endpoint:** `POST /auth/update-password/`

**Description:** Update password using three different methods based on user context

---

#### A. Standard Authenticated User (Changing existing password)
**Requirements:** User must be logged in (requires Authorization header with valid access token)

**Request Body:**
```json
{
  "old_password": "SecurePass123#",
  "new_password": "NewSecurePass123",
  "new_password_confirm": "NewSecurePass123"
}
```

**Headers:**
```
Authorization: Bearer <access_token>
Content-Type: application/json
```

---

#### B. Social Auth User (Setting password for first time)
**Requirements:** For users who signed in via Google/Facebook and want to set a local password

**Request Body:**
```json
{
  "new_password": "SecurePass1234",
  "new_password_confirm": "SecurePass1234"
}
```

**Note:** This scenario may require additional context or session data to identify the user.

---

#### C. Forgot Password Flow (Password Reset)
**Requirements:** Reset token obtained after OTP verification

**Request Body:**
```json
{
  "email": "user@example.com",
  "reset_token": "hKf2J_k_v5p1gn5LqgB5WxYNGLuDGr3U0keUxqm7-HVw0_ibvkcDxJKpDHdnLdJ_",
  "new_password": "NewSecurePass123#",
  "new_password_confirm": "NewSecurePass123#"
}
```

**Success Response (200 OK):**
```json
{
  "success": true,
  "message": "Password has been reset successfully. You can now login with your new password.",
  "data": {
    "email": "user@example.com",
    "user_id": 387,
    "user_slug": "user-slug"
  }
}
```

**Error Responses:**

**Invalid Token (400 Bad Request):**
```json
{
  "type": "https://api.nidusjob.com/errors/validation-error",
  "title": "Validation Error",
  "status": 400,
  "detail": "No password reset token found. Please verify OTP first.",
  "_legacy": {
    "error": true,
    "message": "No password reset token found. Please verify OTP first."
  }
}
```

**Authentication Required (401 Unauthorized):**
```json
{
  "type": "https://api.nidusjob.com/errors/authentication-error",
  "title": "Authentication Failed",
  "status": 401,
  "detail": "Given token not valid for any token type",
  "code": "token_not_valid"
}
```

**Missing Required Fields (500 Internal Server Error):**
```json
{
  "type": "https://api.nidusjob.com/errors/internal-server-error",
  "title": "Internal Server Error",
  "status": 500,
  "detail": "'email'",
  "trace_id": "00c2f474-f0a8-4c8b-a4b9-b2ec87cae454"
}
```

## Common Response Patterns

### Success Response Format
- Most successful responses include `success: true` and a descriptive `message`
- User data is returned in a standardized format with consistent field names
- Timestamps use ISO 8601 format

### Error Response Format
The API uses a dual format system:
1. **New Format:** Follows RFC 7807 Problem Details specification
2. **Legacy Format:** Maintained for backward compatibility in `_legacy` field

### Status Codes
- `200 OK`: Successful operation
- `400 Bad Request`: Validation errors, invalid input
- `401 Unauthorized`: Authentication failures, invalid tokens
- `403 Forbidden`: Authorization failures, insufficient permissions
- `404 Not Found`: Resource not found
- `500 Internal Server Error`: Server-side errors

## Validation Rules

### Registration Requirements
- **Email:** Must be unique and valid email format
- **Password:** Minimum requirements (observed: 8+ chars, includes special chars)
- **User Type:** Must be either "employer" or "job_seeker"
- **Employer:** Must provide `company_name`
- **Job Seeker:** Must provide `full_name`
- **Phone Number:** Must be in international format (+country_code)

### OTP
- 6-digit numeric code
- Expires in 2 minutes
- Required for email verification and password reset

## Notes

1. **Token Management:** Authentication uses HTTP-Only, Secure cookies (nidus_access and nidus_refresh) to manage sessions safely.

2. **Email Verification:** Users must verify their email via OTP before they can login.

3. **Password Reset Flow:** Requires two-step process:
   - First: Request OTP via forgot-password
   - Second: Verify OTP to get reset token
   - Third: Use reset token to update password

4. **Rate Limiting:** OTP endpoints likely have rate limiting to prevent abuse.

5. **Error Handling:** Always check both the new format and `_legacy` format for maximum compatibility.



Note:

🚧 Pending Implementation (Blocked by Backend)
Refresh (/auth/login/token/refresh/) & Logout (/auth/logout/): Frontend implementation for these is currently on hold.

Reason: The API expects the refresh token in the JSON body, but it is issued as an HttpOnly cookie (which JavaScript cannot read).

Status: Waiting for the backend to be updated to automatically read the nidus_refresh cookie from the request headers instead of requiring it in the body.