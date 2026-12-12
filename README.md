# MobileGuard

Phase 1, step 1: database schema and tenant isolation. **Not yet installed or tested.**
No API, login or dashboard yet.

## Setup (Node 22, PostgreSQL)
1. `npm install`
2. Create database `mobileguard` and role: `CREATE ROLE mobileguard_app LOGIN PASSWORD '...';`
3. Copy `apps/api/.env.example` to `apps/api/.env` and fill it in.
4. In `apps/api`: `npx prisma migrate deploy`
5. For schema changes, use `npx prisma migrate dev --create-only` and review the SQL. New tenant tables need grants and row-level security.
6. `npm run typecheck && npm test`
