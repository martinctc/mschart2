#' @export
#' @title Show and style data-label leader lines
#' @description Enable native leader lines for a chart's data labels and,
#' optionally, style the connecting line. Leader lines join a data label to
#' its data point and are especially useful on pie and doughnut charts when
#' labels are pushed outside the slices (`position = "outEnd"`).
#'
#' The original `mschart` could not turn these on (see the "Sorry, no"
#' response on ardata-fr/mschart issue #69); this exposes the native
#' `c:showLeaderLines` / `c:leaderLines` chart elements.
#'
#' @param x an `ms_chart` object.
#' @param show `logical(1)`: whether to display leader lines. Default `TRUE`.
#' @param line an [officer::fp_border()] describing the leader-line stroke
#' (colour, width, style). Optional; when omitted Office uses its default
#' leader-line style.
#'
#' @details
#' Leader lines are honoured by Office primarily on pie and doughnut charts.
#' They are emitted into the group data-label settings, so call
#' [chart_data_labels()] first (for example to show values and move them
#' `outEnd`) and then `chart_labels_leaders()`.
#'
#' @return An `ms_chart` object.
#'
#' @examples
#' library(officer)
#'
#' pie_data <- data.frame(
#'   segment = c("Alpha", "Beta", "Gamma", "Delta"),
#'   share = c(30, 25, 20, 25),
#'   stringsAsFactors = FALSE
#' )
#' pie <- ms_piechart(data = pie_data, x = "segment", y = "share")
#' pie <- chart_data_labels(pie, show_percent = TRUE, position = "outEnd")
#' pie <- chart_labels_leaders(pie, line = fp_border(color = "gray50", width = 1))
#'
#' doc <- read_pptx()
#' doc <- add_slide(doc, "Title and Content", "Office Theme")
#' doc <- ph_with(doc, pie, location = ph_location_fullsize())
#' print(doc, target = tempfile(fileext = ".pptx"))
#' @seealso [chart_data_labels()], [chart_labels_text()]
chart_labels_leaders <- function(x, show = TRUE, line = NULL) {
  if (!inherits(x, "ms_chart")) {
    stop("`x` must be an ms_chart object.", call. = FALSE)
  }
  if (!is.logical(show) || length(show) != 1L || is.na(show)) {
    stop("`show` must be a single TRUE or FALSE.", call. = FALSE)
  }
  if (!is.null(line) && !inherits(line, "fp_border")) {
    stop("`line` must be an officer::fp_border() object or NULL.", call. = FALSE)
  }

  x$label_settings$show_leader_lines <- show
  x$label_settings$leader_lines_fp <- line
  x
}

# Leader-line fragment for a group <c:dLbls>. Returns "" unless
# chart_labels_leaders() has switched it on.
leader_lines_pml <- function(settings) {
  if (is.null(settings) || is.null(settings$show_leader_lines)) {
    return("")
  }
  show_val <- as.integer(isTRUE(settings$show_leader_lines))
  lines_xml <- ""
  if (!is.null(settings$leader_lines_fp)) {
    sppr <- ooxml_fp_border(settings$leader_lines_fp, in_tags = c("c:spPr"))
    if (nzchar(sppr)) {
      lines_xml <- paste0("<c:leaderLines>", sppr, "</c:leaderLines>")
    }
  }
  paste0(
    sprintf("<c:showLeaderLines val=\"%d\"/>", show_val),
    lines_xml
  )
}
