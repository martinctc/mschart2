chart_footer_data <- function() {
  data.frame(
    name = c("A", "B", "C", "D"),
    value = c(3, 8, 5, 9),
    stringsAsFactors = FALSE
  )
}

test_that("chart_footer stores settings", {
  bc <- ms_barchart(data = chart_footer_data(), x = "name", y = "value")
  bc <- chart_footer(bc, text = "Source: X", align = "right")

  expect_equal(bc$footer_settings$text, "Source: X")
  expect_equal(bc$footer_settings$align, "right")
})

test_that("chart_footer(text = NULL) removes a footer", {
  bc <- ms_barchart(data = chart_footer_data(), x = "name", y = "value")
  bc <- chart_footer(bc, text = "Source: X")
  bc <- chart_footer(bc, text = NULL)
  expect_null(bc$footer_settings)
})

test_that("chart_footer validates inputs", {
  bc <- ms_barchart(data = chart_footer_data(), x = "name", y = "value")

  expect_error(chart_footer(bc, text = c("a", "b")), "single non-NA")
  expect_error(chart_footer(bc, text = 1), "single non-NA")
  expect_error(chart_footer(bc, text = "t", align = "middle"))
  expect_error(chart_footer(bc, text = "t", footer_fp = "big"), "fp_text")
  expect_error(chart_footer(bc, text = "t", top = 1.5), "between 0 and 1")
})

test_that("chart_footer is rejected on chartEx charts", {
  set.seed(1)
  bd <- data.frame(g = rep(c("A", "B"), each = 10), v = rnorm(20))
  bp <- ms_boxplotchart(bd, x = "g", y = "v")
  expect_error(chart_footer(bp, text = "t"), "not supported on chartEx")
})

test_that("format() injects a userShapes reference (rId2)", {
  bc <- ms_barchart(data = chart_footer_data(), x = "name", y = "value")
  bc <- chart_footer(bc, text = "Source: X")

  xml <- format(bc, id_x = "1", id_y = "2", sheetname = "sheet1")
  doc <- xml2::read_xml(xml)

  us <- xml2::xml_find_first(doc, "//c:chartSpace/c:userShapes")
  expect_false(inherits(us, "xml_missing"))
  expect_equal(xml2::xml_attr(us, "id"), "rId2")
})

test_that("no userShapes reference when there is no footer", {
  bc <- ms_barchart(data = chart_footer_data(), x = "name", y = "value")
  xml <- format(bc, id_x = "1", id_y = "2", sheetname = "sheet1")
  doc <- xml2::read_xml(xml)
  expect_true(inherits(
    xml2::xml_find_first(doc, "//c:chartSpace/c:userShapes"),
    "xml_missing"
  ))
})

test_that("footer drawing XML is well-formed with alignment and text", {
  bc <- ms_barchart(data = chart_footer_data(), x = "name", y = "value")
  bc <- chart_footer(bc, text = "Source: <internal>", align = "center")

  drawing <- footer_drawing_xml(bc$footer_settings)
  doc <- xml2::read_xml(drawing)
  ns <- c(
    c = "http://schemas.openxmlformats.org/drawingml/2006/chart",
    cdr = "http://schemas.openxmlformats.org/drawingml/2006/chartDrawing",
    a = "http://schemas.openxmlformats.org/drawingml/2006/main"
  )

  anchor <- xml2::xml_find_first(doc, "//cdr:relSizeAnchor", ns)
  expect_false(inherits(anchor, "xml_missing"))

  ppr <- xml2::xml_find_first(doc, "//cdr:txBody/a:p/a:pPr", ns)
  expect_equal(xml2::xml_attr(ppr, "algn"), "ctr")

  txt <- xml2::xml_find_first(doc, "//cdr:txBody/a:p/a:r/a:t", ns)
  # xml2 unescapes on read; the ampersand/angle brackets survived encoding
  expect_equal(xml2::xml_text(txt), "Source: <internal>")
})

test_that("end-to-end pptx writes the drawing part, relationship and type", {
  skip_if_not_installed("officer")

  bc <- ms_barchart(data = chart_footer_data(), x = "name", y = "value")
  bc <- chart_footer(bc, text = "Source: internal data, 2024")

  doc <- officer::add_slide(
    officer::read_pptx(),
    "Title and Content",
    "Office Theme"
  )
  doc <- officer::ph_with(doc, bc, location = officer::ph_location_fullsize())
  out <- tempfile(fileext = ".pptx")
  print(doc, target = out)
  expect_true(file.exists(out))

  tmp <- tempfile()
  dir.create(tmp)
  utils::unzip(out, exdir = tmp)

  # 1. a user-shapes drawing part exists
  drawings <- list.files(
    file.path(tmp, "ppt", "drawings"),
    pattern = "^drawing.*\\.xml$",
    full.names = TRUE
  )
  expect_length(drawings, 1L)

  # 2. the chart .rels references it as chartUserShapes with rId2
  rels <- list.files(
    file.path(tmp, "ppt", "charts", "_rels"),
    pattern = "\\.rels$",
    full.names = TRUE
  )
  expect_length(rels, 1L)
  rels_doc <- xml2::read_xml(rels[[1]])
  rns <- c(
    rel = "http://schemas.openxmlformats.org/package/2006/relationships"
  )
  us_rel <- xml2::xml_find_first(
    rels_doc,
    "//rel:Relationship[contains(@Type, 'chartUserShapes')]",
    rns
  )
  expect_false(inherits(us_rel, "xml_missing"))
  expect_equal(xml2::xml_attr(us_rel, "Id"), "rId2")

  # 3. [Content_Types].xml declares the chartshapes part
  ct <- xml2::read_xml(file.path(tmp, "[Content_Types].xml"))
  ctns <- c(
    ct = "http://schemas.openxmlformats.org/package/2006/content-types"
  )
  override <- xml2::xml_find_first(
    ct,
    "//ct:Override[contains(@ContentType, 'chartshapes')]",
    ctns
  )
  expect_false(inherits(override, "xml_missing"))
})
