# 1. Existing architecture (as-is)

> **Internal until the Critical findings in [08](08-architecture-gap-analysis.md) are fixed.** This folder describes open weaknesses. The project's own notes say the code repositories are public, so do not commit or share this folder publicly yet.

## 1.1 Summary

Shebar Janala is **a Flutter app and one Next.js application backed by one database**. The Next.js application contains the citizen website, admin dashboard, REST API, AI pipeline and government-site scraper. It is a **modular monolith**: the code is split into 20 modules that run and deploy together. No separate API gateway, message queue, cache, vector database, AI service or scraper service was found.

Several parts are stronger than a typical prototype:

- A deterministic rule engine decides eligibility. The language model cannot change its verdict.
- Scraped candidates have their own tables, and only admin code reads them.
- Direct identifiers that match known patterns are removed from chat text before it goes to AI providers.

The main weakness comes **after** review. Public read paths do not consistently require a service to be approved or published.

## 1.2 What was inspected

| Short name | Repository | Version inspected | Contents |
|---|---|---|---|
| **APP** | `shebar_janala_app` (this repository) | `71a7feb` | Flutter app |
| **BE** | `ShebarJanala` (sibling folder) | `649548e` | Next.js web, admin, API, AI, scraper and database schema |

File references start with `APP:` or `BE:`. Line numbers match these versions.

- The backend's deployment branch, `app/main`, was one merge commit ahead (`1b07b40`). That merge only brings in `649548e`, so there is no code difference.
- `BE:mobile/` is an older copy of the Flutter app. **APP** is the current app.
- The backend has two remotes that have diverged: `app/main` has 53 commits that are not on `origin/main`. The deployment guide imports the `app` remote.

**Not inspected:** the live site, Vercel and Turso settings, live data, store consoles and provider accounts. Only variable names, and whether each had a value, were read from local environment files. Those files do not prove what is set in production. Live data counts marked "reported" come from the internal note `BE:docs/web-status-and-alignment.md` (30 November 2026) and were not checked independently.

## 1.3 Diagram 1: existing system

Open full size: [PNG](diagrams/png/01-existing-system.png) · Editable source: [layout file](diagrams/src/01-existing-system.mjs)

![existing system diagram](diagrams/png/01-existing-system.png)

Every module shares the same database connection. The red numbers point to findings in [08](08-architecture-gap-analysis.md). The Vercel box shows the configuration in the repository; the live settings were not inspected.

## 1.4 Frontend applications

| Area | Finding | Evidence |
|---|---|---|
| Mobile | Flutter, with Riverpod for state, `go_router` for navigation and Dio for HTTP. Version 1.0.2+3 | `APP:pubspec.yaml`, `APP:lib/app/router.dart` |
| Mobile platforms | Android is being prepared for release. The iOS project is a scaffold, and no App Store setup was found | `APP:android/`, `APP:ios/`, `APP:docs/play-store/` |
| Mobile connection | HTTPS/REST to `/api/v1` with an `X-Client: mobile` header and a bearer token. One shared refresh runs at a time | `APP:lib/core/network/api_client.dart` |
| Mobile storage | The refresh token is in the platform keystore, and the access token stays in memory. API responses, which can include personal data, are cached as JSON files in the app's private storage | `APP:lib/core/storage/token_store.dart`, `app_cache.dart` |
| Citizen web | Next.js 15 App Router, React 19, Tailwind and `next-intl`, in Bangla and English | `BE:package.json`, `BE:src/app/[locale]/` |
| Admin dashboard | **Part of the same Next.js application and deployment**, under `/admin` and `/api/v1/admin` | `BE:src/app/[locale]/(app)/admin/` |
| Web connection | Browser code calls the API. Server-rendered pages can call modules directly, and **12 page files query the database directly** | `BE:src/app/[locale]/` |
| Other portals | Union leader, officer, beneficiary, budget, donor, transparency and USSD demo pages | `BE:src/app/[locale]/` |

The web and mobile apps share backend modules and data, but **web pages do not always use the public API**. Publication rules therefore belong in shared services and database permissions, not only in API routes.

## 1.5 Backend and API

| Area | Finding | Evidence |
|---|---|---|
| Language and framework | TypeScript and Next.js route handlers. Zod validates input, and Drizzle accesses the database | `BE:package.json` |
| Structure | 20 modules, 71 API route files and 102 handlers | `BE:src/modules/`, `BE:src/app/api/` |
| API gateway | Not identified. Middleware checks access to protected pages and **skips `/api`**, so each handler checks its own access | `BE:src/middleware.ts:63` |
| Streaming | WebSocket and SSE were not identified. Chat is one request and one response | `BE:src/app/api/v1/chat/route.ts` |
| Errors | All JSON endpoints use one response format. The USSD callback returns plain text | `BE:src/lib/http/response.ts` |
| Background work | Seven jobs that staff start with a web request. No scheduler, queue or job retries were identified | `BE:src/app/api/v1/admin/jobs/route.ts` |
| Transactions | No database transactions or batches were found in `src/` or `scripts/` | Repository search |

### Sign-in and permissions

| Method | How it works |
|---|---|
| Phone | One-time code, then a 4–6 digit PIN. PINs are hashed with scrypt. Five wrong attempts lock the account for 10 minutes |
| Google | The backend checks the Google token signature, issuer, audience and expiry. Currently for the mobile app |
| Email | The backend calls Firebase Authentication and requires a verified email. Currently for the mobile app |
| Session | A signed access token, 15 minutes by default, and a rotating refresh token, 30 days by default. If an old refresh token is reused after a 20-second grace period, all sessions are revoked |
| Web and mobile | Browsers use HTTP-only cookies. The app receives bearer tokens |

The platform roles are guest, citizen, moderator, administrator and super admin. Civic roles and donor membership are separate and limited by area or programme.

**MFA for staff was not identified.** Most staff routes trust the role inside the access token, so a role change or suspension can take up to 15 minutes to apply there. Routes that load the full session check the current account status and role.

### External services

| Service | Purpose | Status in the repository |
|---|---|---|
| Jev (TypeSafe) | Understands citizen messages and checks explanations | Implemented; a local key is present |
| Anthropic, OpenAI, DeepSeek | Writes explanations; optional drafts and fallback understanding | Implemented. The free-deployment guide sets `AI_PROVIDER=simulated`. Live provider not confirmed |
| OpenAI embeddings | Vector search | Optional; no local OpenAI key is present |
| ElevenLabs or OpenAI-compatible speech | Speech-to-text and text-to-speech | Implemented; local speech settings are present |
| Firebase Authentication and Google | Email and Google sign-in | Implemented; local settings are present |
| OpenStreetMap and Overpass | Map tiles and nearby places | Implemented. Results from Overpass are stored in the database |
| SMS providers | One-time codes | Adapters exist. No SMS provider is configured in the local files |
| USSD aggregator | Feature-phone access | Callback code exists, but no live aggregator was identified |
| National ID verification | Identity check | **Simulated:** only the number format is checked |
| S3-compatible storage | Issue photos | Optional; otherwise files are written to the local disk |
| Email by SMTP | Notifications | Settings exist, but no sending code was identified |

## 1.6 Service data and admin approval

| Area | Finding |
|---|---|
| Public service record | `opportunities`, with a `status` and a separate `verification_status` |
| Availability status | `draft`, `open`, `closed`, `rolling`, `archived` |
| Verification status | `unverified_sample`, `pending_review`, `verified`, `outdated`, `disputed` |
| Review queue | `service_candidates`: `pending`, `approved`, `rejected`, `snoozed`, `duplicate` |
| Request modification | **No such status.** Staff can edit a pending candidate instead |
| Who can approve | One administrator can approve a candidate. Moderators can edit, reject or snooze it |
| Approval result | Copies the candidate into `opportunities`, marks it verified, builds the search index and can notify citizens |
| Eligibility rules and required documents | Candidate approval does not create them. With no active rule, the result is `unknown` |
| Audit | Approvals and edits are recorded in a hash-linked `audit_log` |

**Is unapproved data kept away from citizens?**

| Stage | Result |
|---|---|
| Raw pages and pending candidates | **Yes, in the code.** They use separate tables, and only discovery and admin code reads them. They share a database credential with the rest of the application |
| Rejected candidates | **Yes, in the code.** Nothing copies them into `opportunities` |
| Draft and archived services | **No.** Some citizen-facing paths can return them (F-01) |
| Live but unverified services | **No.** They can appear in lists and AI results with a warning label (F-02) |
| Moderator changes | **No.** Some changes can go live without an administrator's approval (F-03) |

## 1.7 AI

The AI pipeline runs inside the backend in `BE:src/modules/ai/conversation.service.ts`.

| Step | What exists today |
|---|---|
| Remove personal data | Patterns find phone numbers, long ID-like numbers, email addresses and names after phrases such as "my name is". Other names can be missed |
| Understand the message | Jev first, then the configured LLM, then keyword patterns. Each result has a confidence level |
| Use stated facts | Accepts a fact, asks the citizen to confirm it, or leaves it unknown. Chat does not change the saved profile |
| Find services (RAG) | Filters by status, deadline and district, then uses BM25 keyword search. Optional embeddings are combined using reciprocal rank fusion |
| Vector database | **Not identified.** Optional vectors are stored as JSON and compared in application memory |
| Decide eligibility | A versioned, deterministic rule engine returns `eligible`, `partially_eligible`, `not_eligible` or `unknown` |
| Rank services | Uses a fixed formula. Jev can also move unrelated services down the list |
| Write the answer | Uses a template, or an LLM that receives a fixed response plan |
| Check the answer | Checks numbers and uses a verifier model. If the prompt looks malicious, a check fails or a check is unavailable, the answer uses a template |
| Manage prompts | Versioned TypeScript templates in `BE:src/prompts/`. The version is saved in the AI log |
| Evaluate results | Evaluation data and scripts in `BE:evaluation/` |

If an LLM is used, its prompt can include the citizen's age, gender, district, occupation, income, marital status and education. Speech providers receive the original audio. Pattern-based redaction cannot remove personal details from either.

## 1.8 Government data scraper

| Area | Finding | Evidence |
|---|---|---|
| Technology | TypeScript in the Next.js backend, using Node HTTPS or `fetch`. No scraping framework | `BE:src/modules/discovery/` |
| Sources | `dss.gov.bd` is the only automated source in the seed data. Links for the other two are added by hand. Staff can also submit `.gov.bd` links | `BE:src/lib/db/seed/sources.ts` |
| Schedule | None. Staff start the job | `BE:.../admin/jobs/route.ts` |
| Safety | HTTPS only, approved hosts checked again after every redirect, 15-second timeout, 3 MB limit, HTML only and at least 1 second between requests to a host in the same process | `BE:.../discovery/fetcher.ts` |
| `robots.txt` | Followed when it can be read. **If it cannot be read, crawling is allowed** | `fetcher.ts`, `robotsFor` |
| Extraction | Uses rules and keeps the source sentence. An LLM can fill empty fields if the site allows AI use. These fields are marked for staff to check | `extract.ts`, `ai-extract.ts` |
| PDF notices | Saves the title and link for manual review. PDF text extraction and OCR were not identified | `discovery.service.ts` |
| Duplicates | Compares page addresses and normalised Bangla titles | `dedupe.ts` |
| Changes | Compares page hashes and proposes changes to the amount, deadline or application link | `discovery.service.ts` |
| Page history | **Only the latest copy of each page is kept** | `candidates.service.ts`, `recordSnapshot` |
| Backend connection | Function calls inside the same application | `discovery.service.ts` |
| Failures | Page errors are recorded and the run continues. Automatic retries and a dead-letter queue were not identified | `discovery.service.ts` |

## 1.9 Data and storage

| Area | Finding |
|---|---|
| Database | Turso/libSQL in the deployment guide, or a SQLite file for development. The schema has 50 tables; see [06](06-database-architecture.md) |
| Access | The application uses one database credential, with no separate roles for each module |
| Files | Issue photos use S3-compatible storage or local disk. The bucket must allow public reads for photo links to work |
| Cache | No Redis. The database stores rate-limit and map data. The scraper keeps some temporary data in memory, and the app caches responses on the device |
| Search | BM25 runs in application memory. No separate search engine was identified |
| Field encryption | `user_profiles.medical_conditions` and the sealed part of AI logs use AES-256-GCM. The same medical information can also be saved unencrypted in eligibility history (F-08) |
| Database encryption | Provider-level encryption at rest is **not identified in the existing codebase** |
| Migrations | The saved migration creates 47 tables, but the schema has 50. The deployment script runs `drizzle-kit push --force` |
| Backup | **Not identified in the existing codebase.** Turso account settings were not inspected |

## 1.10 Deployment, network and security

| Area | Finding |
|---|---|
| Hosting | Vercel Hobby in the guide. `vercel.json` sets the `pdx1` region, and a commit message says this is next to Turso. The guide says Singapore, so one of them is out of date |
| Cloudflare | Configuration remains, but automatic deployment is paused. The workflow says its build tool rejects the current Next.js version |
| Docker, private network, separate load balancer or WAF | **Not identified in the existing codebase.** Vercel provides the public entry point; its WAF and DDoS settings were not inspected |
| CI/CD | The Cloudflare workflow only runs manually. The guide says Vercel deploys each push to `main`. Automatic tests before deployment were not identified. APP has no CI workflow |
| Android release | Signed with a local key file. Release signing uses the debug key if that file is missing; Google Play rejects such a build |
| Secrets | Local environment files and Vercel environment variables. A secrets manager was not identified |
| Monitoring | `console.error`, database job and AI logs, and an admin health page. Central logs, alerts, traces and a public health endpoint were not identified |
| Browser protection | CSP, `nosniff`, frame blocking, referrer policy and permissions policy. CSP allows inline scripts. HSTS is not set in the application; the live response headers were not inspected |
| Rate limits | A database-backed limiter protects sign-in, AI, voice and some other routes. Many routes have no limit, and simultaneous requests can exceed it |

## 1.11 Main limitations

Full evidence, priorities and fixes are in [08](08-architecture-gap-analysis.md).

| Theme | Findings |
|---|---|
| **Publication control:** approval is not enforced on every path | F-01, F-02, F-03 |
| **Identity and access:** open simulator, unsafe defaults, no staff MFA | F-04, F-05, F-06 |
| **Personal data:** reversible ID hashes and unencrypted copies | F-07, F-08, F-22 |
| **Data consistency:** approval steps can partly succeed, and source changes can be missed | F-09, F-10, F-11 |
| **Operations:** no schedule, alerts, identified backup or automatic release checks | F-12 to F-16 |
| **Isolation:** one database credential, one deployment, and public and admin features together | F-06, F-17 |
| **Growth:** search and ranking load many records into application memory | F-20 |

## 1.12 Differences between documents and code

| Document or comment | What the code does |
|---|---|
| Production "refuses to boot" with unsafe settings | `assertProductionSafety()` is defined but never called |
| A move to PostgreSQL only changes the connection, configuration and column helpers | The schema uses SQLite table types, and some services use SQLite-only SQL such as `json_each` |
| `KNOWLEDGE-PIPELINE.md` says the fetcher is not built | A fetcher and candidate review process now exist |
| A route comment says a scheduler can call the jobs API | The API requires a staff sign-in. A scheduler or service account was not identified |
| The deployment guide says Vercel runs in Singapore | `vercel.json` says `pdx1` |
