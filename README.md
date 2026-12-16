# TutorMatch — Full-stack senior project implementation

A responsive English tutoring marketplace. Includes all ten Week 04 features implemented in code. **You must set up Supabase and test it before calling them completed/deployed.** No payments or built-in video meetings.

## What it includes
1. Student/tutor email registration (`Supabase Auth`, email verification configurable)
2. Login, logout, password update
3. Tutor profile editing (name, bio, experience, subjects, hourly rate)
4. Tutor directory with live text search
5. Tutor time-slot creation and deletion
6. Student lesson requests for slots
7. Tutor accepts/declines requests
8. Booking status: pending, confirmed, declined, completed
9. 1–5 star reviews after completed lessons
10. Account profile edits
11. Tutor profile photo (JPEG, PNG, or WebP, up to 2 MB) in the `tutor-avatars` bucket

## Install (Windows, beginner-friendly)
1. Extract the ZIP. Open its **TutorMatch-Full** folder in Cursor or VS Code.
2. Create a free Supabase project at https://supabase.com/ .
3. Open Supabase **SQL Editor** → **New query**. Paste the complete contents of `schema.sql` and run it **once** in your new project. Read errors; don't silently skip them.
4. For tutor profile photos, review `sr-02-tutor-profile-photo.sql` and run that script yourself in the SQL Editor. It stores `profiles.avatar_path` and adds Storage policies for the existing `tutor-avatars` bucket. Do not put a service-role key in the browser.
5. Open **Project Settings** → **API Keys** (UI labels may vary). Copy the Project URL and **publishable key** (or legacy `anon` key) into `config.js`. **NEVER use a secret/service_role key in the browser.**
6. Supabase **Authentication** → **URL Configuration**: set Site URL to `http://localhost:5500` (or your actual local server address) and add your server URL to allowed redirect URLs. If email confirmation is enabled, follow the confirmation email before logging in. Supabase's email sending limits may restrict test signups.
7. Open the folder in VS Code, install the "Live Server" extension (if necessary), right-click `index.html` → **Open with Live Server**. Alternatively in the folder run `python -m http.server 5500` and visit http://localhost:5500 . Opening via file:// is not recommended for ES modules.
8. Register **two different accounts** using different browser sessions/emails: one tutor and one student. Verify the email addresses if prompted. Log in as tutor, edit profile, upload a JPEG, PNG, or WebP photo under 2 MB, then refresh and confirm the photo is still there. Add a future slot. Log in as student, search for that tutor, confirm the photo appears in the directory and on the tutor page, and confirm the student dashboard has no photo upload. Request the slot. As tutor, accept it. Once the class time has passed, mark it completed; as student, leave a review.

## Important limitations and safety
- This project relies on a **real Supabase project**, an Internet connection, and credentials you supply. It has not been verified against your live database.
- Basic demo-grade implementation, not production-ready: no password reset email flow, spam/rate-limit UX, privacy policy, age verification, or payment system. Use only test accounts/data until you have done security and accessibility testing.
- Hours are displayed in each user's device time zone. Times cannot be changed after booking; no rescheduling feature.
- Bookings reserve time while pending or confirmed. Declined bookings allow the slot to be requested again.
- A slot marked completed remains reserved. Reviews are available only after the tutor marks a past confirmed lesson completed.
- Tutor profile details, profile photos, and reviews are publicly visible. Do not put private contact details in profiles or reviews.
- Student identities appear to tutors as account IDs in the current UI, not full names. This avoids adding public student-directory access.
- `schema.sql` is for a **fresh Supabase project** and isn't idempotent. Do not run it repeatedly.

## W05 prototype video idea
Show the home page, tutor search, creating an account, editing a tutor profile, and adding a slot. Explain that the design demonstrates the main technology and remaining work is testing/refining the implementation.

## Technology
HTML5, CSS3, JavaScript (ES modules), Supabase JS v2 and PostgreSQL with row-level security.
