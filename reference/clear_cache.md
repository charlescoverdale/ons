# Delete the saved copies of ONS files

Every download is saved in `tools::R_user_dir("ons", "cache")`, or in
the folder set with `options(ons.cache_dir = )`, and used again for a
day. For another time, set `options(ons.cache_ttl = )` to a number of
hours. New figures are fetched on the day they are due all the same. In
a folder of your own, only files that ons saved are deleted.

## Usage

``` r
clear_cache(max_age_days = NULL)
```

## Arguments

- max_age_days:

  Delete only copies older than this many days. The default, `NULL`,
  deletes them all.

## Value

`NULL`, invisibly. A message says how many files were deleted.

## Examples

``` r
op <- options(ons.cache_dir = file.path(tempdir(), "ons"))
clear_cache(max_age_days = 7)
#> Deleted 0 saved files from /tmp/RtmpMs11Ou/ons.
options(op)
```
