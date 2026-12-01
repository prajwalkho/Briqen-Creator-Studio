# API Documentation — Briqen Creator Studio

Base URL: `/api/v1` (or `https://<backend-domain>/api/v1` in split deployments)  
Health Endpoint: `GET /health`

All protected routes require `Authorization: Bearer <accessToken>` (HS256 JWT or Firebase ID token). Mutation/cookie endpoints also require `X-Requested-With: XMLHttpRequest` or an allowed `Origin`.

Standard JSON response envelope:
```json
{
  "success": true,
  "message": "Optional human-readable status",
  "data": {}
}
```

---

## 1. Health Endpoint

### `GET /health`
- **Auth**: Public
- **Response (`200` / `503`)**:
  ```json
  {
    "success": true,
    "service": "Briqen Creator Studio API",
    "timestamp": "2026-11-30T08:36:23.169Z",
    "dependencies": {
      "database": "ok",
      "ffmpeg": "ok",
      "geminiConfigured": false,
      "openaiConfigured": false,
      "openaiVideoConfigured": false,
      "aiProviders": { "llm": "mock", "image": "mock", "video": "mock" }
    }
  }
  ```

---

## 2. Authentication APIs (`/api/v1/auth`)

| Method | URL | Role / Auth | Description |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/auth/config` | Public | Returns `googleOAuthEnabled`, `demoLoginEnabled`, and non-production demo quick-login options |
| `POST` | `/api/v1/auth/register` | Public | Register a new creator account (`fullName`, `email`, `password`) |
| `POST` | `/api/v1/auth/login` | Public | Authenticate with email + password (`rememberMe`), returns `accessToken` + sets `HttpOnly` refresh cookie |
| `POST` | `/api/v1/auth/refresh` | Cookie | Rotates refresh token cookie and issues new 15m `accessToken` |
| `POST` | `/api/v1/auth/logout` | Cookie | Revokes refresh token and clears cookie |
| `GET` | `/api/v1/auth/me` | Authenticated | Returns current user profile + resolved `permissions` array |
| `POST` | `/api/v1/auth/forgot-password` | Public | Generates single-use password reset token (`15m` TTL) |
| `POST` | `/api/v1/auth/reset-password` | Public | Resets password with valid token and revokes active sessions |
| `POST` | `/api/v1/auth/verify-email` | Public | Confirms email or pending email change using verification token |

#### Example: `POST /api/v1/auth/login`
- **Request Body**:
  ```json
  {
    "email": "user1@briqen.demo",
    "password": "BriqenDemo@2026",
    "rememberMe": false
  }
  ```
- **Response (`200`)**:
  ```json
  {
    "success": true,
    "data": {
      "accessToken": "<jwt>",
      "expiresIn": 900,
      "user": {
        "id": "uuid",
        "email": "user1@briqen.demo",
        "role": "user",
        "permissions": []
      }
    }
  }
  ```
- **Possible Errors**: `400` validation error, `401` invalid credentials, `403` (`ACCOUNT_RESTRICTED` if banned/suspended/deleted), `429` rate limit.

---

## 3. User Profile, Settings & Personal Workspace APIs (`/api/v1/users/me`)

All routes require **Authenticated User** (`user`, `admin`, or `super_admin`), strictly scoped to `req.dbUser.id`.

| Method | URL | Description |
| :--- | :--- | :--- |
| `GET` | `/api/v1/users/me` | Fetch profile, `user_preferences`, and `notification_preferences` |
| `PATCH` | `/api/v1/users/me` | Update personal profile fields (`fullName`, `username`, `email` -> triggers `pendingEmail` verification, `phoneNumber`, `bio`, `country`, `state`, `city`, `website`, `linkedinUrl`, `githubUrl`) |
| `POST` | `/api/v1/users/me/resend-verification` | Reissue email verification token |
| `POST` | `/api/v1/users/me/avatar` | Upload avatar (`multipart/form-data` `file`; JPG/JPEG/PNG/WebP max 5 MB) |
| `DELETE` | `/api/v1/users/me/avatar` | Remove custom profile picture |
| `POST` | `/api/v1/users/me/change-password` | Verify current password, enforce complexity, update hash, increment `tokenVersion` |
| `GET` | `/api/v1/users/me/security` | Security posture summary (verified status, password changed timestamp, active session count) |
| `GET` | `/api/v1/users/me/sessions` | List active/revoked refresh sessions |
| `DELETE` | `/api/v1/users/me/sessions/:sessionId` | Revoke a specific session |
| `POST` | `/api/v1/users/me/logout-all` | Revoke all refresh sessions and increment `tokenVersion` |
| `GET` / `PATCH` | `/api/v1/users/me/preferences` | Read or update `theme`, `language`, `timezone`, `defaultAspectRatio`, `defaultExportQuality` |
| `GET` / `PATCH` | `/api/v1/users/me/notifications` | Read or update email & generation notification toggles |
| `GET` | `/api/v1/users/me/export` | Download JSON archive of user's own profile, projects & usage |
| `POST` | `/api/v1/users/me/deletion-request` | Schedule account deletion (requires current password) |
| `POST` | `/api/v1/users/me/cancel-deletion` | Cancel scheduled account deletion |
| `GET` | `/api/v1/users/me/assets` | List user's own media assets + rendered video exports with signed URLs & storage total |
| `GET` | `/api/v1/users/me/usage` | Return credit balance, settled/reserved/refunded totals, media breakdown, generation history & ledger |
| `GET` | `/api/v1/users/me/activity` | Return user's own `user_activities` timeline |

---

## 4. Project, Script & Scene APIs

All routes require **Authenticated User** and enforce `projects.userId === req.dbUser.id`.

### Projects (`/api/v1/projects`)
| Method | URL | Request / Notes |
| :--- | :--- | :--- |
| `GET` | `/api/v1/projects` | List user's projects (`?search=`) |
| `POST` | `/api/v1/projects` | Create project (`title`, `description`, `brandName`, `targetAudience`, `platform`, `aspectRatio`, optional `initialScript`) |
| `GET` | `/api/v1/projects/:projectId` | Get project + scripts + scenes + assets |
| `PATCH` | `/api/v1/projects/:projectId` | Update project metadata/status |
| `DELETE` | `/api/v1/projects/:projectId` | Delete project and cascade children |
| `GET` | `/api/v1/billing/ledger` | List user's `billing_transactions` |

### Scripts (`/api/v1/projects/:projectId/scripts*`)
| Method | URL | Description |
| :--- | :--- | :--- |
| `POST` | `/api/v1/projects/:projectId/scripts` | Save manual script edit as a new immutable revision |
| `GET` | `/api/v1/projects/:projectId/scripts` | List immutable script revisions (`versionNumber` desc) |
| `GET` | `/api/v1/scripts/:scriptId/revisions` | Alias for listing project revisions |
| `POST` | `/api/v1/projects/:projectId/scripts/generate` | Generate structured marketing script via active `LLMProvider` |
| `POST` | `/api/v1/projects/:projectId/scripts/revise` | Improve script via active `LLMProvider` |
| `POST` | `/api/v1/projects/:projectId/scripts/:revisionId/restore` | Restore an earlier revision as a new immutable snapshot |
| `POST` | `/api/v1/projects/:projectId/scripts/extract-scenes` | Extract Zod-validated scenes from script into `scenes` table |

### Scenes (`/api/v1/scenes*`)
| Method | URL | Description |
| :--- | :--- | :--- |
| `POST` | `/api/v1/projects/:projectId/scenes` | Create a manual scene |
| `GET` | `/api/v1/projects/:projectId/scenes` | List ordered scenes for project |
| `PATCH` | `/api/v1/scenes/:sceneId` | Update narration, prompts, `durationSec`, `transition`, `mediaPreference` |
| `POST` | `/api/v1/scenes/:sceneId/duplicate` | Duplicate an existing scene |
| `DELETE` | `/api/v1/scenes/:sceneId` | Delete scene |
| `PUT` | `/api/v1/projects/:projectId/scenes/reorder` | Reorder scenes (`{ orderedSceneIds: string[] }`) |

---

## 5. AI Generation, Assets & Video Export APIs

### Provider-Independent AI Endpoints (`/api/v1/ai/*`)
| Method | URL | Response Status | Description |
| :--- | :--- | :---: | :--- |
| `GET` | `/api/v1/ai/providers` | `200` | Active provider defaults, capability metadata & masked key availability |
| `POST` | `/api/v1/ai/scripts/generate` | `201` | Generate script & save new revision |
| `POST` | `/api/v1/ai/scripts/:scriptId/improve` | `201` | Improve script (`rewrite\|grammar\|clarity\|engaging\|tone\|expand\|shorten\|alternative`) |
| `GET` | `/api/v1/ai/scripts/:scriptId/revisions` | `200` | List revision snapshots |
| `POST` | `/api/v1/ai/scenes/extract` | `201` | Extract structured JSON scenes via LLM + Zod |
| `PATCH` | `/api/v1/ai/scenes/:sceneId` | `200` | Edit scene metadata |
| `POST` | `/api/v1/ai/images/generate` | `202` | Enqueue async scene image generation (`{ projectId, sceneId, prompt, aspectRatio, idempotencyKey? }`) |
| `POST` | `/api/v1/ai/videos/generate` | `202` | Enqueue async text-to-video / image-to-video job (`{ projectId, sceneId, prompt, durationSec, aspectRatio, idempotencyKey? }`) |
| `GET` | `/api/v1/ai/jobs/:jobId` (and `/ai/images/jobs/:jobId`, `/ai/videos/jobs/:jobId`) | `200` | Poll job progress (`0-100`), status, attempts & signed result asset URL |
| `POST` | `/api/v1/ai/jobs/:jobId/retry` | `202` | Free technical retry reusing `action_id` |
| `POST` | `/api/v1/ai/jobs/:jobId/cancel` | `200` | Cooperative cancellation via `AbortController` |
| `POST` | `/api/v1/ai/assets/:assetId/accept` | `200` | Accept generated asset onto scene |
| `POST` | `/api/v1/ai/assets/:assetId/reject` | `200` | Reject generated asset |

### Media, TTS, Music & Exports
| Method | URL | Description |
| :--- | :--- | :--- |
| `POST` | `/api/v1/scenes/:sceneId/generate-image` | Scene image shortcut (`HTTP 202`) |
| `POST` | `/api/v1/scenes/:sceneId/generate-video` | Scene video shortcut (`HTTP 202`) |
| `POST` | `/api/v1/scenes/:sceneId/generate-tts` | Queue TTS narration (`HTTP 202`) |
| `POST` | `/api/v1/projects/:projectId/generate-music` | Queue background music generation (`HTTP 202`) |
| `POST` | `/api/v1/scenes/:sceneId/regenerate` | Billable regeneration creating a new `action_id` (`HTTP 202`) |
| `GET` | `/api/v1/jobs/:jobId` & `/api/v1/projects/:projectId/jobs` | Job status & project job history |
| `POST` | `/api/v1/analyze/image` & `/api/v1/analyze/video` | Upload media (`multipart/form-data`) for prompt/visual analysis |
| `GET` | `/api/v1/media/signed` | Public HMAC-SHA256 verified media streaming (`?key=&exp=&sig=`) |
| `GET` / `POST` | `/api/v1/projects/:projectId/assets` | List or upload custom project media asset |
| `POST` | `/api/v1/assets/:assetId/select` | Select asset for scene |
| `DELETE` | `/api/v1/assets/:assetId` | Delete owned asset |
| `POST` | `/api/v1/projects/:projectId/exports` | Queue FFmpeg MP4 timeline render (`HTTP 202`) |
| `GET` | `/api/v1/exports/:exportId` & `/api/v1/projects/:projectId/exports` | Poll export progress & download signed MP4 |

---

## 6. Scoped Admin Panel APIs (`/api/v1/admin`)

Requires `admin` or `super_admin` role **plus** the specified granular permission (`403 PERMISSION_DENIED` otherwise). Worker Admins are restricted to regular `user` targets.

| Method | URL | Required Permission | Description |
| :--- | :--- | :--- | :--- |
| `GET` | `/api/v1/admin/bootstrap-status` | Authenticated | Checks whether initial Super Admin bootstrap is needed |
| `POST` | `/api/v1/admin/bootstrap-super-admin` | Authenticated | Bootstraps first Super Admin only when 0 Super Admins exist |
| `GET` | `/api/v1/admin/dashboard/stats` | `analytics.operational.view` | Operational dashboard counts & recent activity |
| `GET` | `/api/v1/admin/dashboard/activity` | `analytics.operational.view` | Recent operational activity feed |
| `GET` | `/api/v1/admin/dashboard/registrations` | `analytics.operational.view` | Registration trend series |
| `GET` | `/api/v1/admin/users` | `users.view` | Paginated user directory (`admin` sees regular users only; `super_admin` sees all) |
| `POST` | `/api/v1/admin/users` | `users.create` | Create new user (`admin` can only create `user`) |
| `GET` | `/api/v1/admin/users/:userId` | `users.view` | Detailed user profile & metrics |
| `PATCH` | `/api/v1/admin/users/:userId` | `users.edit` | Edit target user profile/credits |
| `POST` | `/api/v1/admin/users/:userId/avatar` | `users.edit` | Update target user avatar |
| `DELETE` | `/api/v1/admin/users/:userId` | `users.delete` | Soft delete (`?permanent=true` requires `super_admin`) |
| `POST` | `/api/v1/admin/users/:userId/restore` | `users.delete` | Restore soft-deleted account |
| `POST` | `/api/v1/admin/users/:userId/send-verification` | `users.edit` | Trigger verification token for target user |
| `POST` | `/api/v1/admin/users/:userId/send-password-reset` | `users.edit` | Trigger password reset token for target user |
| `GET` | `/api/v1/admin/users/:userId/projects` | `projects.view` | Inspect user's projects |
| `GET` | `/api/v1/admin/users/:userId/scripts` | `scripts.view` | Inspect user's scripts |
| `GET` | `/api/v1/admin/users/:userId/scenes` | `scenes.view` | Inspect user's scenes |
| `GET` | `/api/v1/admin/users/:userId/generations` | `generations.view` | Inspect user's AI jobs & actions |
| `GET` | `/api/v1/admin/users/:userId/assets` | `assets.view` | Inspect user's media assets |
| `GET` / `DELETE` | `/api/v1/admin/users/:userId/sessions` (`/:sessionId`) | `users.view` / `users.edit` | View or revoke user sessions |
| `GET` | `/api/v1/admin/users/:userId/activity` | `users.view` | View user activity log |
| `GET` | `/api/v1/admin/users/:userId/ban-history` | `users.view` | View user ban/unban history |
| `GET` | `/api/v1/admin/users/:userId/export` | `reports.export` | Export user report JSON |
| `GET` | `/api/v1/admin/bans` | `users.view` | List banned/suspended users |
| `POST` | `/api/v1/admin/users/:userId/ban` | `users.ban` | Temporary or permanent ban + immediate JWT revocation |
| `POST` | `/api/v1/admin/users/:userId/unban` | `users.unban` | Unban user and record ban history |
| `PATCH` | `/api/v1/admin/users/:userId/role` | **`super_admin` only** | Change user role (`user` / `admin` / `super_admin`) |
| `GET` | `/api/v1/admin/activities` | `analytics.operational.view` | Platform activity stream |
| `GET` | `/api/v1/admin/audit-logs` / `/:logId` | `analytics.operational.view` | Operational audit logs |
| `GET` | `/api/v1/admin/projects` | `projects.view` | Operational projects queue |
| `PATCH` | `/api/v1/admin/projects/:projectId` | `projects.manage` | Update project status/title |
| `POST` | `/api/v1/admin/generation-jobs/:jobId/retry` | `generations.retry` | Retry failed generation job |
| `GET` | `/api/v1/admin/reports/export` | `reports.export` | Download CSV operational user report |

---

## 7. Platform Owner Console APIs (`/api/v1/owner`)

All `/owner/*` routes (except recovery endpoints guarded by `OWNER_RECOVERY_KEY`) strictly require **`super_admin`** role (`403` for `admin` and `user`).

| Method | URL | Description |
| :--- | :--- | :--- |
| `GET` | `/api/v1/owner/recovery-status` | Reports whether `OWNER_RECOVERY_KEY` recovery is configured |
| `POST` | `/api/v1/owner/recover` | Emergency owner recovery using `OWNER_RECOVERY_KEY` |
| `GET` | `/api/v1/owner/overview` | Platform-wide KPIs (users, roles, projects, AI jobs, storage, credit ledger; `billingImplemented: false`) |
| `GET` | `/api/v1/owner/analytics` | Time-series SQL analytics (`?range=7d\|30d\|90d\|365d\|all&granularity=daily\|weekly\|monthly\|yearly`) |
| `GET` | `/api/v1/owner/analytics/export` | Download CSV analytics (`?type=overview\|users\|projects\|ai\|financial`) |
| `GET` | `/api/v1/owner/permissions` | List all 20 granular permissions + assigned Admin counts |
| `GET` | `/api/v1/owner/admins` | List all `admin` and `super_admin` accounts with action metrics |
| `POST` | `/api/v1/owner/admins` | Create worker Admin (defaults to `DEFAULT_ADMIN_PERMISSIONS`) |
| `GET` | `/api/v1/owner/admins/:adminId` | Inspect Admin sessions, created users, bans, audit logs & stats |
| `PATCH` | `/api/v1/owner/admins/:adminId` | Update Admin status/role (`409` if attempting self-demotion or last Super Admin lockout) |
| `PUT` | `/api/v1/owner/admins/:adminId/permissions` | Replace worker Admin's DB-backed `admin_permissions` immediately |
| `GET` / `DELETE` | `/api/v1/owner/projects` (`/:projectId`) | Platform-wide project governance |
| `GET` / `PATCH` | `/api/v1/owner/system` | Read/update persisted `platform_settings`, masked AI provider status & storage health |
| `GET` | `/api/v1/owner/audit-logs` | Filterable immutable audit log history |
| `GET` | `/api/v1/owner/audit-logs/export` | Download full audit logs CSV |
