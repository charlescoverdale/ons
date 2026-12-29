# Trade with the rest of the world

Exports and imports of goods and services together, for every month from
January 1997, in the prices of the time.

## Usage

``` r
ons_trade(
  measure = c("balance", "exports", "imports"),
  from = NULL,
  to = NULL,
  cache = TRUE
)
```

## Source

<https://www.ons.gov.uk/economy/nationalaccounts/balanceofpayments>

## Arguments

- measure:

  `"balance"` for exports less imports, which is negative when the UK
  buys more than it sells, or `"exports"` or `"imports"`.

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

  Number. GBP million.

`attr(x, "series")` describes the series, as in
[`ons_cpi()`](https://charlescoverdale.github.io/ons/reference/ons_cpi.md).

## Details

These figures include gold and other precious metals. The headline
balance in the ONS's bulletin leaves them out, because they swing a lot:
for that one, use `ons_get("FSID")`.

Quarterly figures go back to 1955 and annual ones to 1948: use
[`ons_get()`](https://charlescoverdale.github.io/ons/reference/ons_get.md)
with the codes below and `frequency`.

## Series used

- `"balance"`: IKBJ, from dataset MRET, seasonally adjusted. The ONS
  calls it "Total Trade (TT): WW: Balance: BOP: CP: SA".

- `"exports"`: IKBH, from dataset MRET, seasonally adjusted. The ONS
  calls it "Total Trade (TT): WW: Exports: BOP: CP: SA".

- `"imports"`: IKBI, from dataset MRET, seasonally adjusted. The ONS
  calls it "Total Trade (TT): WW: Imports: BOP: CP: SA".

## See also

Other prices, output and trade:
[`ons_cpi()`](https://charlescoverdale.github.io/ons/reference/ons_cpi.md),
[`ons_gdp()`](https://charlescoverdale.github.io/ons/reference/ons_gdp.md),
[`ons_monthly_gdp()`](https://charlescoverdale.github.io/ons/reference/ons_monthly_gdp.md),
[`ons_retail_sales()`](https://charlescoverdale.github.io/ons/reference/ons_retail_sales.md)

## Examples

``` r
# \donttest{
op <- options(ons.cache_dir = tempdir())
try(ons_trade(from = "2026-01-01"))
#> Downloading IKBJ (MRET) from the ONS.
#> Waiting 10s for retry backoff ■■■■                            
#> Waiting 10s for retry backoff ■■■■■■                          
#> Waiting 10s for retry backoff ■■■■■■■■■■■■■■■                 
#> Waiting 10s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■■■        
#> Waiting 10s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■ 
#>          date  value
#> 1  2026-01-01    852
#> 2  2026-02-01  -6573
#> 3  2026-03-01 -10433
#> 4  2026-04-01  -6059
#> 5  2026-05-01  -2494
#> 6  2026-06-01  -4221
#> 7  2026-07-01  -2802
#> 8  2026-08-01  -2567
#> 9  2026-09-01  -5134
#> 10 2026-10-01  -5427
options(op)
# }
```
