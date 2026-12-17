# Orbit Studio starter

A small Next.js product configurator with an interactive React Three Fiber scene, a PostgreSQL-backed save flow, and Docker-based end-to-end tests.

## Run the full stack in Docker

```powershell
docker compose up --build -d
```

Open [http://localhost:3000](http://localhost:3000). The app starts after PostgreSQL is healthy and the Prisma migration has completed.

Run the browser smoke test in a pinned Playwright container:

```powershell
docker compose --profile test run --build --rm e2e
```

Stop the app and database with `docker compose down`. Add `-v` to remove the local database volume and its saved configurations.

## Local development

```powershell
Copy-Item .env.example .env
docker compose up -d db
npm run db:migrate:dev
npm run dev
```

Run the fast checks with `npm test`, `npm run typecheck`, and `npm run lint`.

## What is included

- Next.js App Router and TypeScript
- Three.js through React Three Fiber v9 and Drei, with a procedural table-light scene
- PostgreSQL with Prisma ORM 7 and the `pg` driver adapter
- Vitest unit tests and Playwright end-to-end smoke coverage
- A standalone production app image, a migration image, and a pinned Playwright test image
