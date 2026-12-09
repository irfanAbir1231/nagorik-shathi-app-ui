# 6. Database and data flow architecture

> Section 6.1 describes the existing database. The rest is a **recommendation**.

## 6.1 Existing database

The project uses Drizzle with SQLite-style tables. The deployment guide uses **one Turso/libSQL database**, while local development uses a SQLite file. The schema has **50 tables**.

| Group | Tables |
|---|---|
| Identity (5) | `users`, `user_profiles`, `user_settings`, `sessions`, `otp_challenges` |
| Service catalogue and places (10) | `organizations`, `opportunities`, `eligibility_rules`, `required_documents`, `service_locations`, `osm_place_cache`, `documents`, `document_chunks`, `knowledge_graph_edges`, `life_event_catalog` |
| Chat (2) | `conversations`, `messages` |
| Citizen activity (6) | `saved_opportunities`, `saved_status_history`, `action_plans`, `action_plan_tasks`, `timeline_events`, `notifications` |
| Civic features (15) | `union_boundaries`, `issues`, `issue_votes`, `issue_status_history`, `ledger_entries`, `budget_allocations`, `allocation_flags`, `escalations`, `beneficiaries`, `entitlements`, `disbursements`, `donor_organizations`, `donor_funding_scopes`, `ussd_sessions`, `demo_sms_outbox` |
| AI and operations (9) | `eligibility_evaluations`, `ai_logs`, `feedback`, `knowledge_reviews`, `audit_log`, `search_queries`, `job_runs`, `analytics_daily`, `rate_limit_buckets` |
| Discovery (3) | `service_sources`, `source_snapshots`, `service_candidates` |

### Main existing relationships

This supplementary diagram covers the catalogue, discovery and recommendation tables, not all 50. Some candidate fields, such as duplicate links, are also left out.

Open full size: [PNG](diagrams/png/09-existing-catalogue-erd.png) · Editable source: [layout file](diagrams/src/09-existing-catalogue-erd.mjs)

![existing catalogue erd diagram](diagrams/png/09-existing-catalogue-erd.png)

Important points:

- Raw snapshots, candidates and public services use different tables, but **share one database credential**.
- A change candidate uses `target_opportunity_id`, and a newly published service uses `published_opportunity_id`.
- `knowledge_graph_edges` uses text IDs without database foreign keys for its linked records.
- `document_chunks` stores keyword counts and optional vectors as JSON.
- Foreign-key checks are turned on explicitly only for local scripts. **Whether the live database enforces them is not identified in the existing codebase**, so check before migration.
- The schema has three tables that are not in the saved migration.

## 6.2 Recommendation

Use **one managed PostgreSQL service with one main database**. Use separate schemas and roles inside it. Keep files in private object storage.

| Data | Separate logically? | Separate database server? | Recommendation |
|---|---|---|---|
| Accounts and citizen data | Yes | No | `identity` and `citizen` schemas |
| Service drafts and approvals | Yes | No | `catalogue` schema |
| Approved services and rules | Yes | No | `published` schema with fixed versions |
| Raw scraped pages | Yes | Not a database | Private object storage, with details in `ingest` |
| Pending candidates | Yes | No | `ingest` schema |
| AI text index and vectors | Yes | No | `knowledge` schema with text search and `pgvector` |
| Jobs and outbox | Yes | No | `jobs` and `outbox` schemas |
| Cache and rate limits | Yes, if needed | No at first | Edge and atomic PostgreSQL limits; add Redis only after testing |
| Files | Yes | Not a database | Private object storage |
| Audit records | Yes, with stronger protection | Not at first | `audit` schema and locked external copies |
| Civic features | Yes | Decide before launch | Keep `civic` switched off until separately approved |

**The three types of separation are different:**

- **Logical:** schemas, tables, roles and permissions in the same PostgreSQL database
- **Instance:** a different database server with its own resources and recovery
- **Infrastructure or network:** a different network, identity, cloud account or storage service

Schemas do not protect data by themselves. They need limited roles, no default public access, and tests that confirm blocked access.

### Why PostgreSQL?

The proposed design needs concurrent workers, separate database roles, row-level access rules, transactions, indexed text search and vectors. PostgreSQL provides these in one system. Hosting, region, extensions and recovery options still need to be checked.

Turso can remain in use during the first fixes. The live plan's permissions, recovery and transaction support were not inspected. **Moving databases alone does not fix the publication problems.**

## 6.3 Diagram 6: databases and data flow

Open full size: [PNG](diagrams/png/06-database-data-flow.png) · Editable source: [layout file](diagrams/src/06-database-data-flow.mjs)

![database data flow diagram](diagrams/png/06-database-data-flow.png)

The three worker rows are separate jobs in the worker runtime, not three services. They must use separate database credentials. If those credentials cannot be isolated within one process, run the jobs as separate processes. The diagram summarises the access plan; **the table below has the full wording**.

## 6.4 Who can access what

| Process and role | Allowed access |
|---|---|
| Citizen runtime (`citizen_app`) | Read and write the current citizen's records; read current published services and their index; add limited audit events and jobs through approved functions |
| Admin runtime (`admin_app`) | Work with drafts and candidates; limited account administration; call approved publish and withdraw functions; add audit events and jobs; read audit records through a limited view; get short-lived evidence links; add reviewed files |
| Indexing (`index_worker`) | Read outbox events and published services; rebuild the index; update its own jobs |
| Ingestion (`ingest_worker`) | Update sources, runs, candidates and its own jobs; read limited published fields for duplicate checks; manage raw-evidence records and create limited upload links |
| Operations (`ops_worker`) | Run approved retention, reminder, maintenance and audit-export functions, **without general access to citizen records** |
| Migration (`migration_owner`) | Change the database structure only during an approved release; not available to running applications |
| Scraper | One-time upload to the raw-evidence bucket and calls to the ingestion API. **No database access** |
| AI Gateway | Receives only the data needed for a task. **No database access** |
| Flutter and browsers | API only. **No database access** |

Publishing and withdrawal functions must check the actor, permission, candidate revision and approval again. They must run with limited privileges and use a fixed search path. Do not rely on a user ID sent by the client.

Use PostgreSQL row-level security as a second check for citizen records. Set the signed-in user inside each transaction so pooled connections cannot reuse the previous user's access. Runtime roles must not own the tables or bypass row-level security.

## 6.5 Data ownership

| Data | Owning module | Official copy |
|---|---|---|
| Accounts, roles and sessions | Auth | `identity` |
| Profiles, chats, saved services and plans | Citizen and AI conversation | `citizen` |
| Organisations, draft services, rules and approvals | Catalogue | `catalogue` |
| Approved services, rules and documents | Publication | `published` |
| Passages and vectors | Knowledge | **Rebuildable copy** of `published` |
| Sources, scrape runs and candidates | Discovery | `ingest`; original pages stay in object storage |
| Jobs and publication events | Platform | `jobs` and `outbox` |
| Staff actions and decisions | Audit | `audit`, plus locked external copies |

Modules call each other through clear functions instead of changing another module's tables. Pages should also use these functions, replacing the 12 page files that query the database directly.

## 6.6 Recommended publication data

| Record | Main contents |
|---|---|
| `catalogue.service` | Permanent service ID and owner |
| `ingest.candidate_revision` | Proposed data, evidence, content hash and revision number |
| `catalogue.approval` | Candidate revision and hash, reviewer, decision, reason and time |
| `published.service_version` | Unchangeable service data, source, effective dates and approval ID |
| `published.rule_version` | Unchangeable approved rules linked to one service version |
| `published.required_document` | Documents linked to one service version |
| `published.current_service` | **Each service's current version.** No row means it is not published |
| `outbox.event` | Publish or withdrawal event, version and processing status |
| `knowledge.passage` | Text and vector, with service, version, hash and model IDs |

`current_service` controls whether a service is public. Citizen code reads a database view that joins this table and checks the effective dates. This keeps pending, replaced, expired and withdrawn versions out of public results.

Database constraints must make sure that:

- A service has only one current version
- A published version matches its approval and candidate revision
- A rule belongs to the same service version as its result
- Published versions cannot be edited by application roles
- Repeated events cannot create duplicate work

Changes to a published service create a new version. Saved plans and results can link to the version used when they were created, but the app must label old versions.

## 6.7 Encryption, retention and deletion

| Data | Protection |
|---|---|
| All databases, files, backups and connections | Encrypt them and manage the keys separately |
| Medical data, disability, pregnancy and other sensitive facts | Encrypt each sensitive field where needed. Do not copy full profiles into eligibility records |
| National ID | Do not store it unless required. If matching is needed, use HMAC with a protected key. Check every possible source before converting old hashes |
| Chats and AI logs | Set approved retention periods, delete expired data automatically and limit staff access |
| Eligibility results | Store the facts used, versions and reasons for an approved period. Encrypt sensitive values |
| Audit records | Avoid storing full profiles or personal details. Keep approved records in locked storage |
| Backups | Restrict access, test restores and apply saved deletion requests **before** restored systems go live |

The current code has retention periods of **730 days for inactive conversations and 365 days for AI logs**, but its cleanup job must be started by staff. These periods need legal review. Data deletion must cover the database, files, search index, caches, providers and backups, while following any legal duty to keep a record.

## 6.8 Moving from libSQL to PostgreSQL

1. **Fix the publication and permission problems first.** Add automated tests before changing databases.
2. Compare the schema, migration history and live structure. Create a reviewed starting migration, and stop using `push --force` for releases.
3. Rewrite SQLite tables and SQL, including `json_each`, `json_array_length` and dates. Review default values, case matching and other differences.
4. Create PostgreSQL schemas, roles, constraints, indexes and row-level rules, then test access that should be blocked.
5. Rehearse the migration with protected data. Compare record counts, relationships, checksums, dates, Bangla text and approval history. Check key access before moving encrypted fields.
6. Test performance, backup and recovery, and confirm the rollback plan.
7. **Pause writes for the final copy**, check the new database, then switch over. Avoid writing to both databases unless the allowed downtime requires it and its failure handling is fully designed.
8. Keep the old database read-only for an approved period. After new writes begin, rolling back also needs a tested way to keep them.

**Do not automatically mark old services as approved.** Import their current status and history, then review them before publishing them in the new system.
