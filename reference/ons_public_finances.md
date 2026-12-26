# Download public sector finances

Downloads public sector net borrowing (excluding public sector banks)
from the ONS. Available from April 1997. The figures are not seasonally
adjusted, and a negative one is a surplus.

## Usage

``` r
ons_public_finances(from = NULL, to = NULL, cache = TRUE)
```

## Source

<https://www.ons.gov.uk>

## Arguments

- from:

  Date or character (YYYY-MM-DD). Start date. Defaults to `NULL` (all
  available data).

- to:

  Date or character (YYYY-MM-DD). End date. Defaults to `NULL`.

- cache:

  Logical. Use cached data if available (default `TRUE`).

## Value

A data frame with columns:

- date:

  Date. First day of the month.

- value:

  Numeric. Public sector net borrowing (GBP millions).

`attr(x, "series")` is a one-row data frame with the ONS title, dataset,
unit, frequency and release date.

## Examples

``` r
# \donttest{
op <- options(ons.cache_dir = tempdir())
try(ons_public_finances(from = "2020-01-01"))
#> ℹ Fetching public sector net borrowing
#> Waiting 10s for retry backoff ■■■■                            
#> Waiting 10s for retry backoff ■■■■■■■■■■■■                    
#> Waiting 10s for retry backoff ■■■■■■■■■■■■■■■■■■■■■           
#> Waiting 10s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■  
#> Waiting 10s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■ 
#> ℹ Fetching public sector net borrowing

#> ✔ Fetching public sector net borrowing [10.3s]
#> 
#>          date  value
#> 1  2020-01-01  -8149
#> 2  2020-02-01   1983
#> 3  2020-03-01   6894
#> 4  2020-04-01  48982
#> 5  2020-05-01  51103
#> 6  2020-06-01  32147
#> 7  2020-07-01  21821
#> 8  2020-08-01  23998
#> 9  2020-09-01  27970
#> 10 2020-10-01  17902
#> 11 2020-11-01  21404
#> 12 2020-12-01  23917
#> 13 2021-01-01   1265
#> 14 2021-02-01  15494
#> 15 2021-03-01  24839
#> 16 2021-04-01  23168
#> 17 2021-05-01  16777
#> 18 2021-06-01  18360
#> 19 2021-07-01   3946
#> 20 2021-08-01  13542
#> 21 2021-09-01  16419
#> 22 2021-10-01   7663
#> 23 2021-11-01   7007
#> 24 2021-12-01   9466
#> 25 2022-01-01 -12309
#> 26 2022-02-01   6741
#> 27 2022-03-01   5193
#> 28 2022-04-01  13159
#> 29 2022-05-01   8461
#> 30 2022-06-01  18602
#> 31 2022-07-01    286
#> 32 2022-08-01   7554
#> 33 2022-09-01  15032
#> 34 2022-10-01  10771
#> 35 2022-11-01  15243
#> 36 2022-12-01  15625
#> 37 2023-01-01  -8882
#> 38 2023-02-01  10662
#> 39 2023-03-01  17312
#> 40 2023-04-01  20352
#> 41 2023-05-01  15742
#> 42 2023-06-01  19438
#> 43 2023-07-01   3274
#> 44 2023-08-01  12023
#> 45 2023-09-01  16026
#> 46 2023-10-01  16682
#> 47 2023-11-01  15219
#> 48 2023-12-01   8315
#> 49 2024-01-01 -15114
#> 50 2024-02-01  10551
#> 51 2024-03-01  13403
#> 52 2024-04-01  19456
#> 53 2024-05-01  17627
#> 54 2024-06-01  14706
#> 55 2024-07-01   3961
#> 56 2024-08-01  14876
#> 57 2024-09-01  18807
#> 58 2024-10-01  19200
#> 59 2024-11-01  13370
#> 60 2024-12-01  18496
#> 61 2025-01-01 -14971
#> 62 2025-02-01  11639
#> 63 2025-03-01  13416
#> 64 2025-04-01  20196
#> 65 2025-05-01  18267
#> 66 2025-06-01  24273
#> 67 2025-07-01   1376
#> 68 2025-08-01  15254
#> 69 2025-09-01  22654
#> 70 2025-10-01  16062
#> 71 2025-11-01   9806
#> 72 2025-12-01  12805
#> 73 2026-01-01 -31670
#> 74 2026-02-01  10618
#> 75 2026-03-01  11050
#> 76 2026-04-01  22933
#> 77 2026-05-01  18713
#> 78 2026-06-01  12712
#> 79 2026-07-01   -473
#> 80 2026-08-01  16057
#> 81 2026-09-01  22132
#> 82 2026-10-01  16378
#> 83 2026-11-01   8675
options(op)
# }
```
