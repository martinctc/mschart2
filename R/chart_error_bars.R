#' @export
#' @title Add native Office error bars to chart series
#' @description Adds native 'Microsoft Office' error bars to one or more
#' series of a bar, line or scatter chart. The error bars are rendered by
#' the host application (PowerPoint, Word or Excel) and remain editable.
#'
#' This exposes the native `c:errBars` chart element and supports fixed
#' value, percentage, standard deviation, standard error and fully custom
#' (per-point) error amounts, in the plus, minus or both directions.
#' @param x an `ms_chart` object created with [ms_barchart()],
#' [ms_linechart()] or [ms_scatterchart()].
#' @param series character vector of series names the error bars should be
#' added to. When `NULL` (default), error bars are added to every series.
#' @param type the error amount type, one of `"fixedVal"` (a fixed amount),
#' `"percentage"` (a percentage of each value), `"stdDev"` (a multiple of the
#' standard deviation), `"stdErr"` (the standard error) or `"cust"` (custom
#' per-point amounts supplied via `plus` / `minus`).
#' @param value a single numeric amount used when `type` is `"fixedVal"`,
#' `"percentage"` or `"stdDev"`. Ignored for `"stdErr"` and `"cust"`.
#' @param plus,minus numeric vectors of custom error amounts (one per data
#' point) used when `type = "cust"`. `plus` is the positive error and
#' `minus` the negative error. Recycled to the number of points if length 1.
#' @param direction the error bar direction, one of `"both"`, `"plus"` or
#' `"minus"`.
#' @param errdir the axis the error bars apply to, `"y"` (default) or `"x"`.
#' `"x"` is only valid for [ms_scatterchart()].
#' @param end_cap if `TRUE` (default), draw the T-shaped end cap.
#' @param line an [officer::fp_border()] describing the error bar colour,
#' width and dash style. When `NULL`, Office uses its default styling.
#' @return An updated `ms_chart` object.
#' @seealso [ms_barchart()], [ms_linechart()], [ms_scatterchart()],
#' [chart_trendline()]
#' @examples
#' library(officer)
#'
#' dat <- data.frame(
#'   cat = c("A", "B", "C", "D"),
#'   val = c(4, 7, 5, 9)
#' )
#'
#' bc <- ms_barchart(data = dat, x = "cat", y = "val")
#' bc <- chart_error_bars(bc, type = "percentage", value = 10)
chart_error_bars <- function(
  x,
  series = NULL,
  type = c("fixedVal", "percentage", "stdDev", "stdErr", "cust"),
  value = NULL,
  plus = NULL,
  minus = NULL,
  direction = c("both", "plus", "minus"),
  errdir = c("y", "x"),
  end_cap = TRUE,
  line = NULL
) {
  supported <- c("ms_barchart", "ms_linechart", "ms_scatterchart")
  if (!inherits(x, "ms_chart") || !class(x)[1] %in% supported) {
    stop(
      "`chart_error_bars()` is only supported on 'ms_barchart', ",
      "'ms_linechart' and 'ms_scatterchart' objects.",
      call. = FALSE
    )
  }

  type <- match.arg(type)
  direction <- match.arg(direction)
  errdir <- match.arg(errdir)

  if (errdir == "x" && class(x)[1] != "ms_scatterchart") {
    stop(
      "`errdir = \"x\"` is only supported on 'ms_scatterchart' objects.",
      call. = FALSE
    )
  }

  all_series <- names(x$series_settings$colour)
  if (is.null(series)) {
    series <- all_series
  } else {
    if (!is.character(series)) {
      stop("`series` must be a character vector of series names.", call. = FALSE)
    }
    unknown <- setdiff(series, all_series)
    if (length(unknown) > 0) {
      stop(
        "unknown series name(s): ",
        paste(shQuote(unknown), collapse = ", "),
        ". Available series: ",
        paste(shQuote(all_series), collapse = ", "),
        ".",
        call. = FALSE
      )
    }
  }

  if (type %in% c("fixedVal", "percentage", "stdDev")) {
    if (
      is.null(value) ||
        !is.numeric(value) ||
        length(value) != 1 ||
        is.na(value)
    ) {
      stop(
        "`value` must be a single numeric amount when `type` is ",
        "'fixedVal', 'percentage' or 'stdDev'.",
        call. = FALSE
      )
    }
    if (value < 0) {
      stop("`value` must be non-negative.", call. = FALSE)
    }
  }

  if (type == "cust") {
    if (is.null(plus) || is.null(minus)) {
      stop(
        "`plus` and `minus` must both be supplied when `type = \"cust\"`.",
        call. = FALSE
      )
    }
    if (!is.numeric(plus) || !is.numeric(minus)) {
      stop("`plus` and `minus` must be numeric vectors.", call. = FALSE)
    }
    if (anyNA(plus) || anyNA(minus)) {
      stop("`plus` and `minus` must not contain NA values.", call. = FALSE)
    }
  } else {
    if (!is.null(plus) || !is.null(minus)) {
      warning(
        "`plus` / `minus` are only used when `type = \"cust\"`; ignored.",
        call. = FALSE
      )
      plus <- NULL
      minus <- NULL
    }
  }

  spec <- list(
    type = type,
    value = value,
    plus = plus,
    minus = minus,
    direction = direction,
    errdir = errdir,
    end_cap = isTRUE(end_cap),
    line = line
  )

  if (is.null(x$error_bars)) {
    x$error_bars <- list()
  }
  for (s in series) {
    x$error_bars[[s]] <- spec
  }

  x
}

# Emit a `c:numLit` fragment for custom error amounts.
num_lit_pml <- function(values) {
  pts <- sprintf(
    "<c:pt idx=\"%.0f\"><c:v>%s</c:v></c:pt>",
    seq_along(values) - 1,
    vapply(values, format_double, character(1))
  )
  paste0(
    "<c:numLit>",
    "<c:formatCode>General</c:formatCode>",
    sprintf("<c:ptCount val=\"%.0f\"/>", length(values)),
    paste0(pts, collapse = ""),
    "</c:numLit>"
  )
}

# Render a single error-bar spec (or NULL) as an OOXML `c:errBars`
# fragment placed inside a `c:ser` element, after `c:trendline` and before
# the category/value references. `n` is the number of data points, used to
# recycle custom plus/minus vectors.
error_bars_pml <- function(spec, n) {
  if (is.null(spec)) {
    return("")
  }

  plus_minus <- ""
  val_str <- ""
  if (spec$type == "cust") {
    plus_vals <- rep_len(spec$plus, n)
    minus_vals <- rep_len(spec$minus, n)
    # schema order is minus then plus
    if (spec$direction %in% c("both", "minus")) {
      minus_pml <- paste0("<c:minus>", num_lit_pml(minus_vals), "</c:minus>")
    } else {
      minus_pml <- ""
    }
    if (spec$direction %in% c("both", "plus")) {
      plus_pml <- paste0("<c:plus>", num_lit_pml(plus_vals), "</c:plus>")
    } else {
      plus_pml <- ""
    }
    plus_minus <- paste0(minus_pml, plus_pml)
  } else if (spec$type == "stdErr") {
    val_str <- ""
  } else {
    val_str <- sprintf("<c:val val=\"%s\"/>", format_double(spec$value))
  }

  sppr_str <- ""
  if (!is.null(spec$line)) {
    sppr_str <- ooxml_fp_border(spec$line, in_tags = c("c:spPr"))
  }

  paste0(
    "<c:errBars>",
    sprintf("<c:errDir val=\"%s\"/>", spec$errdir),
    sprintf("<c:errBarType val=\"%s\"/>", spec$direction),
    sprintf("<c:errValType val=\"%s\"/>", spec$type),
    sprintf("<c:noEndCap val=\"%.0f\"/>", as.integer(!spec$end_cap)),
    plus_minus,
    val_str,
    sppr_str,
    "</c:errBars>"
  )
}
