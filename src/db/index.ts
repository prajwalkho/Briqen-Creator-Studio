import { drizzle } from 'drizzle-orm/node-postgres';
import { Pool } from 'pg';
import * as schema from './schema.ts';

declare global {
  var _postgresPool: Pool | undefined;
}

export const createPool = () => {
  if (!global._postgresPool) {
    const sqlHost = process.env.SQL_HOST?.trim();
    const sqlUser = process.env.SQL_USER?.trim();
    const sqlDbName = process.env.SQL_DB_NAME?.trim();
    const hasGranularSql = Boolean(sqlHost && sqlUser && sqlDbName);

    const databaseUrl = process.env.DATABASE_URL?.trim();
    const sslEnabled =
      process.env.SQL_SSL === 'true' ||
      (!hasGranularSql && Boolean(databaseUrl && databaseUrl.includes('sslmode=require')));

    global._postgresPool = hasGranularSql
      ? new Pool({
          host: sqlHost,
          port: process.env.SQL_PORT ? Number(process.env.SQL_PORT) : undefined,
          user: sqlUser,
          password: process.env.SQL_PASSWORD,
          database: sqlDbName,
          ...(sslEnabled ? { ssl: { rejectUnauthorized: false } } : {}),
          max: 10,
          connectionTimeoutMillis: 15000,
        })
      : new Pool({
          connectionString: databaseUrl,
          ...(sslEnabled ? { ssl: { rejectUnauthorized: false } } : {}),
          max: 10,
          connectionTimeoutMillis: 15000,
        });

    global._postgresPool.on('error', (err) => {
      console.error('Unexpected error on idle SQL pool client:', err);
    });
  }
  return global._postgresPool;
};

const pool = createPool();
export const db = drizzle(pool, { schema });
