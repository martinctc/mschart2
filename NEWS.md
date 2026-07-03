# mschart2 0.6.0

`mschart2` is an enhanced, drop-in successor to `mschart`. It retains full
API compatibility with `mschart` 0.5.0 and adds new native chart features.

## New features

* `chart_trendline()` adds a native Office trendline (regression / fit line)
  to bar, line and scatter chart series. Supports linear, polynomial,
  exponential, logarithmic, power and moving-average fits, forward/backward
  forecasting, a fixed intercept, custom line styling, and display of the
  fit equation and R-squared value. This exposes the native `c:trendline`
  chart element (previously only achievable with an R-side workaround).

* `chart_error_bars()` adds native Office error bars to bar, line and scatter
  chart series. Supports fixed value, percentage, standard deviation, standard
  error and fully custom plus/minus vectors; plus / minus / both directions;
  end-cap style; and custom line styling. This exposes the native `c:errBars`
  chart element (previously only achievable with a fake stock-chart workaround).

* `chart_multilevel_axis()` turns the category axis of a bar, line or area
  chart into a native multi-level (two-row) category axis, rendering stacked
  rows of labels with the outer levels merged across the categories they span.
  This exposes the native `c:multiLvlStrRef` chart element (issues #75 and #103),
  which the original package could not produce.

* Number-format helpers `fmt_number()`, `fmt_percent()`, `fmt_thousands()`,
  `fmt_millions()`, `fmt_billions()`, `fmt_currency()` and `fmt_scientific()`
  build Office number-format codes for use with the `num_fmt` argument of
  `chart_ax_x()`, `chart_ax_y()` and `chart_data_labels()`. These wrap the
  clunky raw Excel format strings (issue #98) so, for example, a millions
  axis is `fmt_millions(1)` instead of `#,##0.0,,"M"`.

* `chart_labels_leaders()` enables native data-label leader lines and
  optionally styles the connecting line, exposing the `c:showLeaderLines` /
  `c:leaderLines` chart elements. Especially useful for pie and doughnut
  charts with labels pushed outside the slices (issue #69, previously
  answered "Sorry, no" upstream).

* `chart_labels_at()` gives per-point control over individual data labels:
  delete a single label, or restyle it with a custom number format, position
  and/or text formatting, targeting one series or all series. This exposes the
  native per-point `c:dLbl` (`c:delete`, `c:numFmt`, `c:dLblPos`, `c:txPr`)
  elements (issues #62 and #67, previously answered "I will not implement this"
  upstream).

* `chart_reference_line()` adds a horizontal reference / target line at a
  constant value to a bar or line chart (for a budget, target, threshold or
  average). The line is drawn natively as a constant-value line series sharing
  the chart's axes, so it stays a real editable chart element. Call it several
  times to add more than one line (issue #42, previously declined as
  "can't be done" upstream).

* `chart_title()` gives rich control over the chart title block: set the
  title text, add a native subtitle line (a second paragraph inside the same
  `c:title`), control horizontal alignment (left / center / right), overlay
  the title on the plot area, rotate it, position it manually, and style the
  title and subtitle independently. This closes the request for left-aligned
  titles (issue #26) and adds subtitles (issue #37).

* `chart_footer()` adds a footer (source note / caption) to the bottom of a
  chart, for example `"Source: internal data, 2024"`. The footer is rendered
  as a native chart text box in the chart's user-shapes drawing part
  (`c:userShapes`), so it travels with the chart and stays editable in
  PowerPoint, Word and Excel. Supports left / center / right alignment,
  custom font styling and vertical position. This completes the footer half
  of issue #37.

* `chart_font()` applies a font family - and, optionally, a size, colour,
  bold or italic - to *every* text element of a chart (title, subtitle, axis
  titles, axis tick labels, legend, data table and data labels) in a single
  call, instead of threading an `fp_text()` through every slot of
  `mschart_theme()`. Only the properties supplied are changed, so the font
  family can be switched while preserving the theme's relative sizing. Works
  on classical and chartEx charts. (Axis titles already accept spaces and
  special characters such as `#`, `&` and parentheses.)

## Package

* Rebranded from `mschart` to `mschart2`. All original authorship and the
  MIT license are retained.

# mschart 0.5.0

## Highlights

* Seven new chart types built on Office's chartEx family (Office
  2016+): box-and-whisker (`ms_boxplotchart()`), funnel
  (`ms_funnelchart()`), histogram (`ms_histogramchart()`), pareto
  (`ms_paretochart()`), sunburst (`ms_sunburstchart()`), treemap
  (`ms_treemapchart()`) and waterfall (`ms_waterfallchart()`).

* Place a chart on an Excel sheet anchored to cells. Pass
  `anchor = "B2:H20"` to `sheet_add_drawing()` to anchor between two
  cells (Excel's default "move and size with cells"), or
  `anchor = "B2"` to anchor to a single cell (move only). Omit
  `anchor` for absolute placement. `edit_as` controls what Excel does
  when rows or columns are resized.

## Bug fixes

* Custom `num_fmt` strings containing XML metacharacters (e.g. the
  `[>=1000]` conditional Excel format) no longer break chart XML
  generation; they are escaped automatically (#98).
* `ms_stockchart()` no longer fails when the `x` column is literally
  named `group` (or `x_val` / `y_val`). Internal column names now use
  a `.mschart_` prefix to avoid collisions with user data.
* `ms_chart_combine()` supports independent x ranges via `secondary_x`
  (top axis), in addition to the existing `secondary_y` mode.
* `ms_chart_combine()` no longer produces files PowerPoint refuses to
  open, and reports clear errors on incompatible inputs (column
  collisions, x mismatches, unsupported axis combinations).


# mschart 0.4.3

## Highlights

* Four new chart types: pie / doughnut (`ms_piechart()`), bubble
  (`ms_bubblechart()`), radar (`ms_radarchart()`) and stock charts with
  HLC and OHLC candlesticks (`ms_stockchart()`).
* Combine several chart types (e.g. bars + lines) on a single chart,
  with optional secondary axis, via `ms_chart_combine()`.
* Drop a chart into an Excel sheet with `officer::sheet_add_drawing()`;
  chart data is written into the sheet and linked automatically.

## New features

### Charts

* Line charts can now be stacked or percent-stacked
  (`chart_settings(grouping = ...)`).
* Stock charts gain the data-table option already available on
  bar / line / area charts (`chart_settings(table = TRUE)`).

### Axes, theme and legend

* Control axis interval spacing via `major_unit`, `minor_unit`,
  `major_time_unit` and `minor_time_unit` (#105).
* Position and size the legend manually with `legend_x`, `legend_y`,
  `legend_w`, `legend_h` in `mschart_theme()` / `chart_theme()` (#38).
* Disable grid lines by setting `grid_major_line_x` / `_y` or
  `grid_minor_line_x` / `_y` to `FALSE`.

### Series styling

* `chart_data_fill()` updates the matching stroke colour by default,
  so one call produces a filled shape with a matching border. Opt out
  with `update_stroke = FALSE`.

### Validation and warnings

* Series styling functions now warn when applied to a chart type that
  does not support the property (see `?mschart` for the supported
  matrix).
* `chart_settings(table = TRUE)` warns instead of being silently
  ignored on chart types without a data table (scatter, radar, bubble,
  pie).
* `chart_labels()` validates `title`, `xlab` and `ylab`: each must be
  `NULL` or a single non-NA string.

## Bug fixes

* Thin lines below 1pt (0.25, 0.5, 0.75) are rendered on
  `ms_scatterchart` like on other chart types.
* `chart_data_line_style("none")` actually hides the line (#91, #99,
  thanks Stefan Moog).
* Theme number formats (`date_fmt`, `double_fmt`, ...) are applied to
  axes again.
* `chart_data_smooth()` resolves the right series.
* `chart_settings()` no longer resets unrelated options when called
  with partial parameters (linechart, areachart, scatterchart).
* Fixed example in `?chart_data_size`.

## Breaking changes

* `chart_settings()` on `ms_bubblechart` no longer accepts `style` —
  it was silently ignored before. Remove the argument from your code.

# mschart 0.4.1

## Issues

* fix issue with dcast by making sure all data are preserved.

## New features

* Add support to set chart and plot area color and border by Stefan Moog ;
added four new theme arguments chart/plot_background and chart/plot_border, 
new theme `theme_ggplot2()`.



# mschart 0.4.0

## New features

* Support for openxlsx2 by Jan Marvin Garbuszus
* option to add a table of data below the chart by Marlon Molina

## Issues

* fix issue with % in labels of the graphic
* stop reordering data when a group is used; the user is expected to
do it before sending the data to mschart.

# mschart 0.3.1

## New features

* Support for linechart with or without lines and with or without markers

## Issues

* fix issue with scattercharts and ordering in the Excel dataset
* fix issue with scattercharts when points should be joined by a line

# mschart 0.3.0

## Issues

* fix UTF8 encoding issue for Windows users.

## New features

* Support for custom labels, this is automatically set when argument `labels` is used.

## Changes

* Documentation is now here: https://ardata-fr.github.io/officeverse/charts-with-mschart.html

# mschart 0.2.6

## Issues

* fix issue with labels that contains `<>&`.
* fix areachart that should never have a position defined for labels in XML series
* fix `chart_labels_text()` when only a `fp_text` was used as value for arg `values`.

## Changes

* Mark functions `ph_with_chart` and `ph_with_chart_at` as defunct.
* The R6 package is no longer used.

# mschart 0.2.5

## Changes

* implement method ph_with.ms_chart that is replacing `ph_with_chart` and 
  `ph_with_chart_at`.

# mschart 0.2.4

## Enhancements

* new function `chart_data_smooth()` to activate line smooth

## Changes

* drop shadows effects on charts

## Issues

* activate *no shadow* mode in all components.

# mschart 0.2.3

## Enhancements

* new function `chart_labels_text()` to customise text labels

## Issues

* fix issue 22 with grid lines and fp_border(style = "none").

# mschart 0.2.2

## Issues

* htmlEscape characters to allow "&" and "<" symbols
* num_fmt issues with `%`
* add controls and fix chart_settings.ms_scatterchart

## Enhancements 

* added argument `legend_text` to theme function
* legend can be dropped now
* `ms_linechart` now accepts a non-numeric x axis.


# mschart 0.2.1

* Fix issue that corrupted the file when data had missing values
