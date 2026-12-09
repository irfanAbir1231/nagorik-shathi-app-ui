# 3. Network and security architecture

> **Status: recommendation.** Private network zones were not identified in the current project. Keep this folder internal until the Critical findings in [08](08-architecture-gap-analysis.md) are fixed.

## 3.1 Diagram 3: proposed network and security

Open full size: [PNG](diagrams/png/03-network-security.png) · Editable source: [layout file](diagrams/src/03-network-security.mjs)

![network security diagram](diagrams/png/03-network-security.png)

Z0 appears twice to keep the lines clear, but it is one untrusted external environment. The horizontal line in Z2 is a set of network rules, not a server. Each flow is allowed only for the runtimes listed for it.

## 3.2 Network zones

| Main zone | Zones | Meaning |
|---|---|---|
| Outside | Z0 | Devices and services the platform does not control |
| **DMZ** | Z1 | Public entry point, with no application code or data |
| **MZ** (management zone / internal network) | Z2, Z3, Z4, Z5 | Everything private. Each zone inside it is still separated from the others |

The scraper (Z4) belongs to the MZ but is isolated within it: it accepts no inbound connections and cannot reach the database server.

| Zone | Contains | Inbound access | Outbound access |
|---|---|---|---|
| **Z0 External Environment** | Citizen and staff devices, AI providers, government sites and other services | Outside the platform's control | Outside the platform's control |
| **Z1 DMZ / Public Ingress** | DDoS protection, CDN, WAF, gateway and admin access proxy | Internet, HTTPS 443 | Citizen and admin runtimes only, plus the approved staff identity service |
| **Z2 Internal Application** | Citizen, admin and worker runtimes, plus the core egress proxy | Z1 to citizen and admin; Z4 to the ingestion API | Z3 and Z5 as listed below; approved services through the core egress proxy |
| **Z3 AI Processing** | AI Gateway and AI egress proxy | Citizen and worker runtimes | Approved AI providers only |
| **Z4 Scraper / Data Ingestion** | Scraper workers and scraper egress proxy | **None** | Ingestion API, raw-evidence upload and approved government sites |
| **Z5 Database / Data** | PostgreSQL and private access to object storage | Only the listed runtimes | No general internet access; managed backup copies only |

**These are logical security boundaries.** Depending on the provider, they can use subnets, security groups, network policies and private endpoints. They do not need separate physical servers. Provider-managed object storage may not run inside the private network; in that case, use a private endpoint and strict access rules.

### Management plane

Deployment, secrets, keys, monitoring and emergency access form a separate management plane. It covers operating tools and staff access, is controlled separately from application traffic, and is not the same as the whole MZ.

- Staff use individual accounts with MFA. Emergency access is short-term, approved and recorded.
- CI/CD uses short-lived credentials and can only deploy approved releases.
- Use managed, audited access instead of permanent SSH servers.
- Each runtime can reach the secrets and monitoring services with its own identity. These connections are allowed through private endpoints or restricted egress and left out of the diagram for clarity.

## 3.3 Allowed connections

**Block everything else by default.** Application ports are examples, and the final design can change them. Replies on approved connections are allowed.

| Flow | From | To | Protocol | Rule |
|---|---|---|---|---|
| Public entry | Citizen device | Edge protection | HTTPS 443 | TLS 1.2 or later; redirect HTTP to HTTPS |
| Admin entry | Staff device | Admin access proxy | HTTPS 443 | Staff sign-in, MFA and device checks |
| F1 | Edge protection | Gateway | HTTPS 443 | Accept traffic only from the edge service |
| F2 | Gateway | Citizen runtime | HTTPS 8443 | Citizen routes only; replace untrusted forwarding headers |
| F3 | Admin access proxy | Admin runtime | HTTPS 8443 | Check the signed identity from the proxy |
| F4 | Citizen runtime | AI Gateway | REST/mTLS 8443 | Limited message, fixed plan or speech request |
| F5 | Worker runtime | AI Gateway | REST/mTLS 8443 | Embeddings and permitted draft assistance |
| F6 | Scraper | Ingestion API | REST/mTLS 8443 | Lease tasks and submit results; the scraper starts every connection |
| F7 | Citizen, admin and worker | PostgreSQL | TLS 5432 | A different database role for each runtime or job type |
| F8 | Admin and worker | Object storage | HTTPS 443 | Separate permissions for each bucket |
| F9 | Scraper | Raw-evidence bucket | HTTPS 443 | One-time upload with type, size, path and expiry limits; no read or list access |
| F10a, F10 | AI Gateway | AI providers, through the proxy | HTTPS 443 | Approved hosts only |
| F11a, F11 | Scraper | Government sites, through the proxy | HTTPS 443 | Approved hosts only; check DNS and every redirect; block private and cloud metadata addresses |
| F12a, F12 | Citizen and worker | Sign-in, SMS and map providers, through the proxy | HTTPS 443 | Approved hosts only |

These connections must be **blocked and tested**:

- Internet, AI Gateway or scraper to PostgreSQL
- Z1 directly to Z5
- Citizen runtime to raw evidence, candidates or draft services
- Internet directly to the admin or worker runtime
- Scraper to the AI Gateway, or to another internal service except the ingestion API and evidence upload

## 3.4 Security controls

| Control | Existing | Proposed |
|---|---|---|
| DDoS protection and WAF | Live settings not inspected; custom rules not identified in code | Managed protection with limits for sign-in, AI, voice, search and uploads |
| API gateway | Not identified | Managed gateway or reverse proxy as the only public route to the citizen runtime |
| TLS | The default mobile API uses HTTPS, and release builds do not enable unencrypted HTTP. The optional BulkSMSBD adapter uses HTTP | TLS everywhere, mTLS for AI and ingestion calls, and HSTS at the edge. Do not use an SMS service that requires HTTP |
| Citizen sign-in | Phone PIN, Google and email | Keep the sign-in choices. Fix defaults and account discovery, add risk-based limits, and check national IDs only through an authorised service |
| Staff sign-in | Same accounts as citizens; **MFA not identified** | Staff identity provider with phishing-resistant MFA, shorter sessions and a fresh sign-in for high-risk actions |
| Permissions (RBAC) | Role checks in routes; many trust the token for up to 15 minutes | Check the current account and role for every staff change. Give each action its own permission |
| Approval | One administrator, with some ways around approval | Enforce approval in the database. Require two people for high-risk changes if agreed |
| CSRF | `SameSite=Lax` cookies; a separate CSRF check was not identified | Also check the `Origin` header on cookie-based changes, and use CSRF tokens for admin changes |
| Browser protection | Good basic headers, but inline scripts are allowed | Use nonce-based CSP, HSTS and separate admin cookies |
| Rate limits | Some routes use a database-backed limit that is not atomic | Edge limits plus atomic application limits for each account, device and IP address |
| Network and firewall | Private networks and firewall rules not identified | Z0–Z5, with all unlisted connections blocked |
| Database access | One application credential | Private endpoint, TLS and one limited role for each runtime or worker job |
| Secrets | Environment files and variables | Managed secrets, limited to each runtime and rotated regularly |
| Encryption at rest | Two sensitive fields. Database-level encryption not confirmed | Encrypted databases, files and backups, plus field encryption for sensitive data |
| National ID data | Fast, unsalted SHA-256 hash | Avoid storing it where possible. Otherwise use an HMAC with a protected key to match IDs. Encrypt the full number only if it must be kept |
| Audit | Hash-linked records in the main database | Append-only access, locked exports and a regularly recorded external checkpoint |
| Monitoring | Application and database logs; alerts not identified | Central logs, metrics, traces, security alerts and a response guide |
| Backup | Not identified | Point-in-time recovery, separate copies and tested restores |
| Software supply chain | Package lock file; security scanning not identified | Dependency, secret and code scanning; SBOM; signed builds; protected branches |

## 3.5 Protecting citizen information

| Data | Main protection |
|---|---|
| Accounts and sessions | Limit staff access, revoke sessions, hide direct identifiers and record when staff reveal a phone number |
| Profile facts such as income, disability and pregnancy | Collect only what is needed, limit access and encrypt the most sensitive fields |
| Chat messages | Limit access, set retention periods, remove direct identifiers before provider calls and keep message content out of standard logs |
| Eligibility history | Save only the facts used by the rule and encrypt sensitive values |
| Speech | Ask for consent, do not store it by default and use only approved providers |
| Phone cache | Limit how long data is kept, clear it after sign-out and **exclude it from Android backups** |

Clean logs **before** they leave the application. Do not log tokens, PINs, national ID numbers, message content or raw AI prompts.

## 3.6 Protecting admin work

1. Serve the admin dashboard on a separate address, only from the admin runtime.
2. Require staff sign-in and MFA before traffic reaches the runtime. The application checks the proxy's signed identity and the staff member's current role.
3. Require a reason and fresh sign-in to publish, withdraw, change a role, reveal a phone number or delete an account.
4. Show a side-by-side comparison of the source, current version and proposed version.
5. Lock the approval to a specific candidate version and content hash.
6. If the product owner agrees, require a second person for changes to **amounts, eligibility rules, application links or official contact details**.
7. Alert on failed MFA, bulk changes, new administrators and unusual access.

## 3.7 Main threats and protections

| Threat | Protections |
|---|---|
| Draft or withdrawn service reaches a citizen | Read-only published data, database permissions, a final publication check and automated tests |
| Changed application link sends citizens to a fraudulent site | Approved-host checks, a new approval for link changes, two-person review if agreed, and an audit record |
| Scraped page tries to reach internal systems (SSRF) | Separate network, DNS and redirect checks, blocked private addresses and no database access |
| Scraped text gives instructions to an AI model | Treat page text as untrusted data, give the model no tools, use fixed output formats and require human approval |
| Citizen prompt tries to change an answer | Rules decide, the plan is locked, the draft is checked and unsafe output becomes a template |
| Staff account is stolen | MFA, device checks, short sessions, fresh sign-in, limited roles and alerts |
| Database administrator changes audit records | Locked copies outside the database, separate access and external checkpoints |
| AI provider fails or keeps data | Contract and retention review, limited data, timeouts, limits and template answers |

Before release, test these boundaries with an independent security assessment.
