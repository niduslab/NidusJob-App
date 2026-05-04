# Manual Testing Guide — NidusJob Authentication

## Prerequisites
- Flutter app running on a device/emulator with internet access
- Access to a test email inbox (to receive OTP codes)
- Backend API: `https://backend.nidusjob.com/api/v1`

---

## Test 1: Job Seeker Registration

**Steps:**
1. Launch the app → Land on **Login** screen
2. Tap **"Don't have an account? Sign up"**
3. On the **Create Account** screen, tap **"Job Seeker"** (should be selected by default)
4. Fill in:
   - Full Name: `Test User`
   - Email: `testjobseeker@yourdomain.com`
   - Phone: `+8801234567890` (optional)
   - Password: `TestPass123#`
   - Confirm Password: `TestPass123#`
5. Tap **"Create Account"**

**Expected Result:**
- App navigates to the **OTP Verification** screen
- SnackBar or screen text shows email address
- Email inbox receives a 6-digit OTP (valid for 2 minutes)

---

## Test 2: OTP Verification (Registration)

**Steps (continue from Test 1):**
1. On the OTP screen, enter the 6-digit code from the email
2. Tap **"Verify"**

**Expected Result:**
- SnackBar: "Email verified! Please log in."
- App navigates back to **Login** screen

**Error Cases:**
- Enter wrong OTP → SnackBar shows "Invalid OTP. Please try again."
- Enter OTP after 2 minutes → Error about expired OTP

---

## Test 3: Employer Registration

**Steps:**
1. Go to signup screen
2. Tap **"Employer"** toggle
3. Fill in:
   - Company Name: `Test Company Ltd`
   - Email: `testemployer@yourdomain.com`
   - Password: `TestPass123#`
   - Confirm Password: `TestPass123#`
4. Tap **"Create Account"**

**Expected Result:** Same as Test 1/2 but for employer account.

---

## Test 4: Login — Happy Path

**Steps:**
1. On the Login screen, enter verified credentials:
   - Email: `testjobseeker@yourdomain.com`
   - Password: `TestPass123#`
2. Tap **"Login"**

**Expected Result:**
- Brief loading indicator on the button
- App navigates to the **Feed** screen (home)
- Feed screen shows "Welcome, Test User!" with the email

---

## Test 5: Login — Wrong Password

**Steps:**
1. Enter correct email, wrong password
2. Tap **"Login"**

**Expected Result:**
- SnackBar shows an error like "No active account found with the given credentials" or similar API error
- App stays on the Login screen

---

## Test 6: Login — Unverified Email

**Steps:**
1. Register a new account but skip OTP verification
2. Try to log in immediately

**Expected Result:**
- SnackBar: "Please verify your email first."
- App navigates to the **OTP Verification** screen automatically (pre-filled with the email)

---

## Test 7: Forgot Password Flow

**Steps:**
1. On the Login screen, tap **"Forgot Password?"**
2. Enter a registered email address
3. Tap **"Send OTP"**

**Expected Result:**
- Email receives a password-reset OTP
- App navigates to the **OTP Verification** screen

**Steps (continue — OTP for password reset):**
4. Enter the 6-digit OTP
5. Tap **"Verify"**

**Expected Result:**
- App navigates to the **Set New Password** screen

**Steps (continue — set new password):**
6. Enter a new password (must meet requirements: 8+ chars, special character)
7. Enter the same password in "Confirm Password"
8. Tap **"Reset Password"**

**Expected Result:**
- SnackBar: "Password reset successfully! Please log in."
- App navigates to Login screen
- Login with the new password works

---

## Test 8: Password Mismatch on Signup

**Steps:**
1. On signup, enter Password: `TestPass123#` and Confirm Password: `Different123#`
2. Tap **"Create Account"**

**Expected Result:**
- SnackBar: "Passwords do not match"
- No API call made

---

## Test 9: Empty Field Validation

**Steps:**
1. On Login screen, leave email empty, tap **"Login"**

**Expected Result:**
- SnackBar: "Please fill in all fields"

**Same for:**
- Signup with missing required fields
- OTP screen with fewer than 6 digits
- Forgot Password with empty email
- Reset Password with empty fields

---

## Test 10: Session Persistence

**Steps:**
1. Log in successfully
2. Kill the app completely
3. Reopen the app

**Expected Result:**
- App navigates directly to the **Feed** screen (skips Login)
- Cookies and user data are restored from persistent storage

---

## Test 11: Logout

**Steps:**
1. While logged in on the Feed screen, tap the **logout icon** (top-right)

**Expected Result:**
- App navigates to the **Login** screen
- Killing and reopening the app also lands on Login (session cleared)

---

## Test 12: Auth Route Guard

**Steps:**
1. While logged out, try accessing the Feed screen directly (e.g., via deep link to `/`)

**Expected Result:**
- GoRouter redirect sends user to `/login`

**Steps:**
2. While logged in, try accessing `/login` or `/signup`

**Expected Result:**
- GoRouter redirect sends user to `/` (Feed screen)

---

## Known Limitations / Pending Backend Work

- **Token Refresh**: The `/auth/login/token/refresh/` endpoint is called with the refresh token extracted from the cookie jar. If the backend still requires the token in the body AND it's set as HttpOnly, mobile works fine since the app reads cookies directly via Dio. But if the server rejects this, token refresh is blocked.
- **Logout**: Same situation — the refresh token is sent in the body. If the backend updates to read from the cookie header instead, the body field can be removed from `AuthRepository.logout()`.
- **OTP Resend**: No resend-OTP endpoint is documented. If OTP expires, the user must restart the registration or forgot-password flow.
- **Reset Token in OTP Response**: The `reset_token` field location in the OTP verification response for `password_reset` purpose is assumed to be at `data.data.reset_token` or `data.reset_token`. Confirm with backend and update `OtpView._submit()` if the path differs.
