# TutorMatch – Online English Tutoring Marketplace

## Project Overview

TutorMatch is a responsive web application designed to connect Burmese students with English tutors. Students can search for tutors, view profiles and availability, request lessons, and leave reviews. Tutors can manage their profiles, availability, and lesson requests.

This application was developed as an individual senior project for CSE 499 at BYU-Idaho.

## Live Website

[Visit TutorMatch](https://sumerrill.github.io/online-english-tutoring/)

## Features

- Student and tutor registration
- User authentication and account management
- Tutor profile creation and editing
- Tutor profile photo upload and replacement
- Tutor search and maximum hourly rate filtering
- Tutor availability management
- Lesson requests
- Accept and decline lesson requests
- Booking status and history
- Student ratings and reviews

## Technologies Used

- HTML5
- CSS3
- JavaScript
- Supabase Authentication
- PostgreSQL
- Supabase Storage
- Row-Level Security (RLS)
- GitHub
- Cursor and Grok Build

## Project Structure

| File | Description |
|---|---|
| index.html | Main website structure |
| styles.css | Website styling and responsive design |
| app.js | Application logic and functionality |
| config.js | Supabase connection configuration |
| schema.sql | Database schema and security policies |
| sr-02-tutor-profile-photo.sql | Profile photo storage configuration |

## Running the Project Locally

1. Clone or download this repository.
2. For a new Supabase project, execute schema.sql once in the SQL Editor.
3. Create a public Storage bucket named tutor-avatars with a 2 MB file limit and JPEG, PNG, and WebP support.
4. Execute sr-02-tutor-profile-photo.sql.
5. Configure config.js with the Supabase project URL and publishable key.
6. Configure Supabase Authentication URLs for your local or deployed website.
7. Open index.html using Live Server.

Never use a secret or service-role key in frontend code. Do not run schema.sql again on an existing configured database.

## Testing

The application was manually tested using student and tutor accounts connected to Supabase. All ten requirements from the final Software Requirements Specification were implemented and their core functional behavior was tested successfully. Additional API-level security testing is needed before production use.

## Future Improvements

- Online payment integration
- Built-in video calling
- Lesson rescheduling
- Password recovery
- Enhanced privacy, accessibility, and security testing

## Developer

Su Shin

CSE 499 – Senior Project

BYU-Idaho | Fall 2026
