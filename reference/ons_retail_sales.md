# Retail sales

What shops in Great Britain sell, fuel included, as an index from
January 1996.

## Usage

``` r
ons_retail_sales(
  type = c("volume", "value"),
  from = NULL,
  to = NULL,
  cache = TRUE
)
```

## Source

<https://www.ons.gov.uk/businessindustryandtrade/retailindustry>

## Arguments

- type:

  `"volume"` for the quantity bought, or `"value"` for the money spent.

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

The volume index is seasonally adjusted and the value index is not, so
the value jumps every December. To compare the two, use
`ons_get("J5C4")`: the value index, seasonally adjusted.

## Series used

- `"volume"`: J5EK, from dataset DRSI, seasonally adjusted. The ONS
  calls it "RSI:Volume Seasonally Adjusted:All Retailers inc fuel".

- `"value"`: J5AH, from dataset DRSI, not seasonally adjusted. The ONS
  calls it "RSI:Value Not seasonally Adjusted:All Retailers inc fuel".

## See also

Other prices, output and trade:
[`ons_cpi()`](https://charlescoverdale.github.io/ons/reference/ons_cpi.md),
[`ons_gdp()`](https://charlescoverdale.github.io/ons/reference/ons_gdp.md),
[`ons_monthly_gdp()`](https://charlescoverdale.github.io/ons/reference/ons_monthly_gdp.md),
[`ons_trade()`](https://charlescoverdale.github.io/ons/reference/ons_trade.md)

## Examples

``` r
# \donttest{
op <- options(ons.cache_dir = tempdir())
try(ons_retail_sales(from = "2026-01-01"))
#> Downloading J5EK (DRSI) from the ONS.
#> Waiting 10s for retry backoff ■■■■                            
#> Waiting 10s for retry backoff ■■■■■■                          
#> Waiting 10s for retry backoff ■■■■■■■■■■■■■■■                 
#> Waiting 10s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■■■        
#> Waiting 10s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■ 
#>          date value
#> 1  2026-01-01 102.6
#> 2  2026-02-01 101.8
#> 3  2026-03-01 102.2
#> 4  2026-04-01 101.2
#> 5  2026-05-01 102.6
#> 6  2026-06-01 103.1
#> 7  2026-07-01 102.7
#> 8  2026-08-01 103.4
#> 9  2026-09-01 102.7
#> 10 2026-10-01 103.3
#> 11 2026-11-01 103.6
options(op)
# }
```
