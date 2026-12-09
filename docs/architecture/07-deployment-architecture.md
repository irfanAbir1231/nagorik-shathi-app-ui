# 7. Production deployment architecture

> Section 7.1 describes the existing setup. The rest is a **recommendation**. The cloud provider has not been chosen.

## 7.1 Existing deployment

| Area | What the repositories show | Still unknown |
|---|---|---|
| Web, admin and API | One Next.js application set up for Vercel | Live plan, region and access settings |
| Database | Turso/libSQL in the deployment guide | Live region, plan, permissions and recovery settings |
| Mobile | Signed Android release preparation; default API at `nagorik-shathi-app.vercel.app` | Current Google Play release status |
| iOS | Project scaffold only | Apple account, signing and release plan |
| Files | Optional S3-compatible storage | Whether it is used in production |
| Scraper and jobs | Run inside the web application when staff start them | The internal note reports that no jobs have run on the live site |
| CI/CD | Vercel deployment from `main` in the guide; automatic Cloudflare deployment paused | Vercel checks and branch protection |
| Monitoring, backup and secrets | Application logs and environment variables | Provider alerts, backups and access controls |

The guide uses the **Vercel Hobby plan** and says it is for non-commercial use. Check its current terms before launch.

## 7.2 Diagram 7: production deployment

Open full size: [PNG](diagrams/png/07-production-deployment.png) · Editable source: [layout file](diagrams/src/07-production-deployment.mjs)

![production deployment diagram](diagrams/png/07-production-deployment.png)

The line labelled "Access rules per runtime" is a set of rules, not a server. The release deploys to every private runtime. The egress proxies and external providers appear in [diagram 3](03-network-security-architecture.md#31-diagram-3-proposed-network-and-security).

## 7.3 Where each part runs

| Part | Recommended hosting | Starting size |
|---|---|---|
| Flutter | Google Play. Add the Apple App Store after iOS setup, testing and review | Not a server |
| Public static files | CDN | Managed by the provider |
| Citizen web and API | Managed containers in Z2 | At least two replicas across zones |
| Admin dashboard and API | Private managed container, behind the admin access proxy | At least one; two if needed for the agreed availability |
| Worker | Private managed container in Z2 | At least one. Jobs must recover safely if it restarts |
| AI Gateway | Private managed container in Z3 | Two if live AI must stay available during a zone failure |
| Scraper | Short-running container jobs in Z4 | Starts when needed, with a strict limit |
| PostgreSQL and pgvector | Managed PostgreSQL in Z5 | Primary and standby in different zones, plus a connection pool |
| Raw evidence, files and audit copies | Private object storage with separate permissions and keys | Versioning; locked retention only where approved |
| Job queue | PostgreSQL | No separate service |
| Redis, message broker and separate vector database | **Not needed at first** | Add only after a measured need |

These are starting points. **Use expected traffic and load-test results to choose the final size.**

### Hosting options

| Option | Best when | Main concern |
|---|---|---|
| **Approved local hosting** | Law, policy or a contract requires data to stay in Bangladesh | Must provide managed recovery, network isolation, monitoring, key management and security evidence |
| **AWS, Azure or GCP** | Cross-border hosting is approved | Check region, data terms, response time, support, extensions and total cost |
| **Keep Vercel for citizen web during the move** | A short transition is needed and its plan and terms are suitable | Private connections, separate admin hosting and access controls may be harder |

**Choose in this order:** data location and legal approval, required security and recovery, team skills, tested speed, then total cost. If AWS, Azure and GCP all meet the requirements, choose one the team can run safely. **Do not use several clouds at first.**

Examples of matching services:

| Need | AWS | Azure | GCP |
|---|---|---|---|
| Containers | ECS Fargate | Container Apps | Cloud Run |
| CDN and WAF | CloudFront and AWS WAF | Azure Front Door | Cloud CDN and Cloud Armor |
| Managed ingress | Application Load Balancer or API Gateway | Application Gateway or API Management | Cloud Load Balancing or API Gateway |
| Admin access | Verified Access | Entra application proxy or an approved equivalent | Identity-Aware Proxy |
| PostgreSQL | RDS for PostgreSQL | Azure Database for PostgreSQL | Cloud SQL for PostgreSQL |
| Files | S3 | Blob Storage | Cloud Storage |
| Secrets and keys | Secrets Manager and KMS | Key Vault | Secret Manager and Cloud KMS |

These products are examples and do not have identical features. Check region availability, private networking, locked storage, `pgvector` and admin access before choosing.

## 7.4 Environments

| Environment | Data and access |
|---|---|
| Local development | Fake data, with no production secrets |
| Pull request test | Temporary data and limited test providers |
| Staging | Production-like setup with fake or approved anonymised data, and separate provider accounts |
| Production | Separate account or project, limited access and approved releases |

Demo accounts, credentials, civic records and one-time-code display must not be included in production builds or databases. Staging and production need separate secrets, storage and identity settings. Reviewer accounts need limited access, their own credentials and an expiry date.

## 7.5 CI/CD

### Backend

1. Require a pull request and the agreed code review.
2. Run type checks, linting, unit tests, API permission tests and publication tests.
3. Check the code and dependencies for security problems and exposed secrets. Create an SBOM.
4. Build each container once, scan it and sign it. Give it a permanent digest.
5. Deploy that digest to staging, then test migrations, main user journeys and blocked network access.
6. Approve the production release. Use short-lived deployment credentials instead of saved cloud keys.
7. Run **compatible, reviewed migrations** before the new application version. Separate changes that remove old fields or tables.
8. Release gradually and watch errors. Roll back the application if needed. **A database change needs its own recovery plan.**

Use infrastructure as code for networks, permissions, databases, storage and alerts. Protect its saved state and review planned changes before applying them.

### Mobile

- Run formatting, analysis, tests, dependency checks and release-build tests.
- **Stop a production release if its signing key is missing.** Never use the debug key instead.
- Protect the Android upload key and use Play App Signing. Keep iOS signing separate.
- Test with staging, then release in stages while monitoring crashes and API errors.
- Keep older APIs working until supported app versions have moved to the new ones. Use a minimum app version only when necessary.

## 7.6 Monitoring and incident response

Give each request one ID and use it in the response, logs and traces. Today, the error logger creates a different ID from the one in the response (F-14).

| Area | Monitor | Example alert |
|---|---|---|
| Citizen service | Availability, errors and response time | Availability target at risk |
| Sign-in and access | Failures, locked accounts, refresh-token reuse and unusual staff activity | Attack pattern or unexpected administrator |
| Publishing | Failed publishing, index delay and blocked draft access | **Any unapproved service shown to citizens** |
| Scraper | Last successful run, errors, changes and dead-letter jobs | Source not checked on time |
| AI | Response time, cost, fallbacks, safety failures and provider errors | Rising failures or spending limit reached |
| Database | Storage, connections, locks, slow queries, standby delay and backups | Low storage or failed backup |
| Jobs | Age of the oldest job, retries and failures | Jobs not finishing on time |

Do not send personal data, prompts, tokens or raw pages to general logs. Assign alert owners and create guides for:

- Withdrawing an unsafe service
- Responding to a stolen staff account
- Responding to a personal-data leak
- Turning off an AI provider
- Restoring the database

Check the public service from outside the platform. Keep detailed health checks private.

## 7.7 Backup and recovery

These are **starting targets that need approval**:

| Area | Suggested recovery point (RPO) | Suggested recovery time (RTO) |
|---|---|---|
| Main database, one-zone failure | Very low; confirm with the chosen standby setup | 30 minutes |
| Main database, data damage or full restore | 15 minutes | 4 hours |
| Raw evidence and reviewed files | 24 hours | 8 hours |
| Public application | Rebuild from approved files | 1 hour if its data services are available |
| Search index | Rebuild from published data | 4 hours; use direct service browsing during recovery |

A standby helps during a server or zone failure. **It does not replace backups**, because data damage can copy to the standby.

- Use encrypted point-in-time recovery, and keep a separate copy in another account. Use another region or site only if its location is approved.
- Protect backup keys and locked copies with separate permissions.
- Back up approved settings, infrastructure code and any key material needed to decrypt restored data. **Do not store plain secrets with backups.**
- Do a full restore before launch and at least every three months. Measure the result and fix any problems.
- After a restore, apply saved deletion requests and service withdrawals **before allowing traffic**. Check publication permissions, rebuild the index and compare records.

Choose an approved recovery location before planning for a regional failure. Set a separate recovery target for it, because the targets above do not assume another region. Running in two active regions is not recommended at first.

## 7.8 New infrastructure needed

| Infrastructure | When | Why |
|---|---|---|
| Staff identity, MFA and admin access proxy | **Before production use** | Protects admin actions |
| Separate admin runtime | **Before production use** | Keeps public and admin access apart |
| WAF, DDoS protection and managed ingress | **Before production use** | Protects public routes |
| Approved backups and restore test | **Before production use** | Allows recovery |
| Central monitoring and alerts | **Before production use** | Finds failures and security events |
| Secrets and key management | **Before production use** | Protects and rotates credentials |
| CI checks and protected releases | **Before production use** | Stops unsafe changes |
| Private application and data networks with PostgreSQL | Core platform phase | Adds isolation, roles and recovery |
| Worker, queue, outbox and private storage | Publication and scraper phases | Adds reliable processing and evidence |
| Separate scraper network and jobs | **Before regular automated scraping** | Isolates untrusted websites |
| AI Gateway and AI network | **Before expanding live AI use** | Controls personal data, providers and cost |
| `pgvector` | Only if tests show better search | Improves search without a new database |
| Redis or a separate message broker | Only if measurements show a need | Adds capacity for a proven problem |

### Keep costs under control

Set budgets and alerts for each environment. Limit AI, speech, SMS, logs, storage and the number of running containers. Delete temporary environments automatically. Compare the **total cost**, including staff time, support, data transfer, backups and security tools. This document does not give a price because the provider, traffic and data-location rules are unknown.
