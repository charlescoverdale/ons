# Changelog

## ons (development version)

Every function was compared with the file it reads on the ONS website,
over the whole length of each series. The numbers themselves were right.
These faults were in which file was read, how dates were handled and
what the help said.

### Changes to results

- [`ons_get()`](https://charlescoverdale.github.io/ons/reference/ons_get.md)
  could return a series at the wrong frequency. Many codes are in
  several ONS datasets, and it used whichever was released last. After
  the quarterly national accounts came out, `ons_get("IKBJ")`, the
  monthly trade balance, returned quarterly figures. It now returns the
  highest frequency that is still published, from the latest release
  that has it, and a message names the dataset when there is a choice.
- `ons_retail_sales("value")` left out fuel, while `"volume"` included
  it. Both now cover all retailers including fuel. The value of sales
  fell 2.6% in 2020 on this basis, where the old series showed a rise of
  0.5%. For the old series use `ons_get("J43S")`.
- [`ons_house_prices()`](https://charlescoverdale.github.io/ons/reference/ons_house_prices.md)
  missed the newest file on the last day of some months.
- [`ons_gdp()`](https://charlescoverdale.github.io/ons/reference/ons_gdp.md)
  returned superseded figures, without a warning, if the download of the
  latest dataset failed. A failed download is now an error.

### New features

- [`ons_get()`](https://charlescoverdale.github.io/ons/reference/ons_get.md)
  has two new arguments. `frequency` picks monthly, quarterly or annual
  figures: annual GDP goes back to 1948 and quarterly GDP to 1955.
  `dataset` picks the ONS dataset.
- Results carry the ONS title, dataset, unit, frequency and release date
  in `attr(x, "series")`.

### Bug fixes

- Dates such as `"01/02/2024"` were read as the year 1, so a `from` was
  ignored and a `to` returned nothing. Dates must now be written
  YYYY-MM-DD, and anything else is an error, as is a `from` later than
  `to`. Dates outside a series give a warning that says when it runs.
- With no connection, most functions said that the ONS had discontinued
  the series. They now say what went wrong: no connection, too many
  requests, an error at the ONS, or a series that is no longer there.
- Requests are spaced out and repeated when the ONS says there were too
  many. If it asks for a wait of over 20 seconds, that is an error and
  not a pause that could last an hour. ons now needs httr2 1.2.2 or
  later.
- An error page or an empty reply is no longer stored in the cache and
  read as data. Files stored by earlier versions are downloaded again.
- Series with a pound sign in their title no longer give warnings about
  text that cannot be translated.
- [`ons_search()`](https://charlescoverdale.github.io/ons/reference/ons_search.md)
  gives release dates in London time. Those in summer were a day early.
- [`clear_cache()`](https://charlescoverdale.github.io/ons/reference/clear_cache.md)
  deletes only files that ons downloaded. If you had pointed
  `options(ons.cache_dir = )` at a folder that held your own work, it
  deleted every file in it. The default cache folder was never affected.
  The package’s tests no longer clear your own cache.
- HTTP requests had no timeout, so a server that accepted the connection
  and then stopped sending hung the R session. Requests now stop if the
  connection takes over 20 seconds to open or the transfer stalls for 60
  seconds. Set `options(ons.timeout = <seconds>)` for a hard cap on each
  request.

### Documentation

- Unemployment, employment and inactivity are averages of three months,
  dated by the middle month. The help said the first. Growth in earnings
  is dated by the last of its three months.
- [`ons_population()`](https://charlescoverdale.github.io/ons/reference/ons_population.md)
  is in people, not thousands.
  [`ons_monthly_gdp()`](https://charlescoverdale.github.io/ons/reference/ons_monthly_gdp.md)
  is an index with 2024 = 100, not 2019.
  [`ons_wages()`](https://charlescoverdale.github.io/ons/reference/ons_wages.md)
  gives total pay for the level and the growth rate, and regular pay for
  the real index.
- The first dates of GDP, trade, public finances, productivity, retail
  sales and the CPI are corrected.
- The article “The UK economy in five charts” gave the wrong months for
  its survey figures on long-term sickness.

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
  [`ons_inactivity()`](https://charlescoverdale.github.io/ons/reference/ons_inactivity.md),
  [`ons_wages()`](https://charlescoverdale.github.io/ons/reference/ons_wages.md),
  [`ons_trade()`](https://charlescoverdale.github.io/ons/reference/ons_trade.md),
  [`ons_retail_sales()`](https://charlescoverdale.github.io/ons/reference/ons_retail_sales.md),
  [`ons_house_prices()`](https://charlescoverdale.github.io/ons/reference/ons_house_prices.md),
  [`ons_productivity()`](https://charlescoverdale.github.io/ons/reference/ons_productivity.md),
  [`ons_population()`](https://charlescoverdale.github.io/ons/reference/ons_population.md),
  [`ons_public_finances()`](https://charlescoverdale.github.io/ons/reference/ons_public_finances.md).
- Generic fetch:
  [`ons_get()`](https://charlescoverdale.github.io/ons/reference/ons_get.md)
  fetches any series by CDID code.
- Discovery:
  [`ons_search()`](https://charlescoverdale.github.io/ons/reference/ons_search.md)
  searches the ONS catalogue by keyword.
- Caching:
  [`clear_cache()`](https://charlescoverdale.github.io/ons/reference/clear_cache.md)
  manages locally cached data.
