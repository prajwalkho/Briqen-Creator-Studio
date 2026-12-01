# Briqen Creator Studio — Technical & Academic Project Report

---

## Title Page

- **Project Title**: Briqen Creator Studio
- **Project Type**: AI-Powered Video Content Creation, Storyboard & Governance Platform
- **Project Author**: Briqen Creator Studio Engineering (`prajwalkhot39@gmail.com`)
- **Project Description**: Full-stack AI-assisted marketing video production platform supporting template-based project initialization, provider-independent script generation and improvement, immutable revision diffing, Zod-validated scene extraction, asynchronous multimodal asset generation, FFmpeg MP4 video compilation, and 3-tier Role-Based Access Control (`super_admin`, `admin`, `user`).
- **Technology Stack**: React 19, TypeScript, Vite 8, Tailwind CSS v4, Express 4, Node.js 22 LTS, Drizzle ORM, PostgreSQL 16, FFmpeg, `@google/genai`, OpenAI Adapter, Firebase Auth.
- **Project Version**: `1.0.0` (Workspace package `0.0.0`)
- **Report Date**: November 30, 2026

---

## Chapter 1: Introduction

### 1.1 Background
Short-form and long-form video content dominates digital product launches, social engagement, and educational marketing. Producing a polished promotional video traditionally requires coordinating scriptwriters, storyboarding tools, image/video generators, audio synthesis, and non-linear video editors.

### 1.2 Introduction to AI-Assisted Content Creation
Recent multimodal large language and media models enable rapid transformation of a product brief into structured scripts, scene-by-scene visual prompts, synthetic frames, motion clips, and voiceovers. However, real-world production demands reliability controls—revision history, deterministic retries, timeout enforcement, and vendor independence—rather than raw one-shot prompts.

### 1.3 Problem Statement
Existing ad-hoc AI content tools suffer from:
1. Tight coupling to a single commercial AI vendor, blocking offline development and testing.
2. Unversioned script overwriting that loses earlier marketing copy.
3. Synchronous media generation requests that time out or double-bill users on retries.
4. Inadequate role boundaries between platform owners, support staff, and end users.

### 1.4 Proposed Solution
**Briqen Creator Studio** solves these gaps with:
- A clean TypeScript provider abstraction (`LLMProvider`, `ImageProvider`, `VideoProvider`) supporting `gemini`, `openai`, and offline `mock` adapters.
- Immutable `script_revisions` snapshots with side-by-side line diffing and single-click restore.
- An asynchronous HTTP `202` job pipeline backed by PostgreSQL idempotency (`generation_actions`), per-attempt tracking (`generation_attempts`), `AbortController` timeouts, cooperative cancellation, and FFmpeg MP4 rendering.
- A database-enforced 3-role RBAC architecture with 20 granular `admin_permissions`, an Owner Console (`/owner/*`), and append-only `admin_audit_logs`.

### 1.5 Project Objectives
1. Deliver an end-to-end creator workflow from marketing template to downloadable MP4 video.
2. Ensure zero-cost offline testing and Windows/macOS/Linux developer onboarding via mock providers.
3. Enforce strict ownership isolation for creators and fine-grained permission gating for Admins.
4. Provide SQL-backed platform analytics, audit trails, and Vercel/container deployment readiness.

### 1.6 Scope
This report covers the implemented React + Express + PostgreSQL + FFmpeg application, database schema, security controls, developer tooling, deployment configuration, and verified automated tests, while explicitly distinguishing partially implemented and future enhancements.

---

## Chapter 2: Requirement Analysis

### 2.1 Functional Requirements
- **FR1 — Authentication & Session Management**: Email/password registration and login, Firebase Google Sign-In, email verification, password reset, rotating `HttpOnly` refresh cookies, session revocation.
- **FR2 — Project & Template Studio**: Create projects manually or from marketing templates, edit metadata, manage project lifecycle.
- **FR3 — Immutable Script Versioning**: Generate/improve scripts via AI, save manual edits as new revisions, inspect side-by-side diffs, restore earlier versions.
- **FR4 — Scene Breakdown & Timeline**: Extract structured scenes from scripts, reorder via drag-and-drop, edit prompts/durations/transitions, duplicate/delete scenes.
- **FR5 — Async Multimodal Generation & Export**: Queue image, video, TTS, music, and FFmpeg MP4 export jobs (`HTTP 202`), poll progress, cancel, free-retry, accept/reject assets.
- **FR6 — Account Settings**: Profile editing, avatar upload (JPG/PNG/WebP <= 5 MB), password change, theme/locale preferences, notification toggles, data export, scheduled deletion.
- **FR7 — RBAC Governance**: 3 canonical roles (`super_admin`, `admin`, `user`), 20 granular DB-backed `admin_permissions`, ban/unban with immediate JWT revocation, Owner analytics, CSV exports, and immutable audit logs.

### 2.2 Non-Functional Requirements
- **Security**: `bcryptjs` (12 rounds), HS256 JWTs in memory, SHA-256 hashed refresh/reset tokens, HMAC-SHA256 signed media URLs, parameterized SQL via Drizzle ORM, CSV formula neutralization, production demo guard.
- **Reliability**: Idempotency keys, `AbortController` timeouts, `stale_ignored` late-response protection, health check (`GET /health`).
- **Portability**: Runs natively on Windows 10/11, macOS, and Linux using Node.js 22 LTS, PostgreSQL 16, and FFmpeg.

### 2.3 Hardware & Software Requirements
- **Minimum Development Hardware**: Dual-core CPU, 8 GB RAM, 2 GB free disk space.
- **Software**: Node.js 22 LTS (`>=20`), npm, PostgreSQL 16 (or Docker Desktop), FFmpeg in `PATH`, Git, VS Code.

### 2.4 User Roles and Permissions

| Role | Identifier | Access Scope |
| :--- | :--- | :--- |
| **Platform Owner** | `super_admin` | Unrestricted `/owner/*`, `/admin/*`, user/admin lifecycle, 20-permission matrix, system settings, permanent delete, audit logs |
| **Scoped Worker Admin** | `admin` | `/admin/*` endpoints strictly gated by assigned `admin_permissions`; restricted to regular `user` targets only |
| **Regular User** | `user` | Own `/projects`, `/my-assets`, `/my-usage`, `/studio-lab`, `/settings` only; `403` on all `/admin/*` & `/owner/*` |

---

## Chapter 3: System Architecture

### 3.1 Overall System Architecture

```mermaid
flowchart TB
  Browser["React 19 + Vite SPA"] -->|"/api/v1/* + Bearer JWT"| Express["Express API Server (server.ts)"]
  Express --> Auth["Auth & RBAC Middleware"]
  Auth --> Routes["Domain Routers (auth, users, projects, scripts, scenes, ai, admin, owner)"]
  Routes --> AI["AI Provider Factory (gemini | openai | mock)"]
  Routes --> Worker["Async Job & FFmpeg Worker"]
  Routes --> PG[("PostgreSQL 16 (Drizzle ORM)")]
  Worker --> PG
  Worker --> Storage["Local Object Store + HMAC Signed URLs"]
  AI --> Gemini["Google Gemini SDK"]
  AI --> OpenAI["OpenAI REST API"]
  Worker --> FFmpeg["FFmpeg CLI"]
```

### 3.2 User Production Workflow

```mermaid
flowchart LR
  Template["Select Project Template"] --> Draft["Edit or AI-Generate Script"]
  Draft --> Improve["AI Improve / Compare Diff / Restore"]
  Improve --> Extract["Extract Structured Scenes (Zod)"]
  Extract --> Media["Queue Scene Image / Video / TTS (HTTP 202)"]
  Media --> Review["Accept or Reject Generated Assets"]
  Review --> Timeline["Drag-and-Drop Timeline & Music"]
  Timeline --> Export["FFmpeg MP4 Export & Download"]
```

### 3.3 Authentication Workflow

```mermaid
sequenceDiagram
  participant C as Client SPA
  participant S as Express /api/v1/auth
  participant DB as PostgreSQL
  C->>S: POST /auth/login (email, password)
  S->>DB: Verify bcrypt hash & accountStatus === 'active'
  S->>DB: Insert hashed refresh_tokens row
  S-->>C: 200 { accessToken (15m JWT) } + Set-Cookie (HttpOnly refresh token)
  C->>S: GET /projects (Authorization: Bearer accessToken)
  S->>DB: Verify tokenVersion & load role/permissions
  S-->>C: 200 Project list
  C->>S: POST /auth/refresh (Cookie)
  S->>DB: Rotate token family (revoke old, issue new)
  S-->>C: 200 { new accessToken } + rotated cookie
```

### 3.4 AI Generation Workflow

```mermaid
flowchart TD
  Req["POST /api/v1/ai/images|videos/generate"] --> Idem["Check generation_actions.idempotency_key"]
  Idem -->|"Duplicate"| Existing["Return existing job (200/202)"]
  Idem -->|"New"| Tx["TX: Reserve credits + insert action, job (queued) & billing_transaction"]
  Tx --> Resp["Return HTTP 202 Accepted { jobId }"]
  Resp --> Exec["Worker runs provider with AbortController timeout"]
  Exec -->|"Success & Not Cancelled"| Save["Save media file + settle credits + job=succeeded"]
  Exec -->|"Cancelled / Timed Out"| Discard["Mark attempt=stale_ignored or timed_out; refund if failed"]
```

### 3.5 Admin Role Hierarchy

```mermaid
flowchart TB
  Super["Super Admin (Platform Owner) — Unrestricted + /owner/*"]
  Admin["Admin (Worker) — Scoped by 20 DB-backed admin_permissions"]
  User["Regular User — Personal Creator Workspace (/projects, /my-assets, /my-usage)"]
  Super -->|"Creates, assigns permissions, suspends/demotes"| Admin
  Admin -->|"Inspects & moderates (per granted permissions)"| User
  Super -->|"Full governance & permanent deletion"| User
```

---

## Chapter 4: Module Description

1. **Authentication & Security (`src/server/routes/auth.ts`, `src/middleware/auth.ts`)**: Dual support for password JWT auth and Firebase Google Sign-In, constant-time dummy hash check on unknown emails, refresh token reuse detection, `tokenVersion` revocation.
2. **Account Settings & Profile (`src/pages/SettingsPage.tsx`, `src/server/routes/users.ts`)**: Profile details, email change verification, 5 MB avatar upload/validation, password rotation, active session management, theme/export preferences, notification toggles, JSON export, scheduled account deletion.
3. **Owner Console (`src/pages/owner/*`, `src/server/routes/owner.ts`)**: Platform KPIs, SQL time-series analytics (`7d/30d/90d/365d/all`), Worker Admin management & 20-permission matrix (`OwnerPermissions.tsx`), project governance, masked AI provider status, PostgreSQL credit ledger analytics, persisted `platform_settings`, immutable audit log viewer & CSV exports.
4. **Admin Panel (`src/pages/admin/*`, `src/server/routes/admin.ts`)**: Permission-gated operational dashboard, user directory (regular users only for worker Admins), deep user inspection tabs, ban/unban management, failed AI job retry, operational CSV export.
5. **User Workspace (`src/pages/DashboardPage.tsx`, `MyAssetsPage.tsx`, `MyUsagePage.tsx`)**: Template gallery, project dashboard, asset/export gallery, personal credit & activity ledger.
6. **Script Studio & Version History (`src/components/studio/ScriptStudioTab.tsx`)**: AI generation, 8 improvement modes, immutable `script_revisions`, LCS-based side-by-side line diff (`src/utils/textDiff.ts`), one-click restore.
7. **Scenes, AI Media & FFmpeg Export (`ScenesTab.tsx`, `MediaLibraryTab.tsx`, `TimelineExportTab.tsx`)**: Zod-validated scene extraction, drag-and-drop scene ordering, async image/video/TTS/music jobs, FFmpeg MP4 timeline assembly.
8. **Demo Account Seeder (`src/server/seeders/demoAccounts.ts`)**: Idempotent seeding of 2 Super Admins, 5 permission-differentiated Admins, and 20 Regular Users with sample creative assets; strictly disabled when `NODE_ENV=production`.

---

## Chapter 5: Database Design

PostgreSQL manages **17 relational tables** via Drizzle ORM (`src/db/schema.ts`).

```mermaid
erDiagram
  users ||--o{ projects : owns
  users ||--o{ admin_permissions : granted
  permissions ||--o{ admin_permissions : maps
  users ||--o{ billing_transactions : billed
  users ||--o{ admin_audit_logs : audited
  projects ||--o{ script_revisions : has
  projects ||--o{ scenes : contains
  projects ||--o{ assets : holds
  projects ||--o{ exports : renders
  generation_actions ||--|| generation_jobs : dispatches
  generation_jobs ||--o{ generation_attempts : logs
  generation_actions ||--|| billing_transactions : settles
```

Detailed column and index specifications are documented in [`DATABASE_SCHEMA.md`](DATABASE_SCHEMA.md).

---

## Chapter 6: Implementation

- **Frontend (`src/`)**: Modular React 19 functional components, `AuthContext` tracking canonical role and resolved permission array, Tailwind CSS v4 dual light/dark UI, `VITE_API_BASE_URL` configuration in `src/services/api.ts` and `src/services/authService.ts`.
- **Backend (`server.ts`, `src/server/`)**: Node.js 22 native TypeScript ESM compatibility (`type`-only imports), Express routers under `/api/v1/*`, sliding-window + sensitive-action rate limiters, strict origin-checked CORS (`APP_URL`, `FRONTEND_URL`, `CORS_ORIGINS`), unified SPA + API serving in production or split Vercel + backend mode.
- **AI Adapters (`src/server/ai/`)**: Factory pattern (`factory.ts`) resolving `gemini`, `openai`, or `mock` adapters from environment variables with `AIProviderError`, `ProviderTimeoutError`, and `ProviderCapabilityError`.
- **Background Worker (`src/server/workers/jobWorker.ts`)**: Non-blocking job execution with per-job `AbortController`, attempt recording, credit reservation/settlement/refund, and FFmpeg video rendering.

---

## Chapter 7: Testing

### 7.1 Executed Test Suites (`npm test`)
Executed on **November 30, 2026** on Node.js `v22.23.5` against live PostgreSQL, Express server, FFmpeg, and mock AI providers:

| Subtest | Suite File | Result | Measured Duration |
| :--- | :--- | :---: | ---: |
| Demo accounts seeding, idempotency, safety guards & 27 real DB logins | `tests/admin.test.ts` | PASS | `28,911.57 ms` |
| 3-Role RBAC, Owner Console, Granular Admin Permissions, Analytics, Isolation & Audit | `tests/admin.test.ts` | PASS | `17,442.19 ms` |
| Provider factory environment selection & capability/config errors | `tests/ai.test.ts` | PASS | `3.56 ms` |
| Scene extraction Zod schema validation & malformed rejection | `tests/ai.test.ts` | PASS | `5.07 ms` |
| End-to-end `/api/v1/ai/*` workflow (scripts, scenes, async image/video, accept/reject) | `tests/ai.test.ts` | PASS | `18,010.46 ms` |
| Worker reliability (timeout, failed preservation, free retry `action_id`, late ignore) | `tests/ai.test.ts` | PASS | `5,659.65 ms` |
| End-to-end auth, token rotation, reset & ownership isolation | `tests/auth.test.ts` | PASS | `13,106.24 ms` |
| Account Settings & Profile Management end-to-end suite | `tests/settings.test.ts` | PASS | `25,384.84 ms` |
| Object storage write, sign, verify & path-traversal defense | `tests/workflow.test.ts` | PASS | `23.25 ms` |
| Mock script generation, revision & scene extraction workflow | `tests/workflow.test.ts` | PASS | `4.81 ms` |
| MockMediaProvider FFmpeg PNG, MP4 & WAV synthesis | `tests/workflow.test.ts` | PASS | `1,168.46 ms` |
| `computeSideBySideDiff` alignment accuracy | `tests/workflow.test.ts` | PASS | `1.16 ms` |
| **Total** | **5 Test Files** | **12 / 12 PASS** | **`158,192.72 ms`** |

### 7.2 Build & Startup Verification
- `npm run lint` (`tsc --noEmit`): **Passed (0 errors)**.
- `npm run build` (`vite build`): **Passed**.
- Live `NODE_ENV=production node server.ts` verification: `GET /health` returned **HTTP 200** (`database: ok`, `ffmpeg: ok`), and `GET /` returned **HTTP 200**.

---

## Chapter 8: Results and Discussion

### 8.1 Feature Implementation Status

| Status | Modules & Capabilities |
| :--- | :--- |
| **Implemented** | JWT + refresh rotation auth, Firebase Google OAuth, 17-table PostgreSQL schema, Project Templates, Script Studio + immutable revisions + side-by-side diff, Scene breakdown + drag-and-drop timeline, Async AI image/video/TTS/music + FFmpeg MP4 export, Account Settings & 5 MB avatar uploads, 3-role RBAC + 20 `admin_permissions`, Admin Panel (`/admin/*`), Owner Console (`/owner/*`) with SQL analytics & CSV export, 27-account demo seeder, Windows PowerShell & Docker setup, Vercel config |
| **Partially Implemented** | Real payment gateway & invoices (PostgreSQL studio credit ledger is live, while external payment billing intentionally reports `billingImplemented: false`, `confirmedRevenueUsd: null`); Redis job queue (`docker-compose.yml` provisions Redis 7 & `REDIS_URL`, while jobs currently run in-process in `jobWorker.ts`); Cloud S3/GCS storage (`OBJECT_STORAGE_DIR` local disk + HMAC signed URLs are live) |
| **Planned** | Distributed BullMQ workers backed by Redis, native S3/GCS bucket adapter, Stripe subscription checkout, real-time collaborative editing |

### 8.2 Visual Placeholders for Documentation
- *[Screenshot Placeholder: Creator Dashboard & Project Templates Gallery (`/`)]*
- *[Screenshot Placeholder: Script Studio with Side-by-Side Version History (`/projects/:id`)]*
- *[Screenshot Placeholder: Scoped Admin Panel User Inspection (`/admin/users/:id`)]*
- *[Screenshot Placeholder: Super Admin Owner Console & Permission Matrix (`/owner`, `/owner/permissions`)]*

### 8.3 Current Limitations
- Live Gemini (`gemini-nano-banana-2.1`, `gemini-omni-1.2-flash`) and OpenAI (`dall-e-3`, `OPENAI_VIDEO_ENDPOINT`) providers could not be executed in the offline environment because external paid API keys were not provided; all AI workflows were verified using the deterministic `mock` provider + FFmpeg synthesis.
- Single-instance in-process async job execution means horizontal multi-instance scaling requires migrating `jobWorker.ts` to a Redis/BullMQ consumer.

---

## Chapter 9: Conclusion and Future Scope

### 9.1 Conclusion
Briqen Creator Studio delivers a cohesive, type-safe, and production-structured AI video production platform with real PostgreSQL persistence, reliable asynchronous media orchestration, FFmpeg rendering, and strict 3-tier RBAC governance.

### 9.2 Future Scope
- **Distributed Workers**: Offload `jobWorker.ts` to BullMQ + Redis workers for multi-node scaling.
- **Additional AI Providers**: Register Runway, Luma, ElevenLabs, or Anthropic adapters in `src/server/ai/factory.ts`.
- **Advanced Video Editing**: Multi-track audio ducking, burned-in SRT subtitles, and motion transitions.
- **Team Collaboration & Billing**: Workspace organizations, role-based project sharing, and Stripe subscription tiers.

---

## References

1. React Documentation — https://react.dev/
2. Vite Documentation — https://vite.dev/
3. Express 4 Documentation — https://expressjs.com/
4. Drizzle ORM (PostgreSQL) — https://orm.drizzle.team/
5. Tailwind CSS v4 — https://tailwindcss.com/docs
6. Google Gen AI SDK (`@google/genai`) — https://googleapis.github.io/js-genai/
7. FFmpeg Official Documentation — https://ffmpeg.org/documentation.html
8. Zod Schema Validation — https://zod.dev/
9. Vercel Deployment & Configuration — https://vercel.com/docs/projects/project-configuration
