test_that("chart_error_bars adds percentage error bars to a barchart", {
  dat <- data.frame(
    cat = c("A", "B", "C", "D"),
    val = c(4, 7, 5, 9),
    stringsAsFactors = FALSE
  )

  bc <- ms_barchart(data = dat, x = "cat", y = "val")
  bc <- chart_error_bars(bc, type = "percentage", value = 10)

  xml <- format(bc, sheetname = "sheet1", id_x = "1", id_y = "2")
  chart <- xml2::read_xml(xml)

  eb <- xml2::xml_find_all(chart, "//c:ser/c:errBars")
  expect_length(eb, 1L)

  expect_equal(
    xml2::xml_attr(xml2::xml_find_first(chart, "//c:errBars/c:errValType"), "val"),
    "percentage"
  )
  expect_equal(
    xml2::xml_attr(xml2::xml_find_first(chart, "//c:errBars/c:val"), "val"),
    "10"
  )
  expect_equal(
    xml2::xml_attr(xml2::xml_find_first(chart, "//c:errBars/c:errDir"), "val"),
    "y"
  )
})

test_that("stdErr error bars omit the c:val element", {
  dat <- data.frame(cat = c("A", "B", "C"), val = c(1, 2, 3))
  bc <- ms_barchart(data = dat, x = "cat", y = "val")
  bc <- chart_error_bars(bc, type = "stdErr")

  chart <- xml2::read_xml(format(bc, sheetname = "sheet1", id_x = "1", id_y = "2"))
  expect_equal(
    xml2::xml_attr(xml2::xml_find_first(chart, "//c:errBars/c:errValType"), "val"),
    "stdErr"
  )
  expect_length(xml2::xml_find_all(chart, "//c:errBars/c:val"), 0L)
})

test_that("custom error bars emit numLit plus/minus caches", {
  dat <- data.frame(cat = c("A", "B", "C"), val = c(10, 20, 30))
  bc <- ms_barchart(data = dat, x = "cat", y = "val")
  bc <- chart_error_bars(
    bc,
    type = "cust",
    plus = c(1, 2, 3),
    minus = c(0.5, 1, 1.5)
  )

  chart <- xml2::read_xml(format(bc, sheetname = "sheet1", id_x = "1", id_y = "2"))
  expect_equal(
    xml2::xml_attr(xml2::xml_find_first(chart, "//c:errBars/c:errValType"), "val"),
    "cust"
  )
  plus_pts <- xml2::xml_find_all(chart, "//c:errBars/c:plus/c:numLit/c:pt/c:v")
  minus_pts <- xml2::xml_find_all(chart, "//c:errBars/c:minus/c:numLit/c:pt/c:v")
  expect_equal(xml2::xml_text(plus_pts), c("1", "2", "3"))
  expect_equal(xml2::xml_text(minus_pts), c("0.5", "1", "1.5"))
})

test_that("direction 'plus' only emits the plus cache and controls end cap", {
  dat <- data.frame(cat = c("A", "B"), val = c(5, 8))
  bc <- ms_barchart(data = dat, x = "cat", y = "val")
  bc <- chart_error_bars(
    bc,
    type = "cust",
    plus = 2,
    minus = 2,
    direction = "plus",
    end_cap = FALSE
  )

  chart <- xml2::read_xml(format(bc, sheetname = "sheet1", id_x = "1", id_y = "2"))
  expect_length(xml2::xml_find_all(chart, "//c:errBars/c:plus"), 1L)
  expect_length(xml2::xml_find_all(chart, "//c:errBars/c:minus"), 0L)
  expect_equal(
    xml2::xml_attr(xml2::xml_find_first(chart, "//c:errBars/c:noEndCap"), "val"),
    "1"
  )
  expect_equal(
    xml2::xml_attr(xml2::xml_find_first(chart, "//c:errBars/c:errBarType"), "val"),
    "plus"
  )
})

test_that("x-direction error bars are allowed on scatter but not bar/line", {
  sdat <- data.frame(x = 1:5, y = c(2, 4, 5, 4, 6))
  sc <- ms_scatterchart(data = sdat, x = "x", y = "y")
  sc <- chart_error_bars(sc, type = "fixedVal", value = 1, errdir = "x")

  chart <- xml2::read_xml(format(sc, sheetname = "sheet1", id_x = "1", id_y = "2"))
  expect_equal(
    xml2::xml_attr(xml2::xml_find_first(chart, "//c:errBars/c:errDir"), "val"),
    "x"
  )

  bdat <- data.frame(cat = c("A", "B"), val = c(1, 2))
  bc <- ms_barchart(data = bdat, x = "cat", y = "val")
  expect_error(
    chart_error_bars(bc, type = "fixedVal", value = 1, errdir = "x"),
    "only supported on 'ms_scatterchart'"
  )
})

test_that("chart_error_bars validates inputs", {
  dat <- data.frame(cat = c("A", "B"), val = c(1, 2))
  bc <- ms_barchart(data = dat, x = "cat", y = "val")

  expect_error(chart_error_bars(bc, type = "fixedVal"), "`value` must be")
  expect_error(chart_error_bars(bc, type = "cust", plus = 1), "both be supplied")
  expect_error(chart_error_bars(bc, series = "nope"), "unknown series name")

  pie <- ms_piechart(data = dat, x = "cat", y = "val")
  expect_error(chart_error_bars(pie), "only supported on")

  expect_warning(
    chart_error_bars(bc, type = "fixedVal", value = 1, plus = 2),
    "only used when"
  )
})
