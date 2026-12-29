# Gross domestic product, by quarter

Growth and the level of UK GDP. The ONS publishes a first estimate, and
then the quarterly national accounts, which revise it. This reads both
datasets and returns the one released last.

## Usage

``` r
ons_gdp(
  measure = c("growth", "yoy", "level", "nominal"),
  from = NULL,
  to = NULL,
  cache = TRUE
)
```

## Source

<https://www.ons.gov.uk/economy/grossdomesticproductgdp>

## Arguments

- measure:

  `"growth"` on the quarter before, `"yoy"` for growth on the same
  quarter a year before, `"level"` for GDP after inflation (the ONS
  calls it a chained volume measure), or `"nominal"` for GDP in the
  prices of the time.

- from, to:

  First and last date to keep, as a `Date` or as text such as
  `"2020-01-31"`. A period is kept if its first day is between them. The
  default, `NULL`, keeps everything.

- cache:

  `TRUE` uses a saved copy that is under a day old, if there is one,
  unless new figures were due since. `FALSE` downloads again.

## Value

A data frame with one row for each quarter and the columns

- date:

  Date. The first day of the quarter.

- value:

  Number. Per cent for growth, GBP million for levels.

`attr(x, "series")` describes the series, as in
[`ons_cpi()`](https://charlescoverdale.github.io/ons/reference/ons_cpi.md).

## Details

Levels start in the first quarter of 1955. For annual GDP from 1948 use
`ons_get("ABMI", frequency = "annual")`, or `"YBHA"` for current prices.

## Series used

- `"growth"`: IHYQ, from dataset PN2 or QNA, seasonally adjusted. The
  ONS calls it "Gross Domestic Product: Quarter on Quarter growth: CVM
  SA".

- `"yoy"`: IHYR, from dataset PN2 or QNA, seasonally adjusted. The ONS
  calls it "Gross Domestic Product: q-on-q4 growth rate CVM SA".

- `"level"`: ABMI, from dataset PN2 or QNA, seasonally adjusted. The ONS
  calls it "Gross Domestic Product: chained volume measures: Seasonally
  adjusted".

- `"nominal"`: YBHA, from dataset PN2 or QNA, seasonally adjusted. The
  ONS calls it "Gross Domestic Product at market prices: Current price:
  Seasonally adjusted".

## See also

Other prices, output and trade:
[`ons_cpi()`](https://charlescoverdale.github.io/ons/reference/ons_cpi.md),
[`ons_monthly_gdp()`](https://charlescoverdale.github.io/ons/reference/ons_monthly_gdp.md),
[`ons_retail_sales()`](https://charlescoverdale.github.io/ons/reference/ons_retail_sales.md),
[`ons_trade()`](https://charlescoverdale.github.io/ons/reference/ons_trade.md)

## Examples

``` r
# \donttest{
op <- options(ons.cache_dir = tempdir())
try(ons_gdp(from = "2025-01-01"))
#> Downloading IHYQ (PN2) from the ONS.
#> Downloading IHYQ (QNA) from the ONS.
#>         date value
#> 1 2025-01-01   0.6
#> 2 2025-04-01   0.0
#> 3 2025-07-01   0.2
#> 4 2025-10-01   0.1
#> 5 2026-01-01   0.6
#> 6 2026-04-01   0.5
#> 7 2026-07-01   0.6
options(op)
# }
```
