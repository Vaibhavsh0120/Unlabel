# Releases

## 1.4.5 narrow Compare cards

Flutter 1.4.5+31 makes room for the selected quantity and unit on 320 px
phones. Compact table labels can wrap to a second line.

## 1.4.4 scan directly into Compare

Flutter 1.4.4+30 adds a dedicated barcode camera button next to the name
search workflow for either product. The picker retains manual code entry,
saved items and recent products. Cancelling the camera preserves the query.
A comparison scan uses the same confirmation timer and leaves history alone.
Paired cards now share rows so package names can wrap, images can finish
loading and details can expand without pushing a report action out of its card.

## 1.4.3 visual nutrition summary

Flutter 1.4.3+29 fits wide wrappers and tall packages to their original
shape in reports, Compare and the library. The zoom viewer keeps the entire
image visible without a white square behind it.

Nutrition leads with a graphic before pack selection. For a known basis,
one cube represents about 4 g of total sugars. A partial cube shows the
remainder. The wrapper and each reference label keep separate amounts.
The bars show higher concentration bands first.

## 1.4.2 barcode view and pack references

Flutter 1.4.2+28 leaves the camera and still preview clear of instruction
panels. Search retains the selected digits in its accessibility hint.
Tap to search immediately or keep the same live barcode in view for 2.5 seconds.

The [pack notes](../frontend/web/pack-notes-2026-12-18.txt) distinguish
the printed Bourbon values from a different retailer table. Compare shows
the wrapper separately and offers the retailer as another table. For Moong
Dal, the weight is unconfirmed. Its 140 g reference carries a different code
and requires an explicit selection in Compare. Both lookups use the existing
1.4.0 API. The two additions bring the active research catalogue to 1,273.

## 1.4.1 faster sign-in

Flutter 1.4.1+27 reduces a light sign-in scene from 1,846,838 to 146,126
bytes. The first screen now determines which artwork loads. The browser
may reuse bundled artwork and brand fonts for one day. This cache rule
excludes account data, reports and product photos. Phone forms handle the
intermediate heights of an opening keyboard in one movement.

Name search in Search and Compare accepts `Maggie 10rs` and `Rs. 10 Maggi`
for the ₹10 listings. Numeric matches can also describe a quantity. Check
the displayed weight and offer before selecting. This client update uses
the existing 1.4.0 API.

The [small-pack update](../data/catalogue/research-batches/india-small-packs.csv)
adds 86 distinct product barcodes to the research catalogue. Each has
ingredients, nutrition and an image reference. The 1,185 existing reports
remain available, bringing the total to 1,271.
Four of the new packs also show an explicit warning when historical energy
figures differ substantially or repeat across serving sizes. A direct action
opens the dated label. Existing reports and original amounts are preserved.

## 1.4.0 product reports and Indian snack labels

Flutter 1.4.0+26 uses a single scrolling report with independently filled
columns on wide screens. Bars compare grams from a single table. The level
guide uses UK concentration thresholds for context. It leaves limits, unclear
bases and unconfirmed photo readings ungraded. Ingredient highlights help
readers locate oil, salt, sugar and recognised additives. The original wording,
allergen statements, evidence and preparation basis remain available.

The [snack register](../data/catalogue/research-batches/india-biscuits-moong-dal.csv)
records 38 additions and one revised 110 g listing. Both the old and the new
observations are retained in their respective snapshots. Backend 1.4.0 allows
two additional reviewed retailer image origins. Where a barcode spans multiple
pack sizes the app offers separate labels for explicit selection. The saved
report is unchanged.

The subsequent [everyday foods update](../data/catalogue/research-batches/india-noodles-groceries.csv)
adds 35 packs, including the ₹10 Maggi 48 g and 52 g wrappers. The research
catalogue now has 1,185 observations. The two new small packets retain
their own label values and codes.

## 1.3.1 catalogue search ordering

Backend 1.3.1 gives product names priority over words found only in an
ingredient list. For example, searching for "whey vanilla 4 kg" brings the
vanilla pack ahead of chocolate products that mention vanilla flavouring.
Searching for "Haldiram bhujia" or "Lay chips" includes the possessive
brand names. The ordering applies before pagination. Older search cursors
expire so a new page cannot skip products after the change. Flutter stays
at 1.3.0+25.

## 1.3.0 tablet layouts, barcode selection and product evidence

Flutter 1.3.0+25 keeps phone navigation and the single auth sheet on portrait
iPads. Landscape tablets use the desktop shell. Scan highlights the detected
barcode and fills Search during a 2.5-second hold. A tap searches immediately.
Closing a result resets capture. Still images require confirmation.

Compare and historical reports can show a separately sourced nutrition table
for a single exact match when the old report lacks amounts. Saved reports
stay intact. Search handles common spellings for protein, ice cream and
namkeen. Backend 1.3.0 accepts Optimum Nutrition India product image
descriptors from the manufacturer's own domain. The public API shape is unchanged.

The [364 new listings](../data/catalogue/research-batches/india-fitness-desserts-drinks-snacks.csv)
bring the catalogue to 1,112 research observations. Search by name for
all 364 or by verified code for 122. An empty UPC-A research lookup also
checks the equivalent zero-prefixed EAN-13.

## December 2026 catalogue and comparison update

Backend 1.2.3 fixes pagination for the hosted research catalogue. Its search
reads the same cursor format it returns. A cursor remains tied to the query,
page size and active dataset, and the bulk catalogue keeps its own format.

Backend 1.2.2 accepts brand suffixes such as the G in Parle-G in both
catalogues. A single trailing letter is matched exactly when another term has
at least two characters. Research results prefer names containing that letter
over pack units. Single-letter queries and one-letter prefix scans stay disabled.

Backend 1.2.1 keeps independently reported values visible in Compare when a
single historical table has a kcal and kJ discrepancy. Energy and differences
remain unavailable. See the [comparison rules](architecture/SOURCED_COMPARISON.md).

Frontend 1.2.0 build 24 carries a report into Compare, searches both slots by
name, brand or barcode, and shows a larger, zoomable pack image. Welcome,
Home, Compare and supporting artwork use short, local motion sequences.
Reduced motion keeps artwork still. The native workflow runs from the build
increase. Verify publication separately from the web and API deployments.

Backend 1.2.0 serves the expanded self-hosted research catalogue. The
[public register](../data/catalogue/research-batches/india-december-2026.csv)
lists 505 additions and links each pack to its evidence. The original
research bundle and 24,641-code catalogue are preserved. The API schema
and authentication settings are unchanged.

## Label Studio and feature update

The current update redesigns product results with the approved forest/mint
identity band, pinned section navigation and responsive nutrition/ingredient/
evidence cards. It enables self-hosted AI and community persistence, deploys the
separate evidence archive worker, and adds a responsive HTML welcome email with
a plain-text alternative. Gemini's provider coordinates are converted explicitly
before strict validation. NutriGraph was removed completely after refreshed-key
failures, as requested by the operator. Reviewed packet research now has a
previewable, overridable current-snapshot import command; recovery history and
the original licensed source bundle remain intact. See
[Product Info](architecture/PRODUCT_INFO.md),
[optional sources](architecture/OPTIONAL_SOURCES.md) and
[research updates](architecture/CATALOGUE.md#reviewed-research-updates).

Opening a scan no longer creates a scan-ready inbox item. Previously stored
scan-ready activity entries are hidden on inbox load; saved-report notices,
reminders and app updates remain available. Local preview startup now reports
Flutter build progress before printing its ready URL.

Release from a reviewed source commit on `main`. Complete the relevant
[verification](verification.md) first. Source push, deployment, native publication
and physical-device acceptance are separate results.

The current repair is v1.1.1 (frontend build 22): immediate email signup,
separate welcome mail, corrected Google OAuth setup and popup-free login,
shared search/product navigation, sourced search thumbnails and a shorter web
deployment pipeline. Hosted signup/profile/isolation/deletion checks passed.
Google consent, inbox receipt and published native assets require their own
observed evidence; the version number alone does not establish them.

Build 22 includes the native Google nonce exchange and the first-password flow for
Google accounts. Account methods/password setup are pages; explicit Google
security actions use a normal tab with an opener-independent callback. The auth
review also adds owner checks on update responses, useful credential-conflict
messages and the backend's password byte limit in forms. Hosted synthetic checks
passed passwordless-session password setup, same-UID password login/change,
refresh, logout revocation and recovery. Device Google account selection and
inbox receipt remain separate from these automated checks.

This build also groups Clear all with the read controls below an aligned inbox
heading, shortens the
phone reminder card, and uses compact inbox rows. Clearing remains device-local,
preserves reminder settings/reports and keeps cleared app updates dismissed.
The API repair explicitly permits browser `PUT` preflights for password/profile
writes while retaining the exact allowed origin. Mobile checks wait for the real
PKCE redirect event instead of assuming cryptography finishes in one event-loop turn.

## Canonical metadata

| Value | Source |
| --- | --- |
| Frontend version and build number | [frontend/pubspec.yaml](../frontend/pubspec.yaml) |
| Backend version | [backend/pyproject.toml](../backend/pyproject.toml) |
| Flutter toolchain | [scripts/config/workspace.json](../scripts/config/workspace.json) |
| API and stored-data contracts | [contracts](../contracts/README.md) |

Inspect versions without copying defaults into scripts or workflows:

```powershell
python scripts/release/version_metadata.py --component frontend --format json
python scripts/release/version_metadata.py --component backend --format json
```

Each new distributable frontend update needs a higher build number. Product
versions, API compatibility, stored-data schemas and knowledge versions remain
independent. Export and review backend schemas when contracts change; preserve
historical contract fixtures and published tags.

## GitHub Actions

Workflows are event-driven or manually dispatched. Do not add GitHub Actions cron
schedules for reminders, maintenance or polling. Application background work runs
in the hosted worker/scheduler services.

| Workflow | Trigger and responsibility |
| --- | --- |
| [Build and tests](../.github/workflows/maintenance-ci.yml) | Main pushes, pull requests and manual dispatch run repository/backend/frontend checks and isolated guest-lifecycle tests |
| [Frontend APK and IPA](../.github/workflows/frontend-release.yml) | A canonical frontend version/build increase triggers native packaging; manual dispatch supports controlled retries and drafts |
| [Release organization](../.github/workflows/release-organization.yml) | Release/workflow events or manual dispatch classify releases and select the verified app release as Latest |

The native workflow resolves one source SHA, restores locked dependencies,
checks source assets and tests, then builds the Android demo APK and unsigned
iPhoneOS IPA. Its backend-origin input must match the endpoint actually verified
for that client. Backend-only changes do not require new native artifacts unless
the client or selected endpoint changes.

Publication stages assets as a draft, verifies metadata and uploaded hashes, then
publishes when requested. Incomplete uploads remain drafts. Published assets are
immutable; do not overwrite or relabel an old binary as a new build. Build reports
belong in CI artifacts rather than the public app-download list.

## Tags, downloads and iOS feed

New source tags identify the component, such as `backend-vVERSION` and
`frontend-vVERSION`. Native frontend tags also include `+BUILD`. Preserve older
tag naming and existing releases. Historical verification is available from
[GitHub releases](https://github.com/Vaibhavsh0120/Unlabel/releases), their source
tags and commit history; old checkpoints are not current runtime instructions.

GitHub Latest belongs to the newest verified frontend app release. Backend and
source-only releases must not displace it. The organization workflow verifies the
successful publishing run, source identity, asset ownership and feed integrity
before promotion.

The stable [LiveContainer source](https://github.com/Vaibhavsh0120/Unlabel/releases/download/ios-source/apps.json)
is updated only from a verified published frontend IPA and its manifest. Preserve
previous feed versions and the stable URL. Feed delivery proves distribution,
not successful import or execution on an iPhone.

Android demo signing and an unsigned IPA are development distribution modes.
Production signing, store distribution and physical-device acceptance require
their own verification. Signing identities and private keys stay outside Git and
outside compiled application assets.

Deployment and legacy-service retirement follow [the deployment guide](deployment.md).
