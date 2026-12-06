# Downloads the indicator data from the OHID Fingertips API and writes the
# tidy CSV files in data/. Run from the project folder:
#   Rscript data-raw/get_fingertips_data.R

library(dplyr)
library(readr)

api <- "https://fingertips.phe.org.uk/api"

indicators <- tibble::tribble(
  ~indicator_id, ~short_name,
  108,   "All causes",
  40401, "Cardiovascular disease",
  40501, "Cancer",
  40601, "Liver disease",
  40701, "Respiratory disease",
  93721, "Causes considered preventable"
)

first_la_year <- 2013

read_indicator <- function(id) {
  url <- sprintf(
    "%s/all_data/csv/by_indicator_id?indicator_ids=%s&child_area_type_id=502&parent_area_type_id=15",
    api, id
  )
  read_csv(url, col_types = cols(.default = col_character()))
}

decile_number <- c(
  "Most deprived decile" = 1, "Second most deprived decile" = 2,
  "Third more deprived decile" = 3, "Fourth more deprived decile" = 4,
  "Fifth more deprived decile" = 5, "Fifth less deprived decile" = 6,
  "Fourth less deprived decile" = 7, "Third less deprived decile" = 8,
  "Second least deprived decile" = 9, "Least deprived decile" = 10
)

# The API returns England twice (as parent and as child), so rows are
# de-duplicated, keeping the copy that has a comparison with England.
tidy_fingertips <- function(raw) {
  d <- raw |>
    filter(`Time period range` == "1y") |>
    transmute(
      indicator_id = as.integer(`Indicator ID`),
      area_code = `Area Code`,
      area_name = `Area Name`,
      area_type = `Area Type`,
      category_type = trimws(coalesce(`Category Type`, "")),
      category = `Category`,
      sex = `Sex`,
      year = as.integer(`Time period`),
      value = as.numeric(`Value`),
      lower_ci = as.numeric(`Lower CI 95.0 limit`),
      upper_ci = as.numeric(`Upper CI 95.0 limit`),
      count = as.numeric(`Count`),
      population = as.numeric(`Denominator`),
      compared_to_england = `Compared to England value or percentiles`,
      provisional = grepl("provisional", coalesce(`Value note`, ""), ignore.case = TRUE)
    ) |>
    arrange(compared_to_england == "Not compared" | is.na(compared_to_england)) |>
    distinct(across(-compared_to_england), .keep_all = TRUE)

  england <- d |>
    filter(area_type == "England", category_type == "") |>
    select(indicator_id, sex, year, value, lower_ci, upper_ci, count, population, provisional)

  deciles <- d |>
    filter(area_type == "England", startsWith(category_type, "LSOA21 deprivation deciles")) |>
    mutate(decile = unname(decile_number[category])) |>
    select(indicator_id, sex, decile, year, value, lower_ci, upper_ci, count, population,
           provisional)

  local_authorities <- d |>
    filter(
      startsWith(area_type, "Counties & UAs"), category_type == "",
      sex == "Persons", year >= first_la_year
    ) |>
    mutate(compared_to_england = na_if(compared_to_england, "Not compared")) |>
    select(indicator_id, area_code, area_name, year, value, lower_ci, upper_ci,
           count, population, compared_to_england, provisional)

  list(england = england, deciles = deciles, local_authorities = local_authorities)
}

read_regions <- function() {
  regions <- jsonlite::fromJSON(paste0(api, "/areas/by_area_type?area_type_id=6"))
  children <- jsonlite::fromJSON(
    paste0(api, "/parent_to_child_areas?child_area_type_id=502&parent_area_type_id=6")
  )
  tibble(
    region_code = rep(names(children), lengths(children)),
    area_code = unlist(children, use.names = FALSE)
  ) |>
    left_join(select(regions, region_code = Code, region = Name), by = "region_code") |>
    mutate(region = sub(" region \\(statistical\\)$", "", region)) |>
    select(area_code, region)
}

write_tables <- function(tables, out_dir = "data") {
  dir.create(out_dir, showWarnings = FALSE)
  arrange_write <- function(x, file) {
    x |> arrange(across(everything())) |> write_csv(file.path(out_dir, file), na = "")
  }
  arrange_write(tables$england, "england.csv")
  arrange_write(tables$deciles, "deprivation_deciles.csv")
  arrange_write(tables$local_authorities, "local_authorities.csv")
}

if (sys.nframe() == 0) {
  tables <- lapply(indicators$indicator_id, function(id) tidy_fingertips(read_indicator(id)))
  tables <- list(
    england = bind_rows(lapply(tables, `[[`, "england")),
    deciles = bind_rows(lapply(tables, `[[`, "deciles")),
    local_authorities = bind_rows(lapply(tables, `[[`, "local_authorities")) |>
      left_join(read_regions(), by = "area_code") |>
      relocate(region, .after = area_name)
  )

  meta <- jsonlite::fromJSON(paste0(
    api, "/indicator_metadata/by_indicator_id?indicator_ids=",
    paste(indicators$indicator_id, collapse = ",")
  ))
  indicators |>
    mutate(
      name = vapply(as.character(indicator_id), function(i) meta[[i]]$Descriptive$Name, ""),
      unit = vapply(as.character(indicator_id), function(i) meta[[i]]$Unit$Label, "")
    ) |>
    relocate(name, .after = indicator_id) |>
    write_csv("data/indicators.csv")

  write_tables(tables)
}
