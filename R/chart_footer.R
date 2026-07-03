#' @export
#' @title Add a footer (source note) to a chart
#' @description Adds a footer - a small line of text such as a data source or
#' caption - to the bottom of a chart. Footers are a common request for report
#' charts (for example `"Source: internal data, 2024"`).
#'
#' A chart footer is not a native chart element, so it is rendered the way
#' 'Microsoft Office' itself stores drawn chart text: as a text box in the
#' chart's user-shapes drawing part (`c:userShapes`). The footer therefore
#' travels with the chart, opens without repair, and stays editable in
#' PowerPoint, Word and Excel.
#'
#' Pair it with [chart_title()] (title + subtitle) to reproduce the classic
#' title / subtitle / footer layout.
#' @param x an `ms_chart` object created with a classical constructor
#' ([ms_barchart()], [ms_linechart()], [ms_scatterchart()], [ms_areachart()],
#' [ms_piechart()], ...). ChartEx charts (box plot, histogram, pareto, ...)
#' are not supported.
#' @param text the footer text, a single character string. Use `NULL` to
#' remove a previously set footer.
#' @param align horizontal alignment of the footer text, one of `"left"`
#' (default), `"center"` or `"right"`.
#' @param footer_fp an [officer::fp_text()] controlling the footer font. When
#' `NULL` (default), a small grey style is used.
#' @param top optional vertical position of the top of the footer box as a
#' fraction of the chart height (0-1). Larger values push the footer lower.
#' Defaults to `0.93` (a thin strip along the bottom edge).
#' @return An updated `ms_chart` object.
#' @seealso [chart_title()], [chart_labels()]
#' @examples
#' library(officer)
#'
#' dat <- data.frame(
#'   name = c("A", "B", "C", "D"),
#'   value = c(3, 8, 5, 9),
#'   stringsAsFactors = FALSE
#' )
#'
#' bc <- ms_barchart(data = dat, x = "name", y = "value")
#' bc <- chart_title(bc, title = "Quarterly revenue", subtitle = "EUR m")
#' bc <- chart_footer(bc, text = "Source: internal data, 2024")
chart_footer <- function(
  x,
  text,
  align = c("left", "center", "right"),
  footer_fp = NULL,
  top = NULL
) {
  if (!inherits(x, "ms_chart")) {
    stop("`chart_footer()` requires an 'ms_chart' object.", call. = FALSE)
  }
  if (inherits(x, "ms_chart_ex")) {
    stop(
      "`chart_footer()` is not supported on chartEx charts (box plot, ",
      "histogram, pareto, funnel, waterfall, treemap, sunburst).",
      call. = FALSE
    )
  }

  if (is.null(text)) {
    x$footer_settings <- NULL
    return(x)
  }

  if (!is.character(text) || length(text) != 1 || is.na(text)) {
    stop("`text` must be NULL or a single non-NA character string.",
      call. = FALSE
    )
  }

  align <- match.arg(align)

  if (!is.null(footer_fp) && !inherits(footer_fp, "fp_text")) {
    stop("`footer_fp` must be an `officer::fp_text()` object or NULL.",
      call. = FALSE
    )
  }

  if (!is.null(top)) {
    if (!is.numeric(top) || length(top) != 1 || is.na(top) || top < 0 ||
      top > 1) {
      stop("`top` must be a single number between 0 and 1.", call. = FALSE)
    }
  }

  x$footer_settings <- list(
    text = text,
    align = align,
    footer_fp = footer_fp,
    top = top
  )
  x
}

# Reference element injected into <c:chartSpace> pointing at the user-shapes
# drawing part. The relationship id is fixed (see write_footer_user_shapes).
footer_user_shapes_ref <- function(rel_id = "rId2") {
  sprintf(
    paste0(
      "<c:userShapes ",
      "xmlns:c=\"http://schemas.openxmlformats.org/drawingml/2006/chart\" ",
      "xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships\" ",
      "r:id=\"%s\"/>"
    ),
    rel_id
  )
}

# Build the standalone user-shapes drawing part: a relative-sized text box
# anchored along the bottom edge of the chart holding the footer text.
footer_drawing_xml <- function(settings) {
  algn <- title_algn(settings$align)
  fp <- settings$footer_fp %||% fp_text(font.size = 10, color = "gray40")
  rpr <- format(fp, type = "pml")
  y_from <- settings$top %||% 0.93

  paste0(
    "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>",
    "<c:userShapes ",
    "xmlns:c=\"http://schemas.openxmlformats.org/drawingml/2006/chart\">",
    "<cdr:relSizeAnchor ",
    "xmlns:cdr=\"http://schemas.openxmlformats.org/drawingml/2006/chartDrawing\" ",
    "xmlns:a=\"http://schemas.openxmlformats.org/drawingml/2006/main\">",
    sprintf(
      "<cdr:from><cdr:x>0</cdr:x><cdr:y>%g</cdr:y></cdr:from>",
      y_from
    ),
    "<cdr:to><cdr:x>1</cdr:x><cdr:y>1</cdr:y></cdr:to>",
    "<cdr:sp macro=\"\" textlink=\"\">",
    "<cdr:nvSpPr>",
    "<cdr:cNvPr id=\"2\" name=\"Footer\"/>",
    "<cdr:cNvSpPr txBox=\"1\"/>",
    "</cdr:nvSpPr>",
    "<cdr:spPr>",
    "<a:xfrm><a:off x=\"0\" y=\"0\"/><a:ext cx=\"0\" cy=\"0\"/></a:xfrm>",
    "<a:prstGeom prst=\"rect\"><a:avLst/></a:prstGeom>",
    "<a:noFill/>",
    "</cdr:spPr>",
    "<cdr:txBody>",
    "<a:bodyPr vertOverflow=\"clip\" wrap=\"square\" rtlCol=\"0\" anchor=\"t\"/>",
    "<a:lstStyle/>",
    sprintf(
      "<a:p><a:pPr algn=\"%s\"/><a:r>%s<a:t>%s</a:t></a:r></a:p>",
      algn,
      rpr,
      htmlEscape(settings$text)
    ),
    "</cdr:txBody>",
    "</cdr:sp>",
    "</cdr:relSizeAnchor>",
    "</c:userShapes>"
  )
}

# Write the user-shapes drawing part next to the chart part, register its
# content type, and return the <Relationship> fragment for the chart's .rels.
# Returns "" when the chart has no footer. `charts_dir` is the physical chart
# folder; `part_root` is the package-relative chart folder (e.g. /ppt/charts).
write_footer_user_shapes <- function(
  value,
  charts_dir,
  content_type,
  part_root = "/ppt/charts",
  rel_id = "rId2"
) {
  if (is.null(value$footer_settings)) {
    return("")
  }

  drawings_dir <- file.path(dirname(charts_dir), "drawings")
  dir.create(drawings_dir, recursive = TRUE, showWarnings = FALSE)
  drawing_file <- tempfile(
    tmpdir = drawings_dir,
    pattern = "drawing",
    fileext = ".xml"
  )
  writeLines(
    footer_drawing_xml(value$footer_settings),
    drawing_file,
    useBytes = TRUE
  )

  drawings_root <- sub("charts$", "drawings", part_root)
  content_type$add_override(
    value = setNames(
      "application/vnd.openxmlformats-officedocument.drawingml.chartshapes+xml",
      file.path(drawings_root, basename(drawing_file))
    )
  )

  sprintf(
    paste0(
      "<Relationship Id=\"%s\" ",
      "Type=\"http://schemas.openxmlformats.org/officeDocument/2006/",
      "relationships/chartUserShapes\" Target=\"../drawings/%s\"/>"
    ),
    rel_id,
    basename(drawing_file)
  )
}
