# Worker App | Module 10: Profile and App Shell

SevaNest Worker App, Version 1 | Flow document for the Profile tab and the Main shell navigation. Items marked **(Proposed)** are architecture choices not fixed by the PRD. Phase 2 items are excluded.

## 1. Overview

- **Purpose:** give the worker one place to view and change their own details, and describe how the Main shell connects all modules.
- **Tab:** Profile (fourth tab of the Main shell).
- **Features reused:** Work Profile (Module 3), Verification (Module 4), Auth (Module 1).
- **Backend areas:** User/Profile, Worker Verification.

## 2. Main Shell Structure

The Main shell appears after login, completed onboarding and a verification status is known. It has four bottom tabs, so every function is one tap away.

| Tab | Contains | Module |
|-----|----------|--------|
| Jobs | Opportunity list, requirement summary, accept / decline, interview / trial schedule | Module 5 |
| My Work | Current job, attendance / status, earnings / payment reference, ratings received | Modules 6 and 7 |
| Support | Create request / complaint, request status | Module 8 |
| Profile | Work profile, documents / verification, language, emergency contact, logout | This document |

Navigation rules: the router is declarative with named, typed routes; a visible Back option and a plain Home action exist on every screen; and push notifications deep-link into Jobs, My Work and Support.

## 3. Screens

| Screen | Purpose | Primary action |
|--------|---------|----------------|
| Profile home | Shows photo, name, verification label and the list of options | Open an option |
| Work profile | View and edit roles, experience, languages, areas, salary, timings, preference | Edit and Save |
| Documents / verification | Verification status and document list | Open a document |
| Language | Choose the display language | Select |
| Emergency contact | View and edit emergency contact | Save |

## 4. Entry Points

- Profile tab in the Main shell.
- Verification status banner, which links to Documents / verification.
- Notification deep link for verification.

## 5. Flow at a Glance

Profile tab → Profile home → choose: Work profile / Documents / Language / Emergency contact / Logout → act → back to Profile home.

## 6. Detailed Flows

### 6.1 Profile home

1. Worker taps the Profile tab.
2. The screen shows the profile photo, the worker's name, and the verification label (Not sent, Sent, Checking, Verified, Needs action or Check again).
3. Identifiers such as phone number are masked where policy requires.
4. Large option rows follow, each with an icon and a label.

### 6.2 Work profile

1. Worker taps Work profile.
2. Current values are shown in groups: Roles and experience, Languages, Areas, Salary, Timings and Preference.
3. Worker taps a group to edit it; the selection screen opens pre-filled.
4. Worker taps Save; a confirmation appears.
5. The change is sent to the backend; success shows a short message and the view refreshes.
6. If the change affects verification or matching, the backend decides and the worker sees the resulting status.

The edit screens are the same as in Module 3.

### 6.3 Documents / verification

1. Worker taps Documents / verification.
2. The Verification status screen opens (Module 4) with the overall label and a status per document.
3. If a document shows Needs action or Check again, the worker follows the resubmission flow in Module 4.
4. Full identity documents are not displayed back; masked identifiers only.

### 6.4 Language

1. Worker taps Language.
2. A language selector lists the business-approved V1 languages, each as a large option.
3. Worker selects a language and the app text changes.
4. The choice is stored and sent to the backend, so notifications arrive in the same language.

Only the languages approved by the business for V1 are listed. Additional languages, such as Telugu and Hindi UI, belong to Phase 2.

### 6.5 Emergency contact

1. Worker taps Emergency contact.
2. Name and number are shown; the worker taps Edit.
3. Worker changes the details; local validation checks the format.
4. Worker taps Save; the update is sent to the backend.
5. A short success message is shown.

### 6.6 Logout

1. Worker taps Logout.
2. A confirmation dialog appears.
3. On confirm: session tokens are deleted from secure storage, temporary KYC files are deleted, the notification token is unregistered and state is cleared.
4. The worker lands on Login.

## 7. Redirect Rules at App Start

1. App starts and the session is checked. Not valid → Login.
2. Valid, onboarding incomplete → next unfinished onboarding step.
3. Valid, onboarding complete → Main shell.
4. Verification status is shown prominently until approval.
5. A suspended or blacklisted worker is signed out or restricted with a clear message.

## 8. Error and Alternate Paths

| Situation | What the worker sees | What happens |
|-----------|----------------------|--------------|
| No network on opening Profile | Last loaded data with "last updated" | Refresh when online |
| Save fails | One sentence and Retry | Retry; edits stay on screen |
| Validation error | One short sentence on the field | Worker corrects it |
| Unauthorized | "Please log in again." | Login |
| Language change fails to sync | App text still changes | Backend sync retried later |
| Logout with an upload in progress | Confirmation warns that pending uploads will stop | Worker confirms or cancels |

## 9. State

- **Session (global):** authentication status, user identity and language; kept for the life of the app.
- **Work profile:** roles, experience, languages, areas, salary, timings and preference; kept for the feature.
- **Sensitive data:** nothing sensitive in plain local storage, logs or analytics.

## 10. Exit Points

- Any other tab through the bottom navigation.
- Onboarding steps and Verification status when action is needed.
- Login after logout.

## 11. Open Items

- The V1 language list approved by the business.
- Which profile fields can be changed after verification and whether a change triggers re-verification, to be agreed with operations.
