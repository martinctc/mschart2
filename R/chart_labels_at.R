#' @export
#' @title Delete or restyle individual data labels
#' @description Override the data label of specific points in a series:
#' hide selected labels, or give them their own number format, position or
#' text formatting. This exposes per-point `c:dLbl` elements (with
#' `c:delete` or point-level styling), which the original `mschart` declined
#' to implement (ardata-fr/mschart issues #62 and #67, "I will not implement
#' this").
#'
#' @param x an `ms_chart` object.
#' @param index integer vector of 1-based point positions (categories) whose
#' labels should be overridden.
#' @param series character vector of series names to target. Use `NULL`
#' (default) to apply to every series. For an ungrouped chart the single
#' series is named after the `y` column.
#' @param delete `logical(1)`: if `TRUE`, hide the labels at `index`
#' (emitting `c:delete`). When `TRUE`, the styling arguments are ignored.
#' @param num_fmt optional number format code for the selected labels (see
#' the [num_formats] helpers). Inherits the series/plot format when `NULL`.
#' @param position optional data label position for the selected labels
#' (one of the positions accepted by [chart_data_labels()]). Only applied
#' for chart types that support explicit label positions.
#' @param text an optional [officer::fp_text()] controlling the font,
#' colour, size and weight of the selected labels.
#'
#' @details
#' Restyling (as opposed to deleting) only changes the *appearance* of
#' labels that are already displayed, so enable the labels first with
#' [chart_data_labels()] (for example `show_val = TRUE`). Repeated calls
#' accumulate: overriding the same point again replaces its previous
#' override.
#'
#' @return An `ms_chart` object.
#'
#' @examples
#' library(officer)
#'
#' dat <- data.frame(
#'   name = c("A", "B", "C", "D", "E"),
#'   value = c(3, 8, 5, 9, 4),
#'   stringsAsFactors = FALSE
#' )
#' bc <- ms_barchart(data = dat, x = "name", y = "value")
#' bc <- chart_data_labels(bc, show_val = TRUE, position = "outEnd")
#'
#' # hide the label on the first bar, and highlight the peak (4th) in red
#' bc <- chart_labels_at(bc, index = 1, delete = TRUE)
#' bc <- chart_labels_at(
#'   bc, index = 4,
#'   text = fp_text(color = "red", bold = TRUE, font.size = 14)
#' )
#'
#' doc <- read_pptx()
#' doc <- add_slide(doc, "Title and Content", "Office Theme")
#' doc <- ph_with(doc, bc, location = ph_location_fullsize())
#' print(doc, target = tempfile(fileext = ".pptx"))
#' @seealso [chart_data_labels()], [chart_labels_text()], [num_formats]
chart_labels_at <- function(
  x,
  index,
  series = NULL,
  delete = FALSE,
  num_fmt = NULL,
  position = NULL,
  text = NULL
) {
  if (!inherits(x, "ms_chart")) {
    stop("`x` must be an ms_chart object.", call. = FALSE)
  }
  index <- as.integer(index)
  if (length(index) < 1L || anyNA(index) || any(index < 1L)) {
    stop("`index` must be one or more positive integers.", call. = FALSE)
  }
  if (!is.logical(delete) || length(delete) != 1L || is.na(delete)) {
    stop("`delete` must be a single TRUE or FALSE.", call. = FALSE)
  }
  if (!is.null(text) && !inherits(text, "fp_text")) {
    stop("`text` must be an officer::fp_text() object or NULL.", call. = FALSE)
  }
  if (!is.null(num_fmt) && (!is.character(num_fmt) || length(num_fmt) != 1L)) {
    stop("`num_fmt` must be a single character string or NULL.", call. = FALSE)
  }

  available <- names(x$series_settings$colour)
  if (is.null(series)) {
    series <- available
  } else {
    unknown <- setdiff(series, available)
    if (length(unknown) > 0) {
      stop(
        "unknown series name(s): ",
        paste(shQuote(unknown), collapse = ", "),
        ". Available: ",
        paste(shQuote(available), collapse = ", "),
        ".",
        call. = FALSE
      )
    }
  }

  overrides <- x$dlbl_overrides %||% list()
  for (s in series) {
    cur <- overrides[[s]] %||% list()
    for (i in index) {
      spec <- list(
        index = as.integer(i - 1L),
        delete = isTRUE(delete),
        num_fmt = num_fmt,
        position = position,
        text = text
      )
      cur[[as.character(i)]] <- spec
    }
    overrides[[s]] <- cur
  }
  x$dlbl_overrides <- overrides
  x
}

# One <c:dLbl> for a single point override.
single_dlbl_pml <- function(p, group, with_position = TRUE) {
  idx <- sprintf("<c:idx val=\"%d\"/>", p$index)
  if (isTRUE(p$delete)) {
    return(paste0("<c:dLbl>", idx, "<c:delete val=\"1\"/></c:dLbl>"))
  }

  num_fmt <- p$num_fmt %||% group$num_fmt
  numfmt_xml <- sprintf(
    "<c:numFmt formatCode=\"%s\" sourceLinked=\"0\"/>",
    htmlEscape(num_fmt, attribute = TRUE)
  )
  txpr <- if (!is.null(p$text)) ooxml_txpr(p$text) else ""
  pos_xml <- ""
  if (with_position) {
    pos <- p$position %||% group$position
    pos_xml <- sprintf("<c:dLblPos val=\"%s\"/>", pos)
  }

  paste0(
    "<c:dLbl>",
    idx,
    numfmt_xml,
    txpr,
    pos_xml,
    sprintf("<c:showLegendKey val=\"%.0f\"/>", as.integer(group$show_legend_key)),
    sprintf("<c:showVal val=\"%.0f\"/>", as.integer(group$show_val)),
    sprintf("<c:showCatName val=\"%.0f\"/>", as.integer(group$show_cat_name)),
    sprintf("<c:showSerName val=\"%.0f\"/>", as.integer(group$show_serie_name)),
    sprintf("<c:showPercent val=\"%.0f\"/>", as.integer(group$show_percent)),
    "<c:showBubbleSize val=\"0\"/>",
    "</c:dLbl>"
  )
}

# All per-point <c:dLbl> entries for a series, ordered by point index.
# These must precede the group-level properties inside <c:dLbls>.
dlbl_points_pml <- function(points, group, with_position = TRUE) {
  if (is.null(points) || length(points) == 0L) {
    return("")
  }
  ord <- order(vapply(points, function(p) p$index, integer(1)))
  points <- points[ord]
  out <- vapply(
    points,
    function(p) single_dlbl_pml(p, group, with_position),
    character(1)
  )
  paste0(out, collapse = "")
}
