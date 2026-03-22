# HTML Email Template

This repository contains a small R-based scaffold for generating HTML emails with:

- light and dark mode palette support
- level 1 to level 3 headers
- styled content blocks with bullet lists
- centralized font selection with defaults
- ggplot2 plot embedding
- email-safe table rendering for data frames, `DT::datatable()` objects, and `gt` tables

The project is intentionally minimal. It does not depend on a package skeleton, and it keeps all reusable logic in a single file: [R/email_template.R](/home/zhenya/local-repos/html-email/R/email_template.R).

## Why This Structure

Email HTML is not the same as browser HTML.

- Many email clients only support a subset of CSS.
- JavaScript does not run in email clients, which means `DT` widgets cannot stay interactive.
- Dark mode behavior varies by client, so the template uses explicit light colors plus `prefers-color-scheme` overrides for clients that support them.
- Web fonts have inconsistent support, so the font API is built around CSS font stacks with sensible fallbacks.

The code is designed around those constraints. The goal is not maximum novelty; the goal is a reusable email layout with the parts you asked to control from R.

## Repository Layout

- [R/email_template.R](/home/zhenya/local-repos/html-email/R/email_template.R): all theme, layout, plot, and table helpers
- [example.R](/home/zhenya/local-repos/html-email/example.R): runnable example that generates a demo email
- [scripts/emayili_dryrun.R](/home/zhenya/local-repos/html-email/scripts/emayili_dryrun.R): builds an `emayili` message from a rendered HTML file and writes a local `.eml` dry run
- [output/demo-email.html](/home/zhenya/local-repos/html-email/output/demo-email.html): generated example output after running the example script

## Prerequisites

Currently available in this environment:

- `htmltools`
- `ggplot2`
- `DT`
- `rmarkdown`
- `base64enc`

Optional:

- `gt`: only needed if you want to pass `gt` tables directly to `email_table()`
- `emayili`: needed only if you want to build or send the dry-run `.eml` message with [scripts/emayili_dryrun.R](/home/zhenya/local-repos/html-email/scripts/emayili_dryrun.R)

If `gt` is not installed and you pass a `gt_tbl` object, the code will stop with a clear error.

## Quick Start

Run the example:

```bash
Rscript example.R
```

That writes the demo file here:

- [output/demo-email.html](/home/zhenya/local-repos/html-email/output/demo-email.html)

Build an `emayili` dry-run message from that HTML:

```bash
Rscript scripts/emayili_dryrun.R
```

That writes a local MIME message here:

- `output/emayili-dryrun.eml`

## Core API

The main workflow is:

1. Create a palette with `email_palette()`
2. Create font stacks with `email_fonts()`
3. Combine them in `email_theme()`
4. Build content with helper functions
5. Compose the full email with `compose_email()`
6. Save it with `save_email_html()`

Minimal example:

```r
source("R/email_template.R")

theme <- email_theme(
  palette = email_palette(),
  fonts = email_fonts()
)

email <- compose_email(
  email_heading("Hello", level = 1),
  email_text("This is a reusable email template."),
  title = "Simple Email",
  preview = "Preview text shown by many email clients.",
  theme = theme
)

save_email_html(email, "output/simple-email.html")
```

## Theme Controls

Theme configuration is centralized in `email_theme()`.

```r
theme <- email_theme(
  palette = email_palette(
    light = list(...),
    dark = list(...)
  ),
  fonts = email_fonts(
    body = "...",
    headings = "...",
    monospace = "..."
  ),
  content_width = 680
)
```

### Palette Slots

Both the light and dark palettes must define the same named slots. You can override any subset; missing values are filled from defaults.

Available slots:

- `body_bg`: full email background outside the card
- `surface`: main card background
- `surface_alt`: alternate panel or header background
- `text`: primary text color
- `muted`: secondary text color
- `border`: dividers, card borders, table borders
- `accent`: left border on formatted blocks and any accent-driven treatments
- `accent_text`: reserved contrast color for accent areas
- `link`: link color

Example:

```r
palette <- email_palette(
  light = list(
    body_bg = "#f5f2eb",
    surface = "#fffdf8",
    accent = "#a84f33"
  ),
  dark = list(
    body_bg = "#121416",
    surface = "#1d2125",
    accent = "#f0a07d"
  )
)
```

### How Dark Mode Works

The template uses three mechanisms:

1. Light-mode colors are emitted as the baseline
2. A `prefers-color-scheme: dark` media query overrides those values for supporting clients
3. An `html[data-ogsc]` override block is included for Outlook-family dark mode behaviors that rely on that attribute

Important caveat:

- Some email clients auto-invert colors aggressively.
- Some clients ignore parts of the CSS in the `<head>`.
- Some clients support dark mode but not every selector in the same way.

This template gives you a solid base, but email-client dark mode is never perfectly uniform.

### Font Controls

Use `email_fonts()` to change typography.

Arguments:

- `body`: default stack for paragraphs, lists, and tables
- `headings`: stack for headers; defaults to `body`
- `monospace`: stack for code-like text or future extensions

Example:

```r
fonts <- email_fonts(
  body = "\"Aptos\", \"Segoe UI\", Arial, sans-serif",
  headings = "\"Georgia\", \"Times New Roman\", serif",
  monospace = "\"SFMono-Regular\", Consolas, monospace"
)
```

Guidance:

- Prefer font stacks, not single fonts.
- Web fonts are possible in some email clients, but not reliably enough to make them the primary mechanism here.
- If your brand depends on a custom font, make the second and third fallback choices deliberate.

### Using Custom `.ttf` Fonts

The current `email_fonts()` API does not embed `.ttf` files by itself. It only sets CSS `font-family` values, so custom font loading has to be added through CSS.

The general pattern is:

1. Define an `@font-face` rule
2. Give that font a family name such as `"Brand Sans"`
3. Use that family name in `email_fonts()`

Example:

```css
@font-face {
  font-family: "Brand Sans";
  src: url("https://your-cdn.example.com/fonts/BrandSans-Regular.ttf") format("truetype");
  font-weight: 400;
  font-style: normal;
}
```

Then use it in R:

```r
fonts <- email_fonts(
  body = "\"Brand Sans\", Arial, sans-serif",
  headings = "\"Brand Sans\", Georgia, serif"
)
```

If you want to load a local `.ttf` file into a standalone HTML preview, you can also base64-encode it and build a data-URI `@font-face` block before the main CSS is emitted.

Example:

```r
font_data <- base64enc::base64encode("fonts/BrandSans-Regular.ttf")

font_css <- paste0(
  "@font-face{",
  "font-family:'Brand Sans';",
  "src:url(data:font/ttf;base64,", font_data, ") format('truetype');",
  "font-weight:400;",
  "font-style:normal;",
  "}"
)
```

Important caveats for email delivery:

- Many email clients ignore `@font-face`
- Outlook support is especially unreliable
- Gmail support is limited or inconsistent
- You should always keep strong fallback fonts in the stack

Practical guidance:

- For local browser preview, embedded `.ttf` fonts are reasonable
- For real email delivery, treat custom fonts as an optional enhancement, not a guaranteed rendering path

If custom font loading becomes a common requirement, a reasonable next extension would be a dedicated helper such as `email_webfonts()` that injects font-face CSS alongside the existing theme object.

### Layout Width

`content_width` controls the max width of the central email card in pixels.

```r
theme <- email_theme(content_width = 680)
```

Use cases:

- `600` to `640`: conservative and traditional email width
- `660` to `720`: acceptable for data-heavy emails with wider tables or plots

## Content Helpers

The content helpers are intended to keep email composition consistent. Each helper returns HTML tags that can be passed directly to `compose_email()`.

### `email_heading(text, level = 1L)`

Creates a header at level 1, 2, or 3.

```r
email_heading("Top-level summary", level = 1)
email_heading("Section heading", level = 2)
email_heading("Sub-section heading", level = 3)
```

Behavior:

- Level 1: large hero heading
- Level 2: section heading
- Level 3: sub-section heading

### `email_text(..., muted = FALSE)`

Creates a paragraph.

```r
email_text("Primary paragraph text.")
email_text("Secondary context.", muted = TRUE)
```

Use `muted = TRUE` for explanatory or lower-priority copy.

### `email_link(text, href)`

Creates a link with the theme link color.

```r
email_text(
  htmltools::tagList(
    "Read more in the ",
    email_link("report", "https://example.com")
  )
)
```

### `email_bullets(items)`

Creates a themed unordered list.

```r
email_bullets(c("Item one", "Item two", "Item three"))
```

You normally do not need to call this directly if you are already using `email_block()`.

### `email_block(title = NULL, body = NULL, bullets = NULL)`

Creates a styled panel with optional title, free-form body content, and bullet list.

```r
email_block(
  title = "Release highlights",
  body = email_text("A compact summary."),
  bullets = c(
    "Improved chart rendering",
    "Centralized palette control",
    "Static email-safe tables"
  )
)
```

Typical uses:

- release highlights
- KPI callouts
- caveats and disclaimers
- action lists

### `email_divider()`

Creates a horizontal divider line.

```r
email_divider()
```

Use it sparingly. Overusing dividers makes reporting emails feel fragmented.

## Plot Embedding

Use `email_plot()` for plots.

```r
email_plot(
  plot,
  alt = "Scatter plot showing revenue versus retention.",
  caption = "Weekly trend through the current quarter."
)
```

Arguments:

- `plot`: a `ggplot` object, or a path to an existing PNG file
- `alt`: alt text for accessibility and image blocking scenarios
- `width`: image width in pixels before encoding
- `height`: image height in pixels before encoding
- `dpi`: resolution for `ggsave()`
- `background`: background color passed to `ggsave()`
- `caption`: optional caption below the image

### How Plot Rendering Works

For `ggplot` objects:

1. The plot is rendered to a temporary PNG with `ggplot2::ggsave()`
2. The PNG is converted to a base64 data URI
3. The image is embedded directly into the HTML

Pros:

- standalone output file
- easy preview in a browser
- no external asset management for local inspection

Tradeoff:

- Some email clients are strict about data-URI images.
- For production sending at scale, hosted images or CID attachments can be more reliable.

If you eventually send these emails via SMTP, you may want a second rendering path that rewrites images to hosted URLs or MIME attachments.

## Table Rendering

Use `email_table()` for tabular content.

Supported inputs:

- `data.frame`
- `matrix`
- `DT::datatable()` object
- `gt` table object (`gt_tbl`) if the `gt` package is installed

### Data Frame Example

```r
email_table(
  head(mtcars),
  caption = "Static table from a data frame."
)
```

### DT Example

```r
dt_tbl <- DT::datatable(head(mtcars), options = list(dom = "t"))

email_table(
  dt_tbl,
  caption = "DT input rendered as a static HTML table."
)
```

Important:

- `DT` is an htmlwidget.
- Email clients do not execute the JavaScript required for widget behavior.
- This helper extracts the widget’s data and renders a plain static table instead.

So:

- sorting is not interactive
- pagination is not interactive
- filtering is not interactive
- JavaScript formatting is not preserved automatically

If your `DT` object depends on advanced JS callbacks or client-side formatting, you need to reproduce the intended final display in R before passing it into the email.

### gt Example

```r
library(gt)

gt_tbl <- head(mtcars) |>
  gt::gt()

email_table(
  gt_tbl,
  caption = "gt table embedded as HTML."
)
```

Notes for `gt`:

- `gt` support is optional because the package is not installed in this environment by default
- the helper uses `gt::as_raw_html()`
- email-client support still depends on the exact HTML and CSS that `gt` emits

Practical recommendation:

- If you need maximum reliability across email clients, a plain static table is the safest choice
- If you need richer styling and your recipient environment is controlled, `gt` is worth trying

## Full Example Walkthrough

The example file is [example.R](/home/zhenya/local-repos/html-email/example.R). It demonstrates:

- custom light and dark palettes
- custom heading and body fonts
- level 1, 2, and 3 headings
- formatted block with bullets
- ggplot2 chart embedding
- `DT::datatable()` input rendered as a static email-safe table
- preview text configuration

Run it with:

```bash
Rscript example.R
```

Then open:

- [output/demo-email.html](/home/zhenya/local-repos/html-email/output/demo-email.html)

## Function Reference

### `email_palette(light = list(), dark = list())`

Purpose:

- defines theme colors for light and dark mode

Returns:

- an `email_palette` object

Validation:

- missing named slots are filled from defaults
- any required slot still missing triggers an error

### `email_fonts(body, headings = body, monospace = ...)`

Purpose:

- defines font stacks

Returns:

- an `email_fonts` object

### `email_theme(palette = email_palette(), fonts = email_fonts(), content_width = 640L)`

Purpose:

- combines palette, fonts, and layout width into a single reusable theme

Returns:

- an `email_theme` object

### `compose_email(..., title = "Email template", preview = NULL, theme = email_theme())`

Purpose:

- wraps content blocks into the full HTML email shell

Arguments:

- `...`: content helpers and any raw `htmltools` tags
- `title`: `<title>` element for the HTML document
- `preview`: hidden preview/preheader text used by many email clients
- `theme`: output from `email_theme()`

### `save_email_html(email, file)`

Purpose:

- writes the composed email to disk

Behavior:

- creates the output directory if needed
- returns the normalized output path invisibly

## Extending the Template

This scaffold is deliberately easy to extend. The main extension points are:

- add new palette slots in [R/email_template.R](/home/zhenya/local-repos/html-email/R/email_template.R)
- add new helper functions for new content patterns
- expand `email_css()` if you want more component classes
- replace `email_plot()` image handling if you need CID or hosted-image workflows
- replace `email_table()` output rules if you want specialized numeric formatting

### Adding a New Palette Slot

If you want a dedicated slot for, say, success messages:

1. Add `success` to `default_light_palette()`
2. Add `success` to `default_dark_palette()`
3. Use it inside `email_css()`
4. Reference it from a new helper such as `email_success_block()`

### Adding a New Block Variant

Current blocks are generic and accent-driven. If you want variants like info, warning, or success:

1. Add corresponding palette slots
2. Add CSS classes such as `.email-panel--warning`
3. Extend `email_block()` with a `variant` argument

That is a better design than hardcoding one-off colors into individual emails.

### Changing Numeric Formatting

Static table formatting currently uses base `format()`.

If you need:

- fixed decimal places
- percentages
- currency
- date localization

then update `format_table_value()` in [R/email_template.R](/home/zhenya/local-repos/html-email/R/email_template.R).

## Known Constraints

These constraints are structural, not accidental.

### 1. `DT` Cannot Be Interactive in Email

This is not a bug in the code. Email clients do not execute the JavaScript required by `DT`.

### 2. Dark Mode Is Client-Dependent

Even correct CSS can be altered by Gmail, Outlook, Apple Mail, or mobile clients in different ways.

### 3. Embedded Base64 Images Are Convenient but Not Universally Ideal

They are useful for standalone previews. They are not always the best production-delivery choice.

### 4. Web Font Support Is Uneven

Always choose good fallback fonts.

### 5. Complex HTML From Third-Party Packages May Need Simplification

This is especially true for table output that assumes a browser-grade CSS engine.

## Recommended Usage Pattern

For maintainable reporting emails:

1. Keep one theme definition per brand or report family
2. Write small helper functions that prepare your metrics and tables before composition
3. Convert interactive tables to deterministic static displays before email rendering
4. Keep plots high-contrast and readable when images are scaled down
5. Always provide `alt` text and useful preview text

## Next Reasonable Extensions

If you want to push this further, the next good additions are:

- branded header and footer helpers
- button helper with bulletproof email markup
- variant blocks for success, warning, and neutral states
- CID or hosted-image support for production delivery
- locale-aware numeric and date formatting
- mobile-specific spacing adjustments

## Current Output Reference

After running the example, the generated file is:

- [output/demo-email.html](/home/zhenya/local-repos/html-email/output/demo-email.html)

If that file does not exist yet, run:

```bash
Rscript example.R
```
