# Testing Guide — Briqen Creator Studio

Briqen Creator Studio uses **Node.js's built-in test runner (`node --test`)** with TypeScript support (`Node v22+`) and runs completely offline without paid AI API keys using deterministic mock providers and FFmpeg synthesis.

---

## 1. Test Suites

| File | Coverage | Requires Running Server & DB? |
| :--- | :--- | :--- |
| `tests/workflow.test.ts` | Object storage write/sign/verify/path-traversal, mock script/revision/scene extraction, FFmpeg PNG/MP4/WAV synthesis, side-by-side line diffing | No (runs completely offline) |
| `tests/auth.test.ts` | Unauth rejection, registration validation, login, JWT + refresh cookie rotation, token reuse detection, password reset, email verification, project ownership isolation | Yes (`127.0.0.1:3000` + PostgreSQL) |
| `tests/ai.test.ts` | AI provider factory & error classes, Zod scene schema validation, end-to-end `/api/v1/ai/*` workflows, async timeout, stale response discard, free retry (`action_id` reuse) | Yes (`127.0.0.1:3000` + PostgreSQL) |
| `tests/settings.test.ts` | Profile update, pending email change verification, avatar image upload/validation/removal, password change & session revocation, preferences, notification settings, account export & scheduled deletion/cancellation | Yes (`127.0.0.1:3000` + PostgreSQL) |
| `tests/admin.test.ts` | Production demo safety guard, idempotent 27-account seeding & real DB logins, 3-role RBAC (`super_admin`, `admin`, `user`), granular `admin_permissions` allow/deny + instant grant, worker Admin scoping, `/owner/*` analytics & CSV export, self-demotion guard, ban/unban immediate JWT revocation, soft-delete/restore/permanent delete, audit logs | Yes (`127.0.0.1:3000` + PostgreSQL) |

---

## 2. Running Tests

### Run Offline Unit Tests Only
```bash
npm run test:unit
```

### Run TypeScript Check & Production Build
```bash
npm run lint
npm run build
# or combined:
npm run check
```

### Run Full Test Suite (Unit + Integration)
1. Ensure PostgreSQL is running and schema is pushed (`npm run db:push`).
2. Start the server on port `3000` (`npm run dev`, or `scripts/start.ps1 -Background` on Windows).
3. Run:
   ```bash
   npm test
   ```

---

## 3. Latest Verified Test Run (2026-11-30)

Executed against Node.js `v22.23.5`, live PostgreSQL, FFmpeg, and mock AI providers (`npm test`):

- **Total subtests**: 12
- **Passed**: 12
- **Failed**: 0
- **Cancelled / Skipped**: 0
- **Total duration**: `158,192.72 ms` (~158.2s)
- **Typecheck (`npm run lint` / `tsc --noEmit`)**: Passed (0 errors)
- **Production build (`npm run build` / `vite build`)**: Passed
- **Production boot smoke test (`NODE_ENV=production node server.ts`)**: `GET /health` -> HTTP `200`, `GET /` -> HTTP `200`
