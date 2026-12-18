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


## Fitness, frozen desserts, beverages and snacks

The [additional pack register](india-fitness-desserts-drinks-snacks.csv) lists
364 more products from 54 brands. All have ingredient text, a checked image
descriptor and at least five nutrition values. There are 3,668 nutrient rows
including distinct serving and per-100 g tables. The 748 previous records
remain intact, giving 1,112 observations and 989 image descriptors.

| Group | New products |
| --- | ---: |
| Ice cream, frozen desserts and kulfi | 96 |
| Protein, nut butters, breakfast and fitness products | 86 |
| Drinks and juices | 51 |
| Namkeen, chips, nuts and sweets | 131 |

The 122 barcode matches use 15 manufacturer listings, 52 decoded pack
photographs and 55 retailer references. The other 242 products are searchable
by name. Barcodes in the register are text and can start with zero. Source
listings are dated and have not been checked against physical packets. Some
store links contain older sizes. Use the displayed quantity and check the
current pack. For disputed or unclear codes, rely on name search.

The manufacturer panel links include the 4 kg Vanilla Ice Cream Gold Standard
Whey label. Its 31 g scoop and 100 g table retain their separate quantities.
Only explicit declarations appear as allergen evidence. A blank field cannot
establish that an allergen is absent.

## Bourbon biscuits and moong dal

The [39-pack register](india-biscuits-moong-dal.csv) covers 17 brands with
39 ingredient lists and 390 values across 41 tables. There are 23 barcode
references. The other packs are available by name. The snapshot contains
1,150 observations after 38 additions and one update to the 110 g Too Yumm!
Moong Dal listing. Its earlier version remains in the preceding snapshot.
The register links to the source pages, relevant panels and dated reports.

- Sunfeast Dark Fantasy Bourbon has five listings. The 55.8 g promotional
  wrapper prints 8901725016258. The retailer and earlier wrappers differ.
  The 40% offer is recorded as printed. The stated comparison with 46.5 g
  gives a 20% increase. The offer remains unresolved.
- Too Yumm! Moong Dal has four sizes. The 140 g and 190 g backs both show
  8906090573658. Check the selected weight and use the separate 190 g
  listing when appropriate. The 31 g listing gives 8906090573641 and an
  ingredient declaration without a nutrition table. No amounts were copied
  from another size. Check current packaging for differences.
- Statements on pack fronts are searchable observations. They have no
  independent assessment status. The Open Food Facts image attribution and
  [source licensing](../README.md) remain attached.
