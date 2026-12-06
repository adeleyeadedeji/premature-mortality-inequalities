### About this dashboard

This dashboard shows how deaths before age 75 vary with deprivation in England, and how local authorities compare with England as a whole.

### Data

All figures come from the Office for Health Improvement and Disparities (OHID) [Fingertips](https://fingertips.phe.org.uk/) platform, downloaded through its public API on 6 December 2026. The indicators are:

- Under 75 mortality rate from all causes (Fingertips indicator 108)
- Under 75 mortality rate from cardiovascular disease (40401)
- Under 75 mortality rate from cancer (40501)
- Under 75 mortality rate from liver disease (40601)
- Under 75 mortality rate from respiratory disease (40701)
- Under 75 mortality rate from causes considered preventable (93721)

All are directly age-standardised rates per 100,000 population, using the 2013 European Standard Population. Rates, confidence intervals and the comparisons with England are as published by OHID.

The deprivation gap uses OHID's figures for England split into ten groups (deciles) of neighbourhoods (2021 Lower Layer Super Output Areas) by the Index of Multiple Deprivation. Each decile holds roughly the same number of neighbourhoods. Decile 1 is the most deprived tenth and decile 10 the least deprived. For each year OHID uses the version of the Index most suitable for that period, so the areas in each decile can change a little over time.

The local authority view uses upper-tier local authorities (counties and unitary authorities) on April 2023 boundaries, for persons, from 2013 onwards.

### Measures of inequality

- **Rate ratio**: the rate in the most deprived decile divided by the rate in the least deprived decile.
- **Rate difference**: the rate in the most deprived decile minus the rate in the least deprived decile.
- **Slope index of inequality (SII)**: the gap between the most and least deprived ends of the population, from a population-weighted straight line fitted across all ten deciles. Unlike the rate difference, it uses every decile, not just the two ends.
- **Relative index of inequality (RII)**: the SII divided by the population-weighted mean rate.

The 95% confidence intervals for the rate ratio and rate difference are approximate. The standard error of each rate is worked out from its published 95% confidence interval (on the log scale for the ratio), and the two rates are treated as independent. The SII and RII are shown without confidence intervals.

### Things to bear in mind

- Rates for a single year can move around, especially for less common causes such as liver disease and in smaller local authorities. Look at the trend as well as the latest year.
- Deprivation deciles describe areas, not individuals. Not everyone in a deprived area is deprived.
- Some local authority values are missing where OHID has suppressed or not published them.
- Figures for 2020 and 2021 include the effect of the COVID-19 pandemic.
- Figures for 2025 are based on provisional death registrations and may change when OHID updates them.

### Licence

Contains public sector information licensed under the [Open Government Licence v3.0](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/). Source: OHID Fingertips.

Code: [github.com/adeleyeadedeji/premature-mortality-inequalities](https://github.com/adeleyeadedeji/premature-mortality-inequalities)
