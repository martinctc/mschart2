chart_title_data <- function() {
  data.frame(
    name = c("A", "B", "C", "D"),
    value = c(3, 8, 5, 9),
    stringsAsFactors = FALSE
  )
}

test_that("chart_title stores settings and title text", {
  bc <- ms_barchart(data = chart_title_data(), x = "name", y = "value")
  bc <- chart_title(bc, title = "My title", subtitle = "sub", align = "left")

  expect_equal(bc$labels[["title"]], "My title")
  expect_equal(bc$title_settings$subtitle, "sub")
  expect_equal(bc$title_settings$align, "left")
})

test_that("chart_title validates inputs", {
  bc <- ms_barchart(data = chart_title_data(), x = "name", y = "value")

  expect_error(chart_title(bc, title = c("a", "b")), "single non-NA")
  expect_error(chart_title(bc, subtitle = 1), "single non-NA")
  expect_error(chart_title(bc, title = "t", align = "middle"))
  expect_error(chart_title(bc, title = "t", overlay = "yes"), "single logical")
  expect_error(chart_title(bc, title = "t", rotation = 120), "between -90 and 90")
  expect_error(
    chart_title(bc, title = "t", position = c(1.5, 0.2)),
    "between"
  )
  expect_error(chart_title(bc, title = "t", title_fp = "big"), "fp_text")
})

test_that("chart_title is rejected on chartEx charts", {
  set.seed(1)
  bd <- data.frame(g = rep(c("A", "B"), each = 10), v = rnorm(20))
  bp <- ms_boxplotchart(bd, x = "g", y = "v")
  expect_error(chart_title(bp, title = "t"), "not supported on chartEx")
})

title_doc <- function(bc) {
  xml <- format(bc, id_x = "1", id_y = "2", sheetname = "sheet1")
  xml2::read_xml(xml)
}

test_that("title alignment is emitted (#26)", {
  bc <- ms_barchart(data = chart_title_data(), x = "name", y = "value")
  bc <- chart_title(bc, title = "Left title", align = "left")
  doc <- title_doc(bc)

  ppr <- xml2::xml_find_all(doc, "//c:chart/c:title/c:tx/c:rich/a:p/a:pPr")
  expect_length(ppr, 1)
  expect_equal(xml2::xml_attr(ppr[[1]], "algn"), "l")

  txt <- xml2::xml_find_first(doc, "//c:chart/c:title/c:tx/c:rich/a:p/a:r/a:t")
  expect_equal(xml2::xml_text(txt), "Left title")
})

test_that("subtitle renders as a second paragraph (#37)", {
  bc <- ms_barchart(data = chart_title_data(), x = "name", y = "value")
  bc <- chart_title(bc, title = "Main", subtitle = "Secondary line")
  doc <- title_doc(bc)

  paras <- xml2::xml_find_all(doc, "//c:chart/c:title/c:tx/c:rich/a:p")
  expect_length(paras, 2)

  texts <- xml2::xml_text(
    xml2::xml_find_all(doc, "//c:chart/c:title/c:tx/c:rich/a:p/a:r/a:t")
  )
  expect_equal(texts, c("Main", "Secondary line"))
})

test_that("overlay, rotation and manual position are honoured", {
  bc <- ms_barchart(data = chart_title_data(), x = "name", y = "value")
  bc <- chart_title(
    bc,
    title = "T",
    overlay = TRUE,
    rotation = -45,
    position = c(0.1, 0.02)
  )
  doc <- title_doc(bc)

  overlay <- xml2::xml_find_first(doc, "//c:chart/c:title/c:overlay")
  expect_equal(xml2::xml_attr(overlay, "val"), "1")

  body <- xml2::xml_find_first(doc, "//c:chart/c:title/c:tx/c:rich/a:bodyPr")
  expect_equal(xml2::xml_attr(body, "rot"), "-2700000")

  xval <- xml2::xml_find_first(
    doc,
    "//c:chart/c:title/c:layout/c:manualLayout/c:x"
  )
  expect_equal(xml2::xml_attr(xval, "val"), "0.1")
})

test_that("plain chart_labels title still works unchanged", {
  bc <- ms_barchart(data = chart_title_data(), x = "name", y = "value")
  bc <- chart_labels(bc, title = "Plain")
  doc <- title_doc(bc)

  expect_null(bc$title_settings)
  txt <- xml2::xml_find_first(doc, "//c:chart/c:title/c:tx/c:rich/a:p/a:r/a:t")
  expect_equal(xml2::xml_text(txt), "Plain")
  # legacy path emits a plain <a:pPr> with no algn attribute
  ppr <- xml2::xml_find_first(doc, "//c:chart/c:title/c:tx/c:rich/a:p/a:pPr")
  expect_true(is.na(xml2::xml_attr(ppr, "algn")))
})

test_that("chart_title end-to-end pptx round-trip", {
  skip_if_not_installed("officer")

  bc <- ms_barchart(data = chart_title_data(), x = "name", y = "value")
  bc <- chart_title(
    bc,
    title = "Quarterly revenue",
    subtitle = "in millions",
    align = "left"
  )
  doc <- officer::add_slide(
    officer::read_pptx(),
    "Title and Content",
    "Office Theme"
  )
  doc <- officer::ph_with(doc, bc, location = officer::ph_location_fullsize())
  out <- tempfile(fileext = ".pptx")
  expect_silent(print(doc, target = out))
  expect_true(file.exists(out))
})
