# Kano Delivery Platform

This repository contains the monorepo structure for the Kano Delivery Platform.

## Structure

- `apps/customer-mobile` — Customer mobile app (Flutter)
- `apps/rider-mobile` — Rider mobile app (Flutter)
- `apps/admin-web` — Admin dashboard (Next.js)
- `apps/api` — Backend API (NestJS)
- `ai/service` — AI service (Python + FastAPI)
- `packages` — Shared libraries and tooling
- `infrastructure/docker` — Docker-related assets
- `docs` — Project documentation

## Quick start

1. Copy `.env.example` to `.env` and adjust values.
2. Run:
   ```bash
   docker compose up --build
   ```
3. Use the following local services:
   - API: http://localhost:3000
   - AI Service: http://localhost:8000
   - PostgreSQL: localhost:5432
   - Redis: localhost:6379

## Notes

This is the initial scaffold for the platform. Each app can be bootstrapped separately with its own framework-specific setup.
