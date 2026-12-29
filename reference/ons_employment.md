# Employment rate

The share of people aged 16 to 64 who are in work, from February 1971.

## Usage

``` r
ons_employment(
  group = c("total", "male", "female"),
  from = NULL,
  to = NULL,
  cache = TRUE
)
```

## Source

<https://www.ons.gov.uk/employmentandlabourmarket/peopleinwork/employmentandemployeetypes>

## Arguments

- group:

  `"total"`, `"male"` or `"female"`.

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

- `"total"`: LF24, from dataset LMS, seasonally adjusted. The ONS calls
  it "Employment rate (aged 16 to 64, seasonally adjusted)".

- `"male"`: MGSV, from dataset LMS, seasonally adjusted. The ONS calls
  it "Male employment rate (aged 16 to 64, seasonally adjusted)".

- `"female"`: LF25, from dataset LMS, seasonally adjusted. The ONS calls
  it "Female employment rate (aged 16 to 64, seasonally adjusted)".

## See also

Other work and pay:
[`ons_unemployment()`](https://charlescoverdale.github.io/ons/reference/ons_unemployment.md),
[`ons_wages()`](https://charlescoverdale.github.io/ons/reference/ons_wages.md)

## Examples

``` r
# \donttest{
op <- options(ons.cache_dir = tempdir())
try(ons_employment("female", from = "2026-01-01"))
#> Downloading LF25 (LMS) from the ONS.
#>         date value
#> 1 2026-01-01  72.3
#> 2 2026-02-01  72.2
#> 3 2026-03-01  72.0
#> 4 2026-04-01  72.2
#> 5 2026-05-01  72.3
#> 6 2026-06-01  72.2
#> 7 2026-07-01  72.4
#> 8 2026-08-01  72.5
#> 9 2026-09-01  72.4
options(op)
# }
```
