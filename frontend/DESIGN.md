# Unlabel interface contract

For current product layouts, see [Label Studio](#approved-label-studio-product-results)
and [Compare and product cards](#compare-and-product-cards). The October notes
below preserve earlier sizing, type and evidence decisions. The November and
December revisions supersede those layout measurements.

The 26 October [frontend 0.11.0 review](https://github.com/Vaibhavsh0120/Unlabel/blob/f5fee2c/docs/planning/FRONTEND_V0_11_0_REVIEW.md)
records the compact phone and desktop design separately from final browser,
hosted and physical-device proof.

Product information used its own Nunito heading/Quicksand body theme, drawn from
the already bundled licensed fonts. At ordinary phone text size, product names
use 21 px, section headings 18 px, secondary headings 14 px, evidence-card titles
12 px and body copy 11–13 px. The compact identity card uses an 80 px contained
product image and 16 px padding. Barcode digits and their copy action sit beside
the short Save action when space permits, retaining 48 px tap targets. Wider
layouts retain larger type and imagery. Text scaling is unchanged: enlarged text
wraps and stacks naturally rather than shrinking to fit these default dimensions.

The product hierarchy is identity, recorded-value summary, evidence overview,
nutrition snapshot, ingredient/allergen declarations, qualified allergen notice,
missing facts and source references. Desktop keeps main/supporting columns;
phones use one scroll surface. Four evidence cards form two phone columns or four
desktop columns at ordinary text size. The original six nutrient tiles included
total sugars. Missing values remain unknown and conflicts remain conflicts. Every original
nutrient row, table basis, evidence state and source reference remains available
through the full nutrient disclosure. Ingredient functions, claim assessments,
sugar conversion, catalogue receipts and optional live/machine readings remain
reachable without becoming part of the fact-count summary.

The compact phone summary has a 56 px leaf ring, a 26 px count, its evidence tag,
and short qualifications. The generated `product-botanical-v2.webp` decoration
occupies its own layout slot, outside live text; it never represents the package.
The default 390 px report-summary regression check uses the actual bundled fonts
and bounds the summary to 160 px. That widget bound is not pixel-match or device
performance proof. Ingredients and Allergens are real tabs; the first four
missing facts expand to the full list. The source heading is Source references,
with a distinct Declaration source references disclosure for label provenance.
Both light/dark themes, existing navigation callbacks, session-only photos and
local save behavior remain. Final rendered reference acceptance is recorded
separately after the latest sizing pass.

The outlined Solar leaf is prohibited. All leaf icons use the filled Unlabel
brand vector from the wordmark through `BrandLeaf`; the retired outline asset is
removed. Food preference and allergen symbols keep their distinct pictograms.

13 October auth/profile scope includes the preceding maintenance and applies the
latest user references. The current [frontend review](https://github.com/Vaibhavsh0120/Unlabel/blob/f5fee2c/docs/planning/FRONTEND_V0_9_0_REVIEW.md)
and [backend review](https://github.com/Vaibhavsh0120/Unlabel/blob/f5fee2c/docs/planning/BACKEND_V0_13_0_REVIEW.md) record the authorized
completion/push scope; the
[preceding source review](https://github.com/Vaibhavsh0120/Unlabel/blob/f5fee2c/docs/planning/FRONTEND_V0_8_0_REVIEW.md) keeps its own evidence. The desktop Recent scans empty state has a larger complete
package illustration, a spacious live-copy/action row and quiet mint botanicals;
the phone stays compact. Home's desktop daily Insight illustration is larger,
and the three supporting Insights cards stretch to the tallest natural row
height without clipping enlarged text. Remove the floating leaf next to the
Insights heading. History and Saved empty states have distinct report/clock and
bookmark/tray illustrations, with no leaf substitute.

404 recovery keeps the existing desktop sidebar/header and phone header/navbar.
Desktop History and individual Insight readers use that same shell. Brand logos
return Home. Sources follows the supplied desktop/phone reference: an illustrated
introduction and separate source rows with real copy/link/detail actions, keeping
unknowns and the limits of official guidance explicit. Public artwork uses sized
WebP assets and nonblocking preloading; never delay navigation to reveal an image.
No product photos or private records enter the decorative-image warmup.
Later steering reduces the desktop Recent scans card to a 208 px natural minimum
and removes padding below the four dots. History/Sources switch inside the fixed
desktop shell; readers open without whole-shell motion. The 404 pre-app fallback
shows loading, and its first Flutter frame already has the navigation shell.
Logo hover enlarges slightly without a tooltip or layout shift. New section
illustrations have separate purposes; unused artwork is removed from the bundle.
Latest steering centers the History/Saved illustration between the description
and lookup button at every phone width, preserving readable copy and art size.
Home's daily tips now rotate every three seconds, overriding the earlier manual-only
direction. Keep manual swipe/dots/keyboard and a pause control; pause on hover,
focus, touch, scrolling, background, hidden routes and accessibility motion settings.
Source details use a centered desktop window and a styled phone sheet, with a
fixed close action, scrollable explanation, a separate limits panel and website link.

The app retains sign-in, signup, forgot-password and neutral link-sent states.
The latest user references use Nunito headings, Quicksand body copy, a cream/forest
light theme and charcoal/bright-green dark theme. All forms and badge labels are
live Flutter widgets. Desktop login/signup have equal-width rounded cards centered
in the right section, narrowed by the requested 15%; neither the page nor desktop
card scrolls. Both hero headlines share one type scale; signup's first phrase is
one line. Artwork scales to available height and decorative cards retain a gap.
On phones and portrait iPads, artwork and card fill the viewport width. The entire
card moves as one piece over stationary artwork, with no nested scrolling inside
the card and no scrollbar. Swiping back down reveals the artwork. The keyboard
lifts the card and closing it restores its prior position. Enlarged text uses a
compact header with wrapping controls. Landscape iPad uses the desktop layout
when height allows; rotation preserves field controllers and focus.
The generated mascot, sprout and light/dark gardens are separate animated layers;
these are reference reconstructions, not exact extracted originals. Reduced motion,
background lifecycle and hidden routes stop decorative loops. Celebration follows
actual controller success. Artwork badges never describe product evidence.
Signup has one full-name field and no redundant email-option button. Profile-origin
login/signup show a back arrow; Welcome-origin screens do not. Firebase's supported
hosted action page owns reset validation, new-password entry and success, with the
fixed Unlabel sign-in return. See [current review](https://github.com/Vaibhavsh0120/Unlabel/blob/f5fee2c/docs/planning/FRONTEND_V0_9_0_REVIEW.md)
for rendered and test evidence, separate from native/device acceptance.
Google/email linking keeps one
UID/library. The photo editor has explicit crop/save and separate source choices;
optional gender never comes from name/photo inference. Sign-in methods use the
supplied two-provider card composition, last-method protection, explicit changes
and account deletion confirmation. Sign-in methods and Add a password open as
normal pages with a single app-bar title and back navigation, not modal windows.
Their content scrolls once within the page, with bounded desktop widths and
keyboard-safe password actions. Back navigation is disabled during mutations.
Notifications uses one compact reminder title/switch row with its time below.
The switch is also the unsubscribe control. Inbox entries use short rows, and
Inbox and refresh share one aligned header row; Mark all read and Clear all sit
together below it. Clearing uses an explicit confirmation.
Clearing removes only inbox messages, never reports or reminder preferences.
Unset/male uses the approved
male default, female uses its own new default. [Profile/storage contract](../docs/architecture/ACCOUNT_PROFILE.md).

Historical 9 October Insights references were implemented in frontend v0.7.0+11: one featured
daily article, three distinct illustrated cards, topic filters, full articles and
device-local saved insights. Desktop retains the sidebar/top bar and a saved/
quick-topic rail; phones place saved insights below the feed. Today's four picks
are shared with Home and refresh by local calendar date. Both Home carousels use
manual swipe, selectable dots and keyboard/screen-reader adjustment. The later
three-second Home rotation requirement above supersedes that manual-only behavior. Every article owns its artwork; no generic bowl repeats across facts.
All eight food preferences and twelve allergen reminders use different matching
symbols in their editors and selected summaries. Large text stacks the layout.
The [v0.7 review](https://github.com/Vaibhavsh0120/Unlabel/blob/f5fee2c/docs/planning/FRONTEND_V0_7_0_REVIEW.md) records local checks and
the independent publication gate. The reference composition takes precedence
over tool heuristics that would remove its requested topic filters. The existing
Flutter framework, forest/mint palette and control icons remain the contract.

The latest 8 October references define desktop Home and mobile/PC single-product
results. Published frontend v0.6.0+7 implements this direction; screenshot
comparison was reviewed at 390/1440/1728 px, and its READY deployment passed
54 hosted checks. Exact identities belong to the release reviews. Frontend
v0.6.1+8 is now published/READY with 55 hosted checks and refines the shorter-window sidebar and insight artwork, and rebuilds
separate Profile editors with eight food preferences, twelve allergen reminders,
selected counts/chips and pinned actions. The mobile pill follows hold or direct
horizontal drag, previews a destination and selects only on release.
Published/READY frontend v0.6.2+9 corrects Profile summaries: display saved selections only,
first two labels followed by `+N` for the remaining count. Empty selections have
no chips. Each heading/chip opens its separate complete editor; saved data is
never truncated. Retain the existing card, colors and responsive wrapping.
Frontend v0.6.3+10 replaces the opaque desktop insight banner with a fresh
transparent bowl-and-leaf composition. The art uses contain fit, complete
silhouettes and inner padding on the card's own light/dark surface. Keep live
copy in its separate slot; preserve compact phone art and enlarged-text stacking.
This supersedes the earlier manual-entry UI direction while preserving the
existing mobile Home / Scan / Compare / Saved order and Profile shortcut.

Desktop uses a 240 px sidebar with Home, Scan, Compare, Saved, History and Insights,
a search/Profile top bar, a wide pale mint scan banner, four shortcuts, insight
banner, actual recent scans or an illustrated empty state, and source footer.
Fresh desktop artwork leaves quiet space behind live headings/buttons. The sidebar
uses the newly supplied pale mint watercolor three-leaf branch and slender stem,
with the reference footer text; the older dark glossy bouquet is unsuitable there.

Single-product results preserve the supplied identity/image, mint summary,
findings, front claims, nutrition, ingredient insights, declarations and sources
hierarchy. Phone cards stack; desktop gives ingredients/sources a supporting
column. Reference scores, health labels and sample facts remain illustrative.
Use available-fact counts and qualified findings instead of inventing 85/100.
Real product images come from sourced descriptors or the current front photo;
the new result botanical decoration is never package evidence.

8 October steering: Profile, app loading and mobile/desktop Welcome use the four
new supplied references. Keep the existing four-tab navbar design/order and
Profile shortcut; only reduce its bottom gap and refine the held active indicator
so its green selection surface tracks the finger while tab icons stay in place.
Cancel returns to the active tab; motion preferences are respected. Do not copy the
five-tab screenshot navbar or add a redundant Profile settings button. The
botanical loading screen is app-only; the website has no branded loading screen.
Welcome uses live copy/actions and a generated package/leaf illustration, with
stacked phone and two-column desktop compositions. Profile uses the actual
guest/account identity, real counts and device-local preferences. See the
[next releases plan](../docs/roadmap.md).

The user's five supplied mobile references are the visual source of truth.
Use white/off-white surfaces, forest-green headings/actions, mint icon backgrounds,
rounded cards, generous spacing and restrained leaf shapes. Text and status must
remain readable in dark mode and at 2x text scaling. No fixed text-card heights.

The 7 October refinements override the original oversized artwork brief: keep
complete illustrations inside their reserved space, use a shorter 64 px normal
header, and compact proportional shortcut cards with vertically centered copy.
Cards may grow for enlarged text. The Home banner uses separate light/charcoal
botanical backgrounds beneath live copy; contain the package rather than crop it.
The bottom bar floats over scrolling content, has rounded corners and a shared
green selection indicator that can be held and slid, committing on release.
Today's Insight has a smaller heading gap and manually swiped label-reading
tips with distinct decorative artwork. That historical no-autoplay direction is
superseded by the current three-second rotation/pause requirement above; keyboard
and accessibility adjustment remain available. Navigation and
confirmed saves have supported-platform haptics. The later 7 October instruction
authorized docs, push and publication at that historical checkpoint. The later
8 October instruction authorizes pushing after completing review and docs.

Scan follows the supplied October desktop and mobile references. Desktop keeps
a large camera preview beside the mode selector and capture actions; phone and
portrait iPad stack the large preview above those controls and retain the app
navbar. Mobile Scan also retains the shared Unlabel home/search/Profile header
used by the other app screens; its Scan Label title remains task-specific.
The scanner's own header contains only that title, with no second back arrow,
settings action or instruction paragraph, leaving more height for the preview.
Barcode is the initial mode; the other modes are Front and Back. A
centered phone title, pale garden artwork and the shared forest/mint controls
preserve the selected visual direction. One continuous garden illustration sits
behind the preview, mode selector and capture controls, including the mascot;
the illustration is not repeated below the camera. Normal phone layouts fit a fixed
viewport; short windows and enlarged text permit content scrolling so every
action remains reachable. Opening Scan requests camera access;
the rear feed is preferred, audio is disabled, and leaving/backgrounding stops
the session. Captures remain in session memory. Missing camera or denied access
retains retry and gallery. Local v0.6 reads barcode/front/back captures
automatically, with optional backend transfer consent and conservative local
fallback; it removes the Enter package label route. Known barcode reports open
directly; a decoded unknown barcode opens the same Product info destination with
available live/source readings or a clear next photo action. Actual normalized
regions and barcode anchors are highlighted after capture, and the action becomes
View results when useful facts are ready. The captured image stays visible under
a moving scan line and a Reading label/barcode status while processing. Reduced
motion keeps the status and a stationary line; Stop reading cancels the run.
Preview uses a centered aspect-preserving crop; captures use that same visible
region. Capture review contains the resulting photo without stretching it.
Machine output remains explicitly unverified; compatible back-label facts use
the separately documented automatic contribution policy with no per-record
confirmation dialog. There is no mandatory typing. v0.4.0 starts preview without awaiting
interrupted Android gallery recovery and protects newer actions from late photos.
Product search replaces the header with a long input and updates actual results
while typing. Product names and images open sourced reports. Reports/comparison
follow reference card hierarchy without inventing scores or health verdicts.
v0.4.0 keeps original source/table choices in the paired comparison cards and
explains amounts, unknowns and original references separately. Matched ingredient
details retain bilingual functions, reviewed URLs/dates and limited coverage.

Preserve Flutter 3.47.4 and its real Material 3 components: Scaffold, Navigator,
Card, FilledButton, TextFormField, DropdownButtonFormField, CheckboxListTile,
NavigationBar, dialogs and SnackBar. Keep labeled keyboard/focus semantics.
Use bundled Solar linear SVG feature icons, obtained through Better Design;
Material's built-in control icons remain native control affordances. No icon CDN.

Better Design project `3f652ccd-b56e-4b8d-b691-ca62cacd3a51` was consulted for
reference reading, forms, search, accessibility and review. Its generated React
registry/blue palette do not match this Flutter workspace or the user's green
references. Installing that React registry would change the chosen framework.
Use the Flutter theme as the implementation contract and the user's palette as
precedence. This is an explicit framework adaptation, not a React installation.

Primary Home action is Start Scan. Photographing and reading an unknown package
is a dedicated task; mandatory corrected-label entry has been removed.
Saved/history are secondary navigation, showing real local records or useful
empty states. Never seed convincing fake products, scores, claims or users.
Historical facts keep dates/source and must not become current package proof.
Missing allergen information cannot indicate safety. Every action must work.

Review: source rules and text comprehension through Better Design, Flutter
overflow/text/semantics tests, and rendered web views at 390/1440/1728 in light
and dark modes. Flutter canvas has no DOM card geometry: record that limitation
if DOM inspection can measure only the host surface; do not invent measurements.

Scanner illustration provenance: `frontend/assets/artwork/scanner-garden-v1.png`
is a generated 1536×1024 transparent garden/mascot border, made with the built-in
image generation tool for the user's supplied scanner references. It is decorative
Unlabel artwork and provides no product, nutrition or health evidence. Its SHA-256
is `6b04b3a060bec25551f001fecf40e94628211673889c4c5188cd2f526f220f58`.
Live headings, mode labels, camera framing and controls remain Flutter widgets;
no labels or interactive controls are baked into the artwork.
# 5 November 2026 visual maintenance

The latest user direction adds a modern glass treatment in both themes and
supersedes the earlier Nunito/Quicksand UI pairing: use **Manrope for headings**
and **Inter for body text, forms and navigation**. The startup's existing serif
wordmark remains distinct. Both variable fonts are bundled locally with SIL OFL
notices, source URLs and SHA-256 provenance in
`frontend/assets/brand/fonts/ui-font-source.json`; no runtime font service is used.

Use forest/mint accents, neutral teal-black text, quiet green-gray surfaces and
consistent 16/24px side gutters. Page top padding is 20/28px, with 16/32px compact/
regular section separation. Shared section cards, desktop search and navigation
use restrained layered gradients and fine borders. Only the small floating phone
navigation blurs its backdrop; scrolling cards and camera frames avoid repeated
blur work. High-contrast mode replaces translucent surfaces with opaque ones and
disables the navigation blur. Preserve readable evidence, source and error colors,
48px controls, existing navigation and the stationary desktop shell.

Historical reference notes elsewhere in this document retain their original context.


# 14 November 2026 readability and notification release

Use the 0.12.0 review for current evidence. Body text is 16–17px with medium
weight, supporting text is 14px, and navigation labels are 13px. Dark surfaces
are neutral charcoal. Profile email owns a selectable full-width row; sync sits
in Settings, and two compact real library statistics replace the unrecorded
comparison total. Larger text stacks cards and provider actions. Navigation
moves 12px into the upper home-indicator inset, retaining control clearance.
The original PNG masters remain in frontend/design_sources/artwork/auth.
The runtime assets use the sizing described below. Runtime and source hashes
and the wordmark font derivation are in frontend/design_sources/runtime-assets.json.

# 21 November 2026 shell repair

Search and all Product info variants use the existing application shell. Keep
the desktop sidebar and Home/Scan/Compare/Saved mobile navigation available.
Remove the separate horizontal results navigation. Search replaces the content
header with its input; choosing a shell destination closes search. Product info
routes have zero desktop transition duration. Use validated source images in
both search lists and details, with an HTML-image fallback for web CORS limits.


## Approved Label Studio product results

The user approved concept B on 22 November 2026: forest identity band with a
neutral product-image inset, Save/Compare actions, sticky Overview/Nutrition/
Ingredients/Claims/Sources navigation, four nutrient tiles and a responsive
bento layout. Desktop retains the stationary shell; phone stacks the same facts
above Home/Scan/Compare/Saved navigation. Large text may stack actions and cards.
The calmer editorial concept A was considered; B was selected for direct section
navigation and denser grouping. Existing source uncertainty, conflicting tables,
allergen declarations, sugar basis and glossary evidence remain accessible.
Typed section markers drive navigation independently of wording. Section tabs
scroll within one result page; no whole-shell transition or hidden replacement
of source facts is introduced. The concept's illustrative product, scores and
claim labels never become runtime facts. Unknown stays unknown, and the sugar
illustration uses the actual original basis and approximately 4 g per cube.

## Compare and product cards

The December layout keeps the barcode and copy control on their own line.
Save and Compare share a row on regular phones and stack on narrow phones or
with enlarged text. Reserve space for the pack image. Omit repeated brand and
variant text. Section links leave room for the pinned tabs above the heading.

Use up to four known amounts in the snapshot, starting with energy, protein,
total sugars and fat. A shorter row fills the available width. Show a shared
basis once when all displayed values match. Otherwise keep each basis with
its value. Call out conflicts above the snapshot and keep all reported rows,
including unknowns, in the evidence disclosure. A historical report may link
to a separate dated listing for the same barcode. Never merge their values.

Search and Compare put listings with both nutrition and ingredients first
within each page, retaining source order within each coverage group. The bulk
catalogue receives the literal search. The listing index also recognizes
common spellings such as Maggie and busicuts, and suggests cola for cold drinks.

Compare starts with a forest banner and the decorative generated illustration
`assets/artwork/compare-packets.webp`. Hide the illustration at large text sizes
and replace the banner with compact controls after selection. Keep A and B
visible in text alongside the green and blue accents. Paired cards have a 12 px
gap, aligned footers and room for wrapping names. Stack them when the available
width falls below 280 px or 16 px text scales above 22 px. Keep each amount
labelled when nutrient rows stack. See [comparison rules](../docs/architecture/SOURCED_COMPARISON.md#choosing-products-in-flutter).

Home recent scans, Saved and History offer Compare on the product card.
Saved and History offer a local filter for lists of three or more reports.
Use two columns when
at least 800 px are available and 16 px text scales to 19 px or less. Otherwise
use a single list. Keep the date and actions separate from the tappable identity.

In Compare, offer Search by name and Scan barcode in either slot. Keep
manual codes in the text field. Cancelling the scanner restores the query.
A confirmed scan updates only that slot and never adds to the history.
Let paired cards share rows for their headers, identities, sources, selectors,
details and actions. Each row follows its taller cell as text wraps or details
expand. At large text sizes or below 280 px of usable width, stack the cards.

## Product photos and artwork motion

Give packaging the full available width of a compact Compare card up to 248 px.
Wider cards reserve up to 210 px. Use contain fitting for the entire pack and
open the original sourced photo in a dismissible zoom viewer. The session
photo of a local scan stays on the device. Clip the actual photo bounds.
Keep the space around wide and tall images transparent. Place the zoom
control on the photo edge.

Lead with the graphic for the selected source. Put pack controls underneath.
The sugar display uses the 4 g approximation on the original basis. Draw
individual cubes plus a proportional final cube. Missing values, bounds,
added sugars alone and unconfirmed OCR never produce a cube count. Show the
number beyond 50 as a remainder. Reduce motion skips the reveal.

Welcome, Home, Compare, library empty states and compact insight
art use local perspective-projected leaves and highlights. The welcome beam
tracks the printed barcode. Keep titles, input controls and navigation still.
Motion settles within 4.2 seconds and can replay on pointer entry or a tap on
interactive artwork. Respect reduced motion, accessible navigation, background
state, scrolling and visibility. Home artwork settles before the next tip.

### Compact welcome and app header

Short landscape phones place the wordmark and package beside the headline and
actions. Portrait phones reserve space for both actions by sizing the hero
against available height. Keep the page scrollable for enlarged text. On the
narrowest app bars, keep the entire wordmark and omit the tagline so search,
notifications and Profile stay reachable.

## Tablet layouts and barcode selection in 1.3

Use the full Flutter window to choose the navigation and page layout. Portrait
iPads keep the phone navigation, vertical scanner, stacked welcome screen and
single auth sheet. Landscape tablets at least 960 logical pixels wide and 520
high use the desktop sidebar and two-column layouts. Desktop windows at 1200
or wider keep the desktop shell. Enlarged text can switch back to one column.
Measure remaining space inside panels before placing controls side by side.
Keep the selected tab when rotating, including a comparison in progress.

Follow the selected barcode in the visible, cropped camera preview. Keep the
preview clear of text and digits. Expose the digits in the accessible Search
hint and fill the button for 2.5 seconds. Repeated live reads of
the same code keep the selection active. A different code, lost selection,
backgrounding or leaving the screen cancels the hold. Tapping Search confirms
immediately. A still image needs a tap. Clear the capture when the report
closes and restore the camera. Check camera orientation, focus and mirroring
with an actual device before claiming physical acceptance.

A historical report can show a separately labelled website table if it has
no nutrition rows. Compare can use that listing for an empty table when a
single exact pack matches and there are no conflicting fields. Keep the saved
report unchanged. Never calculate differences from incompatible bases.

## Reading a product report

Place nutrition, ingredients and evidence in that reading order. Keep one
scroll surface and pinned section links. On wide layouts, place each block
under the shortest column. On small screens and at enlarged text sizes,
let labels and values wrap. Keep long original ingredient declarations behind
a disclosure when a compact summary is available. Explain only matched
functions in the [reviewed glossary](../data/knowledge/provenance/glossary-v2.md).
Keep allergen information visible independently of the guide.

Chart one table at a time. Use one labelled gram scale, tabular numerals,
a neutral colour for nutrients without a band, and words alongside colour.
Do not graph bounds or missing values. Avoid motion when the device requests
reduced animation. The levels use the per-100 g food and per-100 ml drink
concentrations in tables 2 and 3 of the
[UK front-of-pack guide](https://assets.publishing.service.gov.uk/media/5a80cd03ed915d74e33fc7c5/FoP_Nutrition_labelling_UK_guidance.pdf#page=19).
This is a concentration comparison only. No portion override, dietary
target, overall rating or Indian compliance verdict is applied. For sodium,
[the salt equivalent](https://www.leedsth.nhs.uk/patients/resources/salt-high-blood-pressure-stroke-and-heart-conditions/)
is sodium in grams multiplied by 2.5. Retain the original sodium value.

## Fast sign-in on web and mobile

Preserve the transparent bounds of each layer so the eyes, sprout and body
align. The runtime character is 896 px wide, the sprout 320 px and each
garden 1,248 px. The two themes share the first two assets. Keep one scene
below 220 KiB. Use `python scripts/release/optimize_ui_assets.py --check`
to verify hashes and sizes. Regeneration uses cwebp 1.6.0 with quality 90
and lossless alpha alongside the existing font tooling.

Give the current page's illustration priority. On Welcome, warm the character
after the packet. Guest Profile starts after its first frame. Direct sign-in
starts with the character. Skip pending downloads when the route changes.
Never wait for decorative art before showing form controls. On phones, lift
the form once per keyboard opening and pause the covered scene. Check the
focused field after height changes settle, then restore the old scroll offset
when the keyboard closes. Preserve reduced motion.
