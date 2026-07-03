# Changelog

## mschart2 0.6.0

`mschart2` is an enhanced, drop-in successor to `mschart`. It retains
full API compatibility with `mschart` 0.5.0 and adds new native chart
features.

### New features

- [`chart_trendline()`](https://github.com/martinctc/mschart2/reference/chart_trendline.md)
  adds a native Office trendline (regression / fit line) to bar, line
  and scatter chart series. Supports linear, polynomial, exponential,
  logarithmic, power and moving-average fits, forward/backward
  forecasting, a fixed intercept, custom line styling, and display of
  the fit equation and R-squared value. This exposes the native
  `c:trendline` chart element (previously only achievable with an R-side
  workaround).

- [`chart_error_bars()`](https://github.com/martinctc/mschart2/reference/chart_error_bars.md)
  adds native Office error bars to bar, line and scatter chart series.
  Supports fixed value, percentage, standard deviation, standard error
  and fully custom plus/minus vectors; plus / minus / both directions;
  end-cap style; and custom line styling. This exposes the native
  `c:errBars` chart element (previously only achievable with a fake
  stock-chart workaround).

- [`chart_multilevel_axis()`](https://github.com/martinctc/mschart2/reference/chart_multilevel_axis.md)
  turns the category axis of a bar, line or area chart into a native
  multi-level (two-row) category axis, rendering stacked rows of labels
  with the outer levels merged across the categories they span. This
  exposes the native `c:multiLvlStrRef` chart element (issues
  [\#75](https://github.com/martinctc/mschart2/issues/75) and
  [\#103](https://github.com/martinctc/mschart2/issues/103)), which the
  original package could not produce.

- Number-format helpers
  [`fmt_number()`](https://github.com/martinctc/mschart2/reference/num_formats.md),
  [`fmt_percent()`](https://github.com/martinctc/mschart2/reference/num_formats.md),
  [`fmt_thousands()`](https://github.com/martinctc/mschart2/reference/num_formats.md),
  [`fmt_millions()`](https://github.com/martinctc/mschart2/reference/num_formats.md),
  [`fmt_billions()`](https://github.com/martinctc/mschart2/reference/num_formats.md),
  [`fmt_currency()`](https://github.com/martinctc/mschart2/reference/num_formats.md)
  and
  [`fmt_scientific()`](https://github.com/martinctc/mschart2/reference/num_formats.md)
  build Office number-format codes for use with the `num_fmt` argument
  of
  [`chart_ax_x()`](https://github.com/martinctc/mschart2/reference/chart_ax_x.md),
  [`chart_ax_y()`](https://github.com/martinctc/mschart2/reference/chart_ax_y.md)
  and
  [`chart_data_labels()`](https://github.com/martinctc/mschart2/reference/chart_data_labels.md).
  These wrap the clunky raw Excel format strings (issue
  [\#98](https://github.com/martinctc/mschart2/issues/98)) so, for
  example, a millions axis is `fmt_millions(1)` instead of
  `#,##0.0,,"M"`.

- [`chart_labels_leaders()`](https://github.com/martinctc/mschart2/reference/chart_labels_leaders.md)
  enables native data-label leader lines and optionally styles the
  connecting line, exposing the `c:showLeaderLines` / `c:leaderLines`
  chart elements. Especially useful for pie and doughnut charts with
  labels pushed outside the slices (issue
  [\#69](https://github.com/martinctc/mschart2/issues/69), previously
  answered “Sorry, no” upstream).

- [`chart_labels_at()`](https://github.com/martinctc/mschart2/reference/chart_labels_at.md)
  gives per-point control over individual data labels: delete a single
  label, or restyle it with a custom number format, position and/or text
  formatting, targeting one series or all series. This exposes the
  native per-point `c:dLbl` (`c:delete`, `c:numFmt`, `c:dLblPos`,
  `c:txPr`) elements (issues
  [\#62](https://github.com/martinctc/mschart2/issues/62) and
  [\#67](https://github.com/martinctc/mschart2/issues/67), previously
  answered “I will not implement this” upstream).

- [`chart_reference_line()`](https://github.com/martinctc/mschart2/reference/chart_reference_line.md)
  adds a horizontal reference / target line at a constant value to a bar
  or line chart (for a budget, target, threshold or average). The line
  is drawn natively as a constant-value line series sharing the chart’s
  axes, so it stays a real editable chart element. Call it several times
  to add more than one line (issue
  [\#42](https://github.com/martinctc/mschart2/issues/42), previously
  declined as “can’t be done” upstream).

- [`chart_title()`](https://github.com/martinctc/mschart2/reference/chart_title.md)
  gives rich control over the chart title block: set the title text, add
  a native subtitle line (a second paragraph inside the same `c:title`),
  control horizontal alignment (left / center / right), overlay the
  title on the plot area, rotate it, position it manually, and style the
  title and subtitle independently. This closes the request for
  left-aligned titles (issue
  [\#26](https://github.com/martinctc/mschart2/issues/26)) and adds
  subtitles (issue
  [\#37](https://github.com/martinctc/mschart2/issues/37)).

- [`chart_footer()`](https://github.com/martinctc/mschart2/reference/chart_footer.md)
  adds a footer (source note / caption) to the bottom of a chart, for
  example `"Source: internal data, 2024"`. The footer is rendered as a
  native chart text box in the chart’s user-shapes drawing part
  (`c:userShapes`), so it travels with the chart and stays editable in
  PowerPoint, Word and Excel. Supports left / center / right alignment,
  custom font styling and vertical position. This completes the footer
  half of issue [\#37](https://github.com/martinctc/mschart2/issues/37).

- [`chart_font()`](https://github.com/martinctc/mschart2/reference/chart_font.md)
  applies a font family - and, optionally, a size, colour, bold or
  italic - to *every* text element of a chart (title, subtitle, axis
  titles, axis tick labels, legend, data table and data labels) in a
  single call, instead of threading an
  [`fp_text()`](https://davidgohel.github.io/officer/reference/fp_text.html)
  through every slot of
  [`mschart_theme()`](https://github.com/martinctc/mschart2/reference/set_theme.md).
  Only the properties supplied are changed, so the font family can be
  switched while preserving the theme’s relative sizing. Works on
  classical and chartEx charts. (Axis titles already accept spaces and
  special characters such as `#`, `&` and parentheses.)

### Package

- Rebranded from `mschart` to `mschart2`. All original authorship and
  the MIT license are retained.
