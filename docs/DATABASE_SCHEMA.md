# Database Schema — Briqen Creator Studio

Briqen Creator Studio uses **PostgreSQL** managed through **Drizzle ORM** (`src/db/schema.ts`). All foreign keys enforce referential integrity with `ON DELETE CASCADE` or `ON DELETE SET NULL`, and hot lookup paths are indexed.

---

## 1. Entity-Relationship Diagram

```mermaid
erDiagram
  users ||--o{ refresh_tokens : "has"
  users ||--o{ password_reset_tokens : "requests"
  users ||--o{ email_verification_tokens : "verifies"
  users ||--|| user_preferences : "configures"
  users ||--|| notification_preferences : "configures"
  users ||--o{ projects : "owns"
  users ||--o{ assets : "owns"
  users ||--o{ billing_transactions : "incurs"
  users ||--o{ user_ban_history : "receives"
  users ||--o{ user_activities : "generates"
  users ||--o{ admin_permissions : "holds"
  permissions ||--o{ admin_permissions : "defines"
  users ||--o{ admin_audit_logs : "audited_by"
  users ||--o{ platform_settings : "updates"

  projects ||--o{ script_revisions : "versions"
  projects ||--o{ scenes : "contains"
  projects ||--o{ assets : "stores"
  projects ||--o{ exports : "renders"
  projects ||--o{ export_jobs : "tracks"
  projects ||--o{ generation_actions : "requests"
  projects ||--o{ generation_jobs : "runs"

  script_revisions ||--o{ scenes : "extracted_into"
  scenes ||--o{ assets : "receives"
  scenes ||--o{ generation_actions : "targets"

  generation_actions ||--|| generation_jobs : "dispatches"
  generation_actions ||--o{ generation_attempts : "tracks"
  generation_actions ||--|| billing_transactions : "bills"
  generation_jobs ||--o{ generation_attempts : "attempts"

  exports ||--|| export_jobs : "tracks"
```

---

## 2. Table Reference (17 Tables)

### Authentication, Users & Preferences

| Table | Purpose | Key Columns & Constraints |
| :--- | :--- | :--- |
| `users` | Core user, admin, and owner accounts | `id` (UUID PK), `uid` (unique), `email` (indexed), `username` (unique index), `role` (`super_admin \| admin \| user`), `account_status` (`active \| banned \| suspended \| deleted \| deactivated`), `token_version`, `is_demo_account`, `credits_balance` |
| `refresh_tokens` | Rotating session refresh tokens | `id` (UUID PK), `user_id` (FK -> `users.id`), `token_hash` (unique SHA-256), `family_id`, `replaced_by_token_id`, `expires_at`, `revoked_at` |
| `password_reset_tokens` | Single-use password reset tokens | `id` (UUID PK), `user_id` (FK), `token_hash` (unique), `expires_at`, `used_at` |
| `email_verification_tokens` | Email verification & pending email change tokens | `id` (UUID PK), `user_id` (FK), `pending_email`, `token_hash` (unique), `expires_at`, `used_at` |
| `user_preferences` | Theme, timezone, locale & default export settings | `user_id` (unique FK -> `users.id`), `theme`, `language`, `timezone`, `default_aspect_ratio`, `default_export_quality` |
| `notification_preferences` | Email & workspace alert preferences | `user_id` (unique FK -> `users.id`), `email_notifications`, `project_updates`, `generation_completed`, `generation_failed`, `marketing_emails` |

### Video Production Studio

| Table | Purpose | Key Columns & Constraints |
| :--- | :--- | :--- |
| `projects` | Creator video projects | `id` (UUID PK), `user_id` (FK), `title`, `brand_name`, `platform`, `aspect_ratio`, `status` (`draft \| processing \| completed \| failed`), `active_script_revision_id`, `selected_music_asset_id` |
| `script_revisions` | Immutable script snapshot history | `id` (UUID PK), `project_id` (FK), `version_number`, unique `(project_id, version_number)`, `content`, `ai_model_used`, `grounding_sources` (JSONB), `usage_json` (JSONB) |
| `scenes` | Ordered storyboard scenes | `id` (UUID PK), `project_id` (FK), `script_revision_id` (FK, set null), `scene_order`, `narration`, `image_prompt`, `video_prompt`, `duration_sec`, `transition`, `selected_asset_id`, `voiceover_asset_id` |
| `assets` | Generated or uploaded media metadata | `id` (UUID PK), `project_id` (FK), `scene_id` (FK, set null), `user_id` (FK), `asset_type` (`image \| video \| audio_tts \| audio_music \| upload`), `storage_key`, `file_size_bytes`, `provider`, `model`, `is_accepted` |
| `exports` | Rendered MP4 export records & timeline snapshots | `id` (UUID PK), `project_id` (FK), `user_id` (FK), `format`, `resolution`, `total_duration_sec`, `snapshot_json` (JSONB), `storage_key`, `status` |
| `export_jobs` | FFmpeg export render job progress | `id` (UUID PK), `export_id` (unique FK -> `exports.id`), `project_id` (FK), `status`, `progress_pct`, `current_step`, `error_message` |

### Async AI Generation & Credit Ledger

| Table | Purpose | Key Columns & Constraints |
| :--- | :--- | :--- |
| `generation_actions` | Idempotent unit of AI work | `id` (UUID PK), `idempotency_key` (unique), `media_type`, `provider`, `model`, `prompt`, `status` |
| `generation_jobs` | Async execution status & progress | `id` (UUID PK), `action_id` (unique FK -> `generation_actions.id`), `status` (`queued \| processing \| succeeded \| failed \| retrying \| cancelled \| timed_out`), `progress`, `result_asset_id`, `attempt_count` |
| `generation_attempts` | Individual execution attempts & retry audit | `id` (UUID PK), `job_id` (FK), `action_id` (FK), `attempt_number`, `status` (`queued \| processing \| succeeded \| failed \| timed_out \| stale_ignored`), `duration_ms`, `usage_json` |
| `billing_transactions` | 1-to-1 credit ledger per action | `id` (UUID PK), `action_id` (unique FK -> `generation_actions.id`), `user_id` (FK), `estimated_credits`, `actual_credits`, `status` (`reserved \| settled \| refunded`) |

### Governance, RBAC & Audit Logs

| Table | Purpose | Key Columns & Constraints |
| :--- | :--- | :--- |
| `permissions` | Catalog of 20 granular Admin permissions | `id` (UUID PK), `name` (unique, e.g. `users.ban`), `category`, `description` |
| `admin_permissions` | Granted permissions per worker Admin | `id` (UUID PK), `admin_user_id` (FK), `permission_id` (FK), unique `(admin_user_id, permission_id)`, `granted_by`, `scope_json` |
| `user_ban_history` | Chronological ban/unban/suspend/restore log | `id` (UUID PK), `user_id` (FK), `action`, `ban_type`, `reason`, `performed_by`, `expires_at` |
| `admin_audit_logs` | Append-only Admin & Owner action trail | `id` (UUID PK), `admin_id`, `target_user_id`, `action`, `entity_type`, `outcome` (`success \| denied \| failed`), `previous_values` (JSONB), `new_values` (JSONB), `ip_address` |
| `user_activities` | End-user & system activity timeline | `id` (UUID PK), `user_id` (FK), `activity_type`, `description`, `related_project_id`, `related_asset_id`, `metadata` |
| `platform_settings` | Persisted Super Admin configuration JSON | `key` (PK, e.g. `general`, `ai_defaults`, `security`, `feature_flags`), `value_json` (JSONB), `updated_by` |

---

## 3. Drizzle Commands

```bash
# Push schema changes directly (local dev / quick setup)
npm run db:push

# Generate SQL migration files under ./drizzle
npm run db:generate

# Apply SQL migrations
npm run db:migrate

# Open visual Drizzle Studio inspector
npm run db:studio
```
