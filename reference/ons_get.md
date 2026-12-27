# Download any ONS time series by CDID code

Fetches time series from the ONS website by their CDID, the short code
the ONS gives every series. Codes can be found with
[`ons_search()`](https://charlescoverdale.github.io/ons/reference/ons_search.md)
or in the time series explorer at
<https://www.ons.gov.uk/timeseriestool>.

## Usage

``` r
ons_get(
  cdid,
  from = NULL,
  to = NULL,
  cache = TRUE,
  frequency = NULL,
  dataset = NULL
)
```

## Source

<https://www.ons.gov.uk>

## Arguments

- cdid:

  Character vector. One or more ONS CDID codes (e.g. `"IHYQ"` for
  quarterly GDP growth), in capitals or not. Maximum 50 codes per call.

- from:

  Date or character (YYYY-MM-DD). Drops periods that start before this
  date. Defaults to `NULL` (all available data).

- to:

  Date or character (YYYY-MM-DD). Drops periods that start after this
  date. Defaults to `NULL` (up to the latest observation).

- cache:

  Logical. Use cached data if available (default `TRUE`).

- frequency:

  `"monthly"`, `"quarterly"` or `"annual"`. The default, `NULL`, is
  described in Details. Some annual series go back further than the
  quarterly ones: GDP is annual from 1948, quarterly from 1955.

- dataset:

  Optional ONS dataset to read, such as `"QNA"`. See `dataset_id` in
  [`ons_search()`](https://charlescoverdale.github.io/ons/reference/ons_search.md).

## Value

A data frame with columns:

- date:

  Date. First day of the period. For series that are three-month
  averages, it is in the month the ONS files them under: the middle
  month for Labour Force Survey rates, the last for growth in average
  earnings.

- cdid:

  Character. The CDID code.

- value:

  Numeric. Observation value.

`attr(x, "series")` is a data frame with the title, dataset, unit,
frequency and release date of each series.

## Details

Many codes are in several ONS datasets, which are released on different
days and hold different frequencies. The trade balance, `"IKBJ"`, is
monthly in the trade release (`"MRET"`) and quarterly in the national
accounts (`"QNA"`). `ons_get()` uses the highest frequency that is still
being published, from the dataset released last. A message says which
dataset that was when there is a choice. Use `frequency` or `dataset` to
choose for yourself. Datasets last released over a year before the
newest one are not looked at unless you name them.

Different codes in one call can have different frequencies.

## See also

Other data access:
[`clear_cache()`](https://charlescoverdale.github.io/ons/reference/clear_cache.md),
[`ons_search()`](https://charlescoverdale.github.io/ons/reference/ons_search.md)

## Examples

``` r
# \donttest{
op <- options(ons.cache_dir = tempdir())
try({
  ons_get("IHYQ", from = "2020-01-01")

  # Annual GDP before the quarterly figures start
  gdp <- ons_get("ABMI", frequency = "annual", to = "1954-12-31")
  gdp
  attr(gdp, "series")
})
#> ℹ Fetching "IHYQ"
#> ✔ Fetching "IHYQ" [328ms]
#> 
#> ℹ IHYQ: quarterly values from dataset UKEA, released 2026-12-22. Also in QNA,
#>   PN2, and PGDP.
#> ℹ Fetching "ABMI"
#> Waiting 10s for retry backoff ■■■■                            
#> Waiting 10s for retry backoff ■■■■■■■■■■■                     
#> Waiting 10s for retry backoff ■■■■■■■■■■■■■■■■■■■■            
#> Waiting 10s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■   
#> Waiting 10s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■ 
#> ℹ Fetching "ABMI"

#> ✔ Fetching "ABMI" [10.3s]
#> 
#> ℹ ABMI: annual values from dataset UKEA, released 2026-12-22. Also in QNA, PN2,
#>   BB, and PGDP.
#>   cdid                                                                   title
#> 1 ABMI Gross Domestic Product: chained volume measures: Seasonally adjusted £m
#>   dataset unit release_date  next_release frequency
#> 1    UKEA  £ m   2026-12-22 25 March 2027    annual
options(op)
# }
```
