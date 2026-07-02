#' @export
#' @title Rich chart title, subtitle and alignment
#' @description Gives fine-grained control over a chart's title block: set the
#' title text, add a subtitle line, control the horizontal alignment of the
#' text, overlay the title on the plot area, rotate it, position it manually,
#' and style the title and subtitle independently.
#'
#' The subtitle is rendered as a second native paragraph inside the same
#' `c:title` element (the way 'Microsoft Office' shows a title with a subtitle
#' line), so it stays a real, editable chart title rather than a drawn shape.
#'
#' This complements [chart_labels()], which only sets the plain title text.
#' `chart_title()` supersedes any title previously set with `chart_labels()`.
#' @param x an `ms_chart` object.
#' @param title title text. Use `NULL` to keep an existing title (for example
#' one set with [chart_labels()]) while changing other options, or `""` /
#' `character(0)` behaviour is not allowed - pass a single string.
#' @param subtitle optional subtitle text shown on a second line under the
#' title. Use `NULL` (default) for no subtitle.
#' @param align horizontal alignment of the title (and subtitle) text, one of
#' `"center"` (default), `"left"` or `"right"`. This closes the long-standing
#' request for left-aligned titles.
#' @param overlay if `TRUE`, the title overlays the plot area instead of
#' reserving space above it. Default `FALSE`.
#' @param rotation optional text rotation in degrees, between -90 and 90. Use
#' `NULL` (default) for horizontal text.
#' @param position optional manual position for the title as a numeric vector
#' `c(x, y)` of fractions of the chart area (0-1) giving the top-left corner.
#' Use `NULL` (default) to let Office place the title automatically.
#' @param title_fp an [officer::fp_text()] controlling the title font. When
#' `NULL` (default), the theme's `main_title` style is used.
#' @param subtitle_fp an [officer::fp_text()] controlling the subtitle font.
#' When `NULL` (default), a smaller, lighter style derived from the title is
#' used.
#' @return An updated `ms_chart` object.
#' @seealso [chart_labels()], [ms_barchart()]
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
#' bc <- chart_title(
#'   bc,
#'   title = "Quarterly revenue",
#'   subtitle = "in millions of euros",
#'   align = "left"
#' )
chart_title <- function(
  x,
  title = NULL,
  subtitle = NULL,
  align = c("center", "left", "right"),
  overlay = FALSE,
  rotation = NULL,
  position = NULL,
  title_fp = NULL,
  subtitle_fp = NULL
) {
  if (!inherits(x, "ms_chart")) {
    stop("`chart_title()` requires an 'ms_chart' object.", call. = FALSE)
  }
  if (inherits(x, "ms_chart_ex")) {
    stop(
      "`chart_title()` is not supported on chartEx charts (box plot, ",
      "histogram, pareto, funnel, waterfall, treemap, sunburst). Use ",
      "`chart_labels(title = ...)` for those.",
      call. = FALSE
    )
  }

  align <- match.arg(align)

  if (!is.null(title) && (!is.character(title) || length(title) != 1 ||
    is.na(title))) {
    stop("`title` must be NULL or a single non-NA character string.",
      call. = FALSE
    )
  }
  if (!is.null(subtitle) && (!is.character(subtitle) || length(subtitle) != 1 ||
    is.na(subtitle))) {
    stop("`subtitle` must be NULL or a single non-NA character string.",
      call. = FALSE
    )
  }

  if (!is.logical(overlay) || length(overlay) != 1 || is.na(overlay)) {
    stop("`overlay` must be a single logical value.", call. = FALSE)
  }

  if (!is.null(rotation)) {
    if (!is.numeric(rotation) || length(rotation) != 1 || is.na(rotation) ||
      rotation < -90 || rotation > 90) {
      stop("`rotation` must be a single number between -90 and 90.",
        call. = FALSE
      )
    }
  }

  if (!is.null(position)) {
    if (!is.numeric(position) || length(position) != 2 || anyNA(position) ||
      any(position < 0) || any(position > 1)) {
      stop(
        "`position` must be a numeric vector c(x, y) with values between ",
        "0 and 1.",
        call. = FALSE
      )
    }
  }

  if (!is.null(title_fp) && !inherits(title_fp, "fp_text")) {
    stop("`title_fp` must be an `officer::fp_text()` object or NULL.",
      call. = FALSE
    )
  }
  if (!is.null(subtitle_fp) && !inherits(subtitle_fp, "fp_text")) {
    stop("`subtitle_fp` must be an `officer::fp_text()` object or NULL.",
      call. = FALSE
    )
  }

  if (!is.null(title)) {
    x$labels[["title"]] <- title
  }

  x$title_settings <- list(
    subtitle = subtitle,
    align = align,
    overlay = isTRUE(overlay),
    rotation = rotation,
    position = position,
    title_fp = title_fp,
    subtitle_fp = subtitle_fp
  )
  x
}

# Map an alignment keyword to the DrawingML `algn` attribute value.
title_algn <- function(align) {
  switch(align, center = "ctr", left = "l", right = "r", "ctr")
}

# Build one <a:p> paragraph for the title rich text: paragraph alignment plus
# a single styled run. `rpr` is the run-property XML from format(fp_text).
title_paragraph_pml <- function(text, rpr, algn) {
  sprintf(
    paste0(
      "<a:p><a:pPr algn=\"%s\"><a:defRPr/></a:pPr>",
      "<a:r>%s<a:t>%s</a:t></a:r></a:p>"
    ),
    algn,
    rpr,
    htmlEscape(text)
  )
}

# Assemble the full <c:title> element from the settings stored by
# chart_title(). `ns` carries the c:/a: namespace declarations, `theme`
# supplies the default title style, and `title_text` is the resolved title.
rich_title_pml <- function(settings, theme, ns, title_text) {
  algn <- title_algn(settings$align)

  title_fp <- settings$title_fp %||% theme[["main_title"]]
  title_rpr <- format(title_fp, type = "pml")

  paragraphs <- title_paragraph_pml(title_text %||% "", title_rpr, algn)

  if (!is.null(settings$subtitle)) {
    subtitle_fp <- settings$subtitle_fp %||%
      fp_text(font.size = 14, italic = TRUE, color = "gray40")
    subtitle_rpr <- format(subtitle_fp, type = "pml")
    paragraphs <- paste0(
      paragraphs,
      title_paragraph_pml(settings$subtitle, subtitle_rpr, algn)
    )
  }

  if (is.null(settings$rotation)) {
    body_pr <- "<a:bodyPr/>"
  } else {
    body_pr <- sprintf(
      "<a:bodyPr rot=\"%.0f\" spcFirstLastPara=\"1\" vertOverflow=\"ellipsis\" vert=\"horz\" wrap=\"square\" anchor=\"ctr\" anchorCtr=\"1\"/>",
      settings$rotation * 60000
    )
  }

  if (is.null(settings$position)) {
    layout <- "<c:layout/>"
  } else {
    layout <- sprintf(
      paste0(
        "<c:layout><c:manualLayout>",
        "<c:xMode val=\"edge\"/><c:yMode val=\"edge\"/>",
        "<c:x val=\"%g\"/><c:y val=\"%g\"/>",
        "</c:manualLayout></c:layout>"
      ),
      settings$position[1],
      settings$position[2]
    )
  }

  sprintf(
    paste0(
      "<c:title %s><c:tx><c:rich>%s<a:lstStyle/>%s</c:rich></c:tx>",
      "%s<c:overlay val=\"%d\"/></c:title>"
    ),
    ns,
    body_pr,
    paragraphs,
    layout,
    as.integer(settings$overlay)
  )
}
