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

The [two packet records](769aa9c9e967cf7ce0a45d33583ee78efce0437674e64e8ca9b2e9341847e281/plan.json)
add two visually checked EAN-13 identities without replacing older observations.
The [transcription](../../../frontend/web/pack-notes-2026-12-18.txt) contains
product facts only. No submitted photos are distributed.

* **8906090577670** is one Too Yumm! Moong Dal pouch. Only the count and
  variant are known. Its direct table and declarations stay empty. The
  separate [Instamart 140 g listing](https://instamart.in/p/too-yumm-moong-dal-namkeen-35-less-saturated-fats-no-palm-oil-healthy-munchies-BHGVU0AIT4)
  has a different EAN. The client checks the referenced entry, brand, family,
  barcode and quantity before showing it as a reference.
* **8901725016265** appears on a ₹10 Sunfeast Dark Fantasy Bourbon wrapper.
  [BigBasket](https://business.bigbasket.com/pd/30008604/sunfeast-dark-fantasy-bourbon-chocolate-cream-biscuits-60-g/)
  lists 55.8 g for that code. An older catalogue entry says 65 g. The five
  visible amounts per 100 g live in `metadata.evidence.wrapper_per_100_g`
  alongside the matching barcode and transcription URL. Amounts are in g
  except sodium in mg. Keep them separate from all retailer declarations.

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

## Small Maggi packs and everyday groceries

The [noodles and everyday foods register](india-noodles-groceries.csv)
adds 35 packs, each with ingredients, an image reference and at least one
nutrition table. The 40 tables contain 387 values. There are 28 matched
barcodes and seven name-only listings. All 1,150 preceding observations
remain in the 1,185-entry snapshot.

- Search for `Maggi 10` to see the 48 g and 52 g wrappers. Only four values
  were readable on the 52 g example. The 70 g pack's [₹12 price](https://www.financialexpress.com/business/industry-maggi-tea-coffee-to-get-costlier-now-as-nestle-and-hul-announce-price-hike-2460422/lite/)
  predates the 2022 increase. Pack prices do not describe current store offers.
- Selection used [BigBasket rice listings](https://www.bigbasket.com/pc/foodgrains-oil-masala/rice-rice-products/),
  [Arokya milk](https://www.bigbasket.com/pd/40148685/arokya-standardised-milk-500-ml/),
  [Blinkit beverage orders](https://www.moneycontrol.com/news/business/startup/chips-colas-condoms-rule-shopping-carts-on-blinkit-zepto-instamart-in-2024-12898639.html),
  [popcorn sales](https://bwretailworld.com/news/consumer-news/popcorn-becomes-two-brand-category-on-blinkit-data-shows)
  and [juice searches](https://www.linkedin.com/posts/devipbiswal_1ds-juices-report-may26-activity-7457260488759062528-QYzF).
  These cover different dates and categories. None establishes a current
  Delhi-wide ranking. The register cites separate product evidence for each pack.
- ACT II 60 g has conflicting code evidence. Use name search. The Maaza
  1.75 L label describes an older formulation. Check the current bottle.

## Small packs across India

The [small-pack register](india-small-packs.csv) adds 86 distinct EAN-13
codes with ingredients and image references. The 90 tables contain 896
nutrient values. Of the 65 packs measured by weight, 48 weigh 50 g or
less. The other 21 products use volume, from 60 ml to 200 ml. The new
snapshot preserves every entry from the preceding 1,185 records.

Try searching for Parle-G 45 g, Kurkure Puffcorn 16 g, Appy 125 ml,
Amul Rose Lassi 200 ml or Arun Cotton Candy 80 ml. Each barcode reference
links to a product listing or a photographed label. Source evidence is
dated. Check the printed weight when several packages use the same code.

- The 12.1 g KitKat and 17.4 g Munch listings have weight notes because
  other records for their codes describe different pack sizes.
- The photographed Cavins Chilled Latte carton is 180 ml. The retailer's
  heading says 200 ml. This observation follows the carton.
- Retain each reported table basis. For example, Saffola Classic Masala
  Oats gives amounts per 38 g serving. Peppy Tomato gives amounts per
  100 g even though the pouch is also 38 g.

A follow-up review added prominent notices for Kurkure Puffcorn 16 g,
Knorr Thick Tomato Soup 51 g, The Whole Truth Coffee Cocoa 27 g and
Haldiram's Bhujia Sev 35 g. The older data differs substantially or
repeats energy across incompatible serving sizes. Open the separate
pack label to inspect its table. The notices preserve all source values.
