read_app_data <- function(dir = "data") {
  read <- function(file) readr::read_csv(file.path(dir, file), show_col_types = FALSE)
  list(
    indicators = read("indicators.csv"),
    england = read("england.csv"),
    deciles = read("deprivation_deciles.csv"),
    local_authorities = read("local_authorities.csv")
  )
}

indicator_choices <- function(indicators) {
  stats::setNames(indicators$indicator_id, indicators$short_name)
}

format_rate <- function(x, digits = 1) {
  ifelse(is.na(x), "-", formatC(x, format = "f", digits = digits, big.mark = ","))
}

format_ci <- function(lower, upper, digits = 1) {
  ifelse(is.na(lower), "-",
         paste0(format_rate(lower, digits), " to ", format_rate(upper, digits)))
}

# Year choices for an indicator, newest first, with provisional years labelled.
year_choices <- function(data, indicator_id) {
  d <- data[data$indicator_id == as.numeric(indicator_id), ]
  years <- sort(unique(d$year), decreasing = TRUE)
  provisional <- vapply(years, function(y) any(d$provisional[d$year == y]), logical(1))
  stats::setNames(years, ifelse(provisional, paste(years, "(provisional)"), years))
}
