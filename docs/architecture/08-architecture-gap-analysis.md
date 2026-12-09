# 8. Architecture gap analysis and migration plan

> **INTERNAL SECURITY DOCUMENT.** It lists open weaknesses. The project's own notes say the code repositories are public. **Do not commit, push or share this folder publicly until the Critical findings are fixed and checked.**

## 8.1 Main conclusions

1. **Keep the modular monolith.** A full move to microservices would add work without fixing the most important risks.
2. **Fix publication control first.** Pending candidates are separate, but draft and archived services can still be returned by some citizen-facing paths.
3. **Fix urgent access problems before moving infrastructure.** A new network or database will not fix unsafe application rules.
4. **Plan the data review carefully.** The internal note reports that **0 of 59 live services are verified**. A strict verified-only rule would leave the catalogue empty today.
5. **Separate the scraper, AI provider access and admin dashboard for security**, not because of unproven scaling needs.

### Priority levels

| Priority | Meaning |
|---|---|
| **Critical** | Fix before wider public use, or turn off the affected feature now |
| **High** | Fix before full production launch, or before using the affected feature with real data |
| **Medium** | Schedule after the main launch risks |
| **Low** | Improve when practical |
| **Not Applicable** | No change is needed for this scope |

Priorities combine possible harm with how easily the problem can happen. Findings come from reading the code. **They were not tested on the live system.**

## 8.2 Existing and proposed comparison

| Component | Existing Implementation | Proposed Implementation | Required Change | Priority |
|---|---|---|---|---|
| Mobile Application | Flutter Android client with secure refresh-token storage. API responses are cached as files, and Android backup is not turned off. iOS is a scaffold | Keep Flutter. Limit and protect cached data, label old service information and use secure release builds | Set cache expiry and backup rules, check withdrawn services after reconnecting, add CI and prepare iOS separately | High |
| Citizen Web | Next.js pages and API run together. Some paths do not enforce publication status, and some pages query the database directly | Citizen-only runtime in Z2 that reads only current published versions | Fix read paths first, then use shared services and a limited database role | Critical |
| Admin Dashboard | Same app, host and runtime as the citizen site. Staff MFA was not identified | Separate private runtime with an admin access proxy, MFA and current permission checks | Protect staff sign-in, separate admin routes and cookies, and add approvals for high-risk changes | Critical |
| API Gateway | No separate API gateway identified. API handlers check their own access | Managed WAF, CDN and gateway or reverse proxy | Add managed ingress, route rules and edge limits. Keep access checks in the application | High |
| Backend | Modular monolith with 20 modules. Database transactions not identified | Same codebase with citizen, admin and worker runtimes | Separate routes and access, add publishing transactions and run jobs in workers | High |
| Database | One libSQL database and application credential. The saved migration and schema do not match | One PostgreSQL service with separate schemas and roles | Fix migrations, rewrite SQLite-specific code, create roles and rehearse the move | High |
| AI Engine | Good separation between rules and AI. Provider calls and keys are in the main application, and chat time limits conflict | Keep rules and AI orchestration in the core. Use an isolated AI Gateway with limited data | Fix time limits, protect saved personal data, move provider calls and expand safety tests | High |
| RAG / Vector DB | BM25 and optional JSON vectors in application memory. Status is checked, but approval is not. No separate vector database | Current published versions only, with PostgreSQL text search and optional pgvector | Enforce publication status, add version-based index updates and test languages and search quality | Critical |
| Government Scraper | Staff start it inside the web app. One source is automated. Automatic retries and dead-letter queue not identified | Isolated scraper jobs with a private ingestion API, queue, evidence storage and staff review | Fix missed changes, add schedules and retries, move fetching out of the web app and approve each source | High |
| Network Segmentation | Private network zones not identified. The main runtime has public, admin, AI, scraper and database access | Z0–Z5 zones with limited connections and a separate management plane | Add private networks, identities and egress rules, then test blocked connections | High |
| Security | Good basics, but there are publication, USSD, setup, staff-access and personal-data gaps | Layered security, least access, protected data, tests and monitoring | Complete the Critical fixes, add security controls and get an independent assessment | Critical |
| Deployment | Vercel and Turso setup. Automatic release checks not identified, and the guide uses the Hobby plan | Approved hosting with separate environments, managed containers and protected CI/CD | Confirm data location and terms, add release checks and move in controlled stages | High |
| Monitoring | Console and database logs, plus an admin health page. Central alerts and traces not identified | Central logs, metrics, traces, alerts, owners and response guides | Use one request ID, add clean logs and alerts, and practise incident response | High |
| Backup & Recovery | Not identified in the existing codebase. Provider settings not inspected | Encrypted point-in-time recovery, separate copies and tested restores | Check current backups now, approve recovery targets and complete a restore test before launch | High |

## 8.3 Findings

### Critical

| ID | Finding and evidence | Risk | Required change |
|---|---|---|---|
| **F-01** | **Draft and archived services can be returned to citizens.** A public list option removes the status filter (`BE:src/app/api/v1/opportunities/route.ts:73`, `BE:src/modules/opportunities/opportunity.service.ts:156`). Service details do not check status (`opportunity.service.ts:289`). The eligibility check and creating an action plan also load services without checking status | Unapproved or withdrawn information can reach citizens | Use one published-only query for lists, details, rules, saved items and plans. Allow closed services only if they were approved. Add API and page tests for every status |
| **F-02** | **Approval is not required for a live service.** Lists and AI search check whether a service is `open` or `rolling`, but not whether it is verified (`opportunity.service.ts`, `knowledge/retrieval.ts`). Lower confidence and warning labels help, but do not block it. The internal note reports 0 of 59 verified | Citizens can receive unapproved information, which does not meet the project's main requirement | Agree on a review plan, approve or hide each service, then enforce publication on every citizen and AI path |
| **F-03** | **Moderator changes can reach citizens without administrator approval.** The service update accepts `status` and other fields (`BE:src/app/api/v1/admin/programs/[id]/route.ts`). Changes to `applyUrl`, `officialUrl` and `sourceUrl` do not reset verification. New rules can also go live (`.../admin/rules/route.ts`); verification resets, but an open service stays visible | Moderators can bypass approval. A harmful link can keep its verified label, or an unapproved rule can affect eligibility | Save all changes as candidate revisions. Require administrator approval for service data, links and rules together |
| **F-04** | **The public USSD simulator has no sign-in or rate limit and accepts identity details from the caller** (`BE:src/app/api/v1/ussd/simulate/route.ts`, `BE:src/modules/ussd/ussd.service.ts`). The real callback requires a shared secret; the simulator does not | Someone could act as another person or find linked programme information | Remove the page and API from public builds now. Before launching real USSD, redesign identity checks, use signed callbacks and protect against replay |
| **F-05** | **Unsafe production settings do not stop the application.** `assertProductionSafety()` is never called (`BE:src/lib/config/env.ts:435`). Missing settings can use development JWT or field-encryption keys, and one-time-code display is on by default. The deployment helper checks these settings, but the running application does not. **Live values were not inspected** | If these defaults are used, accounts, tokens or sensitive data could be exposed | Check the live settings now, without copying their values. Stop unsafe production starts, use safe defaults and test them. If a default key was used, plan key rotation, data re-encryption and session reset |
| **F-06** | **Staff use the same sign-in methods as citizens, including 4–6 digit phone PINs, and MFA was not identified.** Admin and citizen features share a host and runtime | A stolen or guessed login could allow high-impact admin actions | Require staff MFA immediately. Then use staff identity, the admin access proxy and a separate runtime |

### High

| ID | Finding and evidence | Risk | Required change |
|---|---|---|---|
| **F-07** | **National ID hashes use fast SHA-256 without a secret** (`BE:src/modules/identity/nid.service.ts`, `BE:src/lib/security/hash.ts`). ID numbers have limited formats, so hashes can be tested against possible numbers | **Critical before any real national ID data is collected:** someone with the hashes could recover IDs | Stop real ID collection. Remove data that is not needed. If matching is approved, use a protected HMAC key and plan how to convert or delete old values |
| **F-08** | **Medical information can be saved without field encryption.** If a citizen shares health data, it is decrypted into the profile used by the rules. Eligibility history then saves that profile (`BE:src/modules/eligibility/profile-mapper.ts`, `opportunity.service.ts`, `recordEvaluation`). Chat evidence can contain other sensitive facts | A database leak could expose personal data despite the main field's encryption | Save only the facts used by the rule, encrypt sensitive values, set retention periods, and clean up old rows and backups safely |
| **F-09** | **Approval can fail after creating the service.** The service, index, notifications, candidate and audit record are not saved in one transaction (`BE:src/modules/discovery/candidates.service.ts`, `approveCandidate`). Error handling can reopen the candidate after the service exists | A retry can publish a duplicate. Records and notifications may also disagree | Use one transaction with a unique candidate-to-publication link and an outbox. Run indexing and notifications later |
| **F-10** | **Source changes can be missed.** The scraper saves the page hash before creating a candidate (`discovery.service.ts`). If that step fails, the next run can see "no change". A newer change can also reuse an older open candidate, and the old page copy is overwritten (`candidates.service.ts`) | Services can become out of date, and reviewers may see new page text beside old proposed data | Save the candidate and processing status together. Keep page history and unchangeable candidate revisions |
| **F-11** | **Candidate approval does not create structured rules or required documents** | Newly published services may return `unknown`, and citizens may not see the documents they need | Review these together, or clearly mark the service as not having an automatic eligibility check |
| **F-12** | **Automatic job scheduling was not identified.** Staff start the jobs. The internal note reports that no jobs have run on the live site | Source checks, expiry, reminders, data deletion and reports may not happen | Use a protected scheduler and worker with duplicate-run protection, retries and alerts |
| **F-13** | **Backup and restore processes were not identified.** Provider settings were not inspected | Data may be lost, or recovery may take too long | Check provider settings now. Create a protected backup and complete a restore test |
| **F-14** | **Central monitoring and alerts were not identified.** An error response and its log entry can have different request IDs (`BE:src/lib/http/response.ts`) | Problems may go unnoticed and be hard to investigate | Use one request ID, central clean logs, alerts and named owners |
| **F-15** | **Automatic release checks were not identified.** The Cloudflare workflow is manual, and the guide says Vercel deploys from `main`. Both the workflow and guide say Next.js 15 support has ended; this was not checked outside the repository. An Android release can use the debug signing key | Unsafe or outdated code may be released. An incorrectly signed Android build may be created | Protect `main`, require tests and scans, check framework support, upgrade safely, and stop mobile releases without the correct key |
| **F-16** | **The migration history and schema do not match.** The saved migration creates 47 of 50 tables, without the three discovery tables. The deployment helper uses `drizzle-kit push --force` (`BE:drizzle/`, `BE:scripts/deploy-env.mjs`) | A release could change or remove data unexpectedly, and setup may not be repeatable | Compare with the live structure, back it up, create a reviewed starting migration and stop using forced changes |
| **F-17** | **One database credential and runtime cover citizen, admin, AI and scraper features** | A problem in one area could affect data in another | Separate runtimes, identities, secrets and database roles, then test blocked access |
| **F-23** | **The backend contains shared demo credentials, and its web sign-in page shows demo details** (`BE:scripts/seed.ts`, `BE:src/components/auth/AuthFlow.tsx`, deployment guide). The internal note reports 9 suspended demo accounts and one changed PIN. This was not checked live | Reseeding or a missed account could bring back predictable access, including staff access | Check all live staff accounts and sessions now. Remove demo details from builds and production data, rotate affected credentials and block demo seeding in production |
| **F-24** | **Most staff routes trust the access-token role for up to 15 minutes** (`BE:src/lib/http/session.ts`) | A suspended or demoted staff member may keep access for a short time | Check the current account and role for every staff change. Use shorter sessions and revoke access immediately |
| **F-25** | **Hosting terms and data location are not confirmed.** The guide uses a non-commercial plan. The repository sets a US region, although another document says Singapore | Contract, legal or data-location rules may not be met | Confirm live locations, providers, contracts and legal requirements before handling more real data |

### Medium and Low

| ID | Priority | Finding and evidence | Risk | Required change |
|---|---|---|---|---|
| **F-18** | Medium | Chat limits conflict: host 30 seconds, pipeline 32 seconds and request 45 seconds (`BE:src/app/api/v1/chat/route.ts`, `BE:src/modules/ai/budget.ts`) | The host may stop a request before it can return a safe template | Set one total limit and shorter limits for each step |
| **F-19** | Medium | Rate limits use separate read and write steps, and many routes have none (`BE:src/lib/http/rate-limit.ts`). Outside a trusted proxy, forwarded IP headers could be changed by the caller | Limits can be bypassed, and traffic can increase cost or database load | Use edge and atomic limits, trust only the gateway's IP header and cover expensive routes |
| **F-20** | Medium | Search can load up to 4,000 text passages without a fixed order. Lists process all matches before applying the page limit (`BE:src/modules/knowledge/retrieval.ts`, `opportunity.service.ts`) | A larger catalogue could be slower or miss relevant passages | Use indexed PostgreSQL search. Limit results in the database where this does not change ranking |
| **F-21** | Medium | Audit records are separate writes in the same database. Simultaneous writes can conflict on the unique previous-record link. Someone who controls the database could rebuild the hash chain (`BE:src/modules/admin/admin.service.ts`) | An action can succeed without an audit record, or a conflict can return an error after a change is saved. Audit history could also be changed | Save the action and its audit event together, put chain entries in order, and export locked copies and checkpoints |
| **F-22** | Medium | The mobile app saves API data as plain JSON in private app storage. Android backup is not turned off (`APP:lib/core/storage/app_cache.dart`, `APP:android/app/src/main/AndroidManifest.xml`) | Depending on backup settings, personal data may be copied. Offline phones may also show withdrawn services | Exclude cached data from cloud backup and device transfer, store less, set an expiry, encrypt it where needed and show when it was last checked |
| **F-26** | Medium | Only one source is automated. If `robots.txt` cannot be read, crawling is allowed. Automatic retries and dead-letter handling were not identified | Government information may be incomplete, and source rules may be missed | Use the pipeline in [05](05-government-data-pipeline.md) and approve each source before automating it. Fix the `robots.txt` behaviour before regular scraping |
| **F-27** | Medium | PIN sign-in reveals when a phone number has no account (`BE:src/modules/auth/auth.service.ts`) | Someone could check whether a phone number is registered | Return the same response and use similar timing for all failed sign-ins |
| **F-28** | Medium | The optional BulkSMSBD adapter sends its key, phone number and message over HTTP (`BE:src/modules/notifications/sms.service.ts`). No SMS provider is configured in the local files | If enabled, message content and the provider key could be exposed | Keep it off. Use a provider that supports HTTPS and protects credentials |
| **F-29** | Medium | Issue photos use public links. The code checks their declared type and size, but malware scanning and image metadata removal were not identified (`BE:src/modules/issues/photo-storage.ts`) | Photos could expose location details or contain harmful content | Keep uploads off until files are checked, cleaned and stored privately |
| **F-30** | Low | CSP allows inline scripts, and HSTS is not set in the application (`BE:next.config.ts`). Live headers were not checked | Browser attacks may have fewer barriers | Use nonce-based scripts, enable HSTS at the edge and test the live headers |

### Good controls to keep

- Deterministic, three-state eligibility checks with versioned rules
- Clear separation between facts, decisions and AI-written text
- Confirmation of uncertain facts; chat does not change the saved profile
- Message redaction, answer checks and safe templates
- Approved-host, redirect, size and page-type checks for scraping
- Source evidence, labels for AI-written draft fields and respect for detected AI restrictions
- Strong PIN hashing, rotating refresh tokens and secure mobile token storage
- Useful tests and AI evaluation data

## 8.4 Migration plan

Use clear checks, not dates, to move between phases. Effort is relative: **S** is small, **M** is medium and **L** is large. Provider choices, approvals and the amount of data review could change it.

### Phase 0: reduce immediate risk — S

**Do this before any infrastructure move.**

1. Remove the public USSD simulator and hide simulated civic, identity and payment features and data.
2. Check live safety settings, staff accounts, sessions, keys, databases and provider access. **Keep security evidence before changing affected records.** Rotate or revoke access where needed.
3. Make unsafe production settings stop the application.
4. Apply status checks to **all** list, detail, eligibility, saved-item, plan, web-page and AI paths. Exclude draft and archived services first.
5. Stop moderators from publishing services, changing live links or turning on rules without administrator approval.
6. Require MFA for staff. Until it is ready, restrict admin access with another strong control.
7. Make and protect a database backup, then test a restore.
8. Record the fixes and tests. Look for past misuse where logs allow it. If exposure is confirmed or suspected, follow the incident and legal response process.

**Move on when:**

- F-01 and F-03 to F-06 are fixed and independently checked. For F-06, staff MFA must be working; private admin hosting follows in Phase 2
- Automated tests confirm that drafts, archived services and unauthorised changes are blocked
- The team has restored a backup and measured how long it took
- The F-02 service review plan has an owner and a deadline

Until F-02 is fixed, keep clear warnings on unverified services. **Do not describe the catalogue as approved, or expand public use.**

### Phase 1: make publishing reliable — M

1. Add candidate revisions, fixed published versions, approval records, withdrawals and an outbox. Use one tested transaction for each publication.
2. Review rules, documents, links and service details together.
3. Fix source-change processing, and protect or remove unnecessary sensitive data from eligibility history.
4. Check each existing service against an official source. Approve it or hide it. Do not bulk-approve old data.
5. Switch all citizen and AI reads to current published versions. Test publishing, updating and withdrawing services, and retries when work is interrupted.

Check that the current libSQL driver and live database support the needed transactions **before building this phase**. If they do not, move those parts to Phase 3. Keep new scraped services from being published, and keep strict status controls until then.

**Move on when:** F-02 and F-08 to F-11 are fixed, and 100% of visible services have a recorded approval. Interrupted tests must not create partial publications or lose updates. Withdrawn services must disappear immediately from new online and AI results.

### Phase 2: prepare operations and isolate admin — M

1. Add CI checks, protected releases, repeatable migrations, staging, secrets management, monitoring and incident guides.
2. Add WAF and route limits. Run admin separately behind the admin access proxy.
3. Add a scheduler and worker for expiry, data deletion, reminders and monitoring.
4. Confirm hosting, data location, provider contracts, retention, RPO and RTO.
5. Update unsupported software, fix chat time limits and protect mobile cached data.

If the current host cannot safely run the worker or private admin runtime, set up the approved container host early. Leave the database where it is until Phase 3.

**Move on when:** normal citizen routes cannot reach admin features, and staff access needs MFA. Test alerts must reach the right person. Releases must pass required checks, and scheduled jobs must recover after failure.

### Phase 3: move data and create private networks — L

1. Create Z1, Z2 and Z5, then set up PostgreSQL roles and permissions.
2. Rewrite SQLite-specific code and rehearse the database move.
3. Test performance, recovery, access rules and rollback in staging.
4. Complete a controlled move with record checks and a short write pause if needed.
5. Remove old database access after the approved rollback period.

**Move on when:** record checks pass, the approved recovery targets are met in tests, and each runtime can reach only its allowed data. There must be no public path to the database.

### Phase 4: separate the scraper — M

1. Confirm permission for each source, then create the ingestion API, queue, raw-evidence storage and Z4 network.
2. Move fetching and extraction into isolated jobs with no database access.
3. Run old and new results side by side **without creating duplicate candidates**.
4. Switch one source at a time. Add more sources and PDF support after checks pass.

**Move on when:** blocked-address and database-access tests pass. Retries must not create duplicates. Every candidate must link to its evidence, and dead-letter alerts must work. The scraper must not be able to publish a service.

### Phase 5: isolate AI and improve search — M

1. Set up the AI Gateway in Z3 and move one task at a time.
2. Add provider agreements, personal-data controls, spending limits and template fallbacks.
3. Compare indexed keyword search with keyword plus vector search in Bangla, English and mixed language.
4. Turn on `pgvector` only if it improves results without weakening publication controls.

**Move on when:** no other runtime can connect to AI providers. The AI Gateway must have no database access. Privacy, safety, search and fallback tests must pass. Old or withdrawn services must not appear in new recommendations.

### Phase 6: final launch checks — M

1. Run load, recovery, accessibility, privacy, incident and independent security tests.
2. Confirm that supported app versions work with the final APIs.
3. Review costs, staff training, support contacts and response guides.
4. Get launch approval from product, security, data and service owners.

**Launch when:** no Critical findings remain and High findings affecting enabled features are fixed. Any exception for a High finding must be rare, approved by the correct owner and time-limited, with other protections in place. Finish the Phase 4 and 5 checks before enabling automated scraping or live AI with real personal data. Until then, keep those features off.

## 8.5 Decisions needed

| Decision | Suggested owner | Needed before |
|---|---|---|
| How to handle currently unverified services | Product and data owner | Phase 1 switch |
| Whether high-risk changes need two approvers | Product, security and service owner | Phase 1 approval design |
| Data location, AI provider use and retention | Legal, privacy and government owner | Before collecting more real data, and no later than Phase 2 |
| Cloud provider and account owner | Technical and business owner | Phase 2 production setup |
| Staff identity service | Security owner | Phase 0 MFA; extend it in Phase 2 |
| RPO, RTO and availability target | Business and operations owner | Phase 2 |
| Approved crawling and AI-use sources | Data, legal and government owner | Before enabling each source |
| Whether to launch civic, USSD and national ID features | Product, legal and partner owner | Before enabling any of them |

## 8.6 What was not checked

- The live services, accounts, data, settings and response headers were not tested or inspected.
- Application tests and builds were not run. The review looked at the code, configuration and existing documents.
- No traffic measurements or provider invoices were reviewed.
- The internal note's live-data counts were not checked against the database.
- Past misuse was not investigated.
- Legal compliance, accessibility and provider terms need expert review.
- This is an architecture review, **not a complete security audit**.
