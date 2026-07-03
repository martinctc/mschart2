#' @export
#' @title Set a base font for every text element of a chart
#' @description Applies a font family - and, optionally, a size, colour, bold or
#' italic setting - to *all* of a chart's text at once: the chart title, axis
#' titles, axis (tick) labels, the legend, the data table and data labels.
#'
#' The original workflow requires threading an [officer::fp_text()] through
#' every slot of [mschart_theme()] (`main_title`, `axis_title_x`,
#' `axis_title_y`, `axis_text_x`, `axis_text_y`, `legend_text`, `table_text`)
#' and, separately, the per-series data-label fonts. `chart_font()` collapses
#' that into a single call, which is the usual intent when a report needs, for
#' example, "everything in Calibri, not Arial".
#'
#' Only the properties you supply are changed; the others are preserved, so you
#' can switch the font family while keeping the theme's relative sizing (a
#' larger title, smaller axis labels, and so on).
#'
#' Call `chart_font()` *after* [chart_title()] and [chart_footer()] so that the
#' title, subtitle and footer fonts are restyled too.
#'
#' This works for the classical chart types ([ms_barchart()], [ms_linechart()],
#' [ms_scatterchart()], [ms_areachart()], [ms_piechart()]) as well as the
#' chartEx types (box plot, histogram, pareto, ...).
#' @param x an `ms_chart` object.
#' @param family font family (typeface) to apply to every text element, for
#' example `"Calibri"`, `"Segoe UI"` or `"Times New Roman"`. `NULL` (default)
#' leaves the family unchanged. Names containing spaces are fully supported.
#' @param size font size in points to apply to every text element. `NULL`
#' (default) preserves each element's existing size (recommended, so the
#' title stays larger than the axis labels). Hidden data labels (size 0) are
#' never un-hidden by this argument.
#' @param color font colour (for example `"gray20"` or `"#1F4E79"`). `NULL`
#' leaves colours unchanged.
#' @param bold,italic optional logicals to set bold / italic on every text
#' element. `NULL` leaves them unchanged.
#' @return An updated `ms_chart` object.
#' @seealso [chart_title()], [chart_labels()], [set_theme()], [mschart_theme()]
#' @examples
#' library(officer)
#'
#' dat <- data.frame(
#'   name = c("A", "B", "C"),
#'   value = c(3, 8, 5),
#'   stringsAsFactors = FALSE
#' )
#'
#' bc <- ms_barchart(data = dat, x = "name", y = "value")
#' bc <- chart_labels(bc, ylab = "Collaboration hours", xlab = "Organization")
#'
#' # Switch every text element to Calibri, keeping the theme's relative sizes.
#' bc <- chart_font(bc, family = "Calibri")
#'
#' # Or set a uniform size and colour as well.
#' bc <- chart_font(bc, family = "Segoe UI", size = 12, color = "gray20")
chart_font <- function(
  x,
  family = NULL,
  size = NULL,
  color = NULL,
  bold = NULL,
  italic = NULL
) {
  if (!inherits(x, "ms_chart")) {
    stop("`chart_font()` requires an 'ms_chart' object.", call. = FALSE)
  }

  if (!is.null(family) &&
    (!is.character(family) || length(family) != 1 || is.na(family))) {
    stop("`family` must be NULL or a single non-NA character string.",
      call. = FALSE
    )
  }
  if (!is.null(size) &&
    (!is.numeric(size) || length(size) != 1 || is.na(size) || size <= 0)) {
    stop("`size` must be NULL or a single positive number.", call. = FALSE)
  }
  if (!is.null(color) &&
    (!is.character(color) || length(color) != 1 || is.na(color))) {
    stop("`color` must be NULL or a single non-NA character string.",
      call. = FALSE
    )
  }
  if (!is.null(bold) && (!is.logical(bold) || length(bold) != 1 ||
    is.na(bold))) {
    stop("`bold` must be NULL or a single TRUE/FALSE.", call. = FALSE)
  }
  if (!is.null(italic) && (!is.logical(italic) || length(italic) != 1 ||
    is.na(italic))) {
    stop("`italic` must be NULL or a single TRUE/FALSE.", call. = FALSE)
  }

  if (is.null(family) && is.null(size) && is.null(color) &&
    is.null(bold) && is.null(italic)) {
    stop(
      "Supply at least one of `family`, `size`, `color`, `bold` or `italic`.",
      call. = FALSE
    )
  }

  # Theme text slots: always safe to restyle (visibility is not size-driven).
  theme_slots <- c(
    "main_title", "legend_text", "table_text",
    "axis_title_x", "axis_title_y", "axis_text_x", "axis_text_y"
  )
  for (slot in theme_slots) {
    fp <- x$theme[[slot]]
    if (inherits(fp, "fp_text")) {
      x$theme[[slot]] <- restyle_fp(
        fp, family, size, color, bold, italic,
        allow_size = TRUE
      )
    }
  }

  # Per-series data-label fonts. Only apply `size` where the label is already
  # visible (size > 0), so hidden labels stay hidden.
  labels_fp <- x$series_settings$labels_fp
  if (!is.null(labels_fp)) {
    for (nm in names(labels_fp)) {
      fp <- labels_fp[[nm]]
      if (inherits(fp, "fp_text")) {
        visible <- isTRUE(fp$font.size > 0)
        labels_fp[[nm]] <- restyle_fp(
          fp, family, size, color, bold, italic,
          allow_size = visible
        )
      }
    }
    x$series_settings$labels_fp <- labels_fp
  }

  # Rich title / subtitle fonts set via chart_title(). The main title font
  # falls back to the theme's `main_title` (already restyled above) when
  # `title_fp` is NULL, so only restyle it when explicitly set. The subtitle
  # has its own default that lives outside the theme, so materialise it before
  # restyling to keep the whole title block on one font.
  if (!is.null(x$title_settings)) {
    if (inherits(x$title_settings$title_fp, "fp_text")) {
      x$title_settings$title_fp <- restyle_fp(
        x$title_settings$title_fp, family, size, color, bold, italic
      )
    }
    if (!is.null(x$title_settings$subtitle)) {
      sub_fp <- x$title_settings$subtitle_fp %||%
        fp_text(font.size = 14, italic = TRUE, color = "gray40")
      x$title_settings$subtitle_fp <- restyle_fp(
        sub_fp, family, size, color, bold, italic
      )
    }
  }

  # Footer font set via chart_footer(); materialise its default so the footer
  # follows the chosen font too.
  if (!is.null(x$footer_settings)) {
    foot_fp <- x$footer_settings$footer_fp %||%
      fp_text(font.size = 10, color = "gray40")
    x$footer_settings$footer_fp <- restyle_fp(
      foot_fp, family, size, color, bold, italic
    )
  }

  x
}

# Return a copy of an fp_text with the supplied properties overridden. NULL
# properties are left untouched. When `allow_size` is FALSE the `size` argument
# is ignored (used to keep hidden data labels hidden). The font family is
# applied to every family field so the typeface changes consistently across
# latin / complex-script / east-asian runs.
restyle_fp <- function(
  fp,
  family,
  size,
  color,
  bold,
  italic,
  allow_size = TRUE
) {
  if (!is.null(family)) {
    for (fld in c(
      "font.family", "hansi.family", "eastasia.family", "cs.family"
    )) {
      if (fld %in% names(fp)) {
        fp[[fld]] <- family
      }
    }
  }
  if (!is.null(size) && allow_size) {
    fp$font.size <- size
    if ("font.size.cs" %in% names(fp)) {
      fp$font.size.cs <- size
    }
  }
  if (!is.null(color)) {
    fp$color <- color
  }
  if (!is.null(bold)) {
    fp$bold <- bold
    if ("bold.cs" %in% names(fp)) {
      fp$bold.cs <- bold
    }
  }
  if (!is.null(italic)) {
    fp$italic <- italic
  }
  fp
}
