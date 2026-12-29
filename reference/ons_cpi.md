# Consumer price inflation: CPI, CPIH and RPI

The annual rate of inflation, or the price index behind it, for every
month. The CPI is the measure the Bank of England's target is set in.
CPIH adds the costs of living in your own home and Council Tax. The RPI
is older, and the ONS never revises it.

## Usage

``` r
ons_cpi(
  measure = c("cpi", "cpih", "rpi"),
  type = c("rate", "index"),
  from = NULL,
  to = NULL,
  cache = TRUE
)
```

## Source

<https://www.ons.gov.uk/economy/inflationandpriceindices>

## Arguments

- measure:

  `"cpi"`, `"cpih"` or `"rpi"`.

- type:

  `"rate"` for the change in prices over twelve months, in per cent, or
  `"index"` for the level of prices: 2015 = 100 for the CPI and CPIH,
  January 1987 = 100 for the RPI.

- from, to:

  First and last date to keep, as a `Date` or as text such as
  `"2020-01-31"`. A period is kept if its first day is between them. The
  default, `NULL`, keeps everything.

- cache:

  `TRUE` uses a saved copy that is under a day old, if there is one,
  unless new figures were due since. `FALSE` downloads again.

## Value

A data frame with one row for each month and the columns

- date:

  Date. The first day of the month.

- value:

  Number. Per cent, or the index.

`attr(x, "series")` is a data frame with the ONS's code, title, dataset,
unit, release date, next release and frequency.

## Details

The CPI and CPIH indices start in January 1988 and their rates a year
later. The ONS estimated the first years afterwards. The official CPI
starts in January 1996 and its rate in January 1997. For CPIH it is
January 2005 and January 2006. The RPI index starts in January 1987 and
its rate in June 1948.

## Series used

- `"cpi"`, `"rate"`: D7G7, from dataset MM23, not seasonally adjusted.
  The ONS calls it "CPI ANNUAL RATE 00: ALL ITEMS".

- `"cpi"`, `"index"`: D7BT, from dataset MM23, not seasonally adjusted.
  The ONS calls it "CPI INDEX 00: ALL ITEMS".

- `"cpih"`, `"rate"`: L55O, from dataset MM23, not seasonally adjusted.
  The ONS calls it "CPIH ANNUAL RATE 00: ALL ITEMS".

- `"cpih"`, `"index"`: L522, from dataset MM23, not seasonally adjusted.
  The ONS calls it "CPIH INDEX 00: ALL ITEMS".

- `"rpi"`, `"rate"`: CZBH, from dataset MM23, not seasonally adjusted.
  The ONS calls it "RPI All Items: Percentage change over 12 months".

- `"rpi"`, `"index"`: CHAW, from dataset MM23, not seasonally adjusted.
  The ONS calls it "RPI All Items Index".

## See also

Other prices, output and trade:
[`ons_gdp()`](https://charlescoverdale.github.io/ons/reference/ons_gdp.md),
[`ons_monthly_gdp()`](https://charlescoverdale.github.io/ons/reference/ons_monthly_gdp.md),
[`ons_retail_sales()`](https://charlescoverdale.github.io/ons/reference/ons_retail_sales.md),
[`ons_trade()`](https://charlescoverdale.github.io/ons/reference/ons_trade.md)

## Examples

``` r
# \donttest{
op <- options(ons.cache_dir = tempdir())
try(ons_cpi(from = "2026-01-01"))
#> Downloading D7G7 (MM23) from the ONS.
#>          date value
#> 1  2026-01-01   3.0
#> 2  2026-02-01   3.0
#> 3  2026-03-01   3.3
#> 4  2026-04-01   2.8
#> 5  2026-05-01   2.8
#> 6  2026-06-01   2.6
#> 7  2026-07-01   2.9
#> 8  2026-08-01   3.1
#> 9  2026-09-01   3.5
#> 10 2026-10-01   3.6
#> 11 2026-11-01   3.6
options(op)
# }
```
