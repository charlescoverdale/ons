# Search for ONS time series

Finds time series by the words in their titles, and gives the codes to
use in
[`ons_get()`](https://charlescoverdale.github.io/ons/reference/ons_get.md).
A series that is in several datasets has a row for each.

## Usage

``` r
ons_search(query, limit = 10L)
```

## Source

<https://developer.ons.gov.uk/search/>

## Arguments

- query:

  What to look for, such as `"GDP growth"`, or a code.

- limit:

  The most rows to return, from 1 to 1000. A message says how many there
  are in all.

## Value

A data frame with one row for each series and dataset, and the columns

- cdid:

  Text. The code, to give to
  [`ons_get()`](https://charlescoverdale.github.io/ons/reference/ons_get.md).

- dataset_id:

  Text. The dataset it is in, which
  [`ons_get()`](https://charlescoverdale.github.io/ons/reference/ons_get.md)
  takes as `dataset`.

- title:

  Text. What the ONS calls the series.

- release_date:

  Text. The day the dataset last came out, as `"2026-12-31"`.

## If the ONS changes its search

[`ons_get()`](https://charlescoverdale.github.io/ons/reference/ons_get.md)
and `ons_search()` ask the ONS search service, at `api.beta.ons.gov.uk`,
where a code is. The ONS says that this service "is currently in Beta
and still being developed" and that "there may occasionally be breaking
changes" (<https://developer.ons.gov.uk/>, read on 28 December 2026). If
that happens you get an error, not wrong figures. The functions for one
subject, such as
[`ons_cpi()`](https://charlescoverdale.github.io/ons/reference/ons_cpi.md),
do not use the search.

## See also

Other any series:
[`ons_get()`](https://charlescoverdale.github.io/ons/reference/ons_get.md)

## Examples

``` r
# \donttest{
op <- options(ons.cache_dir = tempdir())
try(ons_search("GDP per head", limit = 5))
#> Downloading a list of series from the ONS.
#> The first 5 of 1437. Set `limit` for more.
#>   cdid dataset_id                                                     title
#> 1 N3Y8        QNA      GDP (Average) per head, q-on-q4 growth rate CVM SA %
#> 2 N3Y8       UKEA      GDP (Average) per head, q-on-q4 growth rate CVM SA %
#> 3 N3Y7        QNA       GDP (Average) per head, q-on-q growth rate CVM SA %
#> 4 N3Y6       UKEA GDP (Average) per head, year on year growth rate CVM SA %
#> 5 N3Y8        PN2      GDP (Average) per head, q-on-q4 growth rate CVM SA %
#>   release_date
#> 1   2026-12-22
#> 2   2026-12-22
#> 3   2026-12-22
#> 4   2026-12-22
#> 5   2026-11-12
options(op)
# }
```
