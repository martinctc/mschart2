test_that("chart_multilevel_axis validates inputs", {
  dat <- data.frame(
    year = rep(c("2023", "2024"), each = 4),
    quarter = rep(c("Q1", "Q2", "Q3", "Q4"), 2),
    sales = c(10, 12, 9, 14, 11, 13, 12, 16),
    stringsAsFactors = FALSE
  )
  bc <- ms_barchart(data = dat, x = "quarter", y = "sales")

  expect_error(
    chart_multilevel_axis(bc, levels = "year"),
    "at least two"
  )
  expect_error(
    chart_multilevel_axis(bc, levels = c("year", "nope")),
    "not found"
  )
  expect_error(
    chart_multilevel_axis(bc, levels = c("year", "year")),
    "duplicated"
  )

  sc <- ms_scatterchart(data = dat, x = "sales", y = "sales")
  expect_error(
    chart_multilevel_axis(sc, levels = c("year", "quarter")),
    "only supported"
  )
})

make_ml_chart <- function() {
  dat <- data.frame(
    year = rep(c("2023", "2024"), each = 4),
    quarter = rep(c("Q1", "Q2", "Q3", "Q4"), 2),
    sales = c(10, 12, 9, 14, 11, 13, 12, 16),
    stringsAsFactors = FALSE
  )
  bc <- ms_barchart(data = dat, x = "quarter", y = "sales")
  chart_multilevel_axis(bc, levels = c("year", "quarter"))
}

test_that("chart_multilevel_axis emits a multiLvlStrRef in the category", {
  bc <- make_ml_chart()
  xml <- format(bc, sheetname = "sheet1", id_x = "1", id_y = "2")
  doc <- xml2::read_xml(xml)

  ref <- xml2::xml_find_all(doc, "//c:cat/c:multiLvlStrRef")
  expect_length(ref, 1)
  expect_length(xml2::xml_find_all(doc, "//c:cat/c:strRef"), 0)

  # two levels
  lvls <- xml2::xml_find_all(doc, "//c:multiLvlStrCache/c:lvl")
  expect_length(lvls, 2)

  # ptCount matches number of categories
  ptc <- xml2::xml_attr(
    xml2::xml_find_first(doc, "//c:multiLvlStrCache/c:ptCount"),
    "val"
  )
  expect_equal(ptc, "8")
})

test_that("innermost level lists every category, outer level is merged", {
  bc <- make_ml_chart()
  xml <- format(bc, sheetname = "sheet1", id_x = "1", id_y = "2")
  doc <- xml2::read_xml(xml)

  lvls <- xml2::xml_find_all(doc, "//c:multiLvlStrCache/c:lvl")

  # first (innermost) level: quarters, all 8 present
  inner_pts <- xml2::xml_find_all(lvls[[1]], "./c:pt")
  expect_length(inner_pts, 8)
  expect_equal(
    xml2::xml_text(xml2::xml_find_all(lvls[[1]], "./c:pt/c:v")),
    rep(c("Q1", "Q2", "Q3", "Q4"), 2)
  )

  # second (outer) level: years, only two merged spans
  outer_pts <- xml2::xml_find_all(lvls[[2]], "./c:pt")
  expect_length(outer_pts, 2)
  expect_equal(
    xml2::xml_attr(outer_pts, "idx"),
    c("0", "4")
  )
  expect_equal(
    xml2::xml_text(xml2::xml_find_all(lvls[[2]], "./c:pt/c:v")),
    c("2023", "2024")
  )
})

test_that("multi-level axis works for line and area charts", {
  dat <- data.frame(
    year = rep(c("2023", "2024"), each = 4),
    quarter = rep(c("Q1", "Q2", "Q3", "Q4"), 2),
    sales = c(10, 12, 9, 14, 11, 13, 12, 16),
    stringsAsFactors = FALSE
  )

  lc <- ms_linechart(data = dat, x = "quarter", y = "sales")
  lc <- chart_multilevel_axis(lc, levels = c("year", "quarter"))
  doc <- xml2::read_xml(format(lc, sheetname = "sheet1", id_x = "1", id_y = "2"))
  expect_length(xml2::xml_find_all(doc, "//c:cat/c:multiLvlStrRef"), 1)

  ac <- ms_areachart(data = dat, x = "quarter", y = "sales")
  ac <- chart_multilevel_axis(ac, levels = c("year", "quarter"))
  doc <- xml2::read_xml(format(ac, sheetname = "sheet1", id_x = "1", id_y = "2"))
  expect_length(xml2::xml_find_all(doc, "//c:cat/c:multiLvlStrRef"), 1)
})

test_that("charts without the multi-level spec still emit a plain strRef", {
  dat <- data.frame(
    quarter = c("Q1", "Q2", "Q3", "Q4"),
    sales = c(10, 12, 9, 14),
    stringsAsFactors = FALSE
  )
  bc <- ms_barchart(data = dat, x = "quarter", y = "sales")
  doc <- xml2::read_xml(format(bc, sheetname = "sheet1", id_x = "1", id_y = "2"))
  expect_length(xml2::xml_find_all(doc, "//c:cat/c:strRef"), 1)
  expect_length(xml2::xml_find_all(doc, "//c:cat/c:multiLvlStrRef"), 0)
})
