# Deployment & Environment Guide — Briqen Creator Studio

---

## 1. Environment Matrix

| Setting | Local Dev | Automated Testing | Vercel Preview | Production |
| :--- | :--- | :--- | :--- | :--- |
| `NODE_ENV` | `development` | `development` | `production` (SPA) | `production` |
| `LLM_PROVIDER` / `IMAGE_PROVIDER` / `VIDEO_PROVIDER` | `mock` (or `gemini`/`openai`) | `mock` | N/A (Frontend points to staging API) | `gemini` or `openai` |
| `ENABLE_DEMO_ACCOUNTS` / `ENABLE_DEMO_LOGIN` | `true` | `true` | `false` | **`false`** (enforced on boot) |
| `JWT_ACCESS_SECRET` | Random local 64-hex | Random local 64-hex | Staging secret on backend | **Unique 64-hex secret** |
| `MEDIA_SIGNING_SECRET` | Random local 64-hex | Random local 64-hex | Staging secret on backend | **Unique 64-hex secret** |
| `DATABASE_URL` / `SQL_*` | Local Postgres or Docker | Local test DB | Staging Managed Postgres | Managed Postgres (`sslmode=require`) or Cloud SQL |
| `CORS_ORIGINS` | `http://localhost:3000,http://localhost:5173` | `http://127.0.0.1:3000` | Preview URL | Exact `https://` frontend origin |

---

## 2. Deployment Architecture

```mermaid
flowchart TB
  Browser["User Browser (HTTPS)"] --> Vercel["Vercel Edge Network (dist/ React SPA)"]
  Browser -->|"Direct /api/v1/* & Signed Media"| Backend["Persistent Node.js 22 Service (Cloud Run / Railway / Render)"]
  Backend --> DB[("Managed PostgreSQL 16 / Cloud SQL")]
  Backend --> Vol[("Persistent Disk Volume (OBJECT_STORAGE_DIR)")]
  Backend --> FFmpeg["FFmpeg Binary"]
  Backend --> AI["Gemini / OpenAI APIs"]
```

### Why Backend and Worker Stay Off Vercel Serverless
- Video compilation (`ffmpeg`) and asynchronous generation jobs (`src/server/workers/jobWorker.ts`) require persistent process execution beyond short-lived serverless function timeouts, plus local/persistent filesystem access (`OBJECT_STORAGE_DIR`).
- Therefore, **deploy the React frontend (`dist/`) to Vercel** and **host the Node.js 22 Express backend (`server.ts`) on a persistent container/PaaS host** (such as Google Cloud Run, Railway, Render, Fly.io, or a Docker VM)—or run unified Cloud Run serving both `dist/` and `/api/v1/*`.

---

## 3. Vercel Frontend Deployment Steps

1. Push the repository to GitHub (`.github/workflows/ci.yml` automatically validates `tsc --noEmit`, `vite build`, and unit tests).
2. Log into [Vercel](https://vercel.com), click **Add New -> Project**, and import your GitHub repo.
3. Vercel automatically reads `vercel.json`:
   - **Framework**: `vite`
   - **Build Command**: `npm run build`
   - **Output Directory**: `dist`
   - **SPA Fallback**: All non-asset routes rewrite cleanly to `/index.html` for React Router.
4. Configure **Environment Variables** in Vercel Project Settings (Production & Preview):
   - `VITE_API_BASE_URL`: `https://<your-backend-domain>/api/v1`
   - `VITE_APP_NAME`: `Briqen Creator Studio`
   *(Never add `GEMINI_API_KEY`, `OPENAI_API_KEY`, `JWT_ACCESS_SECRET`, or database URLs to Vercel `VITE_*` variables.)*
5. Click **Deploy**. For preview branches, add the Vercel preview domain to `CORS_ORIGINS` on your staging backend.

---

## 4. Backend Deployment Steps (Cloud Run / Railway / Render / Docker)

1. Provision a **Managed PostgreSQL 16** database (Cloud SQL, Neon, Supabase, RDS, or Railway Postgres).
2. Provision a Node.js 22 runtime with `ffmpeg` installed:
   - **Build Command**: `npm install && npm run build`
   - **Start Command**: `npm start` (executes `node server.ts` natively on Node 22)
3. Set production environment variables from `.env.production.example`:
   - `NODE_ENV=production`
   - `PORT=3000` (or platform-injected `PORT`)
   - `DATABASE_URL=...` (or `SQL_HOST`, `SQL_USER`, `SQL_PASSWORD`, `SQL_DB_NAME`)
   - `JWT_ACCESS_SECRET=...` (min 32 chars, 64 hex chars recommended)
   - `MEDIA_SIGNING_SECRET=...` (min 32 chars)
   - `APP_URL=https://<your-backend-domain>`
   - `FRONTEND_URL=https://<your-vercel-app>.vercel.app`
   - `CORS_ORIGINS=https://<your-vercel-app>.vercel.app`
   - `PUBLIC_API_ORIGIN=https://<your-backend-domain>`
   - `ENABLE_DEMO_ACCOUNTS=false`
   - `ENABLE_DEMO_LOGIN=false`
   - `GEMINI_API_KEY=...` (when `LLM_PROVIDER=gemini` / `IMAGE_PROVIDER=gemini` / `VIDEO_PROVIDER=gemini`)
4. Push schema migrations to the production database:
   ```bash
   npm run db:push
   ```
5. Verify health endpoint:
   ```bash
   curl -fsS https://<your-backend-domain>/health
   ```
   Confirm `dependencies.database === "ok"` and `dependencies.ffmpeg === "ok"`.

---

## 5. Production Security Checklist

- [ ] `NODE_ENV=production` set on backend host
- [ ] `ENABLE_DEMO_ACCOUNTS=false` and `ENABLE_DEMO_LOGIN=false`
- [ ] Unique `JWT_ACCESS_SECRET`, `MEDIA_SIGNING_SECRET`, and `OWNER_RECOVERY_KEY` configured
- [ ] HTTPS enforced on both Vercel frontend and backend API domain
- [ ] `CORS_ORIGINS` strictly restricted to exact frontend origins
- [ ] Managed PostgreSQL TLS enabled (`sslmode=require` or Cloud SQL proxy socket)
- [ ] Persistent storage volume attached to `OBJECT_STORAGE_DIR` (if not using unified ephemeral testing)
- [ ] First Super Admin account bootstrapped via `/admin/bootstrap-super-admin` or Owner recovery
