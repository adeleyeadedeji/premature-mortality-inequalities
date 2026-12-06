source(file.path("..", "..", "R", "inequality.R"))

test_that("rate ratio and difference match hand calculations", {
  rr <- rate_ratio(200, 190, 210, 100, 95, 105)
  expect_equal(rr$ratio, 2)
  se <- sqrt(((log(210) - log(190)) / (2 * z95))^2 + ((log(105) - log(95)) / (2 * z95))^2)
  expect_equal(rr$lower_ci, 2 * exp(-z95 * se))
  expect_equal(rr$upper_ci, 2 * exp(z95 * se))

  rd <- rate_difference(200, 190, 210, 100, 95, 105)
  expect_equal(rd$difference, 100)
  expect_equal(rd$upper_ci - rd$difference, z95 * sqrt((10 / z95)^2 + (5 / z95)^2))
})

test_that("equal rates give no inequality", {
  rr <- rate_ratio(50, 45, 55, 50, 45, 55)
  expect_equal(rr$ratio, 1)
  expect_lt(rr$lower_ci, 1)
  expect_gt(rr$upper_ci, 1)

  si <- slope_index(1:10, rep(80, 10), rep(1000, 10))
  expect_equal(si$sii, 0)
  expect_equal(si$rii, 0)
})

test_that("SII recovers a straight-line gradient", {
  # Equal populations put the deciles at ranks 0.05, 0.15, ..., 0.95 from
  # least to most deprived. A rate of 100 + 200 * rank has an SII of 200.
  decile <- 1:10
  rank <- (10 - decile) / 10 + 0.05
  rate <- 100 + 200 * rank
  si <- slope_index(decile, rate, rep(5000, 10))
  expect_equal(si$sii, 200)
  expect_equal(si$rii, 200 / mean(rate))
})

test_that("SII is positive when deprived areas have higher rates", {
  si <- slope_index(1:10, seq(600, 200, length.out = 10), rep(1, 10))
  expect_gt(si$sii, 0)
})

test_that("inequality_by_year uses deciles 1 and 10", {
  d <- data.frame(
    year = 2024, decile = 1:10, value = seq(300, 120, by = -20),
    lower_ci = seq(300, 120, by = -20) - 5, upper_ci = seq(300, 120, by = -20) + 5,
    population = 1000
  )
  out <- inequality_by_year(d)
  expect_equal(out$most_deprived, 300)
  expect_equal(out$least_deprived, 120)
  expect_equal(out$ratio, 2.5)
  expect_equal(out$difference, 180)
})
