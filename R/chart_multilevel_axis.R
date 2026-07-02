#' @export
#' @title Multi-level (two-row) category axis
#' @description Turn the category axis of a bar, line or area chart into a
#' native multi-level category axis. Office renders the levels as stacked
#' rows of labels (for example a "Quarter" row grouped underneath a "Year"
#' row), with the outer levels visually merged across the categories they
#' span.
#'
#' This exposes the native `c:multiLvlStrRef` chart element. The original
#' `mschart` package could not produce it (see the discussion in
#' ardata-fr/mschart issues #75 and #103); the only workaround was to
#' pre-format the category strings by hand.
#'
#' @param x an `ms_chart` object created with [ms_barchart()],
#' [ms_linechart()] or [ms_areachart()].
#' @param levels a character vector of column names found in the chart's
#' data, ordered from the outermost level to the innermost level. The
#' innermost level (the last element) defines the primary categories and
#' should correspond to the chart's `x` aesthetic. At least two columns
#' are required.
#'
#' @details
#' The category values are taken in the order in which the chart lays out
#' its categories. For each category, the value of every level column is
#' read from the chart data. Outer levels are emitted as merged spans:
#' a label is written once at the first category of each run of identical
#' values and is then visually spanned across the following categories.
#' For this reason the data should be ordered so that each outer-level
#' group is contiguous (this mirrors how Excel merges multi-level axis
#' labels).
#'
#' Multi-level axes only apply to charts with a category axis
#' (`ms_barchart()`, `ms_linechart()`, `ms_areachart()`). They are not
#' meaningful for value-axis charts such as scatter or bubble charts.
#'
#' @examples
#' library(officer)
#'
#' dat <- data.frame(
#'   year = rep(c("2023", "2024"), each = 4),
#'   quarter = rep(c("Q1", "Q2", "Q3", "Q4"), 2),
#'   sales = c(10, 12, 9, 14, 11, 13, 12, 16),
#'   stringsAsFactors = FALSE
#' )
#'
#' bc <- ms_barchart(data = dat, x = "quarter", y = "sales")
#' bc <- chart_multilevel_axis(bc, levels = c("year", "quarter"))
#'
#' doc <- read_pptx()
#' doc <- add_slide(doc, "Title and Content", "Office Theme")
#' doc <- ph_with(doc, bc, location = ph_location_fullsize())
#' print(doc, target = tempfile(fileext = ".pptx"))
#' @seealso [chart_trendline()], [chart_error_bars()]
chart_multilevel_axis <- function(x, levels) {
  if (!inherits(x, c("ms_barchart", "ms_linechart", "ms_areachart"))) {
    stop(
      "multi-level category axes are only supported for bar, line and ",
      "area charts (ms_barchart, ms_linechart, ms_areachart).",
      call. = FALSE
    )
  }
  if (!is.character(levels) || length(levels) < 2L) {
    stop(
      "`levels` must be a character vector of at least two column names ",
      "(ordered outermost to innermost).",
      call. = FALSE
    )
  }
  missing_cols <- setdiff(levels, names(x$data))
  if (length(missing_cols) > 0) {
    stop(
      "column(s) not found in the chart data: ",
      paste(shQuote(missing_cols), collapse = ", "),
      ".",
      call. = FALSE
    )
  }
  if (anyDuplicated(levels)) {
    stop("`levels` must not contain duplicated column names.", call. = FALSE)
  }
  if (!is.null(x$group)) {
    stop(
      "multi-level category axes are not yet supported for grouped charts ",
      "(the `group` aesthetic). Provide the grouping through `levels` on an ",
      "ungrouped chart instead.",
      call. = FALSE
    )
  }

  x$multilevel_axis <- list(levels = levels)
  x
}

# Build the innermost-first list of level value vectors, applying merged-span
# collapsing to every level except the innermost one. The category rows are
# taken positionally from `data` (each row is one category, in order).
multilevel_levels_pml <- function(data, levels) {
  # outer -> inner as supplied; emission order is innermost -> outer
  cols <- lapply(levels, function(cn) as.character(data[[cn]]))
  cols <- rev(cols)
  n <- length(cols[[1]])

  lvl_xml <- character(length(cols))
  for (i in seq_along(cols)) {
    vals <- cols[[i]]
    if (i == 1L) {
      keep <- rep(TRUE, n)
    } else {
      keep <- c(TRUE, vals[-1] != vals[-n])
      keep[is.na(keep)] <- TRUE
    }
    kidx <- which(keep)
    pts <- sprintf(
      "<c:pt idx=\"%.0f\"><c:v>%s</c:v></c:pt>",
      kidx - 1L,
      htmlEscape(vals[kidx])
    )
    lvl_xml[i] <- paste0("<c:lvl>", paste0(pts, collapse = ""), "</c:lvl>")
  }
  list(n = n, xml = paste0(lvl_xml, collapse = ""))
}

multilevel_str_ref_pml <- function(region, data, levels) {
  parts <- multilevel_levels_pml(data, levels)
  sprintf(
    paste0(
      "<c:multiLvlStrRef><c:f>%s</c:f>",
      "<c:multiLvlStrCache><c:ptCount val=\"%.0f\"/>%s</c:multiLvlStrCache>",
      "</c:multiLvlStrRef>"
    ),
    region,
    parts$n,
    parts$xml
  )
}

# Category block for a single series: either a plain (single-level) reference
# or a multi-level reference when chart_multilevel_axis() has been applied.
cat_pml <- function(x, serie) {
  ml <- x$multilevel_axis
  if (is.null(ml)) {
    return(paste0("<c:cat>", to_pml(serie$x), "</c:cat>"))
  }
  ref <- multilevel_str_ref_pml(
    region = serie$x$region,
    data = x$data,
    levels = ml$levels
  )
  paste0("<c:cat>", ref, "</c:cat>")
}
