test_that("chart_reference_line stores a spec on the chart", {
  dat <- data.frame(
    name = c("A", "B", "C"),
    value = c(3, 8, 5),
    stringsAsFactors = FALSE
  )
  bc <- ms_barchart(data = dat, x = "name", y = "value")
  bc <- chart_reference_line(bc, value = 6, label = "Target")

  expect_length(bc$reference_lines, 1)
  expect_equal(bc$reference_lines[[1]]$value, 6)
  expect_equal(bc$reference_lines[[1]]$label, "Target")
})

test_that("chart_reference_line defaults the label to the value", {
  dat <- data.frame(
    name = c("A", "B", "C"),
    value = c(3, 8, 5),
    stringsAsFactors = FALSE
  )
  bc <- ms_barchart(data = dat, x = "name", y = "value")
  bc <- chart_reference_line(bc, value = 7)

  expect_equal(bc$reference_lines[[1]]$label, "7")
})

test_that("chart_reference_line accepts several lines", {
  dat <- data.frame(
    name = c("A", "B", "C"),
    value = c(3, 8, 5),
    stringsAsFactors = FALSE
  )
  bc <- ms_barchart(data = dat, x = "name", y = "value")
  bc <- chart_reference_line(bc, value = 4, label = "Low")
  bc <- chart_reference_line(bc, value = 8, label = "High")

  expect_length(bc$reference_lines, 2)
})

test_that("chart_reference_line validates inputs", {
  dat <- data.frame(
    name = c("A", "B", "C"),
    value = c(3, 8, 5),
    stringsAsFactors = FALSE
  )
  bc <- ms_barchart(data = dat, x = "name", y = "value")

  expect_error(chart_reference_line(bc, value = c(1, 2)), "single numeric")
  expect_error(chart_reference_line(bc, value = NA_real_), "single numeric")
  expect_error(
    chart_reference_line(bc, value = 1, label = c("a", "b")),
    "single character"
  )
  expect_error(
    chart_reference_line(bc, value = 1, line_width = -1),
    "positive number"
  )
})

test_that("chart_reference_line rejects unsupported chart types", {
  dat <- data.frame(
    g = c("a", "b", "c"),
    v = c(1, 2, 3),
    stringsAsFactors = FALSE
  )
  pc <- ms_piechart(data = dat, x = "g", y = "v")
  expect_error(chart_reference_line(pc, value = 2), "only supported")
})

test_that("reference line renders a constant-value line series in the XML", {
  dat <- data.frame(
    name = c("A", "B", "C", "D"),
    value = c(3, 8, 5, 9),
    stringsAsFactors = FALSE
  )
  bc <- ms_barchart(data = dat, x = "name", y = "value")
  bc <- chart_reference_line(bc, value = 6, label = "Target")

  xml <- format(bc, sheetname = "sheet1", id_x = "1", id_y = "2")
  doc <- xml2::read_xml(xml)

  line_charts <- xml2::xml_find_all(doc, "//c:plotArea/c:lineChart")
  expect_length(line_charts, 1)

  vals <- xml2::xml_find_all(
    doc,
    "//c:lineChart/c:ser/c:val/c:numLit/c:pt/c:v"
  )
  expect_length(vals, 4)
  expect_true(all(xml2::xml_text(vals) == "6"))

  tx <- xml2::xml_find_first(doc, "//c:lineChart/c:ser/c:tx/c:v")
  expect_equal(xml2::xml_text(tx), "Target")

  # shares the primary chart axes
  axes <- xml2::xml_attr(
    xml2::xml_find_all(doc, "//c:lineChart/c:axId"),
    "val"
  )
  expect_equal(axes, c("1", "2"))
})

test_that("reference line works on line charts too", {
  dat <- data.frame(
    x = 1:5,
    y = c(2, 4, 3, 6, 5)
  )
  lc <- ms_linechart(data = dat, x = "x", y = "y")
  lc <- chart_reference_line(lc, value = 4)

  xml <- format(lc, sheetname = "sheet1", id_x = "1", id_y = "2")
  doc <- xml2::read_xml(xml)

  expect_length(xml2::xml_find_all(doc, "//c:plotArea/c:lineChart"), 2)
})
