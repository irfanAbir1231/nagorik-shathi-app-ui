# 5. Government data pipeline

> **Status: recommendation.** It builds on the existing discovery module, described in [01, section 1.8](01-existing-architecture.md#18-government-data-scraper).

## 5.1 Main rule

Raw, pending and published data are **three separate stages**. Only an administrator's approval can move data into the published stage.

| Stage | Data | Who can read it | Citizen or AI access |
|---|---|---|---|
| **1. Raw** | Original page, address, time, hash and fetch details | Review staff through short-lived links, and the ingestion worker when needed | **None** |
| **2. Pending** | Proposed service, rules and documents, with source evidence | Authorised staff and the ingestion worker | **None** |
| **3. Published** | Approved versions that cannot be changed | Citizen runtime and index worker | **Current versions only** |

## 5.2 Diagram 5: scraping and approval

Open full size: [PNG](diagrams/png/05-scraping-approval.png) · Editable source: [layout file](diagrams/src/05-scraping-approval.mjs)

![scraping approval diagram](diagrams/png/05-scraping-approval.png)

Both queues use PostgreSQL and belong to the worker runtime. The scraper never connects to them directly. It calls the **ingestion API**, which leases tasks and saves submissions to the queue. Crawl tasks use the same retry and dead-letter rules as submissions.

## 5.3 Responsibilities

| Part | Responsibilities | Existing code |
|---|---|---|
| Scheduler | Create crawl tasks for each source and prevent duplicate runs | New |
| Ingestion API | Check the scraper's identity, lease tasks, issue one-time upload links and save submissions to the queue | New |
| Site connectors | Find relevant pages on each approved site | Move and extend the DSS adapter |
| Scraper workers | Follow source rules, fetch pages and upload evidence | Move and strengthen `fetcher.ts` |
| Extraction | Extract fields and record where each one came from | Move and extend `extract.ts` |
| Validation and normalisation | Check each submission again, then standardise dates, amounts, areas and links | Extend the existing validation |
| Duplicate and change detection | Match services and compare approved fields | Extend `dedupe.ts` and `discovery.service.ts` |
| Review | Compare the source, current version and proposed version | Extend the existing review page |
| Publishing | Save the approved version and its events in one transaction | Replace the current approval steps |

The worker can ask the AI Gateway to help draft empty fields when the source allows it. This is optional, so it is not shown in the diagram. **The scraper cannot call the AI Gateway.** AI-written fields stay marked until staff check them.

### Should the scraper be separate?

**Yes. Deploy it separately with its own identity and network.** It reads untrusted pages and needs internet access. If it is compromised, it should not be able to reach citizen data or publish a service.

It can stay in the backend repository and share data-format checks. It needs its own build and dependencies, with no database client or application secrets. Run it as short jobs rather than an always-on service.

## 5.4 Fetching pages safely

Keep the existing HTTPS, approved-host, redirect, timeout, size, page-type and request-delay checks. Add:

- **Clear source rules:** record the owner, permission, approved hosts and paths, schedule, speed and whether AI use is allowed.
- **Safer `robots.txt` handling:** keep the last valid copy for a limited time. If `robots.txt` cannot be reached and there is no valid copy, pause the source. A confirmed "not found" response can follow an approved source rule.
- **Network checks:** check every DNS result and redirect, and block private, local and cloud metadata addresses. The egress proxy must apply the same rules.
- **Shared limits:** limit each host across all workers and respect `Retry-After`.
- **Safe processing:** use limited memory, time and storage. Do not run page scripts by default. If a site requires a browser, run it in its own isolated job.
- **PDF support:** scan files before processing. Keep page numbers as evidence, and send low-confidence OCR results to staff.

Before enabling a source, confirm **permission and AI-use terms**. `robots.txt` alone does not confirm legal permission.

## 5.5 Information to collect

| Information | How to check it |
|---|---|
| Service name | Required, with the original Bangla text and a normalised version for matching |
| Description and benefits | Keep the original text and label translations |
| Eligibility criteria | Keep the exact source text. **Staff create the structured rules** |
| Required documents | Record whether each document is required or optional, and include its source |
| Application process | Ordered steps, with sources |
| Responsible department | Match an approved organisation or send it for review |
| Application and official links | HTTPS and an approved host. Check redirects, and review every host change |
| Deadlines and effective dates | Keep the original text and a date with a time zone. **If no deadline is given, leave it unknown; do not mark it "always open"** |
| Amount and how often it is paid | Check the number, currency and payment period, and keep the source sentence |
| Area covered | Use official location codes. If no area is given, leave it unknown; do not assume nationwide |
| Source details | Page address, fetch time, file hash, evidence location and parser version |

Evidence can point to page text, an HTML element, a table cell or a PDF page. A confidence score helps staff choose what to review first. **It never approves data.**

The current data model uses no deadline to mean always open, and no area to mean nationwide. Add separate "unknown", "always open" and "nationwide" values before migration.

## 5.6 Duplicates and changes

Match candidates in this order:

1. Source record ID, if the site provides one
2. Standardised page address
3. Responsible organisation and normalised title
4. Similar title or content, **for staff to check only**

The order helps find possible matches. A shared page can describe several services, so an address match alone must not merge them.

Use an idempotency key based on the source, page address, content hash and parser version. If the same submission arrives twice, it should not create two candidates. A parser update can still reprocess the same page.

Save a page's "last processed" status and its candidate **in the same transaction**. Today the page hash is saved first, so a failed candidate step can cause the change to be missed (F-10). If a page changes while its candidate is waiting, create a **new candidate revision** and cancel the old approval request. Never update the revision a reviewer is checking.

A missing page does not prove that a service has ended. Alert staff after repeated failures, and let them decide whether to withdraw the service.

## 5.7 Review and publishing

Open full size: [PNG](diagrams/png/08-publication-states.png) · Editable source: [layout file](diagrams/src/08-publication-states.mjs)

![publication states diagram](diagrams/png/08-publication-states.png)

Each revision keeps its review history. A snoozed item has a date for staff to review it again. To correct a published service, staff create a new candidate instead of editing the live version.

| Decision | What happens |
|---|---|
| **Reject** | Record the reason. The candidate stays private |
| **Request modification** | Record the required changes. Any edit creates a new revision that needs another review |
| **Approve** | Publish **the exact revision** that was reviewed |
| **Withdraw** | Remove the service from new online and AI results immediately. Record the reason and keep the history |

### What staff must review

Review the service, source, required documents, deadline, official links and **eligibility rules** together. The administrator must choose one option:

1. Approve a complete set of structured rules, **or**
2. Publish without an eligibility check. The app then says that the responsible office must check eligibility.

This closes the current gap where candidate approval does not create rules or required documents (F-11). The same rule applies to services added by hand: nothing reaches citizens without this approval step.

### Publishing transaction

In **one database transaction**:

1. Lock the candidate and check its revision number, content hash and status.
2. Check the administrator's current account and permission. Check for a second approval if needed.
3. Save a new unchangeable version with its rules and documents.
4. Set it as the current published version.
5. Save the approval and audit record, including who approved it, when, why and which source was used.
6. Add a unique event to the outbox.

If any step fails, **save nothing**. The worker then updates the index, clears relevant caches and creates notifications. A failed index update must not undo the publication.

A repeated approval request returns the first result and does not publish a second copy. Permissions and database constraints must stop direct changes to published versions.

## 5.8 Retries and dead-letter queue

| Problem | Action |
|---|---|
| Timeout, `429` or temporary `5xx` response | Retry with increasing, randomised delays and respect `Retry-After` |
| `404` or `410` | Record the result and check again later; do not withdraw automatically |
| Blocked host or disallowed path | Do not retry; alert if it is unexpected |
| Invalid extraction | Retry only after the parser or data changes; send it for review |
| Temporary database failure | Retry using the same idempotency key |
| Retry limit reached | Move it to the dead-letter queue, alert an owner and keep the evidence for a controlled replay |

Use five attempts as a starting limit, then adjust it for each error type. Workers lease each job for a limited time. If a worker stops, the job becomes available again. Replaying a failed job needs a reason and an audit record. It must go through normal validation and review.

PostgreSQL is enough for the expected early workload. Add a separate message broker only if a load test finds a limit, or independent systems need the messages.

## 5.9 Audit records and monitoring

Record each run and change:

- Source, page, run ID, parser version, file hash and response status
- Candidate revision, changes made, reviewer, decision and reason
- Published version, index event, withdrawal and notification result

Monitor successful runs, time since each source was last checked, extraction problems, queue delays, dead-letter jobs, review backlog, publishing time and index delay. Alert when:

- A source misses its agreed check time
- The number of extracted services drops suddenly
- An application link changes to a new host
- Index cleanup after a withdrawal is delayed

Set retention periods for raw pages and failed jobs. Limit access because a page may contain personal information.
