# Product catalogue: tracked source, verified SQLite

As of **16 December 2026**, the hosted service provides **24,641** supported
Open Food Facts codes and **748** research observations, including the
original **243**. See [the source register](../../data/catalogue/research-batches/india-december-2026.csv).
The current API has **30 paths / 32 operations**. Search/results consume these
qualified sources; no record becomes confirmed-label evidence automatically.
Backend read-only hosted proof and latest frontend hosted proof remain separate.
[Backend review](https://github.com/Vaibhavsh0120/Unlabel/blob/f5fee2c/docs/planning/BACKEND_V0_12_0_REVIEW.md) ·
[Frontend review](https://github.com/Vaibhavsh0120/Unlabel/blob/f5fee2c/docs/planning/FRONTEND_V0_7_0_REVIEW.md).

## Historical research checkpoint — backend v0.10.0

Research database checkpoint (8 October 2026): backend **v0.10.0** adds a
separate generated read-only SQLite with **243 observations** (49 manufacturer,
125 retailer and 69 OFF). It preserves dated sources, unknown identities and
formula conflicts. Three additive GETs expose researched product search,
`by-barcode/{barcode}` and `{entry_id}` under `/v1/researched/products`.
The historical v0.10.0 export has 24 paths/25 operations and 29 synthetic examples.
Source normalization does not import the runtime; `scripts/data/build_research_catalogue.py`,
the backend deployment build and `scripts/setup.py --catalogue-only` do. Runtime
files live in ignored `backend/app/research_catalogue/data/`. Frontend **v0.5.0+6**
adds mixed-source search and qualified ingredient/nutrition/source details.
Local verification and hosted/push status: [backend review](https://github.com/Vaibhavsh0120/Unlabel/blob/f5fee2c/docs/planning/BACKEND_V0_10_0_REVIEW.md) ·
[frontend review](https://github.com/Vaibhavsh0120/Unlabel/blob/f5fee2c/docs/planning/FRONTEND_V0_5_0_REVIEW.md) ·
[product list](https://github.com/Vaibhavsh0120/Unlabel/blob/f5fee2c/docs/research/POPULAR_PRODUCTS_ADDED.md).
The subsequent automatic-capture/results implementation is recorded in the
[automatic scan plan](../roadmap.md).
Earlier release statements below retain their historical scope.


## Historical discovery checkpoint — 7 October 2026

Production **v0.6.0 Product Discovery** is independently
reviewed, pushed, hosted-verified and published after v0.5.0/v0.4.0. Nineteen APIs
retain original lookup/normalization/claim/community/report boundaries and add
bounded name/brand discovery. Flutter **0.1.0+2** implements manual lookup,
corrected label entry, reports and local libraries with final rendered/release
gates pending; camera/OCR and native device behavior remain separate. Firebase's
first Standard database `unlabel` in Mumbai retains free tier/no linked billing,
anonymous Auth and denied direct client access. Optional scanner login/private
sync is accepted only for the next v0.7.0/v0.2.0 scope.
[Historical review](https://github.com/Vaibhavsh0120/Unlabel/blob/f5fee2c/docs/planning/BACKEND_V0_6_0_REVIEW.md) ·
[23 hosted checks](https://github.com/Vaibhavsh0120/Unlabel/blob/f5fee2c/docs/research/BACKEND_V0_6_0_PRODUCTION.json) ·
[Subsequently implemented account plan](../roadmap.md).
Website: [unlabel-india.vercel.app](https://unlabel-india.vercel.app);
API: [unlabel-api.vercel.app](https://unlabel-api.vercel.app/docs).

## Storage and source

| Format/service | Role |
| --- | --- |
| Official OFF JSONL gzip | Rich bulk input streamed through validated EOF; retain only the compact exact-India projection. |
| OFF CSV/TSV | Earlier identity acquisition remains supported; its aggregate nutrients are not direct package tables. |
| SQLite | Generated exact-barcode index and bounded optional facts table, served with read-only parameterized queries. |
| Firestore | Separate configured Standard database `unlabel` stores automatic public observations/private staging; immutable OFF snapshot still needs no cloud credentials. |

The [tracked bundle](../../data/catalogue/README.md) keeps the projected gzip, compressed/decoded hashes and lengths, original acquisition provenance, source date, expected counts and ODbL/DbCL notices. SQLite/receipts are generated, ignored outputs. Image metadata has separate CC-BY-SA attribution; image bytes and the global dump are not retained.

The full v0.2.3 JSONL stream reached validated EOF: **13,084,464,175 compressed bytes**, **83,007,975,584 decoded bytes**, **4,795,607 source rows**, **24,695 exact India rows** and **24,641 supported unique codes**. Candidate projection is **2,098,225 gzip bytes / 15,084,130 decoded bytes**. Source date **2026-10-06T06:53:46Z** sets refresh due **2027-07-06T06:53:46Z**. The [rich-facts source review](https://github.com/Vaibhavsh0120/Unlabel/blob/f5fee2c/docs/planning/BACKEND_V0_2_3_REVIEW.md) records hashes, raw gaps, strict facts/local build evidence and actual hosted evidence. All **24,641** supported facts pass strict validation; **4,657** have direct tables (**4,519** with reported values), **18,682** have official image descriptors and all have record dates. The network-free local build verifies **62,472,192 SQLite bytes (59.58 MiB)** and its receipt. [Full field/local build report](https://github.com/Vaibhavsh0120/Unlabel/blob/f5fee2c/docs/research/CATALOGUE_V0_2_3_COVERAGE.json). Local scope has **402 passing tests** and independent review has **103 passing tests**, no actionable findings and no demonstrably dead v0.2.3 code. Actual private-key restoration was not rerun; hosted verification passed with matching actual build receipt/public artifact, 20 HTTP checks and both READY deployments. [Dated production evidence](https://github.com/Vaibhavsh0120/Unlabel/blob/f5fee2c/docs/research/BACKEND_V0_2_3_PRODUCTION.json). Source-only tag `v0.2.3` points to tested implementation `56064d7fd13d585c949eb2d31a53eb3884a5d520`. The [v0.2.2 CSV coverage report](https://github.com/Vaibhavsh0120/Unlabel/blob/f5fee2c/docs/research/CATALOGUE_V0_2_2_COVERAGE.json) remains historical. Coverage stays `unverified`: a complete dated India-tagged OFF export is not every product sold in India.

## Acquire, restore and build

1. `scripts/data/acquire_india_jsonl.py` streams the fixed official full JSONL gzip through validated compressed length, gzip CRC/EOF and bounded strict objects. A range feasibility sample cannot replace full-source proof. Acquisition retains only the selected India fields and records original/source/projection measurements. It is an explicit maintenance operation outside requests and deployment builds.
2. `scripts/data/import_india_catalogue.py` validates plain/gzip local input and stages SQLite. Exact duplicate supported codes fail. Optional facts are bounded and must match identity keys/counts. Integrity/count checks finish before replacing the single local database; failed import preserves the active file.
3. `scripts/setup.py` verifies tracked source hashes and counts, then rebuilds `.local/backend/catalogue/catalogue.sqlite3` without another bulk download. `run_local.py` uses this local index with receipt checks disabled.
4. Vercel's backend build invokes `python build_catalogue.py` through `[tool.vercel.scripts]`. Outside-root build access supplies tracked `data/catalogue/`. The build downloads nothing, decrypts no env, verifies input, generates SQLite/receipt under ignored `app/catalogue/data/`, then checks integrity/hash/manifest/counts before succeeding. The hook also validates/packages the approved claim-knowledge JSON/receipt under `app/claims/data/` and generates the separate research SQLite/receipt under `app/research_catalogue/data/`. Current stdout has `catalogue`, `claims_knowledge` and `research_catalogue` keys.
5. Hosted startup requires `CATALOGUE_REQUIRE_RECEIPT=true`, validates the full database once and opens a read-only store. Failure disables catalogue access while health/meta/live APIs remain usable. Each lookup reads identity, facts and manifest in one short transaction.

The original global hash, compressed projection hash and decoded projection hash identify different artifacts. Receipt values verify the trusted Git/build bundle, not an independent OFF signature. Build UUIDs/index timestamps can change SQLite bytes between builds; source content/counts stay validated. Two generated files are replaced separately inside an unpublished build, so a failed build must not be promoted.

## API and client integration

| Route | Behavior |
| --- | --- |
| `GET /v1/catalogue` | Ready/unconfigured/unavailable status, manifest, source age, receipt artifact summary and loaded-store field limits. |
| `GET /v1/catalogue/products/{barcode}` | Preserved identity `CatalogLookup` v1: 200 found, dated 404 absent, 503 inactive/unavailable. |
| `GET /v1/catalogue/products/{barcode}/facts` | Separate `FactsLookup` v1: identity/manifest plus strict `details`; found older identity-only stores report facts unavailable. |
| `GET /v1/catalogue/search` | Snapshot-bound indexed name/brand discovery with explicit candidate/miss/refinement states. |
| `GET /v1/researched/products/search` | Independent bounded search across immutable research observations. |
| `GET /v1/researched/products/by-barcode/{barcode}` | Research observations for an exact known barcode. |
| `GET /v1/researched/products/{entry_id}` | Qualified research facts, original sources/unknowns and separately validated image descriptors. |
| `GET /v1/meta` | Independently validated bulk/research readiness and artifact summaries; facts require a validated facts-enabled store. |

Codes match exactly and preserve leading-zero variants. Invalid barcode input returns 422. Status/identity/facts responses are `no-store`; metadata retains its existing cache header. Snapshot misses make no OFF request. Explicit live product/nutrition routes remain available when current community facts are wanted.

`details` distinguishes available/missing/invalid category, label, allergen and trace fields. Available empty tags do not prove absence of allergens. Direct nutrition accepts packaging/manufacturer tables only, using the shared bounded parser; `missing`, `legacy_unsupported` and `invalid` do not become zero. Tables preserve origins, rows, bases, preparation, unknowns and conflicts. Optional `last_modified_at` is a record date, distinct from source export and build dates.

An image is null or an official selected-front 400-size URL descriptor with language/revision, optional dimensions, attribution and CC-BY-SA-3.0 metadata. Arbitrary URLs, proxies and image bytes are excluded. OFF's [canonical image-path implementation](https://raw.githubusercontent.com/openfoodfacts/openfoodfacts-server/main/lib/ProductOpener/Products.pm) normalizes/pads/splits the code for image storage; exact catalogue lookup identity remains unchanged. Clients need attribution, a fallback and a separate image fetch; a descriptor does not prove the remote image currently exists.

Local settings use `CATALOGUE_DIRECTORY=storage/runtime/india` and receipt checks off. Hosted settings use `CATALOGUE_DIRECTORY=app/catalogue/data` and receipt checks on. Relative paths resolve from backend; empty disables the catalogue. Hosted configuration changes activate through a new deployment, with secret env files excluded from the function.

## Nine-calendar-month replacement and rollback

Freshness uses actual `manifest.exported_at`, never indexing/deployment time. Nine calendar months clamp month-end/leap-year dates; the exact due boundary is `refresh_due`. Overdue records remain available with warnings. Future/out-of-range source dates are flagged/refused. This age is a maintenance policy, not evidence that OFF matches today's physical package.

1. Acquire into a new owned directory; verify complete EOF/length/hashes, provenance and redistribution rights.
2. Compare source dates/counts, field rates, direct/legacy nutrition, representative sparse/rich/absent codes and dated live-count differences. Record unresolved gaps.
3. Replace tracked gzip/metadata/provenance/licenses and docs together after validation; retain only a deliberate owned local rollback copy when needed.
4. Run local suite/build/review and push the source. A new immutable deployment generates its own verified SQLite/receipt; no acquisition or database update runs in an API request.
5. Match production commit/source/date/hash/counts and receipt; verify status, identity/facts and existing APIs. Rollback selects the previous verified deployment/source/configuration. Packaged manifests are never hot-swapped.

There is no scheduled refresh job. Git keeps old source versions and repository history. Remove only verified owned temporary files after the rollback window.

## Finite budgets and offline boundary

The JSONL acquisition caps compressed transfer at 16 GiB, decoded stream at 160 GiB, source records at 16 MiB, projected records at 512 KiB, retained projection at 100 MiB and elapsed time at three hours. Older CSV acquisition retains its own smaller bounds. Bundle/source/SQLite limits remain 100 MiB; local immediate-work-directory defaults are 1 GiB. Check free disk separately for source and repository history. The backend bundles URL descriptors, without an image-byte cache.

The hosted SQLite is an immutable function asset, not durable writable cloud storage. Actual v0.2.3 Vercel artifact size/read verification passed and is recorded separately from the local build. Backend-held facts avoid an upstream call but still need client-to-backend connectivity. Flutter integrates bulk/research lookup and bounded short-lived public read caches, separate from private libraries. Saved dated reports, local reminders and bundled Insights can be read locally after app loading; offline website restart needs separate caching/verification. The preserved confirmed-label claim subset does not consume snapshot facts automatically. Exact-source comparison and optional consented AI extraction are implemented independently; neither establishes product safety. [API contracts](../../contracts/README.md) · [20-group tracker](../roadmap.md).


## Reviewed research updates

Use `backend/.venv/Scripts/python.exe scripts/data/research_batch.py BATCH.json`
to preview a reviewed batch and build a hashed replacement snapshot. Use the
[packet template](../../data/catalogue/research-batches/template.json). Copy
ingredients exactly; retain Contains/May contain separately. Each section may
contain `text` and `completeness` (`complete`, `partial`, `unknown`). Nutrition
uses separate `direct_tables`, each with source, original basis/preparation and
qualified rows. See the existing research models and source bundle for full
examples. Never copy generic composition into branded packet gaps.

After reviewing the printed add/replace/changed-field plan, publish with:

```powershell
backend/.venv/Scripts/python.exe scripts/data/research_batch.py BATCH.json --apply --ssh Volcanica
```

This uses the encrypted inventory's dedicated importer/writer credentials over
SSH stdin, never shell arguments or logs. Local deployments can instead set
`UNLABEL_RESEARCH_DATABASE_URL` and `UNLABEL_RESEARCH_MONGO_URL` and omit `--ssh`.
Do not use the API's read-only catalogue credentials for imports. The hosted API
must include the current importer before publishing a new batch.
Initial production setup grants research-only find/insert access with
`python infrastructure/production/configure_research_writer.py`; it preserves
the writer's existing roles and grants no evidence update/delete permission.

The command replaces the active current record for the same barcode, or the
exact name/brand/variant/quantity/India identity when no barcode is known. A
different known variant/size is rejected; deliberate identity corrections can
specify `replace_entry_ids`. Incoming duplicate products are rejected. Each new
observation is a complete replacement: omitted facts become unknown rather than
inheriting old facts. The plan exposes changed fields before publication.
Source URLs, retrieval dates, provenance and licenses remain required. A new
image descriptor must match the observation's source and reviewed image host.
Compatible existing source descriptors follow the updated record; image bytes
are never bundled.

The original 243-observation bundle stays intact. New snapshots and their raw
requests live under `data/catalogue/research-batches/<sha256>`; `current.json`
advances only after successful publication. Old snapshots remain for recovery
and existing saved source links. PostgreSQL switches the active search receipt
transactionally under a lock and refuses a stale base, so a concurrent import
cannot silently overwrite newer work. Repeating unchanged facts makes no write.
Commit the new public batch directory and pointer after hosted verification.
To restore an earlier snapshot, import its directory using `import_research`
with the currently active SHA as `expected_base_sha`, verify lookup and update
the tracked pointer. Do not delete historical source evidence.

The [December research batches](../../data/catalogue/research-batches/README.md)
add dated Indian grocery listings. Barcode evidence can come from a retailer
EAN, a package image with a decoded EAN, or a second listing with the same
brand, variant and size. Unresolved matches remain searchable by name.
Search and Compare distinguish dated amounts from confirmed package data.
