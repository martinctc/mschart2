test_that("chart_trendline adds a linear trendline to a scatterchart", {
  dat <- data.frame(
    x = 1:20,
    y = 2 * (1:20) + c(1, -1, 2, -2, 0, 1, -1, 2, -2, 0, 1, -1, 2, -2, 0, 1, -1, 2, -2, 0)
  )

  sc <- ms_scatterchart(data = dat, x = "x", y = "y")
  sc <- chart_trendline(
    sc,
    type = "linear",
    display_equation = TRUE,
    display_r_squared = TRUE
  )

  xml <- format(sc, sheetname = "sheet1", id_x = "64451212", id_y = "64453248")
  chart <- xml2::read_xml(xml)

  tl <- xml2::xml_find_all(chart, "//c:ser/c:trendline")
  expect_length(tl, 1L)

  type <- xml2::xml_attr(
    xml2::xml_find_first(chart, "//c:trendline/c:trendlineType"),
    "val"
  )
  expect_equal(type, "linear")

  disp_eq <- xml2::xml_attr(
    xml2::xml_find_first(chart, "//c:trendline/c:dispEq"),
    "val"
  )
  disp_rsqr <- xml2::xml_attr(
    xml2::xml_find_first(chart, "//c:trendline/c:dispRSqr"),
    "val"
  )
  expect_equal(disp_eq, "1")
  expect_equal(disp_rsqr, "1")
})

test_that("polynomial trendline emits order and moving average emits period", {
  dat <- data.frame(x = 1:10, y = (1:10)^2)

  sc <- ms_scatterchart(data = dat, x = "x", y = "y")
  poly <- chart_trendline(sc, type = "poly", order = 3)
  xml <- xml2::read_xml(format(
    poly,
    sheetname = "sheet1",
    id_x = "1",
    id_y = "2"
  ))
  order_val <- xml2::xml_attr(
    xml2::xml_find_first(xml, "//c:trendline/c:order"),
    "val"
  )
  expect_equal(order_val, "3")

  mavg <- chart_trendline(sc, type = "movingAvg", period = 4)
  xml2_doc <- xml2::read_xml(format(
    mavg,
    sheetname = "sheet1",
    id_x = "1",
    id_y = "2"
  ))
  period_val <- xml2::xml_attr(
    xml2::xml_find_first(xml2_doc, "//c:trendline/c:period"),
    "val"
  )
  expect_equal(period_val, "4")
  # moving average trendlines carry no forward/backward extrapolation
  expect_length(xml2::xml_find_all(xml2_doc, "//c:trendline/c:forward"), 0L)
})

test_that("chart_trendline can target specific series and validates names", {
  dat <- data.frame(
    color = c(rep("green", 3), rep("gray", 3)),
    musician = rep(c("A", "B", "C"), 2),
    count = c(120, 101, 131, 122, 197, 159),
    stringsAsFactors = FALSE
  )

  lc <- ms_linechart(data = dat, x = "musician", y = "count", group = "color")
  lc <- chart_trendline(lc, series = "green", type = "linear")

  xml <- xml2::read_xml(format(
    lc,
    sheetname = "sheet1",
    id_x = "1",
    id_y = "2"
  ))
  # exactly one series gets a trendline
  expect_length(xml2::xml_find_all(xml, "//c:ser/c:trendline"), 1L)

  expect_error(
    chart_trendline(lc, series = "purple"),
    "unknown series name"
  )
})

test_that("chart_trendline rejects unsupported chart types and bad intercepts", {
  dat <- data.frame(
    cat = c("a", "b", "c"),
    val = c(1, 2, 3),
    stringsAsFactors = FALSE
  )
  pie <- ms_piechart(data = dat, x = "cat", y = "val")
  expect_error(chart_trendline(pie), "only supported on")

  sc <- ms_scatterchart(data = data.frame(x = 1:5, y = 1:5), x = "x", y = "y")
  expect_error(
    chart_trendline(sc, type = "log", intercept = 0),
    "intercept.*only valid"
  )

  expect_warning(
    chart_trendline(sc, type = "movingAvg", display_equation = TRUE),
    "moving-average"
  )
})
