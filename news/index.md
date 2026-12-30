# Changelog

## ons (development version)

### Monthly GDP growth, and figures on the day of a release

- The help for
  [`ons_monthly_gdp()`](https://charlescoverdale.github.io/ons/reference/ons_monthly_gdp.md)
  now says to use `ons_get("ECYX")` for growth. The index is rounded to
  one decimal place, so growth worked out from it differs from the ONS’s
  own figure, by 0.1 as a rule, in 144 of 357 months.
- A saved copy is no longer used once new figures are due. Before, a
  copy saved in the hours before a release was used for up to a day
  after it. The same goes for the saved list of datasets that a code is
  in: with `frequency` set, `ons_get("ABMI")` could miss a dataset that
  had come out that morning.
- The help says that the ONS estimated the first years of the CPI and
  CPIH afterwards, with the month in which each official series starts,
  and that some codes have the opposite sign to their title, such as
  `"J5II"`.

### Cut to eleven functions

The package had 16 functions. The five that went each returned one or
two series.
[`ons_get()`](https://charlescoverdale.github.io/ons/reference/ons_get.md)
returns four of them with the same dates and figures, and the ukhousing
package has the fifth. What stays is easier to keep right when the ONS
moves a series, because every code is now in one table.

| Removed | Use instead |
|----|----|
| `ons_inactivity()` | `ons_get("LF2M")` |
| `ons_population()` | `ons_get("UKPOP")` |
| `ons_productivity()` | `ons_get("LZVB")` for output an hour, `ons_get("A4YM")` for output a worker |
| `ons_public_finances()` | `ons_get("DZLS")` |
| `ons_house_prices()` | `ukh_hpi("united-kingdom", from = "1968-04-01")` in the ukhousing package: the ONS has no code for it |

### If you used a removed function

These faults are in version 0.1.5:

- `ons_house_prices()` missed the newest file when it was run on the
  last day of some months.
- The help for `ons_population()` said thousands. The figures are
  people.
- The help for `ons_inactivity()` said that a figure is dated by the
  first day of its period. It covers three months and is dated by the
  middle one.
- The help gave the wrong first year for `ons_public_finances()`. The
  figures start in April 1997, not 1993.
- Dates written day first were misread, as described below.

### Corrections: results change

Results from version 0.1.5 that use any of these should be run again.

- [`ons_get()`](https://charlescoverdale.github.io/ons/reference/ons_get.md)
  could return a series at the wrong frequency. Many codes are in
  several ONS datasets, and it used the one released last. After the
  quarterly national accounts came out, `ons_get("IKBJ")`, the monthly
  trade balance, returned quarterly figures. It now returns the highest
  frequency that is still published, from the latest release that has
  it. A message names the dataset when there is a choice, and a warning
  says so if two datasets of the same day have different figures.
- `ons_retail_sales("value")` left out fuel, while `"volume"` included
  it. Both now cover all retailers, fuel included. In the ONS’s annual
  figures the value of sales fell 2.6% in 2020 on this basis, where the
  old series rose 0.5%. For the old series use `ons_get("J43S")`.
- [`ons_gdp()`](https://charlescoverdale.github.io/ons/reference/ons_gdp.md)
  returned figures that had been revised, without a warning, if the
  download of the latest dataset failed. That is now an error.
- Dates such as `"01/02/2024"` were read as the year 1, so a `from` was
  ignored and a `to` returned nothing. Dates must now be written like
  `"2024-01-31"`. Anything else is an error, and so is a `from` after
  `to`.
- [`ons_search()`](https://charlescoverdale.github.io/ons/reference/ons_search.md)
  returned at most 50 rows, whatever `limit` said. It now returns up to
  1000, and says how many there are in all. Release dates in summer were
  a day early.

### New

- [`ons_get()`](https://charlescoverdale.github.io/ons/reference/ons_get.md)
  has two new arguments. `frequency` picks monthly, quarterly or annual
  figures: annual GDP goes back to 1948 and quarterly GDP to 1955.
  `dataset` picks the ONS dataset.
- `attr(x, "series")` gives the ONS’s title, dataset, unit, frequency
  and release dates.
- The help page of each function lists the codes it uses.

### Fixes

- With no connection, most functions said that the ONS may have moved or
  discontinued the series. They now say what went wrong: no connection,
  too many requests, an error at the ONS, a web page in place of data,
  or a series that is no longer there.
- When the ONS cannot be reached, the saved copy is used, with a warning
  that gives its date. It used to be an error.
- Requests are spaced out and tried again when the ONS is busy. A
  request that hangs is given up after a minute, and tried four times at
  most. If the ONS asks for a wait of over 20 seconds, you get a message
  and not a pause that could last an hour.
- A web page sent in place of data was saved, so the same call went on
  failing for a day. Every download is now checked first. Files saved by
  earlier versions are downloaded again.
- [`ons_get()`](https://charlescoverdale.github.io/ons/reference/ons_get.md)
  and
  [`ons_search()`](https://charlescoverdale.github.io/ons/reference/ons_search.md)
  needed the jsonlite package, which was not installed with ons. It now
  is.
- A warning says when the ONS has not updated a series for over a year,
  and
  [`ons_get()`](https://charlescoverdale.github.io/ons/reference/ons_get.md)
  points out a series that starts with zeros for periods without
  figures, such as GDP a head before 1955.
- Dates outside a series give a warning that says when it runs.
- A wrong choice, such as `ons_cpi("ppi")`, gives a message that names
  the argument.
- [`clear_cache()`](https://charlescoverdale.github.io/ons/reference/clear_cache.md)
  deletes only files that ons saved. If you had pointed
  `options(ons.cache_dir = )` at a folder with your own work, it deleted
  every file in it. The default folder was never affected.
- Series with a pound sign in the title no longer give warnings about
  text that cannot be translated.
- Unemployment and employment rates are averages of three months, dated
  by the middle one. The help said the first day of the period. Growth
  in pay is dated by the last of its three months.
- The help and the README now have the right base year for
  [`ons_monthly_gdp()`](https://charlescoverdale.github.io/ons/reference/ons_monthly_gdp.md)
  (2024 = 100, not 2019), and the right first dates for GDP, trade,
  retail sales and the CPI. The help also says that
  [`ons_wages()`](https://charlescoverdale.github.io/ons/reference/ons_wages.md)
  gives total pay for the level and its growth, and regular pay for the
  real index, and that
  [`ons_trade()`](https://charlescoverdale.github.io/ons/reference/ons_trade.md)
  includes gold.

## ons 0.1.5

CRAN release: 2026-11-01

Data-correctness release.

- [`ons_gdp()`](https://charlescoverdale.github.io/ons/reference/ons_gdp.md)
  read every measure from the first-estimate dataset (PN2), which is
  only updated at each first estimate. After the quarterly national
  accounts (QNA) are published it is out of date: in October 2026 it
  still gave Q2 2026 GDP of GBP 712.5bn in the old chained-volume
  prices, where the national accounts give GBP 744.5bn after Blue Book
  2026, and growth of 0.4% rather than the revised 0.5%. Each series is
  now read from whichever of the two datasets the ONS released most
  recently.
- `ons_gdp(measure = "yoy")` returned annual figures (series IHYP), one
  row a year, from a quarterly function. It now returns the quarterly
  series (IHYR): growth on the same quarter a year earlier.
- `ons_wages(measure = "real")` failed with HTTP 404: the ONS moved the
  real earnings index (A2F8) from the LMS dataset to EMP. Both are now
  tried.
- The cache never expired, so a series downloaded once was returned
  unchanged on every later call, missing each new release. Cached copies
  are now re-fetched after 24 hours; set
  `options(ons.cache_ttl = <hours>)` to change this.

## ons 0.1.4

CRAN release: 2026-09-09

- Added rate limiting to
  [`ons_search()`](https://charlescoverdale.github.io/ons/reference/ons_search.md)
  to match other API functions and prevent accidental 429 errors.

## ons 0.1.3

CRAN release: 2026-03-18

- Examples now wrapped in [`try()`](https://rdrr.io/r/base/try.html) to
  handle transient ONS API failures gracefully during CRAN checks.

## ons 0.1.2

- Removed non-existent pkgdown URL from DESCRIPTION.

## ons 0.1.1

- Examples now cache to
  [`tempdir()`](https://rdrr.io/r/base/tempfile.html) instead of the
  user’s home directory, fixing CRAN policy compliance for `\donttest`
  examples.
- Cache directory is now configurable via
  `options(ons.cache_dir = ...)`.

## ons 0.1.0

CRAN release: 2026-03-12

- Initial release.
- Data functions:
  [`ons_gdp()`](https://charlescoverdale.github.io/ons/reference/ons_gdp.md),
  [`ons_monthly_gdp()`](https://charlescoverdale.github.io/ons/reference/ons_monthly_gdp.md),
  [`ons_cpi()`](https://charlescoverdale.github.io/ons/reference/ons_cpi.md),
  [`ons_unemployment()`](https://charlescoverdale.github.io/ons/reference/ons_unemployment.md),
  [`ons_employment()`](https://charlescoverdale.github.io/ons/reference/ons_employment.md),
  `ons_inactivity()`,
  [`ons_wages()`](https://charlescoverdale.github.io/ons/reference/ons_wages.md),
  [`ons_trade()`](https://charlescoverdale.github.io/ons/reference/ons_trade.md),
  [`ons_retail_sales()`](https://charlescoverdale.github.io/ons/reference/ons_retail_sales.md),
  `ons_house_prices()`, `ons_productivity()`, `ons_population()`,
  `ons_public_finances()`.
- Generic fetch:
  [`ons_get()`](https://charlescoverdale.github.io/ons/reference/ons_get.md)
  fetches any series by CDID code.
- Discovery:
  [`ons_search()`](https://charlescoverdale.github.io/ons/reference/ons_search.md)
  searches the ONS catalogue by keyword.
- Caching:
  [`clear_cache()`](https://charlescoverdale.github.io/ons/reference/clear_cache.md)
  manages locally cached data.
