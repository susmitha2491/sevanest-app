# Worker App | Module 2: Onboarding

SevaNest Worker App, Version 1 | Flow document for the Onboarding module. Items marked **(Proposed)** are architecture choices not fixed by the PRD. Phase 2 items are excluded.

## 1. Overview

- **Purpose:** collect the worker's identity and background details through short steps with saved progress, so a worker can finish registration without reading long forms or finishing in one sitting.
- **Feature folders:** `features/onboarding` (step wizard, drafts, assisted mode). Steps 5 and 6 are built in `features/workprofile` (Module 3).
- **Backend areas:** User/Profile, Worker Verification.
- **Result of the module:** a profile submitted for verification, and a worker taken to the Verification status screen.

## 2. The Six Steps

| Step | Screen | Content | Owned by |
|------|--------|---------|----------|
| 1 | Profile photo | Camera or gallery photo | Onboarding |
| 2 | KYC documents | Aadhaar / government ID and other required documents | Onboarding |
| 3 | Address and emergency contact | Address, emergency contact name and number | Onboarding |
| 4 | Previous employer / reference | Previous employer or reference details | Onboarding |
| 5 | Role, experience, languages | Roles, experience, languages spoken | Work Profile (Module 3) |
| 6 | Areas, salary, timings, preference | Preferred areas, expected salary, available timings, full-time / part-time / live-in preference | Work Profile (Module 3) |

## 3. Entry Points

- After first login (Module 1) for a new worker.
- Any later login where onboarding is not complete (router sends the worker to the first unfinished step).
- Profile → Documents, when a document needs to be captured again (see Module 4).
- Assisted onboarding (Proposed): staff or a helper opens the same wizard on the worker's device.

## 4. Flow at a Glance

Login → Step 1 Photo → Step 2 KYC → Step 3 Address and emergency contact → Step 4 Previous employer / reference → Step 5 Role, experience, languages → Step 6 Areas, salary, timings, preference → Review and Submit → Verification status.

## 5. Lifecycle of Every Step

Every step follows the same pattern:

1. **Show step:** screen shows a progress indicator (example: "Step 2 of 6"), one instruction and a few fields.
2. **Worker fills:** numeric and selection inputs are preferred over free text.
3. **Validate locally:** mandatory fields and formats are checked on the device.
4. **Save:** the step is saved to the backend, or to a local draft if the network is not available.
5. **Next:** the worker taps the large Next button and moves to the next step.
6. **If the worker leaves or the app closes:** the draft or saved step is kept.
7. **Resume:** on the next login, the router sends the worker to the first unfinished step.

Draft data stays on the device until the step is submitted and is then discarded.

## 6. Detailed Step Flows

### 6.1 Step 1: Profile photo

1. Screen explains in one line that a clear face photo is needed.
2. Worker taps Take photo (or Choose from gallery).
3. Camera or gallery permission is requested only now, with a short explanation.
4. A framing guide is shown; the worker captures the photo.
5. Preview screen offers Use this photo or Retake.
6. On Use this photo, the image is compressed on the device and added to the upload queue.
7. Status label shows Uploading, then Received.
8. Next → Step 2.

### 6.2 Step 2: KYC documents

1. Screen lists each required document as a document upload tile with its status label.
2. Worker taps a tile → chooses Camera or Gallery → permission request if needed.
3. Framing guide and preview are shown; worker confirms or retakes.
4. Device checks file type and size rules; image is compressed.
5. File goes to the upload queue and uploads to restricted storage over HTTPS.
6. The tile moves through Uploading → Received. Routine screens show only masked identifiers.
7. When all required tiles are uploaded or queued, Next is enabled → Step 3.

### 6.3 Step 3: Address and emergency contact

1. Worker fills address fields and emergency contact name and number (a few fields only).
2. Local validation runs; the step is saved or drafted.
3. Next → Step 4.

### 6.4 Step 4: Previous employer / reference

1. Worker enters the previous employer or reference details.
2. Local validation runs; the step is saved or drafted.
3. Next → Step 5.

### 6.5 Steps 5 and 6

Built by the Work Profile module (see Module 3). The wizard shell, progress bar and draft behaviour are the same.

### 6.6 Review and Submit

1. After Step 6, the worker taps Submit.
2. A confirmation dialog appears because submitting is irreversible.
3. The submit use case (SubmitOnboardingStep) sends the final step.
4. On success, the draft is cleared and the profile is marked as sent for verification.
5. Worker is taken to the Verification status screen (Module 4).

## 7. Document Upload Pipeline

Worker picks document or photo → camera or gallery permission → framing guide and preview → compress on device → upload queue (progress, retry, resume) → HTTPS to restricted storage → status shown as a plain label.

**Upload queue states (Proposed)**

| State | Meaning | Next |
|-------|---------|------|
| Queued | Waiting for its turn | Uploading |
| Uploading | Sending to server with progress | Done or Failed |
| Done | Server accepted; local copy deleted | End |
| Failed | Upload error | Retry with backoff |
| Paused | Network lost, offline or app restart | Resumes automatically |

**Per-document status labels:** Uploading, Received, Under review, Approved, Needs action (rejected: capture again and resubmit).

## 8. Assisted Onboarding (Proposed)

1. Operations staff or a helper opens the same wizard on the worker's device.
2. The worker's own authenticated session is used, so all actions are tied to the worker.
3. Extra hints are shown on screen.
4. Data rules do not change.
5. Staff entry through the admin portal is handled on the admin side and is not part of this app.

## 9. Error and Alternate Paths

| Situation | What the worker sees | What happens |
|-----------|----------------------|--------------|
| Mandatory field empty | Short message on the field | Next stays disabled or blocked |
| Camera or gallery permission denied | Short explanation and a path to settings | Worker can retry after enabling |
| File too large or wrong type | "Please take the photo again" | Retake; server re-checks rules |
| Upload fails on weak network | Plain message; tile shows retry | Queued with backoff, user can retry |
| Network lost mid-upload | Tile shows paused | Resumes when network returns |
| App closed mid-step | Nothing lost | Draft kept; resume at first unfinished step |
| Save fails on server | One sentence and Retry | Draft kept locally |
| Logout during onboarding | Confirmation | Temporary KYC files are deleted |

## 10. State, Storage and Privacy

- **State (Riverpod):** current step, draft data and upload progress, held until the onboarding is submitted.
- **Local storage:** drafts only; no sensitive personal data in plain local storage.
- **Temporary files:** KYC images are deleted after successful upload and at logout.
- **Privacy:** documents never go to public or shared storage; identity documents are not shown back beyond the capture preview.
- **Analytics (Proposed):** onboarding step started / completed / abandoned and document upload success / failure, with no personal data.

## 11. Exit Points

- Verification status screen after Submit.
- Login after logout.

## 12. Open Items

- Data retention rules.
- Agreed device and OS matrix for upload testing on low-end devices.
