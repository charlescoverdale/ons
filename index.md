# ons

Download UK inflation, GDP, jobs, pay, trade and any other time series
from the Office for National Statistics (ONS) into R.

## The UK’s numbers are free. Finding the right one is the hard part.

Is inflation falling? Is pay keeping up? Is the economy growing? In the
UK the answers come from the ONS, the national statistical institute.
Its figures are used for the Bank of England’s inflation target, and to
raise state pensions and benefits.

Anybody can download them. But the website was made for looking up one
number, and its search has 58,816 entries for time series:

- **Series go by code.** The inflation rate is `D7G7`. Growth in GDP is
  `IHYQ`
- **One code can be in several places.** The trade balance, `IKBJ`, is
  in six datasets. Only one has monthly figures that are up to date,
  four have quarterly ones, and one stopped in 2021. They come out on
  different days, with different revisions
- **One file mixes everything.** Years, quarters and months follow each
  other in the same column, under a few lines of description
- **Dates mean different things.** Unemployment for August to October is
  filed under September. Growth in pay for the same three months is
  filed under October

`ons` has a function for each of the best known series. For the rest,
give it the code: it finds the datasets, picks the most frequent and
most recent figures, tells you which it used, and returns a data frame.

## How is this different from what already exists?

``` r

# Without ons
url <- paste0("https://www.ons.gov.uk/generator?format=csv&uri=",
              "/economy/inflationandpriceindices/timeseries/d7g7/mm23")
raw <- read.csv(url, header = FALSE)
raw <- raw[grepl("^[0-9]{4} [A-Z]{3}$", raw$V1), ]    # keep the months, drop years and quarters
raw$date  <- as.Date(paste("1", raw$V1), "%d %Y %b")  # fails if R is not in English
raw$value <- as.numeric(raw$V2)

# With ons
cpi <- ons_cpi()
```

- [onsr](https://CRAN.R-project.org/package=onsr) by Kostas Vasilopoulos
  reads tables from the ONS’s newer service for developers, with figures
  by region, age or product. On 29 December 2026 its version 1.0.2
  listed 60 of the 339 tables there, eight of them from the 2021 Census.
  `ons` is for single time series by code. Both have functions called
  [`ons_get()`](https://charlescoverdale.github.io/ons/reference/ons_get.md)
  and
  [`ons_search()`](https://charlescoverdale.github.io/ons/reference/ons_search.md),
  so if you load both, write
  [`ons::ons_get()`](https://charlescoverdale.github.io/ons/reference/ons_get.md)
- [nomisdata](https://CRAN.R-project.org/package=nomisdata) by Cheryl
  Isabella Lim reads Nomis, the ONS’s service for jobs, benefits and the
  census by local area
- [pdfetch](https://CRAN.R-project.org/package=pdfetch) by Abiel
  Reinhart covers eleven sources in several countries. Its function for
  the ONS, `pdfetch_ONS()`, returned an error for the example in its own
  help on 29 December 2026 (version 0.3.3)

## Installation

``` r

install.packages("ons")

# Or install the development version from GitHub
# install.packages("devtools")
devtools::install_github("charlescoverdale/ons")
```

This page describes the development version. The [change
log](https://charlescoverdale.github.io/ons/news/) lists what differs
from the version on CRAN, where
[`ons_get()`](https://charlescoverdale.github.io/ons/reference/ons_get.md)
can return quarterly figures for a monthly series.

## Examples

Are people in the UK better off than before the pandemic? Each example
adds a piece to the answer.

### 1. How much have prices gone up?

``` r

library(ons)

cpi <- ons_cpi(from = "2015-01-01")

par(mar = c(2.5, 4, 2.5, 1), las = 1, bty = "l")
plot(cpi$date, cpi$value, type = "l", lwd = 2, col = "#1f4e79",
     ylim = c(-1, 12), yaxs = "i", xlab = "", ylab = "Per cent")
abline(h = 2, lty = 2, col = "#c0504d")
text(as.Date("2021-10-01"), 1.4, "Target: 2 per cent", adj = 0, col = "#c0504d")
title("Consumer price inflation (CPI), change on a year before", adj = 0, font.main = 1)
```

![Line chart of the UK's annual CPI inflation rate since 2015, with a
dashed line at the 2 per cent
target](reference/figures/README-prices-1.png)

``` r


index <- ons_cpi(type = "index", from = "2019-12-01")
tail(index$value, 1) / index$value[1]
#> [1] 1.331797
```

Inflation peaked at 11.1 per cent in October 2022, the highest in this
series, which goes back to 1989 (the ONS estimated the years before 1997
afterwards). The rate has come down, but prices have not: in November
2026 they were 33 per cent higher than in December 2019.

### 2. Has pay kept up?

``` r

pay  <- ons_wages("level", from = "2019-12-01")   # GBP a week, with bonuses
real <- ons_wages("real", from = "2019-12-01")    # after inflation, without bonuses

both <- merge(pay, real, by = "date", suffixes = c("_gbp", "_real"))
both[c(1, nrow(both)), ]
#>          date value_gbp value_real
#> 1  2019-12-01       542      104.0
#> 83 2026-10-01       762      108.6
```

Just about. The average weekly pay packet is 41 per cent bigger, but
after inflation regular pay is up by only 4.4 per cent in almost seven
years. Look back further and it is worse: real pay is 4.1 per cent above
its peak in 2007 and 2008.

### 3. Has the economy grown?

GDP has its own function. GDP a head does not, so use its code, `IHXW`:

``` r

gdp  <- ons_gdp("level", from = "2015-01-01")
head <- ons_get("IHXW", from = "2015-01-01")

rebase <- function(x) 100 * x$value / x$value[x$date == as.Date("2019-10-01")]

par(mar = c(2.5, 4, 2.5, 1), las = 1, bty = "l")
plot(gdp$date, rebase(gdp), type = "l", lwd = 2, col = "#1f4e79",
     ylim = c(75, 110), yaxs = "i", xlab = "", ylab = "Last quarter of 2019 = 100")
lines(head$date, rebase(head), lwd = 2, col = "#c0504d")
legend("bottomright", c("GDP", "GDP a head"), lwd = 2, col = c("#1f4e79", "#c0504d"), bty = "n")
title("GDP after inflation", adj = 0, font.main = 1)
```

![Line chart of UK GDP and GDP a head after inflation, with the end of
2019 set to 100](reference/figures/README-gdp-1.png)

Yes, but there are more people to share it. By the third quarter of 2026
GDP was 6.9 per cent above its level at the end of 2019, and GDP a head
only 2.3 per cent.

### 4. Are people still in work?

``` r

work <- merge(ons_employment(), ons_unemployment(), by = "date",
              suffixes = c("_employed", "_unemployed"))
work[work$date %in% c(as.Date("2019-11-01"), max(work$date)), ]
#>           date value_employed value_unemployed
#> 586 2019-11-01           76.4              3.7
#> 668 2026-09-01           75.3              4.7
```

Slightly fewer. The share of people aged 16 to 64 with a job went from
76.4 to 75.3 per cent, and unemployment from 3.7 to 4.7 per cent. Each
figure is an average of three months, dated by the middle one:
2019-11-01 is October to December 2019.

### 5. What about everything else?

Search for words, then ask for the code. A message says which dataset
the figures are from:

``` r

ons_search("total trade balance", limit = 4)
#> Downloading a list of series from the ONS.
#> The first 4 of 19091. Set `limit` for more.
#>   cdid dataset_id                                       title release_date
#> 1 IKBJ       PNBP  Total Trade (TT): WW: Balance: BOP: CP: SA   2026-12-22
#> 2 IKBM        QNA Total Trade (TT): WW: Balance: BOP: CVM: SA   2026-12-22
#> 3 IKBM        PN2 Total Trade (TT): WW: Balance: BOP: CVM: SA   2026-11-12
#> 4 IKBJ        PN2  Total Trade (TT): WW: Balance: BOP: CP: SA   2026-11-12

ons_get("IKBJ", from = "2026-08-01")
#> IKBJ: monthly figures from dataset MRET, released 2026-12-11. Also in PNBP, QNA, UKEA, PN2, and
#> DIOP.
#>         date cdid value
#> 1 2026-08-01 IKBJ -2567
#> 2 2026-09-01 IKBJ -5134
#> 3 2026-10-01 IKBJ -5427
```

For another choice, set `frequency` or `dataset`. `attr(x, "series")`
has the ONS’s title, the unit, and the dates of this release and the
next. A longer guide shows more: [the UK economy in five
charts](https://charlescoverdale.github.io/ons/articles/economy.html).

## Functions

### Prices, output and trade

| Function | What you get | From |
|----|----|----|
| [`ons_cpi()`](https://charlescoverdale.github.io/ons/reference/ons_cpi.md) | Inflation or the price index: CPI, CPIH or RPI, by month | 1988 (RPI: 1948) |
| [`ons_gdp()`](https://charlescoverdale.github.io/ons/reference/ons_gdp.md) | GDP by quarter: growth, growth on a year before, the level after inflation, or in the prices of the time | 1955 |
| [`ons_monthly_gdp()`](https://charlescoverdale.github.io/ons/reference/ons_monthly_gdp.md) | GDP by month, as an index. For growth, use `ons_get("ECYX")` | 1997 |
| [`ons_retail_sales()`](https://charlescoverdale.github.io/ons/reference/ons_retail_sales.md) | Volume or value of retail sales in Great Britain, as an index, by month | 1996 |
| [`ons_trade()`](https://charlescoverdale.github.io/ons/reference/ons_trade.md) | Exports, imports and the balance of goods and services, by month | 1997 |

### Work and pay

| Function | What you get | From |
|----|----|----|
| [`ons_unemployment()`](https://charlescoverdale.github.io/ons/reference/ons_unemployment.md) | Unemployment rate, aged 16 and over | 1971 |
| [`ons_employment()`](https://charlescoverdale.github.io/ons/reference/ons_employment.md) | Employment rate, aged 16 to 64: all, men or women | 1971 |
| [`ons_wages()`](https://charlescoverdale.github.io/ons/reference/ons_wages.md) | Average weekly earnings in Great Britain: GBP a week, growth, or after inflation | 2000 |

### Any series, and saved files

| Function | What you get |
|----|----|
| [`ons_get()`](https://charlescoverdale.github.io/ons/reference/ons_get.md) | Any ONS time series, by its code |
| [`ons_search()`](https://charlescoverdale.github.io/ons/reference/ons_search.md) | Codes, by the words in the title |
| [`clear_cache()`](https://charlescoverdale.github.io/ons/reference/clear_cache.md) | Deletes the files the package has saved |

### Good to know

- **Figures change.** The ONS revises GDP and other figures as more data
  come in. `cache = FALSE` gets the latest. The RPI is never revised,
  and the CPI only in rare cases
- **Seasons.** The value of retail sales and the CPI, CPIH and RPI here
  are not adjusted for the time of year. Everything else that has its
  own function is
- **The RPI** does not meet the standard for accredited official
  statistics. It is here because pensions, government bonds and
  contracts still use it
- **Trade** includes gold and other precious metals. The headline
  balance in the ONS’s bulletin leaves them out, because they swing a
  lot. For that one, use `ons_get("FSID")`
- **Jobs figures** come from the Labour Force Survey. The ONS says some
  volatility remains, above all for mid-2023 and 2024, and advises
  looking at long-term movements
- **Zeros.** A few files have zeros for years without figures, such as
  GDP a head before 1955.
  [`ons_get()`](https://charlescoverdale.github.io/ons/reference/ons_get.md)
  points them out
- **Saved files.** Downloads are kept for a day in
  `tools::R_user_dir("ons", "cache")`. `options(ons.cache_ttl = 168)`
  keeps them for a week, and `options(ons.cache_dir = "path")` keeps
  them elsewhere
- **When the ONS is down,** you get the saved copy and a warning with
  its date, or an error if there is none
- **The search is a beta service.**
  [`ons_get()`](https://charlescoverdale.github.io/ons/reference/ons_get.md)
  and
  [`ons_search()`](https://charlescoverdale.github.io/ons/reference/ons_search.md)
  need it, and the ONS [says](https://developer.ons.gov.uk/) that it may
  occasionally change in ways that break programs. The other functions
  do not use it

## Academic references

- Blundell, R., Crawford, C. and Jin, W. (2014). What can wages and
  employment tell us about the UK’s productivity puzzle? *The Economic
  Journal*, 124(576), 377-407.
  [doi:10.1111/ecoj.12138](https://doi.org/10.1111/ecoj.12138). Finds
  that real wages fell within jobs after the Great Recession, and that a
  change in who was working does not explain it. Background for
  `ons_wages("real")`.
- Galvão, A. B. and Mitchell, J. (2023). Real-time perceptions of
  historical GDP data uncertainty. *Oxford Bulletin of Economics and
  Statistics*, 85(3), 457-481.
  [doi:10.1111/obes.12542](https://doi.org/10.1111/obes.12542). Shows
  that past revisions measure well how uncertain GDP figures are. Read
  it before you make much of the latest quarter.
- Levell, P. (2015). Is the Carli index flawed? Assessing the case for
  the new retail price index RPIJ. *Journal of the Royal Statistical
  Society Series A*, 178(2), 303-336.
  [doi:10.1111/rssa.12061](https://doi.org/10.1111/rssa.12061). Makes
  the case against the Carli formula, which the ONS replaced in a new
  version of the RPI. Helps to explain why the RPI and the CPI differ.

## Related packages

| Package | What it adds |
|----|----|
| [boe](https://github.com/charlescoverdale/boe) | Interest rates, exchange rates and forecasts from the Bank of England |
| [obr](https://github.com/charlescoverdale/obr) | Official forecasts for the economy and public finances |
| [hmrc](https://github.com/charlescoverdale/hmrc) | Tax receipts from HM Revenue and Customs |
| [ukhousing](https://github.com/charlescoverdale/ukhousing) | House prices, sales and rents |
| [inflateR](https://github.com/charlescoverdale/inflateR) | Convert amounts of money between years |
| [readoecd](https://github.com/charlescoverdale/readoecd) | GDP, prices, unemployment and tax for the 38 members of the OECD |
| [onsr](https://CRAN.R-project.org/package=onsr) | Figures by region, age or product from the ONS |
| [nomisdata](https://CRAN.R-project.org/package=nomisdata) | Jobs, benefits and the census by local area |

## Licence

The package is under the MIT licence. ONS statistics are Crown copyright
and published under the [Open Government Licence
v3.0](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/).
If you publish them, say where they came from:

> Source: Office for National Statistics. Contains public sector
> information licensed under the Open Government Licence v3.0.

This package is not made or endorsed by the ONS. Please report problems
at [GitHub Issues](https://github.com/charlescoverdale/ons/issues).

## Keywords

Office for National Statistics, ONS, UK economy, CDID, GDP, GDP per
head, CPI, CPIH, RPI, inflation, unemployment, employment, average
weekly earnings, real wages, retail sales, trade balance, time series
