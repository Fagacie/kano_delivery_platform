# Kano Delivery Platform
# Kano Delivery Platform

A technology platform for on-demand delivery and logistics services, initially focused on Kano State, Nigeria.

## Architecture

- Customer Mobile App: Flutter
- Rider Mobile App: Flutter
- Admin Dashboard: Next.js
- Backend API: NestJS
- Database: PostgreSQL + PostGIS
- Cache/Queue: Redis
- AI/ML Services: Python + FastAPI
- Infrastructure: Docker
- Version Control: GitHub

## Project Status

Early-stage product development.

## Objectives

1. Validate the Kano delivery market.
2. Build a reliable delivery management platform.
3. Develop intelligent logistics capabilities.
4. Establish a scalable technology foundation.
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
