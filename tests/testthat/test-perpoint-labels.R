make_bar <- function() {
  dat <- data.frame(
    name = c("A", "B", "C", "D", "E"),
    value = c(3, 8, 5, 9, 4),
    stringsAsFactors = FALSE
  )
  bc <- ms_barchart(data = dat, x = "name", y = "value")
  chart_data_labels(bc, show_val = TRUE, position = "outEnd")
}

test_that("chart_labels_at validates inputs", {
  bc <- make_bar()
  expect_error(chart_labels_at(bc, index = 0), "positive integers")
  expect_error(chart_labels_at(bc, index = 1, delete = NA), "TRUE or FALSE")
  expect_error(chart_labels_at(bc, index = 1, text = "red"), "fp_text")
  expect_error(
    chart_labels_at(bc, index = 1, series = "nope"),
    "unknown series"
  )
  expect_error(chart_labels_at(list(), index = 1), "ms_chart")
})

test_that("delete emits a c:dLbl with c:delete at the 0-based index", {
  bc <- make_bar()
  bc <- chart_labels_at(bc, index = 1, delete = TRUE)
  doc <- xml2::read_xml(format(bc, sheetname = "sheet1", id_x = "1", id_y = "2"))

  dl <- xml2::xml_find_all(doc, "//c:ser/c:dLbls/c:dLbl")
  expect_length(dl, 1)
  expect_equal(xml2::xml_attr(xml2::xml_find_first(dl[[1]], "./c:idx"), "val"), "0")
  expect_length(xml2::xml_find_all(dl[[1]], "./c:delete"), 1)
})

test_that("multiple indices produce ordered per-point dLbls", {
  bc <- make_bar()
  bc <- chart_labels_at(bc, index = c(4, 2), delete = TRUE)
  doc <- xml2::read_xml(format(bc, sheetname = "sheet1", id_x = "1", id_y = "2"))
  idxs <- xml2::xml_attr(
    xml2::xml_find_all(doc, "//c:ser/c:dLbls/c:dLbl/c:idx"),
    "val"
  )
  expect_equal(idxs, c("1", "3"))
})

test_that("restyle emits txPr and inherited show flags, no delete", {
  bc <- make_bar()
  bc <- chart_labels_at(
    bc, index = 4,
    num_fmt = "0.0",
    text = officer::fp_text(color = "red", bold = TRUE, font.size = 14)
  )
  doc <- xml2::read_xml(format(bc, sheetname = "sheet1", id_x = "1", id_y = "2"))

  dl <- xml2::xml_find_first(doc, "//c:ser/c:dLbls/c:dLbl")
  expect_equal(xml2::xml_attr(xml2::xml_find_first(dl, "./c:idx"), "val"), "3")
  expect_length(xml2::xml_find_all(dl, "./c:delete"), 0)
  expect_length(xml2::xml_find_all(dl, "./c:txPr"), 1)
  expect_equal(
    xml2::xml_attr(xml2::xml_find_first(dl, "./c:numFmt"), "formatCode"),
    "0.0"
  )
  expect_equal(
    xml2::xml_attr(xml2::xml_find_first(dl, "./c:showVal"), "val"),
    "1"
  )
})

test_that("re-specifying the same point replaces its override", {
  bc <- make_bar()
  bc <- chart_labels_at(bc, index = 2, delete = TRUE)
  bc <- chart_labels_at(bc, index = 2, delete = FALSE, num_fmt = "0")
  doc <- xml2::read_xml(format(bc, sheetname = "sheet1", id_x = "1", id_y = "2"))
  dl <- xml2::xml_find_all(doc, "//c:ser/c:dLbls/c:dLbl")
  expect_length(dl, 1)
  expect_length(xml2::xml_find_all(dl[[1]], "./c:delete"), 0)
})

test_that("targeting one series in a grouped chart leaves others untouched", {
  dat <- data.frame(
    x = rep(c("A", "B", "C"), 2),
    y = c(1, 2, 3, 4, 5, 6),
    grp = rep(c("s1", "s2"), each = 3),
    stringsAsFactors = FALSE
  )
  bc <- ms_barchart(data = dat, x = "x", y = "y", group = "grp")
  bc <- chart_data_labels(bc, show_val = TRUE)
  bc <- chart_labels_at(bc, index = 1, series = "s2", delete = TRUE)
  doc <- xml2::read_xml(format(bc, sheetname = "sheet1", id_x = "1", id_y = "2"))
  # exactly one series carries a per-point dLbl
  sers <- xml2::xml_find_all(doc, "//c:ser")
  have <- vapply(
    sers,
    function(s) length(xml2::xml_find_all(s, "./c:dLbls/c:dLbl")) > 0,
    logical(1)
  )
  expect_equal(sum(have), 1L)
})

test_that("charts without overrides emit no per-point dLbl", {
  bc <- make_bar()
  doc <- xml2::read_xml(format(bc, sheetname = "sheet1", id_x = "1", id_y = "2"))
  expect_length(xml2::xml_find_all(doc, "//c:ser/c:dLbls/c:dLbl"), 0)
})
