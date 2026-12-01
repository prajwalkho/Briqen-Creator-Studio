# System Architecture — Briqen Creator Studio

## 1. System Overview

Briqen Creator Studio is a full-stack TypeScript web platform combining a **React 19 + Vite** single-page application with an **Express REST API**, **Drizzle ORM + PostgreSQL** persistence layer, **provider-independent AI adapter factory**, **asynchronous background worker**, **FFmpeg media pipeline**, and **HMAC-signed local object storage**.

---

## 2. Component Diagram

```mermaid
flowchart TB
  subgraph Client["Frontend SPA (React 19 + Vite + Tailwind CSS v4)"]
    UI["Creator Workspace / Studio / Settings"]
    AdminUI["Scoped Admin Panel (/admin/*)"]
    OwnerUI["Platform Owner Console (/owner/*)"]
    AuthCtx["AuthContext (In-Memory JWT + Firebase OAuth)"]
    APIClient["api.ts & authHttp (VITE_API_BASE_URL)"]
    UI --> AuthCtx
    AdminUI --> AuthCtx
    OwnerUI --> AuthCtx
    AuthCtx --> APIClient
  end

  subgraph Server["Backend API & Worker (Node.js 22 + Express)"]
    Router["/api/v1/* Routers + /health"]
    AuthMW["requireAuth + requireRole + requirePermission"]
    AISvc["AI Services (Script / Improve / Scene / Image / Video)"]
    AIFactory["AI Provider Factory (gemini | openai | mock)"]
    Worker["Async Job Worker (AbortController + Stale Guards)"]
    Storage["Object Storage + HMAC-SHA256 Signed URLs"]
    FFmpeg["FFmpeg CLI (MP4 Render & Mock Media Synthesis)"]
    Router --> AuthMW
    AuthMW --> AISvc
    AISvc --> AIFactory
    AuthMW --> Worker
    Worker --> AIFactory
    Worker --> Storage
    Worker --> FFmpeg
  end

  subgraph Data["Persistence & External Providers"]
    PG[("PostgreSQL 16 (17 Tables via Drizzle ORM)")]
    ObjFS[("Disk Object Store (./storage/objects)")]
    Gemini["Google Gemini API (@google/genai)"]
    OpenAI["OpenAI API (gpt-4o-mini / dall-e-3)"]
    Firebase["Firebase Auth (Optional Google Sign-In)"]
  end

  APIClient -- "HTTPS + Bearer JWT + HttpOnly Cookie" --> Router
  AuthMW --> PG
  AISvc --> PG
  Worker --> PG
  Storage --> ObjFS
  AIFactory --> Gemini
  AIFactory --> OpenAI
  AuthCtx --> Firebase
  AuthMW --> Firebase
```

---

## 3. Request Lifecycle

1. **Ingress & CORS**: `server.ts` enforces strict origin checks (`isAllowedOrigin`) allowing same-host requests, `APP_URL`, `FRONTEND_URL`, and `CORS_ORIGINS` (plus `localhost` in development), and applies a sliding-window rate limiter (`300 req/min/IP` on `/api/v1/*`, plus stricter limiters on auth/admin/owner mutations).
2. **Authentication (`src/middleware/auth.ts`)**:
   - Extracts `Authorization: Bearer <token>`.
   - Verifies local HS256 JWT (or falls back to Firebase Admin ID token verification).
   - Queries `users` in PostgreSQL, checks `tokenVersion` parity, enforces `accountStatus === 'active'` (and auto-clears expired temporary bans), and loads DB-backed `admin_permissions` for `admin` accounts.
3. **Authorization (`src/server/auth/rbac.ts`)**:
   - `requireRole(...)` enforces canonical 3-role tiers (`super_admin`, `admin`, `user`).
   - `requirePermission(perm)` checks `admin_permissions` for worker Admins; on denial, logs an append-only `'denied'` entry to `admin_audit_logs` and returns `HTTP 403 { code: 'PERMISSION_DENIED' }`.
4. **Persistence & Response**: Route handlers execute Zod input validation, parameterized Drizzle ORM queries, and return consistent JSON `{ success, message, data }` payloads (or CSV attachments for exports).

---

## 4. Asynchronous AI Job Lifecycle

```mermaid
sequenceDiagram
  autonumber
  participant U as Creator Browser
  participant API as Express API (/api/v1/ai/*)
  participant DB as PostgreSQL (Drizzle ORM)
  participant W as In-Process Job Worker
  participant P as AI Provider (Gemini / OpenAI / Mock)
  participant S as Storage & FFmpeg

  U->>API: POST /ai/images/generate or /ai/videos/generate (with idempotencyKey)
  API->>DB: Transaction: Check idempotencyKey, reserve credits, create generation_actions + generation_jobs (queued)
  API-->>U: HTTP 202 Accepted { jobId, status: "queued" }
  API->>W: Dispatch async execution (non-blocking)
  W->>DB: Update job=processing, create generation_attempts (#1)
  W->>P: Invoke adapter with AbortController timeout
  P-->>W: Binary image/video buffer
  W->>S: Save object to disk + verify via FFmpeg/metadata
  W->>DB: Verify job wasn't cancelled/superseded; else mark attempt=stale_ignored
  W->>DB: Save asset row, settle credits, mark job=succeeded (100%)
  U->>API: Poll GET /ai/jobs/:jobId
  API-->>U: { status: "succeeded", progress: 100, asset: { signedUrl } }
```

### Reliability Safeguards in `src/server/workers/jobWorker.ts`
- **Idempotency**: Duplicate client submissions with the same `idempotencyKey` return the existing job instead of creating duplicate charges.
- **Technical Retry vs Regeneration**: `POST /api/v1/ai/jobs/:jobId/retry` creates a new `generation_attempts` record under the *same* `actionId` with zero extra credit deduction, whereas `POST /api/v1/scenes/:sceneId/regenerate` starts a fresh `actionId`.
- **Stale Response Guard**: If a job is cancelled (`POST /api/v1/ai/jobs/:jobId/cancel`) or times out before the provider resolves, the late response is discarded and recorded as `attempt.status = 'stale_ignored'`.

---

## 5. Deployment Structure

```mermaid
flowchart LR
  Users["Creators, Admins & Owner"] -->|HTTPS| Vercel["Vercel CDN (React Vite SPA)"]
  Vercel -- "VITE_API_BASE_URL + CORS_ORIGINS" --> Backend["Persistent Node.js 22 Host (Cloud Run / Railway / Render)"]
  Backend --> PG[("Managed PostgreSQL / Cloud SQL")]
  Backend --> Disk[("Persistent Volume / Object Storage")]
  Backend --> FFmpeg["FFmpeg Binary"]
  Backend --> AI["Gemini / OpenAI APIs"]
```

- **Unified Deployment Mode** (Cloud Run / Docker / local `npm start`): `node server.ts` serves both `dist/` static SPA assets and `/api/v1/*` on one origin.
- **Split Deployment Mode** (Vercel Frontend + External Backend): Vercel builds `dist/` via `vercel.json` and calls the Express backend via `VITE_API_BASE_URL`, with `CORS_ORIGINS`, `FRONTEND_URL`, and `PUBLIC_API_ORIGIN` configured on the backend.

---

## 6. Security Boundaries

1. **Client Boundary**: Browser receives only public config (`VITE_API_BASE_URL`, `VITE_APP_NAME`, Firebase public client config) and in-memory JWT access tokens.
2. **CSRF & Cookie Boundary**: Refresh tokens use `HttpOnly; Secure; SameSite=None; Partitioned` cookies scoped to `Path=/api/v1/auth` paired with `X-Requested-With` / Origin validation (`verifySameOriginOrCustomHeader`).
3. **RBAC Boundary**: Worker `admin` routes explicitly restrict target lookups so Admins can never view, edit, ban, delete, or escalate `admin` or `super_admin` accounts; `/api/v1/owner/*` strictly enforces `requireRole('super_admin')`.
4. **Media Storage Boundary**: `resolveSafeStoragePath` prevents path traversal (`..`), and `/api/v1/media/signed` verifies HMAC-SHA256 signatures and expiration timestamps before streaming media.
5. **Production Demo Boundary**: `assertDemoModeSafeOnStartup()` throws on startup if `NODE_ENV=production` and `ENABLE_DEMO_ACCOUNTS=true` or `ENABLE_DEMO_LOGIN=true`.
