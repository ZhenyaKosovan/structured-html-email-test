source("R/email_template.R")

theme <- email_theme(
  palette = email_palette(
    light = list(
      body_bg = "#f5f2eb",
      surface = "#fffdf8",
      surface_alt = "#f3ece1",
      text = "#18202a",
      muted = "#556170",
      border = "#dbd2c4",
      accent = "#a84f33",
      accent_text = "#fff8f2",
      link = "#8a3d24"
    ),
    dark = list(
      body_bg = "#121416",
      surface = "#1d2125",
      surface_alt = "#262b30",
      text = "#f4eee5",
      muted = "#b9b1a6",
      border = "#3d444b",
      accent = "#f0a07d",
      accent_text = "#27150d",
      link = "#ffbe9f"
    )
  ),
  fonts = email_fonts(
    body = "\"Aptos\", \"Segoe UI\", \"Helvetica Neue\", Arial, sans-serif",
    headings = "\"Georgia\", \"Times New Roman\", serif"
  ),
  content_width = 680
)

plot_data <- transform(
  mtcars,
  transmission = ifelse(am == 1, "Manual", "Automatic")
)

plot <- ggplot2::ggplot(
  plot_data,
  ggplot2::aes(x = wt, y = mpg, color = transmission)
) +
  ggplot2::geom_point(size = 3, alpha = 0.85) +
  ggplot2::geom_smooth(method = "lm", se = FALSE, linewidth = 0.8) +
  ggplot2::scale_color_manual(values = c("Automatic" = "#a84f33", "Manual" = "#3f6b8c")) +
  ggplot2::labs(
    title = "Fuel efficiency versus weight",
    x = "Weight (1000 lbs)",
    y = "Miles per gallon",
    color = NULL
  ) +
  ggplot2::theme_minimal(base_size = 12) +
  ggplot2::theme(
    plot.title = ggplot2::element_text(face = "bold", size = 14),
    legend.position = "top"
  )

table_data <- DT::datatable(
  head(
    transform(
      mtcars,
      model = rownames(mtcars)
    )[c("model", "mpg", "cyl", "hp", "wt")],
    6
  ),
  rownames = FALSE,
  options = list(dom = "t", paging = FALSE)
)

email <- compose_email(
  email_heading("Monthly performance update", level = 1),
  email_text(
    "This starter template is intentionally opinionated: one theme object controls colors, fonts, and layout, while the content helpers keep the email markup consistent."
  ),
  email_text(
    "Use it as a base for reporting emails, KPI summaries, or narrated chart updates.",
    muted = TRUE
  ),
  email_divider(),
  email_heading("What changed this month", level = 2),
  email_block(
    title = "Release highlights",
    body = email_text(
      "Blocks are styled panels for important content. They can combine paragraph text and bullet points."
    ),
    bullets = c(
      "Light and dark palettes live in one place and map to named color slots.",
      "Header levels 1 to 3 have dedicated helpers and shared typography defaults.",
      "DT tables are downgraded to static HTML because email clients do not run widget JavaScript."
    )
  ),
  email_heading("Plot example", level = 2),
  email_plot(
    plot,
    alt = "Scatter plot comparing vehicle weight and fuel efficiency.",
    caption = "ggplot2 output is rendered to PNG and embedded into the generated HTML."
  ),
  email_heading("Table example", level = 2),
  email_text(
    "The table below was created with `DT::datatable()`, then rendered as a static table for email-safe delivery."
  ),
  email_table(
    table_data,
    caption = "Top six rows from `mtcars`, formatted for email clients."
  ),
  email_heading("Section depth", level = 3),
  email_text(
    "Level-3 headers work well for sub-sections, caveats, or compact annotations inside larger sections."
  ),
  email_text(
    htmltools::tagList(
      "Need a link style example? ",
      email_link("Open the project notes", "https://example.com")
    )
  ),
  title = "HTML Email Template Demo",
  preview = "A themeable HTML email template with ggplot2 and static table support.",
  theme = theme
)

output_path <- save_email_html(email, "output/demo-email.html")
cat(output_path, "\n")
