---
name: temu-project
description: Product, UX, architecture, and implementation guidance for the TEMU campus lost-and-found Flutter app. Read before planning or changing this project.
---

# TEMU project skill

## Product intent

TEMU is a campus lost-and-found app. Its central promise is to help an item return to the correct owner through a clear, trustworthy, traceable process. Keep the product centered on reporting, finding a likely match, verifying ownership, and completing a safe handover.

## Product and UX direction

- Use a calm, legible campus noticeboard feel. Prioritize clear hierarchy, readable item reports, and reassuring status labels.
- Reduce visual clutter. Keep the home screen focused on search, lost/found reports, and one clear report action. Reveal secondary actions only where they are needed.
- Speech-to-text matters to the project and should remain easy to discover in the report flow. Let the user review and edit the transcript before submitting.
- Avoid adding features that create parallel flows or extra home-screen controls without strengthening reporting, matching, ownership verification, or handover.
- Do not present planned features as implemented. QR handover, expanded private verification questions, map-based pickup points, and other redesign items are goals only until verified in source.

## Existing technical boundaries

- App: Flutter and Dart; Android host uses Kotlin.
- Backend: Firebase Authentication and Cloud Firestore, with demo/in-memory implementation selected through `lib/config.dart`.
- Screens must use the shared `Repository` abstraction (`lib/services/repository.dart`); do not call Firestore directly from widgets/screens.
- `FirebaseRepository` and `DemoRepository` should preserve equivalent user-facing behavior when changing repository features.
- Private ownership details must remain private. Inspect Firestore rules and repository access paths before changing verification or claim logic. Never expose secret answers in public report fields, notifications, or data sent to a claimant.
- Matching currently lives in `lib/services/matching.dart`; keep scoring explainable and consistent with what the UI says.
- Local SQLite, preferences, speech, location, image labeling, and nearby connectivity exist. Confirm a feature is active in current code before depending on it.

## Implementation workflow

1. Read this skill before project work, then inspect the relevant model, repository interface, both repository implementations, Firestore rules, and UI before changing a data flow.
2. Keep changes focused on the user's requested outcome. Reuse existing dependencies and design tokens where practical; do not add packages for convenience without a clear need.
3. Preserve accessibility: readable contrast, clear labels, touch targets, loading/error/empty states, and editable speech transcripts.
4. For Firestore changes, update and review rules alongside reads/writes. Do not weaken authorization to make a screen work.
5. Keep demo and Firebase modes usable. Update relevant tests when behavior changes and run the requested verification; report what was and was not run.
6. Explain user-visible changes, important data/security implications, and any migration needed for existing Firestore documents.

## Git checkpoints

- Before editing, inspect `git status` and the current commit. Keep unrelated user changes out of the task.
- For each coherent requested change, create a local commit after its requested checks pass. Use a clear message describing the change; this commit is the rollback point.
- If the workspace already contains uncommitted changes, do not sweep them into a commit. Stage only files changed for the task, and preserve unrelated files as they are.
- Do not push commits or rewrite published history unless the user asks. To undo a completed change safely, prefer `git revert <commit>` over resetting shared history.
- Exclude generated logs, build output, credentials, and local secrets from commits.

## Current source of truth

The code and Firestore rules are the source of truth for implemented behavior. `README.md` and planning documents may lag behind the app; verify claims in source before relying on them. The user's latest instruction takes precedence over this skill.
