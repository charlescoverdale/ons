# The UK economy in five charts

The Office for National Statistics publishes tens of thousands of time
series, each with a four-character code. ons wraps the headline ones in
named functions, such as
[`ons_cpi()`](https://charlescoverdale.github.io/ons/reference/ons_cpi.md),
[`ons_gdp()`](https://charlescoverdale.github.io/ons/reference/ons_gdp.md)
and
[`ons_wages()`](https://charlescoverdale.github.io/ons/reference/ons_wages.md),
and reaches the rest with
[`ons_get()`](https://charlescoverdale.github.io/ons/reference/ons_get.md),
which takes any code that
[`ons_search()`](https://charlescoverdale.github.io/ons/reference/ons_search.md)
turns up.

This article tells five stories with them. Each starts from the ons
calls that fetch its data. The chart styling is left out to keep the
page readable; the [full
source](https://github.com/charlescoverdale/ons/blob/main/vignettes/articles/economy.Rmd.orig)
has every line.

``` r

library(ons)
```

## 1. What drove the 2022 inflation spike

The ONS splits the 12-month CPI rate into contributions from each of its
twelve spending divisions, in percentage points, so they add up to the
headline rate.
`ons_search("CPI: Contribution to all items annual rate")` lists their
codes.

``` r

cpi <- ons_cpi(from = "2019-01-01")

divisions <- c(
  WUMD = "Housing, gas and electricity", WUMA = "Food and soft drinks",
  WUMW = "Transport", WUNE = "Restaurants and hotels",
  WUMB = "Other", WUMC = "Other", WUMP = "Other", WUMQ = "Other",
  WUMX = "Other", WUNC = "Other", WUND = "Other", WUNG = "Other"
)
contrib <- ons_get(names(divisions), from = "2019-01-01")
contrib$group <- divisions[contrib$cdid]
contrib <- aggregate(value ~ date + group, data = contrib, FUN = sum)

peak <- cpi[which.max(cpi$value), ]
at_peak <- contrib[contrib$date == peak$date, c("group", "value")]
at_peak[order(-at_peak$value), ]
#>                            group value
#> 140 Housing, gas and electricity  3.70
#> 234                        Other  3.15
#> 46          Food and soft drinks  1.84
#> 422                    Transport  1.24
#> 328       Restaurants and hotels  1.12
```

![Stacked monthly columns of each spending group's contribution to the
UK's 12-month CPI inflation rate from January 2019 to October 2026, with
the headline rate as a line. Inflation peaked at 11.1% in October 2022,
when housing, gas and electricity contributed 3.7 percentage points and
food 1.8, together half of the total. By October 2026 inflation was
3.6%.](figures/economy-cpi-chart-1.png)

Inflation passed the Bank of England’s 2% target in May 2021 and peaked
at 11.1% in October 2022, the highest in a series that starts in 1989.
Housing, gas and electricity, and food and soft drinks, together
contributed 50% of it. Fuel pushed up transport, and restaurants and
hotels passed on their own food and energy costs. As the energy cap fell
in 2023 and 2024 the household energy bar turned negative and dragged
inflation down; by October 2026 it was 3.6%.

## 2. Real pay is barely above its 2008 peak

`ons_wages("real")` returns real average weekly earnings as an index.
The same series in pounds a week, at constant prices, has its own code.

``` r

pay <- ons_get("A2FC")   # real regular pay, GBP a week, seasonally adjusted

old_peak <- max(pay$value[pay$date < "2009-01-01"])
post <- pay[pay$date >= "2009-01-01", ]
trough <- post[which.min(post$value), ]
latest <- pay[nrow(pay), ]

c(old_peak = old_peak, trough = trough$value, latest = latest$value,
  change_pct = round(100 * (latest$value / old_peak - 1), 1))
#>   old_peak     trough     latest change_pct 
#>      473.0      443.0      493.0        4.2
```

![Line chart of real average weekly regular pay in Great Britain from
January 2000 to October 2026, in pounds a week at constant prices. Pay
peaked at GBP 473 a week in 2008, fell to GBP 443 in March 2014, briefly
rose in 2020 and 2021, fell back to the 2008 level in late 2022 and
reached GBP 493 by October 2026, 4.2% above the 2008
peak.](figures/economy-pay-chart-1.png)

Real regular pay peaked at GBP 473 a week between August 2007 and April
2008. It then fell for six years, to GBP 443 in March 2014. Its
three-month average was still at or below the 2008 level as late as
December 2022, more than 14 years later. Pay has grown in real terms
since, but 18 years on it is only 4.2% higher. Before the crisis, real
pay rose by the same proportion in 2.3 years.

## 3. GDP and the trend it left behind

`ons_gdp("level")` returns real GDP in pounds per quarter. Fit the 2010s
growth rate and project it forward, and the gap that opened in 2020 has
not closed.

``` r

gdp <- ons_gdp("level", from = "2010-01-01")

# Trend growth over 2010 to 2019, projected forward
fit <- lm(log(value) ~ date, data = gdp[gdp$date < "2020-01-01", ])
gdp$trend <- exp(predict(fit, gdp))

last <- gdp[nrow(gdp), ]
c(trend_growth_pct = round(100 * (exp(coef(fit)[[2]] * 365.25) - 1), 2),
  gap_pct = round(100 * (last$value / last$trend - 1), 1))
#> trend_growth_pct          gap_pct 
#>             2.23            -8.50
```

![Line chart of UK quarterly real GDP from 2010 to Q3 2026 with the 2010
to 2019 trend of 2.2% a year projected forward. GDP fell 19.9% in the
second quarter of 2020, recovered, but has grown more slowly since and
is 8.5% below the projected trend in Q3
2026.](figures/economy-gdp-chart-1.png)

The economy grew 2.2% a year through the 2010s. Since the end of 2019 it
has grown 7.0% in total, or 1.0% a year, leaving GDP in Q3 2026 8.5%
below where the old trend would have put it. Spread across a growing
population the picture is starker: GDP per head, from `ons_get("IHXW")`,
is only 2.4% above its level at the end of 2019. A linear trend is a
yardstick, not a forecast: the 2010s were themselves slow by earlier
standards.

## 4. Long-term sickness keeps millions out of the workforce

People aged 16 to 64 who neither have a job nor are looking for one are
economically inactive, and the Labour Force Survey asks them why.
[`ons_inactivity()`](https://charlescoverdale.github.io/ons/reference/ons_inactivity.md)
returns the total; the reasons each have a code.

``` r

reasons <- c(LF69 = "Long-term sick", LF63 = "Students",
             LF65 = "Family or home", LF6B = "Retired",
             LF6D = "Other", LF67 = "Temporarily sick")
inact <- ons_get(names(reasons), from = "2006-01-01")
inact$reason <- reasons[inact$cdid]

wide <- reshape(inact[, c("date", "reason", "value")], idvar = "date",
                timevar = "reason", direction = "wide")
tail(wide[, c("date", "value.Long-term sick", "value.Students")], 3)
#>           date value.Long-term sick value.Students
#> 247 2026-07-01                 2738           2453
#> 248 2026-08-01                 2681           2471
#> 249 2026-09-01                 2697           2496
```

![Line chart of economically inactive people aged 16 to 64 in the UK by
main reason, 2006 to September 2026, in thousands. Long-term sickness
rose from 2.12 million at the end of 2019 to a peak of 2.85 million in
October 2023 and stands at 2.70 million, more than any other reason.
Students, people looking after family or home, the retired, the
temporarily sick and other reasons are shown in
grey.](figures/economy-inact-chart-1.png)

In October to December 2019, 2.12 million people aged 16 to 64 were out
of the workforce because of long-term sickness. That rose to 2.85
million in August to October 2023 and stood at 2.70 million in July to
September 2026: 30% of all inactive people of working age, and the most
common reason every month since August 2021. The Labour Force Survey has
struggled with falling response rates since 2023 and was reweighted in
2024, so treat its recent levels as approximate; the size of the rise
since 2019 is not in doubt.

## 5. Unemployment has risen furthest in London

The Labour Force Survey gives unemployment rates for each nation and
English region. London’s is now the highest, and it has risen further
since 2019 than anywhere else.

``` r

regions <- c(YCNC = "North East", YCND = "North West",
             YCNE = "Yorkshire and the Humber", YCNF = "East Midlands",
             YCNG = "West Midlands", YCNH = "East of England",
             YCNI = "London", YCNJ = "South East", YCNK = "South West",
             YCNM = "Wales", YCNN = "Scotland", ZSFB = "Northern Ireland")
unemp <- ons_get(names(regions), from = "2019-12-01")
unemp$region <- regions[unemp$cdid]

then <- unemp[unemp$date == "2019-12-01", c("region", "value")]
now  <- unemp[unemp$date == max(unemp$date), c("region", "value")]
change <- merge(then, now, by = "region", suffixes = c("_2019", "_now"))
change$rise <- change$value_now - change$value_2019
change[order(-change$value_now), ][1:4, ]
#>                      region value_2019 value_now rise
#> 3                    London        4.5       6.2  1.7
#> 11            West Midlands        4.4       5.7  1.3
#> 4                North East        6.2       5.3 -0.9
#> 12 Yorkshire and the Humber        4.5       4.9  0.4
```

![Dot plot of unemployment rates in the 12 UK nations and regions in
October to December 2019 and July to September 2026. London rose from
4.5% to 6.2%, the highest rate and the largest rise. The North East fell
from 6.2% to 5.3%. The UK rate rose from 3.9% to
4.7%.](figures/economy-region-chart-1.png)

The UK unemployment rate rose from 3.9% at the end of 2019 to 4.7% in
July to September 2026. London’s rose from 4.5% to 6.2%, a rise of 1.7
points against 1.3 in the West Midlands, the next largest. The North
East, long the region with the highest rate, went the other way, from
6.2% to 5.3%.

London has topped the table before, often in the 1990s and 2000s, so
this is a return rather than a first. What is new is the direction: the
capital’s labour market has weakened most since the pandemic, while the
North East, the weakest region in 2019, has improved.
