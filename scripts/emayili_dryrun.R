#!/usr/bin/env Rscript

`%||%` <- function(x, y) {
  if (is.null(x) || identical(x, "")) {
    y
  } else {
    x
  }
}

usage <- function() {
  cat(
    paste(
      "Build an emayili message from a rendered HTML file and write it to disk.",
      "",
      "Usage:",
      "  Rscript scripts/emayili_dryrun.R [options]",
      "",
      "Options:",
      "  --html=PATH        HTML file to load. Default: output/demo-email.html",
      "  --eml=PATH         Output MIME/.eml path. Default: output/emayili-dryrun.eml",
      "  --from=ADDRESS     From address. Default: EMAIL_FROM env or sender@example.com",
      "  --to=ADDRESS       To address. Default: EMAIL_TO env or recipient@example.com",
      "  --subject=TEXT     Subject line. Default: EMAIL_SUBJECT env or HTML Email Dry Run",
      "  --text=TEXT        Plain-text fallback body",
      "  --send             Attempt SMTP send after writing the local .eml file",
      "  --help             Show this help text",
      "",
      "SMTP environment variables for --send:",
      "  SMTP_HOST, SMTP_PORT, SMTP_USERNAME, SMTP_PASSWORD",
      "",
      "Examples:",
      "  Rscript scripts/emayili_dryrun.R",
      paste(
        "  Rscript scripts/emayili_dryrun.R",
        "--from=reports@example.com",
        "--to=alice@example.com",
        "--subject='Monthly report'"
      ),
      "  Rscript scripts/emayili_dryrun.R --send",
      sep = "\n"
    )
  )
}

parse_args <- function(args) {
  opts <- list(
    html = "output/demo-email.html",
    eml = "output/emayili-dryrun.eml",
    from = Sys.getenv("EMAIL_FROM", unset = "sender@example.com"),
    to = Sys.getenv("EMAIL_TO", unset = "recipient@example.com"),
    subject = Sys.getenv("EMAIL_SUBJECT", unset = "HTML Email Dry Run"),
    text = Sys.getenv(
      "EMAIL_TEXT_FALLBACK",
      unset = paste(
        "This is the plain-text fallback body for the HTML email dry run.",
        "Open the HTML version for full formatting."
      )
    ),
    send = FALSE
  )

  for (arg in args) {
    if (arg == "--help") {
      opts$help <- TRUE
    } else if (arg == "--send") {
      opts$send <- TRUE
    } else if (startsWith(arg, "--html=")) {
      opts$html <- sub("^--html=", "", arg)
    } else if (startsWith(arg, "--eml=")) {
      opts$eml <- sub("^--eml=", "", arg)
    } else if (startsWith(arg, "--from=")) {
      opts$from <- sub("^--from=", "", arg)
    } else if (startsWith(arg, "--to=")) {
      opts$to <- sub("^--to=", "", arg)
    } else if (startsWith(arg, "--subject=")) {
      opts$subject <- sub("^--subject=", "", arg)
    } else if (startsWith(arg, "--text=")) {
      opts$text <- sub("^--text=", "", arg)
    } else {
      stop(sprintf("Unknown option: %s", arg), call. = FALSE)
    }
  }

  opts
}

validate_required_string <- function(value, name) {
  if (!nzchar(value)) {
    stop(sprintf("`%s` must not be empty.", name), call. = FALSE)
  }
}

smtp_config <- function() {
  vars <- c("SMTP_HOST", "SMTP_PORT", "SMTP_USERNAME", "SMTP_PASSWORD")
  values <- Sys.getenv(vars, unset = "")
  missing <- vars[values == ""]

  if (length(missing) > 0) {
    stop(
      sprintf(
        "Missing SMTP environment variables for --send: %s",
        paste(missing, collapse = ", ")
      ),
      call. = FALSE
    )
  }

  port <- suppressWarnings(as.integer(values[["SMTP_PORT"]]))

  if (is.na(port)) {
    stop("`SMTP_PORT` must be an integer.", call. = FALSE)
  }

  list(
    host = values[["SMTP_HOST"]],
    port = port,
    username = values[["SMTP_USERNAME"]],
    password = values[["SMTP_PASSWORD"]]
  )
}

build_message <- function(opts) {
  if (!requireNamespace("emayili", quietly = TRUE)) {
    stop(
      paste(
        "The `emayili` package is not installed.",
        "Install it with install.packages('emayili') before running this script."
      ),
      call. = FALSE
    )
  }

  if (!file.exists(opts$html)) {
    stop(sprintf("HTML file not found: %s", opts$html), call. = FALSE)
  }

  validate_required_string(opts$from, "from")
  validate_required_string(opts$to, "to")
  validate_required_string(opts$subject, "subject")

  emayili::envelope() |>
    emayili::from(opts$from) |>
    emayili::to(opts$to) |>
    emayili::subject(opts$subject) |>
    emayili::text(opts$text) |>
    emayili::html(opts$html)
}

write_mime <- function(message, path) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  writeLines(as.character(message), con = path, useBytes = TRUE)
  normalizePath(path, winslash = "/", mustWork = FALSE)
}

main <- function() {
  opts <- parse_args(commandArgs(trailingOnly = TRUE))

  if (isTRUE(opts$help)) {
    usage()
    return(invisible(NULL))
  }

  message <- build_message(opts)
  output_path <- write_mime(message, opts$eml)

  cat(sprintf("HTML source: %s\n", normalizePath(opts$html, winslash = "/", mustWork = FALSE)))
  cat(sprintf("Dry-run MIME: %s\n", output_path))
  cat(sprintf("From: %s\n", opts$from))
  cat(sprintf("To: %s\n", opts$to))
  cat(sprintf("Subject: %s\n", opts$subject))

  if (!isTRUE(opts$send)) {
    cat("SMTP send skipped. Re-run with --send to attempt delivery.\n")
    return(invisible(output_path))
  }

  smtp <- do.call(emayili::server, smtp_config())
  smtp(message, verbose = TRUE)
  cat("SMTP send attempted.\n")

  invisible(output_path)
}

main()
