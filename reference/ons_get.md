# Any ONS time series, by its code

Every ONS time series has a short code, which the ONS calls a CDID. Give
one or more, and get the figures.
[`ons_search()`](https://charlescoverdale.github.io/ons/reference/ons_search.md)
finds codes, and so does the [ONS
website](https://www.ons.gov.uk/timeseriestool).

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

  One or more codes, up to 50, such as `"IHYQ"` for growth in GDP. Small
  letters work too.

- from, to:

  First and last date to keep, as a `Date` or as text such as
  `"2020-01-31"`. A period is kept if its first day is between them. The
  default, `NULL`, keeps everything.

- cache:

  `TRUE` uses a saved copy that is under a day old, if there is one,
  unless new figures were due since. `FALSE` downloads again.

- frequency:

  `"monthly"`, `"quarterly"` or `"annual"`. Annual figures can go back
  further: GDP is annual from 1948 and quarterly from 1955.

- dataset:

  One ONS dataset, such as `"QNA"`: see `dataset_id` in
  [`ons_search()`](https://charlescoverdale.github.io/ons/reference/ons_search.md).

## Value

A data frame with one row for each code and period, and the columns

- date:

  Date. The first day of the period. Rates from the Labour Force Survey
  are averages of three months and carry the middle one. Growth in
  average earnings carries the last of its three.

- cdid:

  Text. The code.

- value:

  Number.

`attr(x, "series")` is a data frame with the ONS's title, dataset, unit,
release date, next release and the frequency, one row for each code.

## Which figures you get

The same code can be in several ONS datasets, which come out on
different days and hold different frequencies. The trade balance,
`"IKBJ"`, is monthly in the trade release (`"MRET"`) and quarterly in
the national accounts (`"QNA"`). When there is a choice, `ons_get()`
takes

1.  the highest frequency that is still published: monthly before
    quarterly before annual. One that stopped over 13 months before the
    newest figures is not used, and a message says so.

2.  from the dataset released last, which should have the latest
    revisions. Of several released on the same day, it takes `"QNA"`,
    the quarterly national accounts, or else the first in the alphabet.
    A warning says so if their figures differ, as they do for some
    series on the government's finances.

A message names the dataset it used and the others that have the code.
To choose yourself, set `frequency` or `dataset`. Datasets last released
over a year before the newest one are read only if you name them. A
warning tells you if the ONS has not updated a series for over a year.

## Signs and frequencies

The figures are as the ONS publishes them. A few codes have the opposite
sign to their title: `"J5II"`, "Net Borrowing", is negative when the
government borrows. `"DZLS"` is the same with the usual sign.

If you ask for codes of different frequencies at once, a quarter carries
the date of its first month, as that month does. `attr(x, "series")` has
the frequency of each code.

## If the ONS changes its search

`ons_get()` and
[`ons_search()`](https://charlescoverdale.github.io/ons/reference/ons_search.md)
ask the ONS search service, at `api.beta.ons.gov.uk`, where a code is.
The ONS says that this service "is currently in Beta and still being
developed" and that "there may occasionally be breaking changes"
(<https://developer.ons.gov.uk/>, read on 28 December 2026). If that
happens you get an error, not wrong figures. The functions for one
subject, such as
[`ons_cpi()`](https://charlescoverdale.github.io/ons/reference/ons_cpi.md),
do not use the search.

## See also

Other any series:
[`ons_search()`](https://charlescoverdale.github.io/ons/reference/ons_search.md)

## Examples

``` r
# \donttest{
op <- options(ons.cache_dir = tempdir())
try({
  # Growth in GDP a head, and inflation
  ons_get(c("N3Y7", "D7G7"), from = "2026-01-01")

  # GDP before the quarterly figures start
  gdp <- ons_get("ABMI", frequency = "annual", to = "1954-12-31")
  gdp
  attr(gdp, "series")
})
#> Downloading a list of series from the ONS.
#> Downloading N3Y7 (QNA) from the ONS.
#> Downloading N3Y7 (UKEA) from the ONS.
#> Waiting 10s for retry backoff ■■■■                            
#> Waiting 10s for retry backoff ■■■■■■■■                        
#> Waiting 10s for retry backoff ■■■■■■■■■■■■■■■■■               
#> Waiting 10s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■■■■■      
#> Waiting 10s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■ 
#> Downloading N3Y7 (PN2) from the ONS.
#> N3Y7: quarterly figures from dataset QNA, released 2026-12-22. Also in UKEA and
#> PN2.
#> Downloading a list of series from the ONS.
#> Downloading a list of series from the ONS.
#> Downloading ABMI (QNA) from the ONS.
#> Waiting 10s for retry backoff ■■■■                            
#> Waiting 10s for retry backoff ■■■■■■■■■■■■                    
#> Waiting 10s for retry backoff ■■■■■■■■■■■■■■■■■■■■■           
#> Waiting 10s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■  
#> Waiting 10s for retry backoff ■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■■ 
#> Downloading ABMI (UKEA) from the ONS.
#> ABMI: annual figures from dataset QNA, released 2026-12-22. Also in UKEA, PN2,
#> BB, and PGDP.
#>   cdid                                                                   title
#> 1 ABMI Gross Domestic Product: chained volume measures: Seasonally adjusted £m
#>   dataset unit release_date     next_release frequency
#> 1     QNA  £ m   2026-12-22 12 February 2027    annual
options(op)
# }
```
