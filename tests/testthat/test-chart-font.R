chart_font_data <- function() {
  data.frame(
    name = c("A", "B", "C"),
    value = c(3, 8, 5),
    stringsAsFactors = FALSE
  )
}

# All latin typefaces present in a formatted chart.
chart_font_typefaces <- function(chart) {
  xml <- format(chart, id_x = "1", id_y = "2", sheetname = "sheet1")
  doc <- xml2::read_xml(xml)
  unique(xml2::xml_attr(xml2::xml_find_all(doc, "//a:latin"), "typeface"))
}

test_that("chart_font sets one family across every text element", {
  bc <- ms_barchart(data = chart_font_data(), x = "name", y = "value")
  bc <- chart_labels(bc, title = "T", xlab = "X", ylab = "Y")
  bc <- chart_data_labels(bc, show_val = TRUE)
  bc <- chart_font(bc, family = "Calibri")

  expect_equal(chart_font_typefaces(bc), "Calibri")
})

test_that("chart_font preserves relative sizes when size is not given", {
  bc <- ms_barchart(data = chart_font_data(), x = "name", y = "value")
  before_title <- bc$theme$main_title$font.size
  before_axis <- bc$theme$axis_text_x$font.size

  bc <- chart_font(bc, family = "Calibri")

  expect_equal(bc$theme$main_title$font.size, before_title)
  expect_equal(bc$theme$axis_text_x$font.size, before_axis)
  expect_equal(bc$theme$main_title$font.family, "Calibri")
  expect_equal(bc$theme$axis_text_x$font.family, "Calibri")
})

test_that("chart_font applies a uniform size when requested", {
  bc <- ms_barchart(data = chart_font_data(), x = "name", y = "value")
  bc <- chart_font(bc, family = "Arial", size = 13)

  expect_equal(bc$theme$main_title$font.size, 13)
  expect_equal(bc$theme$axis_title_x$font.size, 13)
  expect_equal(bc$theme$axis_text_y$font.size, 13)
  expect_equal(bc$theme$legend_text$font.size, 13)
})

test_that("chart_font does not un-hide hidden data labels", {
  bc <- ms_barchart(data = chart_font_data(), x = "name", y = "value")
  # default per-series label font is hidden (size 0)
  expect_equal(bc$series_settings$labels_fp[["value"]]$font.size, 0)

  bc <- chart_font(bc, family = "Calibri", size = 14)
  expect_equal(bc$series_settings$labels_fp[["value"]]$font.size, 0)
  expect_equal(bc$series_settings$labels_fp[["value"]]$font.family, "Calibri")
})

test_that("chart_font can set colour, bold and italic", {
  bc <- ms_barchart(data = chart_font_data(), x = "name", y = "value")
  bc <- chart_font(bc, color = "gray20", bold = TRUE, italic = TRUE)

  expect_equal(bc$theme$main_title$color, "gray20")
  expect_true(bc$theme$axis_text_x$bold)
  expect_true(bc$theme$axis_title_y$italic)
})

test_that("chart_font validates inputs", {
  bc <- ms_barchart(data = chart_font_data(), x = "name", y = "value")

  expect_error(chart_font(bc), "at least one")
  expect_error(chart_font(bc, family = c("a", "b")), "single non-NA")
  expect_error(chart_font(bc, size = -2), "positive number")
  expect_error(chart_font(bc, bold = NA), "TRUE/FALSE")
  expect_error(chart_font(list(), family = "Calibri"), "ms_chart")
})

test_that("chart_font works on chartEx charts (box plot)", {
  set.seed(1)
  bd <- data.frame(g = rep(c("A", "B"), each = 10), v = rnorm(20))
  bp <- ms_boxplotchart(bd, x = "g", y = "v")
  bp <- chart_font(bp, family = "Calibri")

  expect_equal(chart_font_typefaces(bp), "Calibri")
})

test_that("chart_font restyles title, subtitle and footer fonts", {
  bc <- ms_barchart(data = chart_font_data(), x = "name", y = "value")
  bc <- chart_title(bc, title = "T", subtitle = "sub")
  bc <- chart_footer(bc, text = "Source: X")
  bc <- chart_font(bc, family = "Calibri")

  # subtitle + footer defaults are materialised onto Calibri, no Arial left
  expect_equal(bc$title_settings$subtitle_fp$font.family, "Calibri")
  expect_equal(bc$footer_settings$footer_fp$font.family, "Calibri")
  # subtitle keeps its italic default when only family is changed
  expect_true(bc$title_settings$subtitle_fp$italic)
  expect_equal(chart_font_typefaces(bc), "Calibri")
})

test_that("axis titles keep spaces and special characters", {
  bc <- ms_barchart(data = chart_font_data(), x = "name", y = "value")
  bc <- chart_labels(
    bc,
    xlab = "# of distinct organizations",
    ylab = "Collaboration hours (avg) & focus"
  )
  xml <- format(bc, id_x = "1", id_y = "2", sheetname = "sheet1")
  doc <- xml2::read_xml(xml)
  txt <- xml2::xml_text(
    xml2::xml_find_all(doc, "//c:catAx/c:title//a:t | //c:valAx/c:title//a:t")
  )
  expect_true("# of distinct organizations" %in% txt)
  expect_true("Collaboration hours (avg) & focus" %in% txt)
})
