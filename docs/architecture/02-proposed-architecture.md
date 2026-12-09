# 2. Proposed architecture (to-be)

> **Status: recommendation.** Nothing here is already in place unless it is marked "kept" or "existing code". The cloud provider has not been chosen. Keep this folder internal until the Critical findings in [08](08-architecture-gap-analysis.md) are fixed.

## 2.1 Recommendation

Use a **hybrid design: keep the modular monolith, then separate only the parts that need a security boundary.**

| Part | Decision | Reason |
|---|---|---|
| Core backend | Keep one codebase and run it as **three runtimes: citizen, admin and worker** | Each runtime gets its own access without splitting the business logic |
| Scraper | Deploy it separately, **with no database access** | It reads untrusted websites and needs internet access |
| AI | Keep decisions in the core. Put provider calls behind a small **AI Gateway with no database access** | Provider keys and outbound AI traffic stay in one controlled place |
| Database | One managed PostgreSQL service with separate schemas and roles | Protects each data type without running several databases |
| Messaging | PostgreSQL job queue and transactional outbox | Gives retries and consistent updates without a separate message broker |

### Why not use microservices for everything?

- **Team size:** the repository history shows three contributors. Each extra service needs its own deployment, monitoring, security updates and support.
- **Data consistency:** approval must update the service, its rules, the audit record and the index event together. One database transaction is simpler and safer.
- **Scale:** the repository has no traffic data showing that modules need to scale separately. The internal note reports 59 services and 13 users.
- **Code structure:** the modules already separate most business logic. Some pages still bypass them, and this should be fixed first.

Split out another service only when there is measured need, such as different scaling or availability needs, a separate owning team, or a legal requirement for isolation.

## 2.2 Diagram 2: proposed high-level architecture

Open full size: [PNG](diagrams/png/02-proposed-high-level.png) · Editable source: [layout file](diagrams/src/02-proposed-high-level.mjs)

![proposed high level diagram](diagrams/png/02-proposed-high-level.png)

The horizontal line below the three runtimes is the internal network, **not another server**. Each runtime reaches only the targets listed in its box, enforced by network, identity and database permissions.

## 2.3 What each part does

| Part | Responsibilities | Must not |
|---|---|---|
| Flutter app | Citizen screens, secure refresh-token storage and limited offline data | Contain secrets, decide eligibility or connect to a database |
| WAF, CDN and API gateway | TLS, routing, request-size and rate limits, and basic attack protection | Replace permission checks in the application |
| Admin access proxy | Staff identity, MFA and device checks | Replace admin role checks in the application |
| Citizen runtime | Citizen web pages and API, rules, search, ranking and AI steps | Serve admin routes, or read drafts, candidates or raw data |
| Admin runtime | Review, approval, publishing, withdrawal and limited account administration | Accept traffic that bypasses the admin access proxy |
| Worker runtime | Private ingestion API, schedules, validation, indexing, notifications, retention and audit exports | Accept public internet traffic or publish services |
| AI Gateway | Approved models, provider keys, limits, timeouts and a second personal-data check | Connect to the database or decide eligibility |
| Scraper workers | Fetch approved sites, extract information and submit evidence | Connect to the database, publish services or accept inbound traffic |
| PostgreSQL | Main records, published versions, search index, queue, outbox and audit events | Accept public traffic |
| Object storage | Raw evidence, reviewed files and locked audit copies | Allow public access to raw evidence or audit files |

The citizen, admin and worker runtimes can use the same build with different start-up settings. Each runtime must load **only its own routes**. Hiding admin links is not enough. Each one also needs its own identity, secrets, network rules and database role.

## 2.4 Where each part runs

**In short, there are two main zones:**

| Main zone | What is inside | Inbound from the internet |
|---|---|---|
| **DMZ** (Z1) | DDoS protection, CDN, WAF, API gateway / reverse proxy and admin access proxy | Yes, HTTPS only |
| **MZ**, management zone / internal network (Z2 to Z5) | Citizen, admin and worker runtimes (Z2), AI Gateway (Z3), scraper (Z4), database and file storage (Z5) | **No direct access** |

Citizen and staff devices, AI providers and government websites are **outside both zones** (Z0).

| Part | Zone | Why |
|---|---|---|
| Flutter app and browsers | **Z0 External** | They run on devices the platform does not control. **They are not in the DMZ** |
| WAF, gateway and admin access proxy | **Z1 DMZ / Public Ingress** | They receive internet traffic and hold no application data |
| Citizen, admin and worker runtimes | **Z2 Internal Application** | They contain business logic and need controlled database access |
| AI Gateway | **Z3 AI Processing** | It can only reach approved AI providers |
| Scraper | **Z4 Scraper / Ingestion** | It handles untrusted websites, with no inbound access |
| PostgreSQL and object storage | **Z5 Database / Data** | They accept connections only from approved internal parts |

Static web files can be served from the CDN.

### Changes to the initial idea

1. **Keep the Next.js server out of the DMZ.** Today its pages call backend modules, and 12 page files query the database directly. Putting it in the DMZ would also put database access there.
2. **Keep the admin runtime private.** Staff reach it through an identity-aware proxy with MFA. IP restrictions can add protection but should not be the only control. A VPN is an alternative if government policy requires one.
3. **Separate the internal network from the management plane.** Applications run in Z2. Deployment, cloud administration and emergency access use a separate, restricted management plane.
4. **Start with a managed gateway or reverse proxy.** Add a full API management product only when partner keys, partner quotas or similar features are needed. The gateway does not replace permission checks in the application.

See [03](03-network-security-architecture.md) for the full network rules.

## 2.5 Required controls

1. Citizen code can read **only current published versions**, enforced by database permissions as well as application code.
2. An administrator approves **one exact candidate revision**. Any later edit needs a new review.
3. Publishing a service, its rules, required documents, audit record and outbox event happens in **one transaction**.
4. Withdrawing a service hides it from new online and AI results immediately, even if index cleanup is delayed.
5. Only approved rule versions decide eligibility. AI can suggest facts and explain results.
6. Every answer shows its sources and says that **the responsible office makes the final decision**.
7. The scraper and AI Gateway have no database credentials or network path to the database.

## 2.6 How the parts communicate

| Connection | Type | Why |
|---|---|---|
| App or browser to backend | HTTPS/REST | Already used and suitable for these requests |
| Application to AI Gateway | Internal REST with mTLS | Chat waits for the result, so the call needs strict time limits |
| Scraper to ingestion API | Internal REST with mTLS; jobs then wait in a queue | The scraper never connects to the queue or database |
| Publishing to search index | Outbox and worker | Failed updates can be retried safely |
| Notifications and maintenance | Job queue | Users do not need to wait |
| Application to PostgreSQL | SQL over TLS | Each runtime uses its own role |

gRPC is not needed at first. SSE could stream chat later, but **only after the full answer passes its safety checks**. Streaming earlier could show text that is later rejected.

## 2.7 Availability and growth

- Run at least two citizen replicas in different availability zones. Keep sessions and files out of local storage.
- Use a PostgreSQL standby in another zone. Use connection pooling and limit connections per runtime.
- Limit worker and scraper jobs so they cannot slow citizen requests.
- If AI fails, keep browsing, rule checks and template answers available.
- Add Redis only if load tests show that database or edge limits are too slow.
- Add a message broker only if the PostgreSQL queue cannot meet a measured need, or independent systems need the events.

## 2.8 Assumptions and open questions

| # | Question | Why it matters |
|---|---|---|
| Q1 | Where may citizen data be stored and processed? Can AI or speech providers process it abroad? | Determines hosting, backup and AI providers. Needs legal and government advice |
| Q2 | Who owns the production cloud, domain, store accounts and repositories? | Affects access, recovery and accountability |
| Q3 | Which staff identity provider will be used? | Needed for MFA and the admin access proxy |
| Q4 | Who approves services, and which changes need two people? | The code says one-person approval was a product decision. Two-person approval for high-risk changes needs agreement |
| Q5 | What traffic, response time and availability are expected? | Needed for sizing, cost and load tests |
| Q6 | What downtime (RTO) and data loss (RPO) are acceptable? | [07](07-deployment-architecture.md) suggests starting targets |
| Q7 | How long should chats, rule results, raw pages and audit records be kept? | Current retention periods need legal review |
| Q8 | Will the budget, beneficiary, donor, USSD and national ID features be released? | They raise the risk and need separate partners, approval and security reviews |
| Q9 | May each government site be crawled, and may AI process its content? | `robots.txt` alone does not confirm legal permission |
| Q10 | What are the live Vercel and Turso plan, region, backup and security settings? | The repository cannot confirm them |
