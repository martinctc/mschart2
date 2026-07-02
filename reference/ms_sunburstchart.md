# Sunburst chart object

Creation of a sunburst chart object that can be inserted in a
'Microsoft' document. Sunburst charts use the chartEx pipeline (Office
2016+); older versions of 'Microsoft Office' will display a fallback
placeholder.

Data is hierarchical: one column per level (parent to leaf, left to
right) and one numeric column for the leaf values. Leaf values propagate
to parent rings as sums.

## Usage

``` r
ms_sunburstchart(data, path, value, labels = NULL)
```

## Arguments

- data:

  a data.frame.

- path:

  character vector of column names defining the hierarchy, from
  outermost (root) to innermost (leaf).

- value:

  column name for the numeric leaf values.

- labels:

  unused for now; reserved for future custom data label columns.

## Value

An `ms_chart` object (subclass `ms_sunburstchart`).

## Per-leaf coloring

Same caveat as
[`ms_treemapchart()`](https://github.com/martinctc/mschart2/reference/ms_treemapchart.md):
per-leaf colors via
[`chart_data_fill()`](https://github.com/martinctc/mschart2/reference/chart_data_fill.md)
only work reliably with `length(path) == 1`.

## See also

[`chart_labels()`](https://github.com/martinctc/mschart2/reference/chart_labels.md),
[`ms_treemapchart()`](https://github.com/martinctc/mschart2/reference/ms_treemapchart.md)

Other 'Office' chart objects:
[`ms_areachart()`](https://github.com/martinctc/mschart2/reference/ms_areachart.md),
[`ms_barchart()`](https://github.com/martinctc/mschart2/reference/ms_barchart.md),
[`ms_boxplotchart()`](https://github.com/martinctc/mschart2/reference/ms_boxplotchart.md),
[`ms_bubblechart()`](https://github.com/martinctc/mschart2/reference/ms_bubblechart.md),
[`ms_chart_combine()`](https://github.com/martinctc/mschart2/reference/ms_chart_combine.md),
[`ms_funnelchart()`](https://github.com/martinctc/mschart2/reference/ms_funnelchart.md),
[`ms_histogramchart()`](https://github.com/martinctc/mschart2/reference/ms_histogramchart.md),
[`ms_linechart()`](https://github.com/martinctc/mschart2/reference/ms_linechart.md),
[`ms_paretochart()`](https://github.com/martinctc/mschart2/reference/ms_paretochart.md),
[`ms_piechart()`](https://github.com/martinctc/mschart2/reference/ms_piechart.md),
[`ms_radarchart()`](https://github.com/martinctc/mschart2/reference/ms_radarchart.md),
[`ms_scatterchart()`](https://github.com/martinctc/mschart2/reference/ms_scatterchart.md),
[`ms_stockchart()`](https://github.com/martinctc/mschart2/reference/ms_stockchart.md),
[`ms_treemapchart()`](https://github.com/martinctc/mschart2/reference/ms_treemapchart.md),
[`ms_waterfallchart()`](https://github.com/martinctc/mschart2/reference/ms_waterfallchart.md)

## Examples

``` r
library(officer)

dat <- data.frame(
  region  = c("EU", "EU", "EU", "AM", "AM"),
  country = c("FR", "FR", "DE", "US", "US"),
  city    = c("Paris", "Lyon", "Berlin", "NYC", "LA"),
  value   = c(10, 5, 12, 20, 8),
  stringsAsFactors = FALSE
)
sb <- ms_sunburstchart(
  data = dat, path = c("region", "country", "city"), value = "value"
)

doc <- read_pptx()
doc <- add_slide(doc)
#> Warning: Calling `add_slide()` without specifying a `layout` is deprecated.
#>  Please pass a `layout` or use `layout_default()` to set a default.
#>  => I will now continue with the former `layout` default "Title and Content" for backwards compatibility...
doc <- ph_with(doc, sb, location = ph_location_fullsize())
print(doc, target = tempfile(fileext = ".pptx"))
```
