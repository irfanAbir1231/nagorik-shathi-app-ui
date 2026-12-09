# Shebar Janala architecture

> **INTERNAL. Do not commit or share this folder publicly yet.** It describes open security weaknesses, and the project's own notes say the code repositories are public. Share it only with authorised reviewers until the Critical findings in [08](08-architecture-gap-analysis.md) are fixed and checked.

These documents explain the current system, the recommended system and how to move between them. The review covers the Flutter app (`71a7feb`) and the Next.js backend (`649548e`) on 30 November 2026. The live systems were not inspected.

## Overview

Shebar Janala helps people in Bangladesh find government services and understand whether they may be eligible.

| Question | Short answer |
|---|---|
| **What do we have?** | A Flutter app and one Next.js modular monolith. The Next.js app contains the citizen site, admin dashboard, API, AI and scraper, and uses one libSQL database |
| **What should we have?** | The same core codebase, run separately for citizens, admin and background work. Add an isolated scraper and AI Gateway, with PostgreSQL in a private network |
| **How do we get there?** | Fix urgent security and publication problems, make publishing reliable, then move infrastructure in stages |

**Most important rule:** citizens and AI can use only the current approved and published version of a service. **The current code does not fully enforce this.**

## Documents

| Document | What it covers |
|---|---|
| [01: Existing architecture](01-existing-architecture.md) | Current apps, backend, AI, scraper, data and deployment, with evidence |
| [02: Proposed architecture](02-proposed-architecture.md) | Main recommendation, responsibilities and open questions |
| [03: Network and security](03-network-security-architecture.md) | Network zones, allowed connections and security controls |
| [04: AI architecture](04-ai-architecture.md) | Recommendations, RAG, eligibility, AI safety and index updates |
| [05: Government data pipeline](05-government-data-pipeline.md) | Scraping, review, approval, publishing and withdrawal |
| [06: Database architecture](06-database-architecture.md) | Existing tables, proposed schemas, permissions and migration |
| [07: Deployment architecture](07-deployment-architecture.md) | Hosting, CI/CD, monitoring, backup and recovery |
| [08: Gap analysis](08-architecture-gap-analysis.md) | Comparison, 30 findings, priorities and migration plan |

### Where to start

| Reader | Suggested order |
|---|---|
| CTO or technical lead | 08 (sections 8.1–8.4), then 02 |
| Software architect | 01, 02, 04, 05, 06 |
| Security or infrastructure team | 08, 03, 07 |
| Government or service owner | This page, 05 and 08 (sections 8.1 and 8.5); share only through an approved process |

## Diagrams

| # | Diagram | Document | Image | Editable source |
|---|---|---|---|---|
| 1 | Existing system | [01](01-existing-architecture.md#13-diagram-1-existing-system) | [PNG](diagrams/png/01-existing-system.png) | [Layout](diagrams/src/01-existing-system.mjs) |
| 2 | Proposed high-level architecture | [02](02-proposed-architecture.md#22-diagram-2-proposed-high-level-architecture) | [PNG](diagrams/png/02-proposed-high-level.png) | [Layout](diagrams/src/02-proposed-high-level.mjs) |
| 3 | Proposed network and security | [03](03-network-security-architecture.md#31-diagram-3-proposed-network-and-security) | [PNG](diagrams/png/03-network-security.png) | [Layout](diagrams/src/03-network-security.mjs) |
| 4 | AI service recommendations | [04](04-ai-architecture.md#43-diagram-4-ai-service-recommendations) | [PNG](diagrams/png/04-ai-recommendation.png) | [Layout](diagrams/src/04-ai-recommendation.mjs) |
| 5 | Scraping and approval | [05](05-government-data-pipeline.md#52-diagram-5-scraping-and-approval) | [PNG](diagrams/png/05-scraping-approval.png) | [Layout](diagrams/src/05-scraping-approval.mjs) |
| 6 | Databases and data flow | [06](06-database-architecture.md#63-diagram-6-databases-and-data-flow) | [PNG](diagrams/png/06-database-data-flow.png) | [Layout](diagrams/src/06-database-data-flow.mjs) |
| 7 | Production deployment | [07](07-deployment-architecture.md#72-diagram-7-production-deployment) | [PNG](diagrams/png/07-production-deployment.png) | [Layout](diagrams/src/07-production-deployment.mjs) |
| Extra | Publication states | [05](05-government-data-pipeline.md#57-review-and-publishing) | [PNG](diagrams/png/08-publication-states.png) | [Layout](diagrams/src/08-publication-states.mjs) |
| Extra | Main existing catalogue tables | [06](06-database-architecture.md#main-existing-relationships) | [PNG](diagrams/png/09-existing-catalogue-erd.png) | [Layout](diagrams/src/09-existing-catalogue-erd.mjs) |

The PNG files in [diagrams/png/](diagrams/png/) are the official diagrams, and [diagrams/svg/](diagrams/svg/) has scalable copies. To change one, edit its layout file and run `node render.mjs` inside `diagrams/src/` (needs Node.js and Google Chrome). The older `.mmd` files in `diagrams/` are earlier Mermaid drafts with automatic layout and may differ in detail.

### Colours and lines in the main diagrams

| Style | Meaning |
|---|---|
| Blue | Existing or kept. In diagram 6, read-only access |
| Yellow | Existing code or logic that changes. In diagram 6, access that can change data |
| Green | New recommendation |
| Grey | External party |
| White with a dashed border | Not confirmed live, or no access in diagram 6 |
| Red numbered tag | Finding in document 08 |
| Solid arrow | Synchronous call, data access or step in a process |
| Dashed arrow | Asynchronous or fallback. **In diagram 1, optional or not confirmed live** |

Each diagram has its own legend.

## Terms

| Term | Meaning |
|---|---|
| Candidate | A proposed new service or change that is waiting for staff review |
| Published version | The exact service version that an administrator approved |
| Runtime | One running part of the application, with its own access |
| Modular monolith | One application divided into clear internal modules |
| Transactional outbox | An event saved with a database change so other work can happen reliably later |
| RAG | Finding approved information and giving it to AI to help explain an answer |
| DMZ | The public entry zone between the internet and private systems |
| RPO / RTO | The most data loss / longest recovery time the organisation accepts |

## Confirmed, recommended and unknown

- **Existing** items are supported by repository evidence. This does not prove that they are live.
- **Reported** items come from the internal status note and were not checked independently.
- **Recommended** items have not been built unless a document says otherwise.
- **"Not identified in the existing codebase"** means no evidence was found in the files reviewed. A provider may still offer it.
- Open questions are in [02, section 2.8](02-proposed-architecture.md#28-assumptions-and-open-questions) and [08, section 8.5](08-architecture-gap-analysis.md#85-decisions-needed).

No passwords, API keys, tokens or private setting values are included.
