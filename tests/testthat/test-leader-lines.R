test_that("chart_labels_leaders validates inputs", {
  pie <- ms_piechart(data = data.frame(g = c("a","b","c"), v = c(3,5,2), stringsAsFactors = FALSE), x = "g", y = "v")
  expect_error(chart_labels_leaders(pie, show = NA), "single TRUE or FALSE")
  expect_error(chart_labels_leaders(pie, line = "black"), "fp_border")
  expect_error(chart_labels_leaders(list()), "ms_chart")
})

test_that("chart_labels_leaders emits showLeaderLines", {
  pie <- ms_piechart(data = data.frame(g = c("a","b","c"), v = c(3,5,2), stringsAsFactors = FALSE), x = "g", y = "v")
  pie <- chart_data_labels(pie, show_percent = TRUE, position = "outEnd")
  pie <- chart_labels_leaders(pie)
  doc <- xml2::read_xml(format(pie, sheetname = "sheet1", id_x = "1", id_y = "2"))

  sll <- xml2::xml_find_all(doc, "//c:dLbls/c:showLeaderLines")
  expect_true(length(sll) >= 1)
  expect_true(all(xml2::xml_attr(sll, "val") == "1"))
  # no explicit line style requested -> no leaderLines element
  expect_length(xml2::xml_find_all(doc, "//c:leaderLines"), 0)
})

test_that("show = FALSE emits showLeaderLines val 0", {
  pie <- ms_piechart(data = data.frame(g = c("a","b","c"), v = c(3,5,2), stringsAsFactors = FALSE), x = "g", y = "v")
  pie <- chart_labels_leaders(pie, show = FALSE)
  doc <- xml2::read_xml(format(pie, sheetname = "sheet1", id_x = "1", id_y = "2"))
  sll <- xml2::xml_find_all(doc, "//c:dLbls/c:showLeaderLines")
  expect_true(length(sll) >= 1)
  expect_true(all(xml2::xml_attr(sll, "val") == "0"))
})

test_that("a styled leader line emits c:leaderLines with spPr", {
  pie <- ms_piechart(data = data.frame(g = c("a","b","c"), v = c(3,5,2), stringsAsFactors = FALSE), x = "g", y = "v")
  pie <- chart_data_labels(pie, show_percent = TRUE, position = "outEnd")
  pie <- chart_labels_leaders(pie, line = officer::fp_border(color = "gray50", width = 1))
  doc <- xml2::read_xml(format(pie, sheetname = "sheet1", id_x = "1", id_y = "2"))

  ll <- xml2::xml_find_all(doc, "//c:leaderLines")
  expect_true(length(ll) >= 1)
  expect_true(length(xml2::xml_find_all(doc, "//c:leaderLines/c:spPr/a:ln")) >= 1)
})

test_that("charts without leader-line spec do not emit showLeaderLines", {
  bc <- ms_barchart(
    data = data.frame(cat = c("A", "B"), val = c(1, 2)),
    x = "cat", y = "val"
  )
  doc <- xml2::read_xml(format(bc, sheetname = "sheet1", id_x = "1", id_y = "2"))
  expect_length(xml2::xml_find_all(doc, "//c:showLeaderLines"), 0)
})
