#' Bug-bash of the remaining mschart2 chartEx / stock chart types.
#'
#' Builds one slide per chart type from vivainsights::pq_data (or data derived
#' from it), writes a real pptx, then unzips it and asserts every XML part is
#' well-formed and every chart relationship target resolves. Prints a PASS/FAIL
#' summary per chart and an overall verdict.
#'
#' Run:  Rscript showcase/chartex_bugbash.R

suppressMessages({
  library(officer)
  library(vivainsights)
})
if (requireNamespace("pkgload", quietly = TRUE) &&
  file.exists("DESCRIPTION")) {
  suppressMessages(pkgload::load_all(".", quiet = TRUE))
} else {
  library(mschart2)
}

data("pq_data", package = "vivainsights")
pq <- as.data.frame(pq_data)
pq$MetricDate <- as.Date(pq$MetricDate)

# ---------------------------------------------------------------------------
# Build one chart of each remaining type
# ---------------------------------------------------------------------------
charts <- list()

# 1. Waterfall - contribution of each organization to total collaboration,
#    with a subtotal bar at the end.
collab_sum <- aggregate(
  pq$Collaboration_hours,
  by = list(Organization = pq$Organization),
  FUN = function(v) sum(v, na.rm = TRUE)
)
names(collab_sum)[2] <- "Collaboration_hours"
collab_sum <- collab_sum[order(-collab_sum$Collaboration_hours), ]
wf_df <- rbind(
  collab_sum,
  data.frame(Organization = "Total", Collaboration_hours = 0)
)
charts[["waterfall"]] <- ms_waterfallchart(
  data = wf_df,
  x = "Organization",
  y = "Collaboration_hours",
  subtotals = nrow(wf_df)
)

# 2. Pareto - email volume by organization, sorted with cumulative line.
emails_sum <- aggregate(
  pq$Emails_sent,
  by = list(Organization = pq$Organization),
  FUN = function(v) sum(v, na.rm = TRUE)
)
names(emails_sum)[2] <- "Emails_sent"
charts[["pareto"]] <- ms_paretochart(
  data = emails_sum,
  x = "Organization",
  y = "Emails_sent"
)

# 3. Histogram - distribution of weekly collaboration hours across all rows.
hist_df <- data.frame(Collaboration_hours = pq$Collaboration_hours)
charts[["histogram"]] <- ms_histogramchart(
  data = hist_df,
  value = "Collaboration_hours",
  bin_count = 12
)

# 4. Treemap - collaboration hours by Organization > LevelDesignation.
hier_df <- aggregate(
  pq$Collaboration_hours,
  by = list(
    Organization = pq$Organization,
    LevelDesignation = pq$LevelDesignation
  ),
  FUN = function(v) sum(v, na.rm = TRUE)
)
names(hier_df)[3] <- "Collaboration_hours"
charts[["treemap"]] <- ms_treemapchart(
  data = hier_df,
  path = c("Organization", "LevelDesignation"),
  value = "Collaboration_hours"
)

# 5. Sunburst - same hierarchy, radial layout.
charts[["sunburst"]] <- ms_sunburstchart(
  data = hier_df,
  path = c("Organization", "LevelDesignation"),
  value = "Collaboration_hours"
)

# 6. Funnel - headcount by level (a natural descending funnel).
level_counts <- aggregate(
  pq$PersonId,
  by = list(LevelDesignation = pq$LevelDesignation),
  FUN = function(v) length(unique(v))
)
names(level_counts)[2] <- "People"
level_counts <- level_counts[order(-level_counts$People), ]
charts[["funnel"]] <- ms_funnelchart(
  data = level_counts,
  x = "LevelDesignation",
  y = "People"
)

# 7. Stock - weekly meeting-hour open/high/low/close derived per week.
weeks <- sort(unique(pq$MetricDate))
stock_df <- do.call(rbind, lapply(weeks, function(w) {
  v <- pq$Meeting_hours[pq$MetricDate == w]
  v <- v[!is.na(v)]
  data.frame(
    Week = w,
    open = stats::quantile(v, 0.25),
    high = max(v),
    low = min(v),
    close = stats::quantile(v, 0.75),
    row.names = NULL
  )
}))
stock_df$Week <- as.character(stock_df$Week)
charts[["stock"]] <- ms_stockchart(
  data = stock_df,
  x = "Week",
  open = "open",
  high = "high",
  low = "low",
  close = "close"
)

# ---------------------------------------------------------------------------
# Assemble a deck
# ---------------------------------------------------------------------------
deck <- read_pptx()
i <- 0
for (nm in names(charts)) {
  i <- i + 1
  deck <- add_slide(deck, "Title and Content", "Office Theme")
  deck <- ph_with(
    deck,
    sprintf("%d. %s", i, nm),
    location = ph_location_type("title")
  )
  deck <- ph_with(
    deck,
    charts[[nm]],
    location = ph_location(left = 0.5, top = 1.3, width = 9, height = 5.6)
  )
}

out <- file.path("showcase", "mschart2_chartex_bugbash.pptx")
print(deck, target = out)
cat("Wrote", out, "with", length(deck), "slides\n\n")

# ---------------------------------------------------------------------------
# Structural validation
# ---------------------------------------------------------------------------
tmp <- tempfile()
dir.create(tmp)
utils::unzip(out, exdir = tmp)

xmls <- list.files(
  tmp,
  pattern = "\\.(xml|rels)$", recursive = TRUE, full.names = TRUE
)
malformed <- xmls[!vapply(
  xmls,
  function(f) tryCatch({ xml2::read_xml(f); TRUE }, error = function(e) FALSE),
  logical(1)
)]

rns <- c(r = "http://schemas.openxmlformats.org/package/2006/relationships")
relsfiles <- list.files(
  file.path(tmp, "ppt", "charts", "_rels"),
  full.names = TRUE
)
broken <- character(0)
for (rf in relsfiles) {
  rd <- xml2::read_xml(rf)
  for (rel in xml2::xml_find_all(rd, "//r:Relationship", rns)) {
    if (identical(xml2::xml_attr(rel, "TargetMode"), "External")) next
    tgt <- xml2::xml_attr(rel, "Target")
    base <- normalizePath(
      file.path(dirname(dirname(rf)), tgt),
      mustWork = FALSE
    )
    if (!file.exists(base)) broken <- c(broken, paste(basename(rf), tgt))
  }
}

# Per-chart content check: each cx part must contain its expected layout/series.
expect_marker <- c(
  waterfall = "waterfall",
  pareto = "paretoLine",
  histogram = "binning|histogram",
  treemap = "treemap",
  sunburst = "sunburst",
  funnel = "funnel"
)
cx_parts <- list.files(file.path(tmp, "ppt", "charts"), full.names = TRUE)
cx_text <- lapply(cx_parts[grepl("\\.xml$", cx_parts)], function(f) {
  paste(readLines(f, warn = FALSE), collapse = " ")
})
markers_found <- vapply(names(expect_marker), function(k) {
  any(vapply(cx_text, function(t) grepl(expect_marker[[k]], t), logical(1)))
}, logical(1))

cat("XML parts:", length(xmls), "| malformed:", length(malformed), "\n")
cat("chart parts:", sum(grepl("chart.*\\.xml$", basename(cx_parts))), "\n")
cat("broken relationship targets:", length(broken), "\n")
cat("chartEx layout markers found:\n")
print(markers_found)
if (length(malformed)) print(malformed)
if (length(broken)) print(broken)

ok <- length(malformed) == 0 && length(broken) == 0 && all(markers_found)
cat("\nBUG-BASH", if (ok) "PASSED" else "FAILED", "\n")
