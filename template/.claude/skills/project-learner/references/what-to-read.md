# What to read, by stack

Find the section that matches the manifests in the scan. For a stack not listed, answer the same four questions: where does it start, how is a request or screen routed, where is state or data handled, and what does the build check?

## Any repo
README, `AGENTS.md`/`CLAUDE.md`, CI config, `Dockerfile` and compose files, `.env.example`, lint and format config, the most-changed files from the scan.

## Monorepo
`pnpm-workspace.yaml`, `turbo.json`, `nx.json`, `melos.yaml`, `go.work`. Map which app uses which package before you read any single app.

## Web frontend (React, Next.js, Vue, Nuxt, Svelte, Angular)
- Start and routing: `main.*`, `app/` or `pages/`, router config, middleware
- State and data: stores, query client setup, the shared API client and its auth handling
- UI: theme or token files, the shared component folder
- Next.js: tell the App Router from the Pages Router, and note where `"use client"` sits

## Mobile (Flutter, React Native, Expo, Swift, Kotlin)
- Flutter: `pubspec.yaml`, `lib/main.dart`, router, dependency injection, state library, generated `*.g.dart` files
- React Native / Expo: `app.json` or `app.config.*`, `eas.json`, navigation root, native folders
- Native: `*.xcodeproj` or `Package.swift`; `build.gradle*`, `AndroidManifest.xml`
- Also: flavors or environments, offline storage, push notifications, deep links

## Node backend (Express, Fastify, NestJS, Hono)
Server bootstrap, middleware order, route registration, one module from route to database, ORM schema and migrations, jobs and queues.

## Python (Django, FastAPI, Flask)
`pyproject.toml`, settings modules, `urls.py` or router includes, models and migrations, dependencies or middleware, Celery or other workers.

## PHP / Laravel
`composer.json`, `routes/`, `app/Http`, service providers, `app/Models`, `database/migrations`, `app/Jobs`, policies.

## Go
`go.mod`, `cmd/*/main.go`, `internal/`, router setup, how interfaces are wired, migrations.

## Java / Kotlin / .NET
`pom.xml`, `build.gradle*` or `*.csproj`; the application class or `Program.cs`; controllers, services, repositories; profiles or `appsettings`; migrations.

## Ruby on Rails
`Gemfile.lock`, `config/routes.rb`, `app/models`, `app/services`, `db/schema.rb`, jobs.

## Rust
`Cargo.toml` and workspace members, `main.rs` or `lib.rs`, feature flags, error types, async runtime.

## Infrastructure
Terraform, Kubernetes or serverless config: what is deployed, where, and which environments exist.
