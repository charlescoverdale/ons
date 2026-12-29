# Unemployment rate

The share of people aged 16 and over in the labour force who are out of
work and looking for it, from February 1971.

## Usage

``` r
ons_unemployment(from = NULL, to = NULL, cache = TRUE)
```

## Source

<https://www.ons.gov.uk/employmentandlabourmarket/peoplenotinwork/unemployment>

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

  Date. The first day of the middle month of the three.

- value:

  Number. Per cent.

`attr(x, "series")` describes the series, as in
[`ons_cpi()`](https://charlescoverdale.github.io/ons/reference/ons_cpi.md).

## Details

Each figure is an average of three months, and the ONS files it under
the middle one: the rate for August to October 2026 is dated 2026-09-01.
Growth in pay from
[`ons_wages()`](https://charlescoverdale.github.io/ons/reference/ons_wages.md)
covers three months too, but is dated by the last one.

## Series used

- MGSX, from dataset LMS, seasonally adjusted. The ONS calls it
  "Unemployment rate (aged 16 and over, seasonally adjusted)".

## See also

Other work and pay:
[`ons_employment()`](https://charlescoverdale.github.io/ons/reference/ons_employment.md),
[`ons_wages()`](https://charlescoverdale.github.io/ons/reference/ons_wages.md)

## Examples

``` r
# \donttest{
op <- options(ons.cache_dir = tempdir())
try(ons_unemployment(from = "2026-01-01"))
#> Downloading MGSX (LMS) from the ONS.
#> Waiting 10s for retry backoff ■■■■                            
#> Waiting 10s for retry backoff ■■■■■■■■■■■■■                   
#> Waiting 10s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■          
#> Waiting 10s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■ 
#>         date value
#> 1 2026-01-01   4.9
#> 2 2026-02-01   5.0
#> 3 2026-03-01   4.9
#> 4 2026-04-01   4.9
#> 5 2026-05-01   4.9
#> 6 2026-06-01   4.9
#> 7 2026-07-01   4.7
#> 8 2026-08-01   4.6
#> 9 2026-09-01   4.7
options(op)
# }
```
