# Visa Assist — AI-Powered EU Visa Consultancy & Application Management System

**Department of Software Engineering, University of Gujrat (FYP 2026)**
- **Team Members:** Ammara Asghar (`23011598-011`), Laiba Azam (`23011598-023`), Syeda Muskan Haider (`23011598-042`)
- **Supervisor:** Mr. Adeel Shahzad

---

## Project Directory Structure

```text
visa_assist/
├── .vscode/                   # Shared VS Code debug & formatting setup
├── visa_assist.code-workspace # Open this file in VS Code for full workspace
├── mobile/                    # Complete Flutter & Dart Frontend (Maroon & White theme)
├── backend/                   # Node.js + Express + Prisma + PostgreSQL + Socket.IO API
└── ai_service/                # Python 3.11 + FastAPI + OCR + LLM + 15-Min Apostille Monitor
```

---

## Implemented Frontend Features (`mobile/`)

- **Maroon & White Theme + Custom Logo:** Custom extracted Visa Assist logo (`mobile/assets/images/visa_assist_logo.png`) and clean Material 3 Maroon & White UI.
- **Role-Based Auth & Email Invite Activation:**
  - Consultants create client profiles, select Visa Category (`Study`, `Visit`, `Family Reunion`, `Work`) and EU Country, assign multiple consultants, and dispatch an activation email link + OTP.
  - Clients activate via link/OTP, set their password, and log in directly to their case.
- **7-Stage Visa Workflow Tracking:**
  1. File Checking
  2. Notary Public Stamp
  3. MOFA General Attestation
  4. Apostille Attestation (**with 15-Minute AI Appointment Slot Auto-Monitor & Instant Alert**)
  5. Translation
  6. File Preparation
  7. Completion
- **Document Checklist & AI Verification (Human-in-the-Loop):**
  - Birth Certificate, Nikkah Nama, FRC, ID Card (CNIC), Passport + Supporting Documents, with Version History (`v1`, `v2`, ...) and Document Voice Comments.
  - AI checks spelling mistakes, date of birth consistency, expiry warnings, and cross-file mismatches.
  - Consultants can **review, edit remarks, approve, or request corrections** before publishing feedback to the client.
- **Real-Time Client–Consultant Communication:**
  - English & Urdu (`اردو`) messaging with RTL support, Voice Note recording/playback, File/Document attachments, Read receipts, and real-time in-app mobile notifications.
- **Shared In-App AI Visa Chatbot:**
  - Consistent general visa guidance for all clients (with Urdu/English support), follow-up clarifications, and automatic/1-tap consultant handoff notification for critical or case-specific queries.

---

## Running Locally

### 1. Flutter Mobile Frontend
```bash
cd mobile
flutter pub get
flutter run -d chrome    # or -d windows / Android emulator
```

### 2. Backend API (Node.js + Express + Prisma + PostgreSQL)
```bash
cd backend
cp .env.example .env
npm install
npx prisma generate
npx prisma migrate dev
npm run dev
```

### 3. AI Verification & Apostille Monitor Service (Python + FastAPI)
```bash
cd ai_service
pip install -r requirements.txt
uvicorn main:app --reload --port 8000
```

---

## Pushing to GitHub for Your Team

```bash
git branch -M main
git remote add origin https://github.com/<YOUR_USERNAME>/visa-assist.git
git push -u origin main
```
