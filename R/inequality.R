# Inequality measures used in the app.
#
# Confidence intervals for the rate ratio and rate difference are approximate:
# the standard error of each rate is taken from its published 95% confidence
# interval, on the log scale for the ratio and on the natural scale for the
# difference, and the two rates are treated as independent.

z95 <- qnorm(0.975)

rate_ratio <- function(rate_1, lower_1, upper_1, rate_2, lower_2, upper_2) {
  se_1 <- (log(upper_1) - log(lower_1)) / (2 * z95)
  se_2 <- (log(upper_2) - log(lower_2)) / (2 * z95)
  log_ratio <- log(rate_1) - log(rate_2)
  se <- sqrt(se_1^2 + se_2^2)
  data.frame(
    ratio = exp(log_ratio),
    lower_ci = exp(log_ratio - z95 * se),
    upper_ci = exp(log_ratio + z95 * se)
  )
}

rate_difference <- function(rate_1, lower_1, upper_1, rate_2, lower_2, upper_2) {
  se_1 <- (upper_1 - lower_1) / (2 * z95)
  se_2 <- (upper_2 - lower_2) / (2 * z95)
  difference <- rate_1 - rate_2
  se <- sqrt(se_1^2 + se_2^2)
  data.frame(
    difference = difference,
    lower_ci = difference - z95 * se,
    upper_ci = difference + z95 * se
  )
}

# Slope index of inequality (SII) and relative index of inequality (RII).
# Deciles are placed on a 0-1 scale by the midpoint of their cumulative share
# of the population, from the least deprived (near 0) to the most deprived
# (near 1). A population-weighted straight line is fitted to the rates, and the
# SII is its slope: the modelled gap between the most and least deprived ends.
# A positive SII means higher rates in more deprived areas. The RII is the SII
# divided by the population-weighted mean rate.
slope_index <- function(decile, rate, population) {
  ok <- !is.na(rate) & !is.na(population)
  decile <- decile[ok]
  rate <- rate[ok]
  population <- population[ok]
  if (length(rate) < 3) {
    return(data.frame(sii = NA_real_, rii = NA_real_))
  }
  ord <- order(decile, decreasing = TRUE)
  share <- population[ord] / sum(population)
  rank <- cumsum(share) - share / 2
  fit <- lm(rate[ord] ~ rank, weights = share)
  sii <- unname(coef(fit)[["rank"]])
  data.frame(sii = sii, rii = sii / weighted.mean(rate, population))
}

# Gap between the most (decile 1) and least (decile 10) deprived deciles for
# each year, plus the SII and RII across all ten deciles.
inequality_by_year <- function(deciles) {
  years <- sort(unique(deciles$year))
  rows <- lapply(years, function(y) {
    d <- deciles[deciles$year == y, ]
    most <- d[d$decile == 1, ]
    least <- d[d$decile == 10, ]
    if (nrow(most) != 1 || nrow(least) != 1) {
      return(NULL)
    }
    rr <- rate_ratio(most$value, most$lower_ci, most$upper_ci,
                     least$value, least$lower_ci, least$upper_ci)
    rd <- rate_difference(most$value, most$lower_ci, most$upper_ci,
                          least$value, least$lower_ci, least$upper_ci)
    si <- slope_index(d$decile, d$value, d$population)
    data.frame(
      year = y,
      most_deprived = most$value,
      least_deprived = least$value,
      ratio = rr$ratio, ratio_lower = rr$lower_ci, ratio_upper = rr$upper_ci,
      difference = rd$difference, difference_lower = rd$lower_ci,
      difference_upper = rd$upper_ci,
      sii = si$sii, rii = si$rii
    )
  })
  do.call(rbind, rows)
}
