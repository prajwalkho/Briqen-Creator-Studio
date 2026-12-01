# Briqen Creator Studio

**AI-Powered Video Content Creation, Script Versioning, Storyboard Generation & FFmpeg Production Platform**

[![CI](.github/workflows/ci.yml/badge.svg)](.github/workflows/ci.yml)
![Node.js](https://img.shields.io/badge/Node.js-22%20LTS-339933)
![TypeScript](https://img.shields.io/badge/TypeScript-Strict-3178C6)
![React](https://img.shields.io/badge/React-19-61DAFB)
![PostgreSQL](https://img.shields.io/badge/PostgreSQL-16%20%2B%20Drizzle%20ORM-4169E1)
![License](https://img.shields.io/badge/License-MIT-amber)

---

## Table of Contents

1. [Project Title](#1-project-title)
2. [Project Overview](#2-project-overview)
3. [Problem Statement](#3-problem-statement)
4. [Project Objectives](#4-project-objectives)
5. [Main Features](#5-main-features)
6. [Technology Stack](#6-technology-stack)
7. [System Architecture](#7-system-architecture)
8. [Role-Based Access Control (RBAC)](#8-role-based-access-control-rbac)
9. [AI Integrations](#9-ai-integrations)
10. [Database Overview](#10-database-overview)
11. [Folder Structure](#11-folder-structure)
12. [Software Prerequisites](#12-software-prerequisites)
13. [VS Code Installation & Extensions](#13-vs-code-installation--extensions)
14. [Clone the GitHub Repository](#14-clone-the-github-repository)
15. [Frontend Installation & Unified Workspace](#15-frontend-installation--unified-workspace)
16. [Backend Installation](#16-backend-installation)
17. [Environment Configuration](#17-environment-configuration)
18. [Database Setup](#18-database-setup)
19. [Redis Setup (Optional Compose Service)](#19-redis-setup-optional-compose-service)
20. [Database Migrations & Schema Sync](#20-database-migrations--schema-sync)
21. [Demo Account Setup](#21-demo-account-setup)
22. [How to Run the Application](#22-how-to-run-the-application)
23. [How to Run Automated Tests](#23-how-to-run-automated-tests)
24. [API Documentation](#24-api-documentation)
25. [AI Provider Configuration](#25-ai-provider-configuration)
26. [Media Storage Configuration](#26-media-storage-configuration)
27. [Vercel Deployment (Frontend)](#27-vercel-deployment-frontend)
28. [Backend Deployment](#28-backend-deployment)
29. [Production Environment Variables](#29-production-environment-variables)
30. [Troubleshooting](#30-troubleshooting)
31. [Security Considerations](#31-security-considerations)
32. [Future Enhancements](#32-future-enhancements)
33. [Project Author and License](#33-project-author-and-license)

---

## 1. Project Title

**Briqen Creator Studio** — An end-to-end AI-assisted marketing video production studio with provider-independent multimodal adapters, immutable script versioning, asynchronous media job tracking, FFmpeg MP4 compilation, and 3-tier Role-Based Access Control (`super_admin`, `admin`, `user`).

---

## 2. Project Overview

Briqen Creator Studio unifies the marketing video production lifecycle in one full-stack TypeScript web application:

- **Creators** start from marketing templates (`Product Launch`, `Social Teaser`, `Explainer Video`, etc.), generate or improve scripts using AI, compare immutable script revisions side-by-side, extract structured scenes, generate scene images/videos/voiceovers/music asynchronously, arrange scenes on a drag-and-drop timeline, and export MP4 videos via FFmpeg.
- **Admins (Workers)** operate within strictly scoped, database-backed permissions (`users.view`, `users.ban`, `projects.view`, `generations.retry`, etc.) to support regular users without ever accessing Super Admin accounts or platform-owner controls.
- **Super Admin (Platform Owner)** governs the entire platform through a dedicated Owner Console (`/owner/*`) featuring SQL-backed growth/AI/credit analytics, granular permission matrix management for worker Admins, system configuration, and immutable audit logs.

---

## 3. Problem Statement

Modern marketing teams and solo creators face fragmented production workflows: script drafting happens in one document tool, version tracking is manual, scene prompts are copied into disconnected image/video generators, failures lose context or double-charge credits, and administrative governance is often bolted on as an insecure afterthought. Furthermore, coupling business logic to a single AI vendor makes offline testing expensive and vendor swaps difficult.

---

## 4. Project Objectives

1. **Provider-Independent AI Architecture**: Decouple script generation, improvement, scene extraction, image generation, and video generation behind TypeScript interfaces (`LLMProvider`, `ImageProvider`, `VideoProvider`) supporting `gemini`, `openai`, and zero-cost offline `mock` adapters.
2. **Reliable Async Job Pipeline**: Dispatch media generation (`HTTP 202`) with idempotency keys, per-request `AbortController` timeouts, cooperative cancellation, stale-result guards (`stale_ignored`), and zero-double-charge technical retries.
3. **Immutable Script Versioning**: Preserve every manual edit, AI generation, AI improvement, and one-click restore as an immutable `script_revisions` snapshot with side-by-side diffing.
4. **Enterprise-Grade 3-Role RBAC**: Enforce `super_admin` (Platform Owner), `admin` (permission-scoped Worker), and `user` (End User) boundaries across both Express API middleware and React routes.
5. **Effortless Local Setup & Reproducibility**: Run on Windows 10/11, macOS, or Linux in minutes using PowerShell scripts, optional Docker Compose, and deterministic mock AI/FFmpeg pipelines.

---

## 5. Main Features

| Area | Capabilities |
| :--- | :--- |
| **Creator Workspace** | Project Templates gallery, Dashboard & Projects management, Studio Lab, Personal Asset Gallery (`/my-assets`), Personal Usage & Credit Ledger (`/my-usage`) |
| **Script Studio** | AI Script Generation, 8 AI Improvement modes (`rewrite`, `grammar`, `clarity`, `engaging`, `tone`, `expand`, `shorten`, `alternative`), immutable Revision History, side-by-side line diffing, one-click Restore |
| **Scenes & Timeline** | Zod-validated JSON scene extraction, drag-and-drop `@dnd-kit` scene reordering, scene duplication, per-scene prompts & durations, FFmpeg MP4 timeline export (`HTTP 202`) |
| **Multimodal AI** | Async image generation, text-to-video / image-to-video generation, TTS narration, Lyria/mock music generation, media inspection, accept/reject asset workflow |
| **Account & Security** | JWT access tokens (in-memory) + rotating `HttpOnly` refresh cookies, Firebase Google OAuth integration, avatar upload (JPG/PNG/WebP up to 5 MB), password complexity & session revocation, GDPR-style export & account deletion scheduling |
| **Admin Panel (`/admin/*`)** | Permission-gated user directory, deep user inspection (projects, scripts, scenes, AI jobs, assets, sessions, ban history), ban/unban with immediate JWT revocation, operational CSV export |
| **Owner Console (`/owner/*`)** | Platform-wide KPIs & SQL trend analytics, Admin account lifecycle & 20-permission matrix editor, project governance, AI & financial credit ledger analytics, persisted `platform_settings`, immutable audit log viewer & CSV export |

---

## 6. Technology Stack

| Layer | Technologies |
| :--- | :--- |
| **Frontend** | React 19, TypeScript, Vite 8, Tailwind CSS v4 (`@tailwindcss/vite`), React Router v7, `@dnd-kit`, Axios, Lucide React, Zod |
| **Backend** | Node.js 22 LTS (native `--strip-types` ESM in production + `tsx` in dev), Express 4, Multer, `bcryptjs`, `jsonwebtoken`, `zod` |
| **Database & ORM** | PostgreSQL 16 (local Docker / local Postgres / Cloud SQL), Drizzle ORM (`drizzle-orm` + `drizzle-kit`), `pg` connection pool |
| **AI SDKs & Media** | `@google/genai` (Gemini), OpenAI REST adapter (`gpt-4o-mini`, `dall-e-3`), FFmpeg CLI (video rendering & deterministic mock media synthesis), HMAC-SHA256 signed local object storage |
| **Auth Integrations** | Custom JWT + rotating refresh tokens, Firebase Auth + Firebase Admin SDK (optional Google OAuth) |
| **Testing** | Node.js built-in test runner (`node --test`) with end-to-end API, RBAC, reliability, storage, and diff unit tests |

---

## 7. System Architecture

Briqen Creator Studio uses a unified TypeScript architecture:
- In **local development** (`npm run dev`), `server.ts` runs Express on port `3000` with `vite.middlewares` mounted for instant SPA serving.
- In **unified production** (`npm run build && npm start`), `node server.ts` serves the compiled `dist/` bundle alongside `/api/v1/*` and `/health`.
- In **split deployment** (Vercel + Backend host), Vercel serves the Vite SPA (`vercel.json` handles SPA rewrites) and communicates via `VITE_API_BASE_URL` with the Express backend configured with `CORS_ORIGINS`.

See [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) for full Mermaid component, request lifecycle, and async job diagrams.

---

## 8. Role-Based Access Control (RBAC)

Briqen Creator Studio implements **three canonical roles**:

### 1. Super Admin (`super_admin` — Platform Owner)
- Full, unrestricted platform control across `/owner/*`, `/admin/*`, and creator endpoints.
- Creates/manages worker `admin` accounts, assigns or revokes any of the **20 granular permissions** in the `permissions` catalog, manages `platform_settings`, views full SQL analytics and AI cost/credit ledgers, permanently deletes user accounts (`?permanent=true`), and exports immutable audit logs.
- Protected against self-demotion and last-Super-Admin lockout (`HTTP 409`).

### 2. Admin (`admin` — Scoped Worker)
- Operational staff restricted to `/admin/*` endpoints and **explicitly gated by DB-backed `admin_permissions`**.
- Requests lacking a required permission immediately return `HTTP 403` with `code: "PERMISSION_DENIED"` and log a `'denied'` entry to `admin_audit_logs`.
- Worker Admins **cannot** access `/api/v1/owner/*`, cannot view/edit/ban/delete `admin` or `super_admin` accounts, cannot alter roles, and cannot perform permanent account deletion.

### 3. Regular User (`user` / legacy `creator` normalized to `user`)
- Accesses only their own workspace (`/projects`, `/my-assets`, `/my-usage`, `/studio-lab`, `/settings`) with strict `userId` ownership isolation on every query.
- Blocked (`HTTP 403`) from all `/admin/*` and `/owner/*` routes.

---

## 9. AI Integrations

All AI capabilities live in `src/server/ai/` and resolve via `src/server/ai/factory.ts`:

| Capability | Interface | Gemini Model | OpenAI Model | Mock Mode |
| :--- | :--- | :--- | :--- | :--- |
| Script Generation | `LLMProvider` | `gemini-4-hydrogen` | `gpt-4o-mini` | Deterministic structured marketing script |
| Script Improvement | `LLMProvider` | `gemini-3.1-flash-lite` | `gpt-4o-mini` | Deterministic localized/toned edit |
| Scene Extraction | `LLMProvider` | `gemini-4-carbon` | `gpt-4o-mini` (JSON mode) | Zod-validated multi-scene breakdown |
| Image Generation | `ImageProvider` | `gemini-nano-banana-2.1` | `dall-e-3` | FFmpeg-synthesized PNG frame |
| Video Generation | `VideoProvider` | `gemini-omni-1.2-flash` | `OPENAI_VIDEO_ENDPOINT` | FFmpeg-synthesized MP4 clip |

---

## 10. Database Overview

PostgreSQL stores all application state across **17 normalized tables** managed by Drizzle ORM in `src/db/schema.ts`:
- **Auth & Users**: `users`, `refresh_tokens`, `password_reset_tokens`, `email_verification_tokens`, `user_preferences`, `notification_preferences`
- **Production Studio**: `projects`, `script_revisions`, `scenes`, `assets`, `exports`, `export_jobs`
- **Async AI & Credits**: `generation_actions`, `generation_jobs`, `generation_attempts`, `billing_transactions`
- **RBAC, Governance & Observability**: `permissions`, `admin_permissions`, `user_ban_history`, `admin_audit_logs`, `user_activities`, `platform_settings`

See [`docs/DATABASE_SCHEMA.md`](docs/DATABASE_SCHEMA.md) for the complete schema & Mermaid ER diagram.

---

## 11. Folder Structure

```text
briqen-creator-studio/
├── .github/workflows/ci.yml      # GitHub Actions CI (lint, build, offline unit tests)
├── .vscode/                      # VS Code extensions, settings & launch configs
├── docs/
│   ├── API_DOCUMENTATION.md      # Complete REST API endpoint reference
│   ├── ARCHITECTURE.md           # System, request, AI job & deployment diagrams
│   ├── DATABASE_SCHEMA.md        # Drizzle PostgreSQL schema & ER diagram
│   ├── DEPLOYMENT_GUIDE.md       # Local, Preview, Vercel & Production deployment guide
│   ├── PROJECT_REPORT.md         # Full academic & technical project report
│   └── TESTING_GUIDE.md          # Automated test instructions & verified results
├── public/                       # Static public assets
├── scripts/
│   ├── setup.ps1                 # Windows PowerShell full setup automation
│   ├── start.ps1                 # Windows PowerShell dev/prod launcher
│   └── stop.ps1                  # Windows PowerShell safe process & Docker stopper
├── src/
│   ├── components/               # Admin, Auth, Settings & Studio UI components
│   ├── context/                  # React AuthContext (JWT + Firebase + permissions)
│   ├── data/                     # Marketing Project Templates
│   ├── db/                       # Drizzle config, PostgreSQL pool & 17-table schema
│   ├── layouts/                  # StudioLayout & OwnerLayout
│   ├── lib/                      # Firebase client & admin initializers
│   ├── middleware/               # Express JWT/Firebase auth & RBAC permission middleware
│   ├── pages/                    # Creator, Auth, Settings, Admin & Owner pages
│   ├── server/
│   │   ├── ai/                   # Config, schemas, factory, interfaces, Gemini/OpenAI/Mock providers
│   │   ├── auth/                 # Permissions catalog, RBAC helpers, bcrypt/JWT security
│   │   ├── providers/            # Media & script facade + FFmpeg synthesis
│   │   ├── routes/               # Express routers mounted on /api/v1 & /health
│   │   ├── seeders/              # 27-account demo seeder & production safety guard
│   │   ├── services/             # Activity logging service
│   │   ├── storage.ts            # Local object storage + HMAC-SHA256 signed URLs
│   │   └── workers/              # Async generation & FFmpeg export job worker
│   ├── services/                 # Frontend API & auth clients (VITE_API_BASE_URL aware)
│   ├── types/                    # Shared TypeScript interfaces
│   └── utils/                    # Password strength & side-by-side diff utilities
├── tests/                        # Node test runner integration & unit suites
├── .env.example                  # Development environment template (no secrets)
├── .env.production.example       # Production environment template (no secrets)
├── .gitignore                    # Excludes .env*, node_modules, dist, storage/objects
├── docker-compose.yml            # Optional PostgreSQL 16 + Redis 7 containers
├── index.html                    # SPA entry HTML
├── LICENSE                       # MIT License
├── package.json                  # Dependencies & npm scripts
├── README.md                     # This documentation
├── server.ts                     # Express + Vite/static production server entry
├── tsconfig.json                 # TypeScript configuration
├── vercel.json                   # Vercel SPA rewrite & header configuration
└── vite.config.ts                # Vite 8 + React + Tailwind v4 config
```

---

## 12. Software Prerequisites

Install the following on Windows 10/11, macOS, or Linux:

| Tool | Required Version | Windows Installation (`winget`) |
| :--- | :--- | :--- |
| **Node.js** | **v22 LTS** (v20+ minimum) | `winget install OpenJS.NodeJS.LTS` |
| **Git** | Latest | `winget install Git.Git` |
| **FFmpeg** | Latest (`ffmpeg` in `PATH`) | `winget install Gyan.FFmpeg` |
| **PostgreSQL** | v16+ *(or Docker Desktop)* | `winget install PostgreSQL.PostgreSQL.16` or `winget install Docker.DockerDesktop` |
| **VS Code** | Latest | `winget install Microsoft.VisualStudioCode` |

> **Note**: Briqen Creator Studio uses **Node.js + Express + TypeScript** on the backend (no Python virtual environment is required).

---

## 13. VS Code Installation & Extensions

1. Install [Visual Studio Code](https://code.visualstudio.com/).
2. Open the project folder (`File -> Open Folder...`).
3. When prompted in the bottom-right corner, click **Install All** to install the workspace-recommended extensions from `.vscode/extensions.json`:
   - ESLint, Prettier, Tailwind CSS IntelliSense, Docker, SQLTools PostgreSQL driver, and Markdown Mermaid Preview.
4. Use **Run and Debug (`Ctrl+Shift+D`)** with the preconfigured `.vscode/launch.json` profiles:
   - `Start Briqen Dev Server`
   - `Seed 27 Demo Accounts`
   - `Run Automated Test Suite`

---

## 14. Clone the GitHub Repository

```powershell
git clone https://github.com/<your-username>/briqen-creator-studio.git
cd briqen-creator-studio
code .
```

---

## 15. Frontend Installation & Unified Workspace

Because Briqen Creator Studio manages both frontend (`src/`) and backend (`server.ts`, `src/server/`) in a single root `package.json`, one install configures everything:

```powershell
npm install
```

---

## 16. Backend Installation

All backend dependencies (`express`, `drizzle-orm`, `pg`, `bcryptjs`, `jsonwebtoken`, `@google/genai`, `multer`, `zod`, `tsx`) are installed automatically by `npm install`.

On Windows, verify `ffmpeg -version` works in your VS Code terminal before running exports or media tests.

---

## 17. Environment Configuration

Copy `.env.example` to `.env`:

**Windows PowerShell:**
```powershell
Copy-Item .env.example .env
```

**macOS / Linux:**
```bash
cp .env.example .env
```

Or run our automated Windows setup script which copies `.env.example` and generates random cryptographic `JWT_ACCESS_SECRET` and `MEDIA_SIGNING_SECRET` values automatically:

```powershell
powershell -ExecutionPolicy Bypass -File scripts/setup.ps1 -WithDocker
```

For offline / free local development without paid AI keys, `.env.example` defaults to:
```env
LLM_PROVIDER="mock"
IMAGE_PROVIDER="mock"
VIDEO_PROVIDER="mock"
```

---

## 18. Database Setup

### Option A: Docker Compose (Fastest on Windows/macOS/Linux)

```powershell
docker compose up -d postgres
```
Default credentials match `.env.example`:
- Host: `localhost`, Port: `5432`
- User: `postgres`, Password: `postgres`, Database: `briqen_db`
- `DATABASE_URL="postgresql://postgres:postgres@localhost:5432/briqen_db"`

### Option B: Existing Local PostgreSQL Installation

Create the database using `psql`:
```sql
CREATE DATABASE briqen_db;
```
Then update `DATABASE_URL` (or `SQL_HOST`, `SQL_USER`, `SQL_PASSWORD`, `SQL_DB_NAME`) in `.env`.

---

## 19. Redis Setup (Optional Compose Service)

`docker-compose.yml` includes a `redis:7-alpine` container (`localhost:6379`) with a healthcheck (`redis-cli ping`):

```powershell
docker compose up -d redis
```

> Currently, `src/server/workers/jobWorker.ts` executes asynchronous media and FFmpeg export jobs directly in-process via PostgreSQL job state tables (`generation_jobs`, `export_jobs`). `REDIS_URL` is preconfigured for future distributed worker scaling.

---

## 20. Database Migrations & Schema Sync

Push the 17-table Drizzle PostgreSQL schema directly:

```powershell
npm run db:push
```

Or generate and run SQL migrations:

```powershell
npm run db:generate
npm run db:migrate
```

Open Drizzle Studio to inspect tables visually:

```powershell
npm run db:studio
```

---

## 21. Demo Account Setup

Briqen Creator Studio includes an idempotent seeder (`src/server/seeders/demoAccounts.ts`) that creates **exactly 27 demo accounts** plus realistic demo projects, scripts, scenes, jobs, mock assets, exports, and activity logs.

### Commands

```powershell
# Seed 27 demo accounts idempotently (safe to run multiple times)
npm run seed:demo

# Remove only demo accounts (@briqen.demo / is_demo_account = true)
npm run seed:demo:reset

# Reset and cleanly re-seed demo accounts
npm run seed:demo:fresh
```

### Demo Credentials (Development Only)

Default password (override via `DEMO_ACCOUNT_PASSWORD` in `.env`): **`BriqenDemo@2026`**

| Role | Count | Emails | Notes |
| :--- | :---: | :--- | :--- |
| **Super Admin (Owner)** | 2 | `superadmin1@briqen.demo`, `superadmin2@briqen.demo` | Full `/owner/*` and `/admin/*` access |
| **Admin (Worker)** | 5 | `admin1@briqen.demo` ... `admin5@briqen.demo` | Differentiated granular `admin_permissions` profiles |
| **Regular User** | 20 | `user1@briqen.demo` ... `user20@briqen.demo` | Creator workspace with pre-seeded projects & assets |

The login page also displays quick-login buttons when `ENABLE_DEMO_LOGIN=true` and `NODE_ENV !== 'production'`.

---

## 22. How to Run the Application

### Windows PowerShell One-Line Helpers

```powershell
# Full first-time setup (checks Node/FFmpeg, npm install, .env, Docker DB, schema push, demo seed)
powershell -ExecutionPolicy Bypass -File scripts/setup.ps1 -WithDocker

# Start dev server (Express API + Vite frontend on http://localhost:3000)
powershell -ExecutionPolicy Bypass -File scripts/start.ps1

# Or run detached in background and stop later
powershell -ExecutionPolicy Bypass -File scripts/start.ps1 -Background
powershell -ExecutionPolicy Bypass -File scripts/stop.ps1 -Docker
```

### Standard npm Commands (All OS)

```bash
# Development (Express + Vite middleware on port 3000)
npm run dev

# Production build + production Node.js server
npm run build
npm start
```

Open:
- Creator App: `http://localhost:3000`
- Health Check: `http://localhost:3000/health`
- Admin Panel: `http://localhost:3000/admin`
- Owner Console: `http://localhost:3000/owner`

---

## 23. How to Run Automated Tests

Ensure PostgreSQL is running and the dev server (`npm run dev`) is active on port `3000` for integration tests, then run:

```bash
# Full integration + unit suite (12 tests across 5 test files)
npm test

# Offline unit tests only (no server/DB required)
npm run test:unit

# TypeScript check + production Vite build validation
npm run check
```

See [`docs/TESTING_GUIDE.md`](docs/TESTING_GUIDE.md) for detailed test breakdown and measured results.

---

## 24. API Documentation

The backend exposes a REST API under `/api/v1/*` and `/health`. Full endpoint specifications—including HTTP methods, URLs, required roles/permissions, payloads, responses, and error codes—are documented in [`docs/API_DOCUMENTATION.md`](docs/API_DOCUMENTATION.md).

---

## 25. AI Provider Configuration

Switch AI providers purely through `.env` without modifying application code:

- **Offline / Free Mock Mode** (`LLM_PROVIDER=mock`, `IMAGE_PROVIDER=mock`, `VIDEO_PROVIDER=mock`) — uses deterministic structured outputs + FFmpeg synthesis.
- **Google Gemini Mode** (`LLM_PROVIDER=gemini`, `IMAGE_PROVIDER=gemini`, `VIDEO_PROVIDER=gemini`, `GEMINI_API_KEY=...`) — uses `@google/genai` with Search Grounding, Gemini Image, and Interactions Video API.
- **OpenAI Mode** (`LLM_PROVIDER=openai`, `IMAGE_PROVIDER=openai`, `OPENAI_API_KEY=...`) — uses `gpt-4o-mini` and `dall-e-3`; video requires `OPENAI_VIDEO_ENDPOINT`.

---

## 26. Media Storage Configuration

- Generated images, videos, TTS audio, exports, and profile avatars are stored under `OBJECT_STORAGE_DIR` (default `./storage/objects`).
- Files are never exposed via raw directory listing; `/api/v1/media/signed` verifies an HMAC-SHA256 signature and expiration timestamp (`verifySignedMediaParams`) plus path-traversal checks (`resolveSafeStoragePath`).
- When hosting frontend and backend on separate domains, set `PUBLIC_API_ORIGIN` on the backend to its HTTPS origin so signed URLs resolve directly against the API host.

---

## 27. Vercel Deployment (Frontend)

`vercel.json` is preconfigured for Vite + React Router SPA fallback and security headers.

1. Push your repository to GitHub.
2. Import the repository in **Vercel -> Add New Project**.
3. Confirm build settings (auto-detected from `vercel.json`):
   - **Framework Preset**: Vite
   - **Build Command**: `npm run build`
   - **Output Directory**: `dist`
4. Add Vercel Environment Variables:
   - `VITE_API_BASE_URL` = `https://<your-backend-domain>/api/v1`
   - `VITE_APP_NAME` = `Briqen Creator Studio`
5. Deploy. On your backend server, include your Vercel production/preview URLs in `CORS_ORIGINS` and `FRONTEND_URL`.

> **Important**: Because the backend relies on persistent FFmpeg processes, asynchronous long-running job execution, and local/persistent object storage, host the Express API on a persistent container/PaaS service (Cloud Run, Railway, Render, Fly.io, or Docker VPS) rather than serverless functions.

---

## 28. Backend Deployment

Deploy `server.ts` on any Node.js 22+ container host (e.g., Google Cloud Run, Railway, Render, or Docker):

1. Set build command: `npm install && npm run build`
2. Set start command: `npm start` (`node server.ts` using Node 22 native TypeScript strip-types)
3. Attach a managed PostgreSQL 16 database and run `npm run db:push`
4. Ensure `ffmpeg` is installed in the container/runtime image
5. Configure `/health` as the HTTP readiness/liveness probe

Full deployment diagrams and platform steps are in [`docs/DEPLOYMENT_GUIDE.md`](docs/DEPLOYMENT_GUIDE.md).

---

## 29. Production Environment Variables

Use `.env.production.example` as your checklist. Mandatory production settings:

- `NODE_ENV=production`
- `ENABLE_DEMO_ACCOUNTS=false` and `ENABLE_DEMO_LOGIN=false` (enforced by startup guard)
- `JWT_ACCESS_SECRET` (64-char random hex)
- `MEDIA_SIGNING_SECRET` (64-char random hex)
- `DATABASE_URL` (with `sslmode=require` or Cloud SQL Unix socket `SQL_HOST`)
- `APP_URL`, `FRONTEND_URL`, `CORS_ORIGINS` (exact HTTPS origins, no wildcards)
- `GEMINI_API_KEY` / `OPENAI_API_KEY` (server-side only; **never** `VITE_*`)

---

## 30. Troubleshooting

| Symptom | Cause | Resolution |
| :--- | :--- | :--- |
| `scripts/setup.ps1 cannot be loaded because running scripts is disabled` | Windows PowerShell execution policy | Run `powershell -ExecutionPolicy Bypass -File scripts/setup.ps1` |
| `ECONNREFUSED 127.0.0.1:5432` | PostgreSQL not started or wrong credentials | Start local Postgres or run `docker compose up -d postgres` and check `DATABASE_URL` in `.env` |
| `/health` shows `"ffmpeg": "unavailable"` | `ffmpeg` binary missing from `PATH` | Run `winget install Gyan.FFmpeg` (Windows) or `brew install ffmpeg` / `apt install ffmpeg`, then restart terminal |
| `Fatal configuration error: ENABLE_DEMO_ACCOUNTS must not be enabled in production` | Demo flags left `true` with `NODE_ENV=production` | Set `ENABLE_DEMO_ACCOUNTS=false` and `ENABLE_DEMO_LOGIN=false` in production env |
| `Origin not allowed` / CORS blocked from Vercel | Vercel URL missing from backend CORS allowlist | Add Vercel URL to `CORS_ORIGINS` and `FRONTEND_URL` on backend |
| Port `3000` already in use | Previous dev server still running | Run `scripts/stop.ps1` (Windows) or `pkill -f server.ts` (macOS/Linux), or change `PORT` in `.env` |

---

## 31. Security Considerations

- **No Secrets in Frontend**: Only `VITE_API_BASE_URL` and `VITE_APP_NAME` are exposed to the browser. All AI keys, DB credentials, and signing secrets stay server-side.
- **Token Security**: Short-lived (15 min) HS256 JWT access tokens live strictly in JS memory (`inMemoryAccessToken`), paired with `HttpOnly`, `Secure`, `SameSite=None`, `Partitioned` refresh cookies rotated with reuse detection.
- **Immediate Session Revocation**: Password changes, bans, suspensions, and role downgrades increment `users.token_version` and revoke active refresh tokens inside a DB transaction.
- **Anti-Injection & Path Safety**: Drizzle ORM parameterizes all SQL queries; CSV exports neutralize spreadsheet formula prefixes (`=`, `+`, `-`, `@`); storage keys prevent directory traversal outside `OBJECT_STORAGE_DIR`.
- **Production Demo Guard**: `assertDemoModeSafeOnStartup()` and `assertDemoSeedingAllowed()` block demo login and demo seeding whenever `NODE_ENV=production`.

---

## 32. Future Enhancements

- Distributed job queue migration using BullMQ + Redis (`REDIS_URL` already provisioned in Docker Compose)
- S3 / Google Cloud Storage object storage adapter (`STORAGE_PROVIDER=s3|gcs`)
- Stripe / subscription checkout & invoice integration (currently uses PostgreSQL studio credit ledger only)
- Collaborative multi-user real-time script editing & project sharing
- Automated captions, multi-track timeline keyframes, and custom watermark/brand kit rendering

---

## 33. Project Author and License

- **Project**: Briqen Creator Studio
- **Maintainer**: Briqen Creator Studio Engineering (`prajwalkhot39@gmail.com`)
- **License**: Released under the [MIT License](LICENSE).
