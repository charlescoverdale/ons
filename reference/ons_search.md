# Search for ONS time series

Searches the ONS catalogue for time series matching a keyword or phrase.
Returns CDID codes, titles, and dataset information that can be used
with
[`ons_get()`](https://charlescoverdale.github.io/ons/reference/ons_get.md).
A series that is in several datasets has a row for each.

## Usage

``` r
ons_search(query, limit = 10L)
```

## Source

<https://www.ons.gov.uk>

## Arguments

- query:

  Character. Search term (e.g. `"GDP growth"`, `"unemployment"`).

- limit:

  Integer. Maximum number of results to return (default 10, maximum 50).

## Value

A data frame with columns:

- cdid:

  Character. The CDID code.

- dataset_id:

  Character. The ONS dataset that holds it. Pass it to
  [`ons_get()`](https://charlescoverdale.github.io/ons/reference/ons_get.md)
  as `dataset` to read that copy.

- title:

  Character. Description of the series.

- release_date:

  Character. Date of the most recent release, as YYYY-MM-DD.

## See also

Other data access:
[`clear_cache()`](https://charlescoverdale.github.io/ons/reference/clear_cache.md),
[`ons_get()`](https://charlescoverdale.github.io/ons/reference/ons_get.md)

## Examples

``` r
# \donttest{
op <- options(ons.cache_dir = tempdir())
try(ons_search("GDP growth"))
#>    cdid dataset_id                                         title release_date
#> 1  KB82        PN2                 Revisions to GDP CVM growth %   2026-02-12
#> 2  KB82        QNA                 Revisions to GDP CVM growth %   2026-12-22
#> 3  MNF4        QNA GDP Deflator: Quarter on quarter growth: SA %   2026-12-22
#> 4  IHYT        PN2 GDP Deflator: Quarter on quarter growth: SA %   2026-11-12
#> 5  IHYS        QNA       GDP Deflator: Year on Year growth: SA %   2026-12-22
#> 6  MNF4        PN2 GDP Deflator: Quarter on quarter growth: SA %   2026-11-12
#> 7  IHYT        QNA GDP Deflator: Quarter on quarter growth: SA %   2026-12-22
#> 8  IHYS       UKEA       GDP Deflator: Year on Year growth: SA %   2026-12-22
#> 9  MNF3        QNA       GDP Deflator: Year on Year growth: SA %   2026-12-22
#> 10 IHYT       UKEA GDP Deflator: Quarter on quarter growth: SA %   2026-12-22
options(op)
# }
```
