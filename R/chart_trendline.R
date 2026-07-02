#' @export
#' @title Add a native Office trendline to chart series
#' @description Adds a native 'Microsoft Office' trendline (regression /
#' fit line) to one or more series of a bar, line or scatter chart. The
#' trendline is computed and rendered by the host application (PowerPoint,
#' Word or Excel), so it remains editable and updates when the underlying
#' data changes.
#'
#' This exposes the native `c:trendline` chart element and supports linear,
#' polynomial, exponential, logarithmic, power and moving-average fits,
#' optional forecasting, a fixed intercept, and display of the fit equation
#' and R-squared value.
#' @param x an `ms_chart` object created with [ms_barchart()],
#' [ms_linechart()] or [ms_scatterchart()].
#' @param series character vector of series names the trendline should be
#' added to. When `NULL` (default), the trendline is added to every series.
#' @param type the trendline type, one of `"linear"`, `"poly"`, `"exp"`,
#' `"log"`, `"power"` or `"movingAvg"`.
#' @param order polynomial order, an integer between 2 and 6. Only used when
#' `type = "poly"`.
#' @param period moving-average period, an integer of at least 2. Only used
#' when `type = "movingAvg"`.
#' @param forward number of periods (units) to forecast forward. Not used
#' when `type = "movingAvg"`.
#' @param backward number of periods (units) to forecast backward. Not used
#' when `type = "movingAvg"`.
#' @param intercept optional numeric value forcing the trendline to cross the
#' y axis at a fixed point. Only valid for `"linear"`, `"poly"` and `"exp"`
#' trendlines. Use `NULL` (default) to let Office compute it.
#' @param display_equation if `TRUE`, display the fit equation on the chart.
#' Not available for moving-average trendlines.
#' @param display_r_squared if `TRUE`, display the R-squared value on the
#' chart. Not available for moving-average trendlines.
#' @param name optional label for the trendline shown in the legend. When
#' `NULL`, Office generates a default name.
#' @param line an [officer::fp_border()] describing the trendline colour,
#' width and dash style. When `NULL`, Office uses its default styling.
#' @return An updated `ms_chart` object.
#' @seealso [ms_scatterchart()], [ms_linechart()], [ms_barchart()]
#' @examples
#' library(officer)
#'
#' dat <- data.frame(
#'   x = 1:20,
#'   y = 2 * (1:20) + rnorm(20, sd = 3)
#' )
#'
#' sc <- ms_scatterchart(data = dat, x = "x", y = "y")
#' sc <- chart_trendline(
#'   sc,
#'   type = "linear",
#'   display_equation = TRUE,
#'   display_r_squared = TRUE
#' )
chart_trendline <- function(
  x,
  series = NULL,
  type = c("linear", "poly", "exp", "log", "power", "movingAvg"),
  order = 2,
  period = 2,
  forward = 0,
  backward = 0,
  intercept = NULL,
  display_equation = FALSE,
  display_r_squared = FALSE,
  name = NULL,
  line = NULL
) {
  supported <- c("ms_barchart", "ms_linechart", "ms_scatterchart")
  if (!inherits(x, "ms_chart") || !class(x)[1] %in% supported) {
    stop(
      "`chart_trendline()` is only supported on 'ms_barchart', ",
      "'ms_linechart' and 'ms_scatterchart' objects.",
      call. = FALSE
    )
  }

  type <- match.arg(type)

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

  if (type == "poly") {
    if (length(order) != 1 || is.na(order) || order < 2 || order > 6) {
      stop("`order` must be a single integer between 2 and 6.", call. = FALSE)
    }
  }
  if (type == "movingAvg") {
    if (length(period) != 1 || is.na(period) || period < 2) {
      stop("`period` must be a single integer of at least 2.", call. = FALSE)
    }
  }

  if (!is.numeric(forward) || length(forward) != 1 || forward < 0) {
    stop("`forward` must be a single non-negative number.", call. = FALSE)
  }
  if (!is.numeric(backward) || length(backward) != 1 || backward < 0) {
    stop("`backward` must be a single non-negative number.", call. = FALSE)
  }

  if (!is.null(intercept)) {
    if (!type %in% c("linear", "poly", "exp")) {
      stop(
        "`intercept` is only valid for 'linear', 'poly' and 'exp' ",
        "trendlines.",
        call. = FALSE
      )
    }
    if (!is.numeric(intercept) || length(intercept) != 1 || is.na(intercept)) {
      stop("`intercept` must be a single numeric value or NULL.", call. = FALSE)
    }
  }

  if (type == "movingAvg" && (display_equation || display_r_squared)) {
    warning(
      "moving-average trendlines cannot display an equation or ",
      "R-squared value; those settings were ignored.",
      call. = FALSE
    )
    display_equation <- FALSE
    display_r_squared <- FALSE
  }

  if (!is.null(name) && (!is.character(name) || length(name) != 1)) {
    stop("`name` must be NULL or a single character string.", call. = FALSE)
  }

  spec <- list(
    type = type,
    order = as.integer(order),
    period = as.integer(period),
    forward = forward,
    backward = backward,
    intercept = intercept,
    display_equation = isTRUE(display_equation),
    display_r_squared = isTRUE(display_r_squared),
    name = name,
    line = line
  )

  if (is.null(x$trendlines)) {
    x$trendlines <- list()
  }
  for (s in series) {
    x$trendlines[[s]] <- spec
  }

  x
}

# Render a single trendline spec (or NULL) as an OOXML `c:trendline`
# fragment to be placed inside a `c:ser` element, after `c:dLbls` and
# before the category/value references.
trendline_pml <- function(spec) {
  if (is.null(spec)) {
    return("")
  }

  name_str <- ""
  if (!is.null(spec$name)) {
    name_str <- sprintf(
      "<c:name>%s</c:name>",
      htmlEscape(spec$name)
    )
  }

  sppr_str <- ""
  if (!is.null(spec$line)) {
    sppr_str <- ooxml_fp_border(spec$line, in_tags = c("c:spPr"))
  }

  order_str <- ""
  if (spec$type == "poly") {
    order_str <- sprintf("<c:order val=\"%.0f\"/>", spec$order)
  }

  period_str <- ""
  if (spec$type == "movingAvg") {
    period_str <- sprintf("<c:period val=\"%.0f\"/>", spec$period)
  }

  forward_str <- ""
  backward_str <- ""
  if (spec$type != "movingAvg") {
    forward_str <- sprintf("<c:forward val=\"%s\"/>", format_double(spec$forward))
    backward_str <- sprintf(
      "<c:backward val=\"%s\"/>",
      format_double(spec$backward)
    )
  }

  intercept_str <- ""
  if (!is.null(spec$intercept)) {
    intercept_str <- sprintf(
      "<c:intercept val=\"%s\"/>",
      format_double(spec$intercept)
    )
  }

  paste0(
    "<c:trendline>",
    name_str,
    sppr_str,
    sprintf("<c:trendlineType val=\"%s\"/>", spec$type),
    order_str,
    period_str,
    forward_str,
    backward_str,
    intercept_str,
    sprintf("<c:dispRSqr val=\"%.0f\"/>", as.integer(spec$display_r_squared)),
    sprintf("<c:dispEq val=\"%.0f\"/>", as.integer(spec$display_equation)),
    "</c:trendline>"
  )
}

format_double <- function(x) {
  format(x, trim = TRUE, scientific = FALSE, decimal.mark = ".")
}
