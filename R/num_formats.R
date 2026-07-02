#' @title Axis and label number-format helpers
#' @name num_formats
#' @description A family of small helpers that build Excel/Office number
#' format codes for common presentation needs (percentages, thousands /
#' millions / billions scaling, currency, plain numbers and scientific
#' notation). They return a plain character string suitable for the
#' `num_fmt` argument of [chart_ax_x()], [chart_ax_y()] and
#' [chart_data_labels()].
#'
#' The original `mschart` only accepted raw Excel format codes, which are
#' powerful but awkward to write by hand (see issue #98). These helpers
#' wrap the most common cases so that, for example, a "12,300,000" axis can
#' be shown as "12.3M" with `fmt_millions(1)`.
#'
#' @param decimals number of decimal places to display. Default `0`.
#' @param suffix text appended after the (scaled) number. Provide your own
#' unit label, or `NULL` to omit it. Defaults are `"K"`, `"M"` and `"B"`
#' for `fmt_thousands()`, `fmt_millions()` and `fmt_billions()`.
#' @param thousands if `TRUE` (default) group digits with a thousands
#' separator (`#,##0`); if `FALSE` use a plain `0` integer group.
#' @param symbol currency symbol to place before the number, e.g. `"$"`,
#' `"\u00a3"`, `"\u20ac"`. For locale-aware symbols you can pass an Excel
#' currency token such as `"[$\u20ac-407]"`.
#' @param symbol_after if `TRUE`, place the currency `symbol` after the
#' number instead of before it. Default `FALSE`.
#' @param negative_parens if `TRUE`, render negative numbers in parentheses
#' (accounting style) rather than with a minus sign. Default `FALSE`.
#'
#' @details
#' Excel scales a number by 1000 for every trailing comma placed after the
#' integer part of a format code. `fmt_thousands()`, `fmt_millions()` and
#' `fmt_billions()` use one, two and three trailing commas respectively and
#' append a unit suffix, so the axis keeps showing compact numbers while the
#' underlying data stays unscaled.
#'
#' Note that these helpers return format codes only; they do not modify a
#' chart. Pass the result to a `num_fmt` argument.
#'
#' @return A length-one character vector containing an Office number format
#' code.
#'
#' @examples
#' fmt_percent(1)      # "0.0%"
#' fmt_thousands()     # "#,##0,\"K\""
#' fmt_millions(1)     # "#,##0.0,,\"M\""
#' fmt_currency()      # "$#,##0.00"
#' fmt_number(2)       # "#,##0.00"
#'
#' library(officer)
#' lc <- ms_linechart(
#'   data = data.frame(x = 1:3, y = c(1.2e6, 3.4e6, 2.1e6)),
#'   x = "x", y = "y"
#' )
#' lc <- chart_ax_y(lc, num_fmt = fmt_millions(1))
#' @seealso [chart_ax_x()], [chart_ax_y()], [chart_data_labels()]
NULL

# integer group token, optionally with the thousands separator
.fmt_group <- function(thousands) {
  if (isTRUE(thousands)) "#,##0" else "0"
}

# ".00" fractional part for a given number of decimals (empty when 0)
.fmt_decimals <- function(decimals) {
  decimals <- as.integer(decimals)
  if (is.na(decimals) || decimals < 0L) {
    stop("`decimals` must be a non-negative integer.", call. = FALSE)
  }
  if (decimals == 0L) "" else paste0(".", strrep("0", decimals))
}

# wrap a positive-number pattern so negatives use parentheses when asked
.fmt_wrap_negative <- function(pattern, negative_parens) {
  if (isTRUE(negative_parens)) {
    paste0(pattern, ";(", pattern, ")")
  } else {
    pattern
  }
}

#' @rdname num_formats
#' @export
fmt_number <- function(decimals = 0, thousands = TRUE, negative_parens = FALSE) {
  pattern <- paste0(.fmt_group(thousands), .fmt_decimals(decimals))
  .fmt_wrap_negative(pattern, negative_parens)
}

#' @rdname num_formats
#' @export
fmt_percent <- function(decimals = 0) {
  paste0("0", .fmt_decimals(decimals), "%")
}

# shared scaling builder for thousands / millions / billions
.fmt_scaled <- function(decimals, suffix, commas) {
  suffix_txt <- if (is.null(suffix) || !nzchar(suffix)) {
    ""
  } else {
    paste0("\"", suffix, "\"")
  }
  paste0("#,##0", .fmt_decimals(decimals), strrep(",", commas), suffix_txt)
}

#' @rdname num_formats
#' @export
fmt_thousands <- function(decimals = 0, suffix = "K") {
  .fmt_scaled(decimals, suffix, 1L)
}

#' @rdname num_formats
#' @export
fmt_millions <- function(decimals = 0, suffix = "M") {
  .fmt_scaled(decimals, suffix, 2L)
}

#' @rdname num_formats
#' @export
fmt_billions <- function(decimals = 0, suffix = "B") {
  .fmt_scaled(decimals, suffix, 3L)
}

#' @rdname num_formats
#' @export
fmt_currency <- function(
  symbol = "$",
  decimals = 2,
  thousands = TRUE,
  symbol_after = FALSE,
  negative_parens = FALSE
) {
  body <- paste0(.fmt_group(thousands), .fmt_decimals(decimals))
  pattern <- if (isTRUE(symbol_after)) {
    paste0(body, symbol)
  } else {
    paste0(symbol, body)
  }
  .fmt_wrap_negative(pattern, negative_parens)
}

#' @rdname num_formats
#' @export
fmt_scientific <- function(decimals = 2) {
  paste0("0", .fmt_decimals(decimals), "E+00")
}
