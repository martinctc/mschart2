test_that("fmt_number builds grouped/plain integer and decimal codes", {
  expect_equal(fmt_number(0), "#,##0")
  expect_equal(fmt_number(2), "#,##0.00")
  expect_equal(fmt_number(0, thousands = FALSE), "0")
  expect_equal(fmt_number(1, thousands = FALSE), "0.0")
  expect_equal(fmt_number(0, negative_parens = TRUE), "#,##0;(#,##0)")
})

test_that("fmt_percent appends a percent sign with decimals", {
  expect_equal(fmt_percent(0), "0%")
  expect_equal(fmt_percent(1), "0.0%")
  expect_equal(fmt_percent(2), "0.00%")
})

test_that("scaling helpers use the right number of trailing commas", {
  expect_equal(fmt_thousands(), "#,##0,\"K\"")
  expect_equal(fmt_millions(), "#,##0,,\"M\"")
  expect_equal(fmt_billions(), "#,##0,,,\"B\"")

  expect_equal(fmt_millions(1), "#,##0.0,,\"M\"")
  expect_equal(fmt_thousands(2, suffix = "k"), "#,##0.00,\"k\"")
  expect_equal(fmt_millions(0, suffix = NULL), "#,##0,,")
})

test_that("fmt_currency places the symbol before or after", {
  expect_equal(fmt_currency(), "$#,##0.00")
  expect_equal(fmt_currency("$", 0), "$#,##0")
  expect_equal(fmt_currency("\u20ac", 2, symbol_after = TRUE), "#,##0.00\u20ac")
  expect_equal(
    fmt_currency("$", 0, negative_parens = TRUE),
    "$#,##0;($#,##0)"
  )
})

test_that("fmt_scientific builds an exponent code", {
  expect_equal(fmt_scientific(), "0.00E+00")
  expect_equal(fmt_scientific(0), "0E+00")
})

test_that("negative decimals are rejected", {
  expect_error(fmt_number(-1), "non-negative")
  expect_error(fmt_percent(-2), "non-negative")
})

test_that("format helpers flow into an axis num_fmt", {
  lc <- ms_linechart(
    data = data.frame(x = 1:3, y = c(1.2e6, 3.4e6, 2.1e6)),
    x = "x", y = "y"
  )
  lc <- chart_ax_y(lc, num_fmt = fmt_millions(1))
  xml <- format(lc, sheetname = "sheet1", id_x = "1", id_y = "2")
  doc <- xml2::read_xml(xml)
  codes <- xml2::xml_attr(
    xml2::xml_find_all(doc, "//c:valAx/c:numFmt"),
    "formatCode"
  )
  expect_true(any(codes == "#,##0.0,,\"M\""))
})
