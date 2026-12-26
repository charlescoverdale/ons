# ons

[![CRAN
status](https://www.r-pkg.org/badges/version/ons)](https://CRAN.R-project.org/package=ons)
[![CRAN
downloads](https://cranlogs.r-pkg.org/badges/ons)](https://cran.r-project.org/package=ons)
[![Total
Downloads](https://cranlogs.r-pkg.org/badges/grand-total/ons)](https://CRAN.R-project.org/package=ons)
[![Lifecycle:
stable](https://img.shields.io/badge/lifecycle-stable-brightgreen.svg)](https://lifecycle.r-lib.org/articles/stages.html#stable)
[![License:
MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://opensource.org/licenses/MIT)

An R package for downloading data from the [Office for National
Statistics](https://www.ons.gov.uk).

## What is the ONS?

The Office for National Statistics is the UK’s national statistical
authority. It produces the headline economic data that drives policy and
markets: GDP, inflation, unemployment, wages, trade, house prices,
retail sales, and population estimates. Its releases move sterling, set
the agenda for the Bank of England’s Monetary Policy Committee, and
underpin economic research across the UK.

The ONS publishes thousands of time series through its
[website](https://www.ons.gov.uk), each identified by a short CDID code.
The data is freely available, but using it programmatically requires
knowing these codes, constructing download URLs with topic paths and
dataset identifiers, parsing CSV files with metadata headers, and
handling mixed-frequency data where annual, quarterly, and monthly
observations appear in a single file.

This package replaces all of that with named functions that return clean
data frames.

## How is this different from existing packages?

The [`onsr`](https://cran.r-project.org/package=onsr) package on CRAN
wraps the ONS Beta API, which serves census data and regional breakdowns
but few of the headline economic time series.

This package takes a different approach. It fetches data directly from
the ONS website’s CSV time series endpoint, which covers every published
CDID. Named functions such as
[`ons_gdp()`](https://charlescoverdale.github.io/ons/reference/ons_gdp.md),
[`ons_cpi()`](https://charlescoverdale.github.io/ons/reference/ons_cpi.md)
and
[`ons_unemployment()`](https://charlescoverdale.github.io/ons/reference/ons_unemployment.md)
handle series codes, URL construction, frequencies and caching.

## Why does this package exist?

The data is freely available, but using it programmatically requires
knowing obscure CDID codes (GDP growth is `IHYQ`, the CPI annual rate is
`D7G7`), constructing URLs with topic paths and dataset identifiers,
parsing CSV files that mix metadata headers with data rows, and
filtering out duplicate observations where annual, quarterly, and
monthly data appear in the same file. Every analyst who works with ONS
data writes the same boilerplate.

``` r

# Without this package
url <- paste0(
  "https://www.ons.gov.uk/generator?format=csv",
  "&uri=/economy/grossdomesticproductgdp/timeseries/ihyq/pn2"
)
raw <- readLines(url)
# ... skip metadata rows, parse periods, filter frequency, handle errors ...

# With this package
library(ons)
ons_gdp(from = "2020-01-01")
```

------------------------------------------------------------------------

## Installation

``` r

install.packages("ons")

# Or install the development version from GitHub
# install.packages("devtools")
devtools::install_github("charlescoverdale/ons")
```

------------------------------------------------------------------------

## Functions

| Function | Description | From |
|----|----|----|
| [`ons_gdp()`](https://charlescoverdale.github.io/ons/reference/ons_gdp.md) | Quarterly GDP (growth, YoY, level, nominal) | 1955 |
| [`ons_monthly_gdp()`](https://charlescoverdale.github.io/ons/reference/ons_monthly_gdp.md) | Monthly GDP index | 1997 |
| [`ons_cpi()`](https://charlescoverdale.github.io/ons/reference/ons_cpi.md) | Consumer price inflation (CPI, CPIH, RPI; rate or index) | 1988 (RPI 1948) |
| [`ons_unemployment()`](https://charlescoverdale.github.io/ons/reference/ons_unemployment.md) | Unemployment rate (16+, seasonally adjusted) | 1971 |
| [`ons_employment()`](https://charlescoverdale.github.io/ons/reference/ons_employment.md) | Employment rate (total, male, female) | 1971 |
| [`ons_inactivity()`](https://charlescoverdale.github.io/ons/reference/ons_inactivity.md) | Economic inactivity (thousands) | 1971 |
| [`ons_wages()`](https://charlescoverdale.github.io/ons/reference/ons_wages.md) | Average weekly earnings (level, growth, real) | 2000 |
| [`ons_trade()`](https://charlescoverdale.github.io/ons/reference/ons_trade.md) | Monthly trade balance, exports, imports (GBP millions) | 1997 |
| [`ons_retail_sales()`](https://charlescoverdale.github.io/ons/reference/ons_retail_sales.md) | Retail sales index including fuel (volume or value) | 1996 |
| [`ons_house_prices()`](https://charlescoverdale.github.io/ons/reference/ons_house_prices.md) | UK average house price (GBP) | 1968 |
| [`ons_productivity()`](https://charlescoverdale.github.io/ons/reference/ons_productivity.md) | Quarterly output per hour or per worker (index) | 1997 |
| [`ons_population()`](https://charlescoverdale.github.io/ons/reference/ons_population.md) | Mid-year population estimates (people) | 1971 |
| [`ons_public_finances()`](https://charlescoverdale.github.io/ons/reference/ons_public_finances.md) | Monthly public sector net borrowing (GBP millions) | 1997 |
| [`ons_get()`](https://charlescoverdale.github.io/ons/reference/ons_get.md) | Fetch any series by CDID code | Any |
| [`ons_search()`](https://charlescoverdale.github.io/ons/reference/ons_search.md) | Search the ONS catalogue by keyword |  |
| [`clear_cache()`](https://charlescoverdale.github.io/ons/reference/clear_cache.md) | Delete locally cached data files |  |

The result of each function carries the ONS title, dataset, unit and
release date: see `attr(x, "series")`. Unemployment, employment and
inactivity are three-month averages, which the ONS files under the
middle month. Pay growth is also a three-month average but is filed
under the last month, so the rate for August to October is dated
September and the pay growth for the same months October.

------------------------------------------------------------------------

## Examples

### How fast is the UK economy growing?

``` r

library(ons)

# Quarterly GDP growth
gdp <- ons_gdp(from = "2000-01-01")
tail(gdp, 6)
#>           date value
#> 102 2025-04-01   0.0
#> 103 2025-07-01   0.2
#> 104 2025-10-01   0.1
#> 105 2026-01-01   0.6
#> 106 2026-04-01   0.5
#> 107 2026-07-01   0.6
```

------------------------------------------------------------------------

### How has inflation changed over time?

``` r

# CPI annual rate
cpi <- ons_cpi(from = "2024-01-01")
tail(cpi, 6)
#>          date value
#> 30 2026-06-01   2.6
#> 31 2026-07-01   2.9
#> 32 2026-08-01   3.1
#> 33 2026-09-01   3.5
#> 34 2026-10-01   3.6
#> 35 2026-11-01   3.6

# CPIH or RPI
cpih <- ons_cpi(measure = "cpih", from = "2024-01-01")
rpi  <- ons_cpi(measure = "rpi", type = "index", from = "2024-01-01")
```

------------------------------------------------------------------------

### What is the UK unemployment rate?

``` r

# Unemployment rate (16+, SA)
unemp <- ons_unemployment(from = "2020-01-01")
tail(unemp, 6)
#>          date value
#> 76 2026-04-01   4.9
#> 77 2026-05-01   4.9
#> 78 2026-06-01   4.9
#> 79 2026-07-01   4.7
#> 80 2026-08-01   4.6
#> 81 2026-09-01   4.7
```

------------------------------------------------------------------------

### How have wages changed over time?

``` r

# Average weekly earnings (GBP)
wages <- ons_wages(from = "2024-01-01")
tail(wages, 6)
#>          date value
#> 29 2026-05-01   751
#> 30 2026-06-01   756
#> 31 2026-07-01   757
#> 32 2026-08-01   758
#> 33 2026-09-01   761
#> 34 2026-10-01   762

# Year-on-year growth or real terms
growth <- ons_wages(measure = "growth", from = "2024-01-01")
real   <- ons_wages(measure = "real", from = "2024-01-01")
```

------------------------------------------------------------------------

### What is the average UK house price?

``` r

# UK average house price
hp <- ons_house_prices(from = "2024-01-01")
tail(hp, 6)
#>          date average_price_gbp annual_change_pct
#> 29 2026-05-01            271618               2.9
#> 30 2026-06-01            271224               1.7
#> 31 2026-07-01            274114               2.0
#> 32 2026-08-01            274460               1.4
#> 33 2026-09-01            273367               1.4
#> 34 2026-10-01            272566               1.1
```

------------------------------------------------------------------------

### What is the UK’s trade balance?

``` r

# Trade balance (GBP millions, negative = deficit)
trade <- ons_trade(from = "2024-01-01")
tail(trade, 6)
#>          date value
#> 29 2026-05-01 -2494
#> 30 2026-06-01 -4221
#> 31 2026-07-01 -2802
#> 32 2026-08-01 -2567
#> 33 2026-09-01 -5134
#> 34 2026-10-01 -5427

# Exports or imports separately
exports <- ons_trade(measure = "exports", from = "2024-01-01")
```

------------------------------------------------------------------------

### How much is the UK government borrowing?

``` r

# Public sector net borrowing (GBP millions)
pf <- ons_public_finances(from = "2024-01-01")
tail(pf, 6)
#>          date value
#> 30 2026-06-01 12712
#> 31 2026-07-01  -473
#> 32 2026-08-01 16057
#> 33 2026-09-01 22132
#> 34 2026-10-01 16378
#> 35 2026-11-01  8675
```

------------------------------------------------------------------------

### Fetching any series by CDID code

``` r

# If you know the ONS CDID code, use ons_get() directly
# Find codes at https://www.ons.gov.uk/timeseriestool

# GDP growth vs CPI inflation
ons_get(c("IHYQ", "D7G7"), from = "2024-01-01", to = "2024-06-30")
#>         date cdid value
#> 1 2024-01-01 IHYQ   0.7
#> 2 2024-04-01 IHYQ   0.6
#> 3 2024-01-01 D7G7   4.0
#> 4 2024-02-01 D7G7   3.4
#> 5 2024-03-01 D7G7   3.2
#> 6 2024-04-01 D7G7   2.3
#> 7 2024-05-01 D7G7   2.0
#> 8 2024-06-01 D7G7   2.0

# Search for series by keyword
ons_search("GDP growth", limit = 5)
#>   cdid dataset_id                                         title release_date
#> 1 KB82        QNA                 Revisions to GDP CVM growth %   2026-12-22
#> 2 KB82        PN2                 Revisions to GDP CVM growth %   2026-02-12
#> 3 MNF3        QNA       GDP Deflator: Year on Year growth: SA %   2026-12-22
#> 4 IHYS        QNA       GDP Deflator: Year on Year growth: SA %   2026-12-22
#> 5 MNF4        PN2 GDP Deflator: Quarter on quarter growth: SA %   2026-11-12
```

Many codes are in several ONS datasets.
[`ons_get()`](https://charlescoverdale.github.io/ons/reference/ons_get.md)
returns the highest frequency that is still published, from the dataset
released last, and says which one it used. Set `frequency` or `dataset`
to choose.

``` r

# Annual GDP goes back further than quarterly GDP
gdp <- ons_get("ABMI", frequency = "annual")
head(gdp, 3)
#>         date cdid  value
#> 1 1948-01-01 ABMI 468350
#> 2 1949-01-01 ABMI 483721
#> 3 1950-01-01 ABMI 499756
attr(gdp, "series")[c("title", "dataset", "unit", "release_date")]
#>                                                                     title dataset unit release_date
#> 1 Gross Domestic Product: chained volume measures: Seasonally adjusted £m    UKEA  £ m   2026-12-22
```

------------------------------------------------------------------------

## Caching

All downloads are cached locally in your user cache directory. Calls
within 24 hours return the cached copy without a network request; after
that the series is fetched again, so new releases and revisions come
through. Set `options(ons.cache_ttl = 168)` to keep cached data for a
week, or any other number of hours.

``` r

# Force a fresh download
ons_gdp(from = "2020-01-01", cache = FALSE)

# Remove files older than 7 days
clear_cache(max_age_days = 7)

# Remove all cached files
clear_cache()
```

------------------------------------------------------------------------

## Related packages

| Package | Description |
|----|----|
| [`boe`](https://github.com/charlescoverdale/boe) | Bank of England data (rates, monetary policy, financial markets) |
| [`hmrc`](https://github.com/charlescoverdale/hmrc) | HM Revenue & Customs tax data |
| [`obr`](https://github.com/charlescoverdale/obr) | Office for Budget Responsibility fiscal forecasts |
| [`ukhousing`](https://github.com/charlescoverdale/ukhousing) | UK Land Registry and planning data |
| [`fred`](https://github.com/charlescoverdale/fred) | US Federal Reserve (FRED) data |
| [`readecb`](https://github.com/charlescoverdale/readecb) | European Central Bank data |
| [`readoecd`](https://github.com/charlescoverdale/readoecd) | OECD international data |
| [`inflateR`](https://github.com/charlescoverdale/inflateR) | Inflation adjustment for UK price series |
| [`inflationkit`](https://github.com/charlescoverdale/inflationkit) | Inflation analysis (decomposition, persistence, Phillips curve) |
| [`nowcast`](https://github.com/charlescoverdale/nowcast) | Economic nowcasting (bridge equations) |
| [`debtkit`](https://github.com/charlescoverdale/debtkit) | Debt sustainability analysis |
| [`inequality`](https://github.com/charlescoverdale/inequality) | Inequality and poverty measurement |

------------------------------------------------------------------------

## Issues

Please report bugs or requests at
<https://github.com/charlescoverdale/ons/issues>.

## Keywords

UK economic data, Office for National Statistics, ONS, GDP, CPI,
inflation, unemployment, employment, wages, trade, retail sales, house
prices, productivity, population, public finances, R package, open data
