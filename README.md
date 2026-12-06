# Premature mortality and deprivation in England

An R Shiny dashboard showing how deaths before age 75 vary with deprivation in England, and how local authorities compare with England as a whole. It uses open data from the OHID Fingertips platform.

![Screenshot of the deprivation gap page](docs/screenshot.png)

In 2024 the under 75 death rate in the most deprived tenth of neighbourhoods in England was 608 per 100,000, about three times the rate in the least deprived tenth (195 per 100,000). The dashboard lets you see that gap by cause of death, sex and year, and see which local authorities are better or worse than England.

## What it shows

**Deprivation gap.** Rates for each of the ten deprivation deciles, with 95% confidence intervals. The gap between the most and least deprived deciles is given as a rate ratio and a rate difference, with their trend since 2011. A table gives the figures for each year, including the slope index of inequality (SII) and relative index of inequality (RII).

**Local authorities.** All 153 upper-tier local authorities ranked by rate, coloured and shaped by whether they are better, similar or worse than England. You can filter by region, highlight areas and download the table.

Causes of death covered (all under 75, age-standardised rates per 100,000):

| Fingertips ID | Indicator |
|---|---|
| 108 | All causes |
| 40401 | Cardiovascular disease |
| 40501 | Cancer |
| 40601 | Liver disease |
| 40701 | Respiratory disease |
| 93721 | Causes considered preventable |

## How to run it

You need R (4.1 or later) and these packages:

```r
install.packages(c("shiny", "bslib", "plotly", "DT", "readr", "markdown"))
```

Then from the project folder:

```r
shiny::runApp()
```

## Updating the data

The data in `data/` was downloaded from the Fingertips API on 6 December 2026. To refresh it:

```bash
Rscript data-raw/get_fingertips_data.R
```

This needs `dplyr`, `readr` and `jsonlite` as well as an internet connection. Figures for 2025 are based on provisional death registrations and are labelled as provisional in the app.

## Methods

- Rates, confidence intervals and the better/similar/worse comparisons with England are as published by OHID.
- Deprivation deciles are OHID's groupings of 2021 Lower Layer Super Output Areas by the Index of Multiple Deprivation.
- Confidence intervals for the rate ratio and rate difference are approximate. The standard error of each rate is worked out from its published confidence interval, and the two rates are treated as independent.
- The SII is the slope of a population-weighted straight line fitted across all ten deciles, ranked from least to most deprived. A positive SII means higher rates in more deprived areas. The RII is the SII divided by the population-weighted mean rate.

The About page in the app has more detail.

## Project structure

```
app.R                          Shiny app (UI and server)
R/data.R                       loading data and formatting numbers
R/inequality.R                 rate ratio, rate difference, SII and RII
R/plots.R                      charts (plotly)
about.md                       About page text
data/                          tidy CSV files used by the app
data-raw/get_fingertips_data.R downloads and tidies the data
tests/testthat/                tests for the inequality calculations
```

Run the tests with:

```r
testthat::test_dir("tests/testthat")
```

## Limitations

- Single-year rates can be unstable for less common causes and smaller areas, so it is worth looking at the trend as well as the latest year.
- Deprivation deciles describe areas, not individuals.
- The confidence intervals for the inequality measures are approximations, and the SII and RII are shown without confidence intervals.

## Data source and licence

Contains public sector information licensed under the [Open Government Licence v3.0](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/). Source: Office for Health Improvement and Disparities, [Fingertips](https://fingertips.phe.org.uk/).

This is a personal project and is not an official statistic or the work of any organisation.
