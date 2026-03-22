# Core helpers for generating a themeable HTML email from R.

`%||%` <- function(x, y) {
  if (is.null(x)) {
    y
  } else {
    x
  }
}

default_light_palette <- function() {
  list(
    body_bg = "#f3efe8",
    surface = "#fffdf9",
    surface_alt = "#f7f1e7",
    text = "#1d232b",
    muted = "#5a6775",
    border = "#d7cfc3",
    accent = "#b55d3d",
    accent_text = "#fffaf5",
    link = "#8b3f24"
  )
}

default_dark_palette <- function() {
  list(
    body_bg = "#161718",
    surface = "#232526",
    surface_alt = "#2c2f30",
    text = "#f3efe8",
    muted = "#c8c1b7",
    border = "#43484d",
    accent = "#f0a17f",
    accent_text = "#1f120c",
    link = "#ffbf9f"
  )
}

validate_palette <- function(x, palette_name) {
  required_names <- names(default_light_palette())
  missing_names <- setdiff(required_names, names(x))

  if (length(missing_names) > 0) {
    stop(
      sprintf(
        "%s palette is missing: %s",
        palette_name,
        paste(missing_names, collapse = ", ")
      ),
      call. = FALSE
    )
  }

  invisible(x)
}

email_palette <- function(light = list(), dark = list()) {
  light_values <- utils::modifyList(default_light_palette(), light)
  dark_values <- utils::modifyList(default_dark_palette(), dark)

  validate_palette(light_values, "Light")
  validate_palette(dark_values, "Dark")

  structure(
    list(light = light_values, dark = dark_values),
    class = "email_palette"
  )
}

email_fonts <- function(
    body = "\"Segoe UI\", \"Helvetica Neue\", Arial, sans-serif",
    headings = body,
    monospace = "\"SFMono-Regular\", Consolas, \"Liberation Mono\", Menlo, monospace") {
  structure(
    list(body = body, headings = headings, monospace = monospace),
    class = "email_fonts"
  )
}

email_theme <- function(
    palette = email_palette(),
    fonts = email_fonts(),
    content_width = 640L) {
  if (!inherits(palette, "email_palette")) {
    stop("`palette` must come from `email_palette()`.", call. = FALSE)
  }

  if (!inherits(fonts, "email_fonts")) {
    stop("`fonts` must come from `email_fonts()`.", call. = FALSE)
  }

  if (!is.numeric(content_width) || length(content_width) != 1L || content_width < 320) {
    stop("`content_width` must be a single number >= 320.", call. = FALSE)
  }

  structure(
    list(
      palette = palette,
      fonts = fonts,
      content_width = as.integer(content_width)
    ),
    class = "email_theme"
  )
}

css_declarations <- function(rules) {
  paste(
    sprintf("%s:%s;", names(rules), unlist(rules, use.names = FALSE)),
    collapse = ""
  )
}

css_rule <- function(selector, rules) {
  sprintf("%s{%s}", selector, css_declarations(rules))
}

prefix_selector <- function(selector, prefix) {
  selector_parts <- strsplit(selector, ",", fixed = TRUE)[[1]]
  paste(
    trimws(paste(prefix, trimws(selector_parts))),
    collapse = ", "
  )
}

email_css <- function(theme) {
  light <- theme$palette$light
  dark <- theme$palette$dark
  fonts <- theme$fonts

  base_rules <- c(
    css_rule(
      "html, body",
      list(
        margin = "0",
        padding = "0",
        width = "100% !important",
        background = light$body_bg
      )
    ),
    css_rule(
      "body, table, td, p, a",
      list(
        "-webkit-text-size-adjust" = "100%",
        "-ms-text-size-adjust" = "100%"
      )
    ),
    css_rule(
      "table",
      list(
        "border-collapse" = "collapse",
        "border-spacing" = "0"
      )
    ),
    css_rule(
      "img",
      list(
        border = "0",
        display = "block",
        outline = "none",
        "text-decoration" = "none",
        "-ms-interpolation-mode" = "bicubic"
      )
    ),
    css_rule(
      "body",
      list(
        margin = "0",
        padding = "0",
        background = light$body_bg,
        color = light$text,
        "font-family" = fonts$body
      )
    ),
    css_rule(
      ".email-body",
      list(
        background = light$body_bg,
        color = light$text
      )
    ),
    css_rule(
      ".email-preheader",
      list(
        display = "none !important",
        visibility = "hidden",
        opacity = "0",
        color = "transparent",
        height = "0",
        width = "0",
        overflow = "hidden",
        "mso-hide" = "all"
      )
    ),
    css_rule(
      ".email-content > * + *",
      list(
        "margin-top" = "20px"
      )
    ),
    css_rule(
      ".email-h1, .email-h2, .email-h3",
      list(
        margin = "0",
        color = light$text,
        "font-family" = fonts$headings,
        "font-weight" = "700",
        "letter-spacing" = "-0.02em"
      )
    ),
    css_rule(
      ".email-h1",
      list(
        "font-size" = "32px",
        "line-height" = "1.15"
      )
    ),
    css_rule(
      ".email-h2",
      list(
        "font-size" = "24px",
        "line-height" = "1.25"
      )
    ),
    css_rule(
      ".email-h3",
      list(
        "font-size" = "18px",
        "line-height" = "1.35"
      )
    ),
    css_rule(
      ".email-p",
      list(
        margin = "0",
        color = light$text,
        "font-size" = "16px",
        "line-height" = "1.7"
      )
    ),
    css_rule(
      ".email-p--muted",
      list(
        color = light$muted
      )
    ),
    css_rule(
      ".email-link",
      list(
        color = light$link,
        "text-decoration" = "underline"
      )
    ),
    css_rule(
      ".email-panel",
      list(
        padding = "20px 22px",
        background = light$surface_alt,
        border = sprintf("1px solid %s", light$border),
        "border-left" = sprintf("4px solid %s", light$accent),
        "border-radius" = "18px"
      )
    ),
    css_rule(
      ".email-panel__title",
      list(
        margin = "0 0 10px 0",
        color = light$text,
        "font-family" = fonts$headings,
        "font-size" = "16px",
        "font-weight" = "700"
      )
    ),
    css_rule(
      ".email-bullets",
      list(
        margin = "12px 0 0 22px",
        padding = "0",
        color = light$text
      )
    ),
    css_rule(
      ".email-bullets li",
      list(
        margin = "0 0 10px 0",
        "line-height" = "1.6"
      )
    ),
    css_rule(
      ".email-divider",
      list(
        margin = "4px 0",
        border = "0",
        height = "1px",
        background = light$border
      )
    ),
    css_rule(
      ".email-plot img",
      list(
        width = "100%",
        height = "auto",
        "border-radius" = "16px"
      )
    ),
    css_rule(
      ".email-caption",
      list(
        margin = "0 0 10px 0",
        color = light$muted,
        "font-size" = "13px",
        "line-height" = "1.5"
      )
    ),
    css_rule(
      ".email-table-wrap",
      list(
        overflow = "hidden",
        background = light$surface,
        border = sprintf("1px solid %s", light$border),
        "border-radius" = "16px"
      )
    ),
    css_rule(
      ".email-table",
      list(
        width = "100%",
        background = light$surface,
        color = light$text
      )
    ),
    css_rule(
      ".email-table th",
      list(
        padding = "12px 14px",
        background = light$surface_alt,
        color = light$text,
        "font-size" = "14px",
        "font-weight" = "700",
        "line-height" = "1.4",
        "text-align" = "left",
        "border-bottom" = sprintf("1px solid %s", light$border)
      )
    ),
    css_rule(
      ".email-table td",
      list(
        padding = "12px 14px",
        color = light$text,
        "font-size" = "14px",
        "line-height" = "1.5",
        "vertical-align" = "top",
        "border-bottom" = sprintf("1px solid %s", light$border)
      )
    ),
    css_rule(
      ".email-table tbody tr:last-child td",
      list(
        "border-bottom" = "0"
      )
    ),
    css_rule(
      ".email-code",
      list(
        "font-family" = fonts$monospace
      )
    )
  )

  dark_rules <- list(
    list(
      selector = "body, .email-body, .email-shell__cell",
      rules = list(
        background = sprintf("%s !important", dark$body_bg),
        color = sprintf("%s !important", dark$text)
      )
    ),
    list(
      selector = ".email-card",
      rules = list(
        background = sprintf("%s !important", dark$surface),
        border = sprintf("1px solid %s !important", dark$border)
      )
    ),
    list(
      selector = ".email-h1, .email-h2, .email-h3, .email-p, .email-panel__title, .email-table th, .email-table td",
      rules = list(
        color = sprintf("%s !important", dark$text)
      )
    ),
    list(
      selector = ".email-p--muted, .email-caption",
      rules = list(
        color = sprintf("%s !important", dark$muted)
      )
    ),
    list(
      selector = ".email-link",
      rules = list(
        color = sprintf("%s !important", dark$link)
      )
    ),
    list(
      selector = ".email-panel",
      rules = list(
        background = sprintf("%s !important", dark$surface_alt),
        border = sprintf("1px solid %s !important", dark$border),
        "border-left" = sprintf("4px solid %s !important", dark$accent)
      )
    ),
    list(
      selector = ".email-divider",
      rules = list(
        background = sprintf("%s !important", dark$border)
      )
    ),
    list(
      selector = ".email-table-wrap, .email-table",
      rules = list(
        background = sprintf("%s !important", dark$surface),
        border = sprintf("1px solid %s !important", dark$border)
      )
    ),
    list(
      selector = ".email-table th",
      rules = list(
        background = sprintf("%s !important", dark$surface_alt),
        "border-bottom" = sprintf("1px solid %s !important", dark$border)
      )
    ),
    list(
      selector = ".email-table td",
      rules = list(
        "border-bottom" = sprintf("1px solid %s !important", dark$border)
      )
    )
  )

  dark_media_rules <- vapply(
    dark_rules,
    function(rule) css_rule(rule$selector, rule$rules),
    character(1)
  )

  dark_ogsc_rules <- vapply(
    dark_rules,
    function(rule) css_rule(prefix_selector(rule$selector, "html[data-ogsc]"), rule$rules),
    character(1)
  )

  paste(
    paste(base_rules, collapse = "\n"),
    sprintf(
      "@media (prefers-color-scheme: dark) {\n%s\n}",
      paste(dark_media_rules, collapse = "\n")
    ),
    paste(dark_ogsc_rules, collapse = "\n"),
    sep = "\n\n"
  )
}

coerce_children <- function(x) {
  if (is.null(x)) {
    list()
  } else if (inherits(x, "shiny.tag") || inherits(x, "shiny.tag.list")) {
    list(x)
  } else if (is.list(x)) {
    x
  } else {
    list(x)
  }
}

email_heading <- function(text, level = 1L) {
  if (!level %in% 1:3) {
    stop("`level` must be 1, 2, or 3.", call. = FALSE)
  }

  heading_tag <- paste0("h", level)
  classes <- paste0("email-h", level)

  do.call(htmltools::tags[[heading_tag]], list(class = classes, text))
}

email_text <- function(..., muted = FALSE) {
  classes <- c("email-p", if (muted) "email-p--muted")
  htmltools::tags$p(class = paste(classes, collapse = " "), ...)
}

email_link <- function(text, href) {
  htmltools::tags$a(class = "email-link", href = href, text)
}

email_bullets <- function(items) {
  htmltools::tags$ul(
    class = "email-bullets",
    lapply(items, function(item) htmltools::tags$li(item))
  )
}

email_block <- function(title = NULL, body = NULL, bullets = NULL) {
  children <- list()

  if (!is.null(title)) {
    children <- c(children, list(htmltools::tags$p(class = "email-panel__title", title)))
  }

  if (!is.null(body)) {
    children <- c(children, coerce_children(body))
  }

  if (!is.null(bullets)) {
    children <- c(children, list(email_bullets(bullets)))
  }

  htmltools::tags$div(class = "email-panel", htmltools::tagList(children))
}

email_divider <- function() {
  htmltools::tags$hr(class = "email-divider")
}

render_plot_png <- function(plot, width, height, dpi, background) {
  output_file <- tempfile(fileext = ".png")

  if (inherits(plot, "ggplot")) {
    ggplot2::ggsave(
      filename = output_file,
      plot = plot,
      width = width / dpi,
      height = height / dpi,
      units = "in",
      dpi = dpi,
      bg = background
    )
  } else if (is.character(plot) && length(plot) == 1L && file.exists(plot)) {
    ok <- file.copy(plot, output_file, overwrite = TRUE)
    if (!ok) {
      stop("Failed to copy plot image file.", call. = FALSE)
    }
  } else {
    stop("`plot` must be a ggplot object or a path to a PNG file.", call. = FALSE)
  }

  output_file
}

data_uri_png <- function(file) {
  encoded <- base64enc::base64encode(file)
  paste0("data:image/png;base64,", encoded)
}

email_plot <- function(
    plot,
    alt = "Plot",
    width = 1200,
    height = 700,
    dpi = 144,
    background = "white",
    caption = NULL) {
  plot_file <- render_plot_png(
    plot = plot,
    width = width,
    height = height,
    dpi = dpi,
    background = background
  )

  content <- list(
    htmltools::tags$img(
      src = data_uri_png(plot_file),
      alt = alt,
      width = "100%"
    )
  )

  if (!is.null(caption)) {
    content <- c(content, list(htmltools::tags$p(class = "email-caption", caption)))
  }

  htmltools::tags$div(class = "email-plot", htmltools::tagList(content))
}

format_table_value <- function(x, digits = 2) {
  if (length(x) == 0 || is.na(x)) {
    return("\u2014")
  }

  if (inherits(x, c("Date", "POSIXct", "POSIXt"))) {
    return(as.character(x))
  }

  if (is.logical(x)) {
    return(ifelse(x, "TRUE", "FALSE"))
  }

  if (is.numeric(x)) {
    return(format(x, digits = digits, trim = TRUE, scientific = FALSE))
  }

  as.character(x)
}

build_static_table <- function(data, caption = NULL, digits = 2) {
  display_names <- names(data)
  display_names[display_names == ""] <- " "

  rows <- lapply(seq_len(nrow(data)), function(i) {
    htmltools::tags$tr(
      lapply(seq_len(ncol(data)), function(j) {
        htmltools::tags$td(format_table_value(data[[j]][i], digits = digits))
      })
    )
  })

  htmltools::tags$div(
    class = "email-table-wrap",
    htmltools::tagList(
      if (!is.null(caption)) {
        htmltools::tags$p(class = "email-caption", caption)
      },
      htmltools::tags$table(
        class = "email-table",
        role = "presentation",
        cellpadding = "0",
        cellspacing = "0",
        border = "0",
        htmltools::tags$thead(
          htmltools::tags$tr(
            lapply(display_names, function(name) htmltools::tags$th(name))
          )
        ),
        htmltools::tags$tbody(rows)
      )
    )
  )
}

extract_email_table_data <- function(x) {
  if (inherits(x, "data.frame")) {
    return(x)
  }

  if (is.matrix(x)) {
    return(as.data.frame(x, stringsAsFactors = FALSE))
  }

  if (inherits(x, "datatables")) {
    return(as.data.frame(x$x$data, stringsAsFactors = FALSE))
  }

  NULL
}

email_table <- function(x, caption = NULL, digits = 2) {
  if (inherits(x, "gt_tbl")) {
    if (!requireNamespace("gt", quietly = TRUE)) {
      stop("`gt` is required to render gt tables.", call. = FALSE)
    }

    return(
      htmltools::tags$div(
        class = "email-table-wrap",
        htmltools::tagList(
          if (!is.null(caption)) {
            htmltools::tags$p(class = "email-caption", caption)
          },
          htmltools::HTML(gt::as_raw_html(x))
        )
      )
    )
  }

  data <- extract_email_table_data(x)

  if (is.null(data)) {
    stop(
      "`x` must be a data.frame, matrix, DT datatable object, or gt table.",
      call. = FALSE
    )
  }

  build_static_table(data, caption = caption, digits = digits)
}

compose_email <- function(
    ...,
    title = "Email template",
    preview = NULL,
    theme = email_theme()) {
  if (!inherits(theme, "email_theme")) {
    stop("`theme` must come from `email_theme()`.", call. = FALSE)
  }

  light <- theme$palette$light

  htmltools::browsable(
    htmltools::tagList(
      htmltools::tags$head(
        htmltools::tags$meta(
          name = "viewport",
          content = "width=device-width, initial-scale=1.0"
        ),
        htmltools::tags$meta(name = "color-scheme", content = "light dark"),
        htmltools::tags$meta(
          name = "supported-color-schemes",
          content = "light dark"
        ),
        htmltools::tags$title(title),
        htmltools::tags$style(htmltools::HTML(email_css(theme)))
      ),
      htmltools::tags$body(
        class = "email-body",
        htmltools::tags$div(class = "email-preheader", preview %||% ""),
        htmltools::tags$table(
          class = "email-shell",
          role = "presentation",
          cellpadding = "0",
          cellspacing = "0",
          border = "0",
          width = "100%",
          htmltools::tags$tr(
            htmltools::tags$td(
              class = "email-shell__cell",
              align = "center",
              style = sprintf(
                "padding:24px 12px;background:%s;",
                light$body_bg
              ),
              htmltools::tags$table(
                role = "presentation",
                cellpadding = "0",
                cellspacing = "0",
                border = "0",
                width = "100%",
                style = sprintf(
                  "width:100%%;max-width:%spx;",
                  theme$content_width
                ),
                htmltools::tags$tr(
                  htmltools::tags$td(
                    style = "padding:0;",
                    htmltools::tags$div(
                      class = "email-card",
                      style = sprintf(
                        "background:%s;border:1px solid %s;border-radius:24px;overflow:hidden;",
                        light$surface,
                        light$border
                      ),
                      htmltools::tags$div(
                        class = "email-content",
                        style = "padding:32px 28px;",
                        htmltools::tagList(...)
                      )
                    )
                  )
                )
              )
            )
          )
        )
      )
    )
  )
}

save_email_html <- function(email, file) {
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  htmltools::save_html(email, file = file, background = "transparent")
  invisible(normalizePath(file, winslash = "/", mustWork = FALSE))
}
