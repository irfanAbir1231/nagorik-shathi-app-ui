# 4. AI recommendation architecture

> **Status: recommendation.** It builds on the existing AI pipeline. Section 4.2 shows what is kept, changed or new.

## 4.1 Main rule

**AI helps understand and explain. Approved rules decide.**

| Task | Method | Can it decide eligibility? |
|---|---|---|
| Understand the message | AI or keyword patterns, with confidence levels | No |
| Find relevant services | Filters, keyword search and vector search | No |
| **Check eligibility** | **Deterministic engine using approved rule versions** | **Yes, for the platform's preliminary result** |
| Rank services | Fixed formula, with optional relevance scores from AI | No |
| Write an explanation | AI using a fixed plan, or a template | No |
| Check the explanation | Code checks, plus findings from a verifier model | No |
| Approve a benefit | **The responsible government office** | Final official decision |

Semantic search finds services that **match the topic**. It does not show that a citizen qualifies.

## 4.2 What stays and what changes

| Area | Existing | Proposed |
|---|---|---|
| Personal-data removal | Pattern-based | **Keep**, improve tests and add a second check in the AI Gateway |
| Intent and facts | Jev, then an LLM, then patterns | **Keep the order**; move provider calls to the AI Gateway |
| Evidence ledger | Accepts facts, asks for confirmation or marks facts unknown | **Keep** |
| Retrieval | BM25, with optional vectors compared in memory | **Change** to search current published versions, using indexed text and pgvector |
| Eligibility engine | Versioned and deterministic | **Keep the engine**, but use only approved rules tied to the published version |
| Ranking | Fixed formula, with optional relevance ordering | **Keep**; rank services within each result group |
| Response plan | Set before the LLM writes an explanation | **Keep**, and add published version IDs |
| Answer checks | Number checks, verifier and safe template | **Keep**, and add a final publication check |
| Provider access | Direct calls from the main application | **New AI Gateway** controls access |
| Decision record | Saves results, with some sensitive data unencrypted | **Change** to save only required facts and protect sensitive values |

## 4.3 Diagram 4: AI service recommendations

Open full size: [PNG](diagrams/png/04-ai-recommendation.png) · Editable source: [layout file](diagrams/src/04-ai-recommendation.mjs)

![ai recommendation diagram](diagrams/png/04-ai-recommendation.png)

Steps 2, 7 and 8 use AI. Colours show whether the logic is kept, changed or new. If step 2 fails, existing fallbacks are used, and facts found by patterns need the citizen's confirmation. If step 7 or 8 fails, the answer uses a template.

### Example

A citizen writes: *"I am a university student, and I am currently facing financial difficulties."*

1. The system removes any direct identifiers it recognises.
2. AI suggests `isStudent = true` and a financial-help topic. **It does not guess an income.**
3. The evidence ledger accepts or asks to confirm the student fact. Income stays unknown.
4. Search finds published scholarships and financial support.
5. Approved rules check each service.
6. Services are grouped as potentially eligible, needing more information or appearing ineligible.
7. If income is the most useful missing fact, the app asks for it. It then shows a checked explanation with sources.

## 4.4 Result groups

| Engine result | Citizen label | Meaning |
|---|---|---|
| `eligible` | **You may be eligible** | The known facts meet every hard rule |
| `partially_eligible` | **You may be eligible, with a note** | The hard rules are met, but a preference is not. This is **not** missing information |
| `unknown` | **More information needed** | A required fact is missing, or **the service has no approved rules** |
| `not_eligible` | **You do not appear eligible** | At least one hard rule is not met. Show why and how to check with the office |

If a service has no approved rules, **do not ask the citizen for more facts**. Say: "We cannot check this yet. Please contact the responsible office."

Every result must say:

> This is a preliminary check based on the information available. The responsible office makes the final decision.

## 4.5 Knowledge base and RAG

### What can enter the index

| Data | Can citizen AI use it? |
|---|---|
| Current published service versions and their approved source references | **Yes** |
| Approved rules for those versions | **Yes, in the rule engine.** AI can explain the engine's reasons but cannot create rules |
| Raw pages, pending candidates and drafts | **Never** |
| Rejected, replaced or withdrawn versions | **Never** for new recommendations |
| Citizen profiles and chats | **Never** added to the shared index |

### Finding services

1. Filter by **current published version**, dates, area and relevant category.
2. Search with both keywords and vectors.
3. Combine the two lists using reciprocal rank fusion, which the project already has.
4. Limit how many passages each service can return, then load the published record again.
5. Check all shortlisted services with the rule engine.
6. If no service is found, say so. **Do not let an LLM fill the gap.**

Use **pgvector in PostgreSQL**. It keeps vectors with the published records and avoids running another database. Choose an embedding model after testing it on Bangla, English and mixed-language questions. Until it performs better than BM25, use keyword search only.

### Keeping the index current

| Event | Database transaction | Index update | What citizens see |
|---|---|---|---|
| **Publish** | Add the version, set the current pointer, and save the audit and outbox events | Build the new passages and vectors | The service can be browsed immediately and found by AI after indexing |
| **Update** | Add a new version and move the pointer | Build the new version, then delete the old passages | Old passages stop matching immediately. AI can find the new version after indexing |
| **Withdraw** | Remove the pointer, and save the audit and outbox events | Delete the passages | **The service disappears from new online and AI results immediately** |
| **Expire** | Filter by effective dates on every read; a job records the expiry | Delete the passages | Expired services stop appearing, even if the job is late |

Each index row stores its service, version, content hash and embedding model. Search joins the **current published pointer**, so old index rows cannot appear.

Index jobs must be safe to repeat and must not replace newer data with older data. They retry with delays, then go to a dead-letter queue. A regular check compares the index with the published versions. The whole index can be rebuilt.

Publishing can also create embeddings through the worker and AI Gateway. Only published text is sent.

**Offline app copies need separate controls.** The server cannot remove a saved page from an offline phone. Show when it was last checked, set an expiry time, check the version when the phone reconnects, and clearly label old information. Online checks before an answer is sent cannot cover a service withdrawn afterwards.

## 4.6 Where AI should run

| Option | Decision | Reason |
|---|---|---|
| Entire AI pipeline in the main application | Keep during the first fixes | Simplest, but provider keys and internet access stay with citizen data access |
| **Core logic plus a small AI Gateway in Z3** | **Recommended** | Isolates provider access without moving decisions away from the rules and transactions |
| Full AI service with database access | Not recommended now | Adds another service that can access citizen or service data |
| External AI APIs | Use through the gateway after legal, privacy and quality checks | Avoids running model servers |
| Self-hosted models | Consider if data must stay in an approved location, or if tests support it | Adds GPU, security, update and evaluation work |

### AI Gateway responsibilities

- Offer only fixed tasks: understand, explain, verify, embed, draft admin fields, transcribe and speak. **Do not offer a general-purpose prompt endpoint.**
- Allow only approved providers, models, prompt versions and data types for each task.
- Set request-size limits, quotas, timeouts, cost limits and automatic provider shut-off when failures continue.
- Keep provider keys in the secrets service.
- Check again for direct identifiers. If required data cannot be removed safely, block the call and use a local fallback or template.
- Log IDs, model, version, timing, cost and result. **Do not log message text by default.**

Speech needs a separate policy because raw audio can identify a person. It should be optional and require consent. Typing and on-device speech should remain available. On-device speech may still use a phone or operating-system provider, so explain this to the citizen.

## 4.7 AI safety

| Risk | Protection |
|---|---|
| Instructions in a citizen message | Detect them, keep the message separate from system instructions, give models no tools and use a template if needed |
| Instructions in scraped pages | Never place raw pages in the citizen prompt. Treat page text as data when preparing admin drafts |
| Invented services or rules | Use only services and rules from the fixed plan, and check every service name |
| Invented amounts or dates | Match each one to the correct service. Extend the existing number checks to cover dates and deadlines |
| Invented links | Build links from published data. Do not show links written by AI |
| Benefit presented as guaranteed | Use approved labels and add the official-decision notice in code |
| Old information | Check the current version before generation and again before the answer is sent |
| Verifier makes a mistake | Keep code checks for critical facts. If the verifier fails, use a template |
| Personal data reaches a provider | Remove direct identifiers, send only the required fields, use approved providers and check again in the gateway |

Pattern matching cannot find every name or identifying detail. **Redacted does not mean anonymous.**

## 4.8 Time limits and failures

The current chat route has conflicting limits (F-18): the host can stop it at **30 seconds**, the pipeline allows **32 seconds**, and the request allows **45 seconds**.

Set one limit for the complete request, and make every step's limit shorter. Leave enough time to prepare and save a template. Confirm the final limits with production tests.

| Failure | Result |
|---|---|
| Understanding model is unavailable | Use the approved fallback and ask the citizen to confirm uncertain facts |
| Embeddings are unavailable | Use keyword search |
| Explanation or verifier fails | Use a template |
| Published data or rules are unavailable | Do not make an eligibility decision; offer browsing if possible or ask the citizen to try again |
| A service is withdrawn before the answer is sent | Remove it and rebuild a template from the remaining services |

## 4.9 Evaluation and records

Before changing a model, prompt, rule engine or search method, run the project's existing evaluation and add tests for:

- **Eligibility:** false positives, false negatives and missing facts
- **Search:** relevant results in Bangla, English and mixed language
- **Grounding:** services, rules, amounts, dates and links that are not in the approved data
- **Safety:** prompt injection, personal-data leaks and old or withdrawn services
- **Fairness:** results across languages, places, genders and disability situations
- **Service quality:** response time, cost, fallbacks and corrections by staff

Save the service, rule, engine, prompt, model and index versions used for each result. Save only the facts needed to explain it, encrypt sensitive values and delete the record after its approved retention period. Staff should need a recorded reason to view it.
