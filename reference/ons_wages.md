# Average weekly earnings

Average pay before tax for employees in Great Britain, from January 2000
(growth from March 2001).

## Usage

``` r
ons_wages(
  measure = c("level", "growth", "real"),
  from = NULL,
  to = NULL,
  cache = TRUE
)
```

## Source

<https://www.ons.gov.uk/employmentandlabourmarket/peopleinwork/earningsandworkinghours>

## Arguments

- measure:

  `"level"` for total pay in GBP a week, `"growth"` for total pay over
  three months compared with the same three a year before, in per cent,
  or `"real"` for an index of regular pay after inflation, with 2015 =
  100.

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

  Date. The first day of the month. For growth, that is the last month
  of the three.

- value:

  Number. GBP a week, per cent, or the index.

`attr(x, "series")` describes the series, as in
[`ons_cpi()`](https://charlescoverdale.github.io/ons/reference/ons_cpi.md).

## Details

The level and its growth are for total pay, which includes bonuses but
not backdated pay. The real index is for regular pay, without bonuses,
and takes out inflation as measured by CPIH. So its growth is not the
growth of total pay less the CPI. For real total pay, use
`ons_get("A2FD")`.

On 15 December 2026 the ONS said that a fault in the tax data behind its
register of businesses may have made growth in pay about 0.2 percentage
points too low during 2026.

## Series used

- `"level"`: KAB9, from dataset LMS, seasonally adjusted. The ONS calls
  it "AWE: Whole Economy Level (GBP): Seasonally Adjusted Total Pay".

- `"growth"`: KAC3, from dataset LMS, seasonally adjusted. The ONS calls
  it "AWE: Whole Economy Year on Year Three Month Average Growth (%):
  Seasonally Adjusted Total Pay".

- `"real"`: A2F8, from dataset EMP, seasonally adjusted. The ONS calls
  it "AWE: Whole Economy Real Terms Index: Seasonally Adjusted Regular
  Pay".

## See also

Other work and pay:
[`ons_employment()`](https://charlescoverdale.github.io/ons/reference/ons_employment.md),
[`ons_unemployment()`](https://charlescoverdale.github.io/ons/reference/ons_unemployment.md)

## Examples

``` r
# \donttest{
op <- options(ons.cache_dir = tempdir())
try(ons_wages("real", from = "2026-01-01"))
#> Downloading A2F8 (EMP) from the ONS.
#> Waiting 10s for retry backoff ■■■■                            
#> Waiting 10s for retry backoff ■■■■■■■■                        
#> Waiting 10s for retry backoff ■■■■■■■■■■■■■■■■                
#> Waiting 10s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■■■■       
#> Waiting 10s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■ 
#>          date value
#> 1  2026-01-01 108.7
#> 2  2026-02-01 108.7
#> 3  2026-03-01 108.4
#> 4  2026-04-01 108.9
#> 5  2026-05-01 109.1
#> 6  2026-06-01 109.4
#> 7  2026-07-01 109.1
#> 8  2026-08-01 109.0
#> 9  2026-09-01 108.5
#> 10 2026-10-01 108.6
options(op)
# }
```
