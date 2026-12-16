# Reviewed packet research updates

Use [the template](template.json) for future requests such as researching Maggi,
Kurkure, Lay's or biscuits. Its placeholders are deliberately invalid. Fill them
from the actual packet/manufacturer page; do not guess ingredients or barcodes.
See [the catalogue guide](../../../docs/architecture/CATALOGUE.md#reviewed-research-updates)
for preview, publication and recovery.

Each published directory is named by the active observation snapshot hash. Its
request, plan, manifest, compressed observations and image descriptors are public
source artifacts. `current.json` selects the most recently published snapshot.
New reviewed findings replace current facts for the exact product; previous
snapshots are recovery history. Do not edit the original `popular-india-v1` bundle.

## December 2026 India additions

The first two additive batches added 200 distinct retail listings and their
source image descriptors. The 118 barcode matches were read back through the
hosted barcode endpoint. All 200 details and image descriptors matched the
published snapshot. Use [the current pointer](current.json) for the latest
active research bundle. The original 243 records remain intact.

Four subsequent batches added 305 distinct snacks, drinks, dairy products
and pantry items commonly sold in Delhi NCR. All 305 include ingredients
and a nutrition table. The combined additions cover 108 brands.

| December 2026 verification | Count |
| --- | ---: |
| New listings, each with a checked image URL | 505 |
| Barcode matches verified through the hosted lookup | 239 |
| Searchable by name without a confirmed barcode | 266 |
| With ingredients | 488 |
| With nutrition tables | 481 |
| With both | 464 |
| Reported nutrient rows | 4,344 |
| Contains declarations | 116 |
| May contain declarations | 81 |
| Active observations including the original 243 | 748 |
| Active image descriptors including the original 120 | 625 |

[Open the product register](india-december-2026.csv) for every new pack,
its listing, barcode evidence when available, and the hosted detail link.
Store the barcode column as text when importing the CSV in spreadsheets.

All 505 detail responses matched the stored observation and image descriptor
on publication. Names, pack sizes and declarations describe dated listings.
Some URL slugs still show older sizes. Conflicting identifiers, store IDs,
unreliable tables and values lacking units were excluded. A missing
declaration means the source did not establish it. It never proves absence.
Where an Open Food Facts India match provides barcode evidence, the
[original source and licensing](../README.md) still apply.
