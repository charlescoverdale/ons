# Monthly estimate of GDP

An index of the output of the whole economy after inflation, from
January 1997. It comes out sooner than the quarterly figures and moves
around more.

## Usage

``` r
ons_monthly_gdp(from = NULL, to = NULL, cache = TRUE)
```

## Source

<https://www.ons.gov.uk/economy/grossdomesticproductgdp>

## Arguments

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

  Number. An index, with 2024 = 100 in December 2026. The ONS changes
  the base year from time to time.

`attr(x, "series")` describes the series, as in
[`ons_cpi()`](https://charlescoverdale.github.io/ons/reference/ons_cpi.md).

## Details

For growth, use `ons_get("ECYX")` for one month, or `ons_get("ED3H")`
for three months on the three before. The ONS works these out before it
rounds. The index is rounded to one decimal place, so growth worked out
from it is often 0.1 out.

## Series used

- ECY2, from dataset MGDP, seasonally adjusted. The ONS calls it "Gross
  Value Added - Monthly".

## See also

Other prices, output and trade:
[`ons_cpi()`](https://charlescoverdale.github.io/ons/reference/ons_cpi.md),
[`ons_gdp()`](https://charlescoverdale.github.io/ons/reference/ons_gdp.md),
[`ons_retail_sales()`](https://charlescoverdale.github.io/ons/reference/ons_retail_sales.md),
[`ons_trade()`](https://charlescoverdale.github.io/ons/reference/ons_trade.md)

## Examples

``` r
# \donttest{
op <- options(ons.cache_dir = tempdir())
try(ons_monthly_gdp(from = "2026-01-01"))
#> Downloading ECY2 (MGDP) from the ONS.
#> Waiting 10s for retry backoff ■■■■                            
#> Waiting 10s for retry backoff ■■■■■■■■■■■■■                   
#> Waiting 10s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■          
#> Waiting 10s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■ 
#>          date value
#> 1  2026-01-01 101.3
#> 2  2026-02-01 101.8
#> 3  2026-03-01 102.3
#> 4  2026-04-01 102.2
#> 5  2026-05-01 102.2
#> 6  2026-06-01 102.6
#> 7  2026-07-01 103.0
#> 8  2026-08-01 103.0
#> 9  2026-09-01 103.3
#> 10 2026-10-01 103.3
options(op)
# }
```
