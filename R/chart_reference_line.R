#' @export
#' @title Add a reference / target line to a bar or line chart
#' @description Adds a horizontal reference (target) line at a constant value to
#' a bar or line chart. This is a common request for showing a budget, target,
#' threshold or average on top of the plotted series.
#'
#' The line is drawn natively by adding a constant-value line series that shares
#' the chart's category and value axes (the standard 'Microsoft Office'
#' technique for a target line), so it remains a real, editable chart element
#' rather than a drawn shape. Call the function several times to add more than
#' one reference line.
#' @param x an `ms_chart` object created with [ms_barchart()] or
#' [ms_linechart()].
#' @param value a single numeric value giving the position of the horizontal
#' line on the value axis.
#' @param label optional label for the line, shown in the legend. When `NULL`
#' (default), the numeric value is used.
#' @param colour,color line colour, a single colour name or hex string.
#' @param line_style line dash style, one of `"solid"`, `"dashed"` or
#' `"dotted"`.
#' @param line_width line width in points.
#' @return An updated `ms_chart` object.
#' @seealso [ms_barchart()], [ms_linechart()]
#' @examples
#' dat <- data.frame(
#'   name = c("A", "B", "C", "D", "E"),
#'   value = c(3, 8, 5, 9, 4),
#'   stringsAsFactors = FALSE
#' )
#'
#' bc <- ms_barchart(data = dat, x = "name", y = "value")
#' bc <- chart_reference_line(bc, value = 6, label = "Target")
chart_reference_line <- function(
  x,
  value,
  label = NULL,
  colour = "red",
  color = colour,
  line_style = c("dashed", "solid", "dotted"),
  line_width = 1.25
) {
  supported <- c("ms_barchart", "ms_linechart")
  if (!inherits(x, "ms_chart") || !class(x)[1] %in% supported) {
    stop(
      "`chart_reference_line()` is only supported on 'ms_barchart' and ",
      "'ms_linechart' objects.",
      call. = FALSE
    )
  }

  if (!is.numeric(value) || length(value) != 1 || is.na(value)) {
    stop("`value` must be a single numeric value.", call. = FALSE)
  }

  if (!is.null(label) && (!is.character(label) || length(label) != 1)) {
    stop("`label` must be a single character string or NULL.", call. = FALSE)
  }

  line_style <- match.arg(line_style)

  if (!is.numeric(line_width) || length(line_width) != 1 || line_width <= 0) {
    stop("`line_width` must be a single positive number.", call. = FALSE)
  }

  spec <- list(
    value = value,
    label = if (is.null(label)) format(value) else label,
    colour = color,
    line_style = line_style,
    line_width = line_width
  )

  if (is.null(x$reference_lines)) {
    x$reference_lines <- list()
  }
  x$reference_lines[[length(x$reference_lines) + 1]] <- spec
  x
}

# Emit an extra `<c:lineChart>` block holding one constant-value series per
# reference line. The block shares the chart's category and value axes so the
# lines render across the full plot width. Returns "" when there are none.
reference_lines_pml <- function(x, series, id_x, id_y) {
  lines <- x$reference_lines
  if (is.null(lines) || length(lines) == 0) {
    return("")
  }

  ncat <- length(series[[1]]$y$values)
  cat_xml <- cat_pml(x, series[[1]])
  base_idx <- length(series)

  ser_xml <- vapply(
    seq_along(lines),
    function(i) {
      spec <- lines[[i]]
      idx <- base_idx + i - 1L

      line_str <- ooxml_fp_border(
        fp_border(
          color = spec$colour,
          style = spec$line_style,
          width = spec$line_width
        ),
        in_tags = c("c:spPr")
      )

      pts <- paste0(
        sprintf(
          "<c:pt idx=\"%.0f\"><c:v>%s</c:v></c:pt>",
          seq_len(ncat) - 1L,
          format(spec$value, scientific = FALSE, trim = TRUE)
        ),
        collapse = ""
      )
      val_xml <- sprintf(
        paste0(
          "<c:val><c:numLit><c:formatCode>General</c:formatCode>",
          "<c:ptCount val=\"%.0f\"/>%s</c:numLit></c:val>"
        ),
        ncat,
        pts
      )

      paste0(
        "<c:ser>",
        sprintf("<c:idx val=\"%.0f\"/>", idx),
        sprintf("<c:order val=\"%.0f\"/>", idx),
        sprintf("<c:tx><c:v>%s</c:v></c:tx>", htmlEscape(spec$label)),
        line_str,
        "<c:marker><c:symbol val=\"none\"/></c:marker>",
        cat_xml,
        val_xml,
        "<c:smooth val=\"0\"/>",
        "</c:ser>"
      )
    },
    character(1)
  )

  paste0(
    "<c:lineChart>",
    "<c:grouping val=\"standard\"/>",
    "<c:varyColors val=\"0\"/>",
    paste0(ser_xml, collapse = ""),
    "<c:marker val=\"1\"/>",
    sprintf("<c:axId val=\"%s\"/>", id_x),
    sprintf("<c:axId val=\"%s\"/>", id_y),
    "</c:lineChart>"
  )
}
