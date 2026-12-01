import { defineConfig } from 'drizzle-kit';
import * as dotenv from 'dotenv';

dotenv.config();

const databaseUrl = process.env.DATABASE_URL?.trim();
const sqlHost = process.env.SQL_HOST?.trim();
const sqlPort = process.env.SQL_PORT ? Number(process.env.SQL_PORT) : 5432;
const sqlDbName = process.env.SQL_DB_NAME?.trim();
const user = (process.env.SQL_ADMIN_USER || process.env.SQL_USER)?.trim();
const password = process.env.SQL_ADMIN_PASSWORD || process.env.SQL_PASSWORD;
const ssl = process.env.SQL_SSL === 'true' ? ('require' as const) : false;
const hasGranularSql = Boolean(sqlHost && sqlDbName && user && password);

if (!hasGranularSql && !databaseUrl) {
  throw new Error(
    'Database credentials missing: set SQL_HOST, SQL_DB_NAME, SQL_USER/SQL_ADMIN_USER, and SQL_PASSWORD/SQL_ADMIN_PASSWORD (or DATABASE_URL).'
  );
}

export default defineConfig({
  schema: './src/db/schema.ts',
  out: './drizzle',
  dialect: 'postgresql',
  schemaFilter: ['public'],
  dbCredentials: hasGranularSql
    ? {
        host: sqlHost!,
        port: sqlPort,
        user: user!,
        password: password!,
        database: sqlDbName!,
        ssl,
      }
    : { url: databaseUrl! },
  verbose: true,
});
