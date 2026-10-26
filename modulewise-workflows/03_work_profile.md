# Worker App | Module 3: Work Profile

SevaNest Worker App, Version 1 | Flow document for the Work Profile module. Items marked **(Proposed)** are architecture choices not fixed by the PRD. Phase 2 items are excluded.

## 1. Overview

- **Purpose:** capture what work the worker does, how experienced they are, which languages they speak, where they can work, expected salary and available timings, so the platform can match them to jobs.
- **Feature folder:** `features/workprofile` (roles, experience, languages, areas, salary, timings).
- **Backend areas:** User/Profile; Service/Category and Availability.
- **Used in two places:** onboarding steps 5 and 6, and later edits from Profile → Work profile.

## 2. Screens and Fields

| Screen | Fields | Input type |
|--------|--------|------------|
| Role, experience, languages (onboarding step 5) | Role(s), experience, languages spoken | Selection and numeric choices |
| Areas, salary, timings, preference (onboarding step 6) | Preferred work areas, expected salary, available timings, full-time / part-time / live-in preference | Map or area selection, numeric input, selection |
| Work profile (Profile tab) | All of the above in one editable view | Same as above |

Roles available in V1: House maid, Driver, Cook, Babysitter, Elderly care helper, Cleaning helper.

## 3. Entry Points

- Onboarding wizard, step 5 (after Previous employer / reference).
- Onboarding wizard, step 6.
- Profile tab → Work profile, after onboarding.
- Verification → "Check again" when the worker is asked to update profile details (if applicable).

## 4. Flow at a Glance

**During onboarding:** Step 4 → Step 5 Role, experience, languages → Step 6 Areas, salary, timings, preference → Submit → Verification status.

**After onboarding:** Profile tab → Work profile → pick a section → edit → Save → back to Work profile.

## 5. Detailed Flows

### 5.1 Step 5: Role, experience, languages

| Step | What happens | Next |
|------|--------------|------|
| 1 | Screen shows progress ("Step 5 of 6") and the instruction "What work do you do?" | Role selection |
| 2 | Worker selects one or more roles. Each role is a large tile with an icon and a label. | Experience |
| 3 | Worker selects experience with a simple numeric or range selector. | Languages |
| 4 | Worker selects the languages they speak from a list. | Validate |
| 5 | Local validation: at least one role, an experience value and at least one language. | Save |
| 6 | Step is saved to the backend, or kept as a local draft if offline. | Step 6 |

### 5.2 Step 6: Areas, salary, timings, preference

| Step | What happens | Next |
|------|--------------|------|
| 1 | Worker opens preferred work areas. Maps are used for area selection. | Areas |
| 2 | Worker picks one or more areas. If location permission is denied, the worker picks manually from the configured areas. | Salary |
| 3 | Worker enters expected salary using a numeric input. | Timings |
| 4 | Worker selects available timings (for example morning or evening slots). | Preference |
| 5 | Worker chooses full-time, part-time or live-in. | Validate |
| 6 | Local validation checks that areas, salary, timings and preference are filled. | Save |
| 7 | Step is saved or kept as a draft. | Submit |
| 8 | Worker taps Submit and confirms. The profile is sent for verification. | Verification status (Module 4) |

### 5.3 Editing the work profile later

1. Worker opens Profile → Work profile.
2. Screen shows current values grouped as Roles and experience, Languages, Areas, Salary, Timings and Preference.
3. Worker taps the group to change.
4. The same selection screens as onboarding open, pre-filled.
5. Worker taps Save; a confirmation appears.
6. The change is sent to the backend; the Work profile view refreshes.
7. A short success message is shown and the worker is back on the Work profile view.

### 5.4 Resuming an interrupted step

1. Worker closes the app on Step 5 or 6.
2. The draft is kept locally.
3. On the next login, the router sends the worker to the first unfinished step.
4. The screen opens with the saved selections filled in.

## 6. Reference Data

| Data | Source | Handling |
|------|--------|----------|
| Roles / service categories | Backend (admin-configured) | Cached locally; refreshed on app launch |
| Areas | Backend (configured service areas) | Cached locally; refreshed on app launch |
| Languages | Backend | Cached locally; refreshed on app launch |

Admin-configured masters mean new categories or areas can appear without a new app design.

## 7. Error and Alternate Paths

| Situation | What the worker sees | What happens |
|-----------|----------------------|--------------|
| No role selected | Short message under the tiles | Next blocked |
| Salary empty or not a number | "Enter your expected salary" | Next blocked |
| Location permission denied | Short note | Manual selection from configured areas |
| Reference data not yet loaded | Cached list is used; if none, an error view with Retry | List refreshes when online |
| No network on Save | "No internet. Your answers are saved." | Draft kept; continue when online |
| Server rejects a value (validation) | One short sentence on the field | Worker edits and saves again |
| Edit while not logged in | Router redirect | Login, then back to the screen |

## 8. State and Storage

- **State holder (Riverpod):** roles, experience, languages, areas, salary, timings and preference; scoped to the feature and disposed with it.
- **Drafts:** local storage until the step is submitted, then discarded.
- **Reference data:** local cache of non-sensitive data.
- **Source of truth:** the server.

## 9. UI Rules for This Module

- Numeric and selection inputs are preferred over free text.
- A maximum of a few fields per step.
- Every icon has a text label.
- Layouts tolerate larger fonts and longer text.
- Confirmation before Submit.

## 10. Exit Points

- Verification status after final Submit.
- Profile tab after a later edit.

## 11. Open Items

- The V1 language list approved by the business.
- Map provider choice for area selection.
