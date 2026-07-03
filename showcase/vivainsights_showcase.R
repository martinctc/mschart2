#' mschart2 feature showcase using vivainsights::pq_data
#'
#' Builds a PowerPoint deck that exercises the previously existing chart types
#' and the new mschart2 features end-to-end against a realistic Viva Insights
#' person-query dataset. Each slide targets one or more features so the deck
#' doubles as a manual bug-bash of the OOXML output.
#'
#' Run:  Rscript showcase/vivainsights_showcase.R
#' Output: showcase/mschart2_vivainsights_showcase.pptx

suppressMessages({
  library(officer)
  library(vivainsights)
})

# Load the package under test (works whether run from the repo root or via
# pkgload during development).
if (requireNamespace("pkgload", quietly = TRUE) &&
  file.exists("DESCRIPTION")) {
  suppressMessages(pkgload::load_all(".", quiet = TRUE))
} else {
  library(mschart2)
}

# ---------------------------------------------------------------------------
# Data preparation
# ---------------------------------------------------------------------------
data("pq_data", package = "vivainsights")
pq <- as.data.frame(pq_data)
pq$MetricDate <- as.Date(pq$MetricDate)

# Helper: mean of a metric by one grouping column.
mean_by <- function(data, group, metric) {
  agg <- aggregate(
    data[[metric]],
    by = list(g = data[[group]]),
    FUN = function(v) mean(v, na.rm = TRUE)
  )
  names(agg) <- c(group, metric)
  agg
}

# Helper: standard error of a metric by one grouping column.
se_by <- function(data, group, metric) {
  agg <- aggregate(
    data[[metric]],
    by = list(g = data[[group]]),
    FUN = function(v) sd(v, na.rm = TRUE) / sqrt(sum(!is.na(v)))
  )
  agg$x
}

orgs <- sort(unique(pq$Organization))

# ---------------------------------------------------------------------------
# Slide 1 - Grouped bar: title + subtitle + footer + error bars + number fmt
# ---------------------------------------------------------------------------
collab_org <- mean_by(pq, "Organization", "Collaboration_hours")
collab_se <- se_by(pq, "Organization", "Collaboration_hours")

bc1 <- ms_barchart(
  data = collab_org,
  x = "Organization",
  y = "Collaboration_hours"
)
bc1 <- chart_ax_y(bc1, num_fmt = fmt_number(decimals = 1))
bc1 <- chart_error_bars(
  bc1,
  type = "cust",
  plus = collab_se,
  minus = collab_se,
  direction = "both",
  errdir = "y"
)
bc1 <- chart_title(
  bc1,
  title = "Average weekly collaboration hours",
  subtitle = "By organization, with standard-error bars",
  align = "left"
)
bc1 <- chart_footer(
  bc1,
  text = "Source: vivainsights::pq_data (Apr-Sep 2024)",
  align = "left"
)

# ---------------------------------------------------------------------------
# Slide 2 - Line trend: trendline (moving average) + reference line
# ---------------------------------------------------------------------------
sel_orgs <- c("IT", "Sales", "Research")
line_df <- do.call(rbind, lapply(sel_orgs, function(o) {
  sub <- pq[pq$Organization == o, ]
  agg <- aggregate(
    sub$Meeting_hours,
    by = list(MetricDate = sub$MetricDate),
    FUN = function(v) mean(v, na.rm = TRUE)
  )
  data.frame(
    MetricDate = agg$MetricDate,
    Meeting_hours = agg$x,
    Organization = o,
    stringsAsFactors = FALSE
  )
}))
overall_mean <- mean(line_df$Meeting_hours, na.rm = TRUE)

lc <- ms_linechart(
  data = line_df,
  x = "MetricDate",
  y = "Meeting_hours",
  group = "Organization"
)
lc <- chart_ax_y(lc, num_fmt = fmt_number(decimals = 1))
lc <- chart_trendline(lc, series = "IT", type = "movingAvg", period = 4)
lc <- chart_reference_line(
  lc,
  value = overall_mean,
  label = "Overall mean",
  colour = "red",
  line_style = "dash"
)
lc <- chart_title(
  lc,
  title = "Weekly meeting hours",
  subtitle = "Selected organizations, 4-week moving average on IT",
  align = "left"
)
lc <- chart_footer(lc, text = "Source: vivainsights::pq_data", align = "left")

# ---------------------------------------------------------------------------
# Slide 3 - Multi-level category axis: Organization > LevelDesignation
# ---------------------------------------------------------------------------
ml_df <- aggregate(
  pq$Meeting_hours,
  by = list(
    Organization = pq$Organization,
    LevelDesignation = pq$LevelDesignation
  ),
  FUN = function(v) mean(v, na.rm = TRUE)
)
names(ml_df)[3] <- "Meeting_hours"
ml_df <- ml_df[order(ml_df$Organization, ml_df$LevelDesignation), ]

bc3 <- ms_barchart(
  data = ml_df,
  x = "LevelDesignation",
  y = "Meeting_hours"
)
bc3 <- chart_multilevel_axis(
  bc3,
  levels = c("Organization", "LevelDesignation")
)
bc3 <- chart_title(
  bc3,
  title = "Meeting hours by organization and level",
  subtitle = "Native two-row category axis",
  align = "left"
)

# ---------------------------------------------------------------------------
# Slide 4 - Pie with leader lines + percentage data labels
# ---------------------------------------------------------------------------
pie_df <- aggregate(
  pq$Collaboration_hours,
  by = list(Organization = pq$Organization),
  FUN = function(v) sum(v, na.rm = TRUE)
)
names(pie_df)[2] <- "Collaboration_hours"

pie <- ms_piechart(
  data = pie_df,
  x = "Organization",
  y = "Collaboration_hours"
)
pie <- chart_data_labels(pie, show_percent = TRUE, position = "outEnd")
pie <- chart_labels_leaders(pie, show = TRUE)
pie <- chart_title(
  pie,
  title = "Share of total collaboration hours",
  subtitle = "By organization, with leader lines",
  align = "left"
)

# ---------------------------------------------------------------------------
# Slide 5 - Box plot (chartEx): collaboration-hour distribution by org
# ---------------------------------------------------------------------------
box_df <- pq[, c("Organization", "Collaboration_hours")]
bp <- ms_boxplotchart(
  data = box_df,
  x = "Organization",
  y = "Collaboration_hours",
  show_mean_marker = TRUE,
  show_outliers = TRUE
)

# ---------------------------------------------------------------------------
# Slide 6 - Scatter with linear trendline (per-person sample)
# ---------------------------------------------------------------------------
set.seed(42)
person_means <- aggregate(
  pq[, c("Meeting_hours", "Email_hours")],
  by = list(PersonId = pq$PersonId),
  FUN = function(v) mean(v, na.rm = TRUE)
)
samp <- person_means[sample(nrow(person_means), 120), ]
samp$grp <- "Person"

sc <- ms_scatterchart(
  data = samp,
  x = "Meeting_hours",
  y = "Email_hours",
  group = "grp"
)
sc <- chart_trendline(
  sc,
  series = "Person",
  type = "linear",
  display_equation = TRUE,
  display_r_squared = TRUE
)
sc <- chart_title(
  sc,
  title = "Meeting hours vs email hours",
  subtitle = "Per-person averages with linear fit",
  align = "left"
)
sc <- chart_footer(sc, text = "Source: vivainsights::pq_data", align = "left")

# ---------------------------------------------------------------------------
# Slide 7 - Area chart: weekly after-hours collaboration
# ---------------------------------------------------------------------------
area_df <- aggregate(
  pq$After_hours_collaboration_hours,
  by = list(MetricDate = pq$MetricDate),
  FUN = function(v) mean(v, na.rm = TRUE)
)
names(area_df)[2] <- "After_hours"
area_df$series <- "All employees"

ac <- ms_areachart(
  data = area_df,
  x = "MetricDate",
  y = "After_hours",
  group = "series"
)
ac <- chart_title(
  ac,
  title = "Weekly after-hours collaboration",
  subtitle = "Average hours per person",
  align = "left"
)

# ---------------------------------------------------------------------------
# Slide 8 - Grouped bar with a highlighted per-point label
# ---------------------------------------------------------------------------
emails_org <- mean_by(pq, "Organization", "Emails_sent")
bc8 <- ms_barchart(
  data = emails_org,
  x = "Organization",
  y = "Emails_sent"
)
bc8 <- chart_data_labels(bc8, show_val = TRUE, position = "outEnd")
max_idx <- which.max(emails_org$Emails_sent)
bc8 <- chart_labels_at(
  bc8,
  index = max_idx,
  text = fp_text(bold = TRUE, color = "red", font.size = 12)
)
bc8 <- chart_title(
  bc8,
  title = "Average emails sent per week",
  subtitle = "By organization; busiest team highlighted",
  align = "left"
)

# ---------------------------------------------------------------------------
# Slide 9 - Axis titles with spaces / special characters + a global font
# ---------------------------------------------------------------------------
net_org <- mean_by(pq, "Organization", "Internal_network_size")
bc9 <- ms_barchart(
  data = net_org,
  x = "Organization",
  y = "Internal_network_size"
)
bc9 <- chart_labels(
  bc9,
  xlab = "# of distinct organizations",
  ylab = "Collaboration hours (avg) & network"
)
bc9 <- chart_ax_y(bc9, num_fmt = fmt_number(decimals = 0))
bc9 <- chart_title(
  bc9,
  title = "Internal network size by organization",
  subtitle = "Axis titles with spaces & special characters; Calibri throughout",
  align = "left"
)
# One call restyles every text element (title, axis titles, tick labels,
# legend, data labels) to Calibri while keeping the theme's relative sizing.
bc9 <- chart_font(bc9, family = "Calibri")

# ---------------------------------------------------------------------------
# Assemble the deck
# ---------------------------------------------------------------------------
add_chart_slide <- function(doc, chart, heading) {
  doc <- add_slide(doc, "Title and Content", "Office Theme")
  doc <- ph_with(doc, heading, location = ph_location_type("title"))
  doc <- ph_with(doc, chart, location = ph_location(
    left = 0.5, top = 1.3, width = 9, height = 5.6
  ))
  doc
}

deck <- read_pptx()
deck <- add_chart_slide(deck, bc1, "1. Bar + title/subtitle/footer + error bars")
deck <- add_chart_slide(deck, lc, "2. Line + trendline + reference line")
deck <- add_chart_slide(deck, bc3, "3. Multi-level category axis")
deck <- add_chart_slide(deck, pie, "4. Pie + leader lines")
deck <- add_chart_slide(deck, bp, "5. Box plot (chartEx)")
deck <- add_chart_slide(deck, sc, "6. Scatter + linear trendline")
deck <- add_chart_slide(deck, ac, "7. Area chart")
deck <- add_chart_slide(deck, bc8, "8. Per-point label highlight")
deck <- add_chart_slide(deck, bc9, "9. Special-character axis titles + global font")

out <- file.path("showcase", "mschart2_vivainsights_showcase.pptx")
print(deck, target = out)
cat("Wrote", out, "with", length(deck), "slides\n")
