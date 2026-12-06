library(shiny)
library(bslib)

app_data <- read_app_data("data")
indicators <- app_data$indicators
sexes <- c("Persons", "Female", "Male")

ui <- page_navbar(
  title = "Premature mortality and deprivation in England",
  theme = bs_theme(version = 5, primary = "#1b64be"),
  fillable = FALSE,
  header = tags$style(HTML("
    .dataTables_wrapper .dataTables_filter input {
      border: 1px solid #ced4da !important; border-radius: 4px; padding: 4px 8px; margin-left: 6px;
    }
    .dataTables_wrapper .dt-buttons { margin-bottom: 8px; }
    .dataTables_wrapper .dt-button { font-size: 0.875rem; }
  ")),

  nav_panel(
    "Deprivation gap",
    layout_sidebar(
      sidebar = sidebar(
        selectInput("gap_indicator", "Cause of death (under 75)", indicator_choices(indicators)),
        radioButtons("gap_sex", "Sex", sexes),
        selectInput("gap_year", "Year", choices = NULL),
        p(class = "small text-muted",
          "Rates are deaths under age 75 per 100,000 people, age-standardised.",
          "Deciles group neighbourhoods (LSOAs) in England by the Index of Multiple Deprivation.")
      ),
      uiOutput("gap_boxes"),
      card(
        card_header(textOutput("gap_title", inline = TRUE)),
        plotly::plotlyOutput("gap_plot", height = "380px")
      ),
      layout_columns(
        col_widths = c(6, 6),
        card(
          card_header("How many times higher in the most deprived tenth"),
          plotly::plotlyOutput("ratio_plot", height = "280px"),
          card_footer(class = "small text-muted",
                      "Rate ratio, most vs least deprived decile. Shaded band: 95% confidence interval.")
        ),
        card(
          card_header("Extra deaths per 100,000 in the most deprived tenth"),
          plotly::plotlyOutput("difference_plot", height = "280px"),
          card_footer(class = "small text-muted",
                      "Rate difference, most vs least deprived decile. Shaded band: 95% confidence interval.")
        )
      ),
      card(
        card_header("Figures for each year"),
        DT::DTOutput("gap_table")
      )
    )
  ),

  nav_panel(
    "Local authorities",
    layout_sidebar(
      sidebar = sidebar(
        selectInput("la_indicator", "Cause of death (under 75)", indicator_choices(indicators)),
        selectInput("la_year", "Year", choices = NULL),
        selectInput("la_region", "Region",
                    c("All of England" = "", sort(unique(app_data$local_authorities$region)))),
        selectizeInput("la_highlight", "Highlight areas", choices = NULL, multiple = TRUE,
                       options = list(placeholder = "Type an area name")),
        p(class = "small text-muted",
          "Persons only. Upper-tier local authorities (counties and unitary authorities).",
          "Better, similar or worse than England is the published Fingertips comparison",
          "at the 95% confidence level.")
      ),
      uiOutput("la_boxes"),
      card(
        card_header(textOutput("la_title", inline = TRUE)),
        plotly::plotlyOutput("la_plot", height = "460px")
      ),
      card(
        card_header("Local authority figures"),
        DT::DTOutput("la_table")
      )
    )
  ),

  nav_panel(
    "About",
    card(
      card_body(
        includeMarkdown("about.md")
      )
    )
  )
)

server <- function(input, output, session) {

  indicator_row <- function(id) indicators[indicators$indicator_id == as.numeric(id), ]

  # Deprivation gap ---------------------------------------------------------

  observeEvent(input$gap_indicator, {
    choices <- year_choices(app_data$deciles, input$gap_indicator)
    selected <- if (isTruthy(input$gap_year) && input$gap_year %in% choices) input$gap_year else choices[1]
    updateSelectInput(session, "gap_year", choices = choices, selected = selected)
  })

  gap_series <- reactive({
    req(input$gap_indicator, input$gap_sex)
    app_data$deciles[app_data$deciles$indicator_id == as.numeric(input$gap_indicator) &
                       app_data$deciles$sex == input$gap_sex, ]
  })

  gap_trend <- reactive(inequality_by_year(gap_series()))

  gap_year_data <- reactive({
    req(input$gap_year)
    d <- gap_series()
    d[d$year == as.numeric(input$gap_year), ]
  })

  gap_year_summary <- reactive({
    req(input$gap_year)
    t <- gap_trend()
    t[t$year == as.numeric(input$gap_year), ]
  })

  england_rate <- function(indicator, sex, year) {
    e <- app_data$england
    v <- e$value[e$indicator_id == as.numeric(indicator) & e$sex == sex &
                   e$year == as.numeric(year)]
    if (length(v) == 1) v else NA_real_
  }

  output$gap_title <- renderText({
    req(nrow(gap_year_data()) > 0)
    year <- input$gap_year
    if (any(gap_year_data()$provisional)) year <- paste(year, "(provisional)")
    sprintf("%s, %s, %s: rate by deprivation decile",
            indicator_row(input$gap_indicator)$name, tolower(input$gap_sex), year)
  })

  output$gap_boxes <- renderUI({
    s <- gap_year_summary()
    req(nrow(s) == 1)
    unit <- indicator_row(input$gap_indicator)$unit
    layout_columns(
      fill = FALSE,
      value_box("Most deprived 10%", format_rate(s$most_deprived),
                p(class = "small", unit)),
      value_box("Least deprived 10%", format_rate(s$least_deprived),
                p(class = "small", unit)),
      value_box("Times higher", paste0(format_rate(s$ratio, 2), "x"),
                p(class = "small", "95% CI", format_ci(s$ratio_lower, s$ratio_upper, 2))),
      value_box("Extra deaths per 100,000", format_rate(s$difference),
                p(class = "small", "95% CI", format_ci(s$difference_lower, s$difference_upper)))
    )
  })

  output$gap_plot <- plotly::renderPlotly({
    d <- gap_year_data()
    req(nrow(d) > 0)
    decile_plot(d, england_rate(input$gap_indicator, input$gap_sex, input$gap_year),
                indicator_row(input$gap_indicator)$unit)
  })

  output$ratio_plot <- plotly::renderPlotly({
    trend_plot(gap_trend(), "ratio", "ratio_lower", "ratio_upper",
               "Rate ratio", "Rate ratio", digits = 2, reference = 1)
  })

  output$difference_plot <- plotly::renderPlotly({
    trend_plot(gap_trend(), "difference", "difference_lower", "difference_upper",
               "Deaths per 100,000", "Rate difference", reference = 0)
  })

  output$gap_table <- DT::renderDT({
    t <- gap_trend()
    t <- t[order(t$year, decreasing = TRUE), ]
    shown <- data.frame(
      Year = t$year,
      `Most deprived` = format_rate(t$most_deprived),
      `Least deprived` = format_rate(t$least_deprived),
      `Rate ratio` = format_rate(t$ratio, 2),
      `Ratio 95% CI` = format_ci(t$ratio_lower, t$ratio_upper, 2),
      `Rate difference` = format_rate(t$difference),
      `Difference 95% CI` = format_ci(t$difference_lower, t$difference_upper),
      SII = format_rate(t$sii),
      RII = format_rate(t$rii, 2),
      check.names = FALSE
    )
    DT::datatable(shown, rownames = FALSE, extensions = "Buttons", style = "default",
                  options = list(dom = "Bt", pageLength = 50, buttons = list("csv"),
                                 columnDefs = list(list(className = "dt-right", targets = 1:8))))
  })

  # Local authorities -------------------------------------------------------

  observeEvent(input$la_indicator, {
    choices <- year_choices(app_data$local_authorities, input$la_indicator)
    selected <- if (isTruthy(input$la_year) && input$la_year %in% choices) input$la_year else choices[1]
    updateSelectInput(session, "la_year", choices = choices, selected = selected)
  })

  observe({
    las <- app_data$local_authorities
    if (isTruthy(input$la_region)) las <- las[las$region == input$la_region, ]
    areas <- unique(las[order(las$area_name), c("area_code", "area_name")])
    updateSelectizeInput(session, "la_highlight",
                         choices = stats::setNames(areas$area_code, areas$area_name),
                         selected = intersect(isolate(input$la_highlight), areas$area_code),
                         server = TRUE)
  })

  la_data <- reactive({
    req(input$la_indicator, input$la_year)
    las <- app_data$local_authorities
    las <- las[las$indicator_id == as.numeric(input$la_indicator) &
                 las$year == as.numeric(input$la_year), ]
    if (isTruthy(input$la_region)) las <- las[las$region == input$la_region, ]
    las
  })

  output$la_title <- renderText({
    year <- input$la_year
    if (any(la_data()$provisional)) year <- paste(year, "(provisional)")
    sprintf("%s, persons, %s: %s", indicator_row(input$la_indicator)$name, year,
            if (isTruthy(input$la_region)) input$la_region else "all local authorities in England")
  })

  output$la_boxes <- renderUI({
    las <- la_data()
    req(nrow(las) > 0)
    n <- function(x) sum(las$compared_to_england == x, na.rm = TRUE)
    layout_columns(
      fill = FALSE,
      value_box("Better than England", n("Better"),
                p(class = "small", "▼ lower rate, statistically significant")),
      value_box("Similar to England", n("Similar"),
                p(class = "small", "● not significantly different")),
      value_box("Worse than England", n("Worse"),
                p(class = "small", "▲ higher rate, statistically significant"))
    )
  })

  output$la_plot <- plotly::renderPlotly({
    las <- la_data()
    req(nrow(las) > 0)
    local_authority_plot(las, england_rate(input$la_indicator, "Persons", input$la_year),
                         indicator_row(input$la_indicator)$unit, input$la_highlight)
  })

  output$la_table <- DT::renderDT({
    las <- la_data()
    las <- las[order(las$value, decreasing = TRUE, na.last = TRUE), ]
    shown <- data.frame(
      Area = las$area_name,
      Region = las$region,
      Deaths = format_rate(las$count, 0),
      Rate = format_rate(las$value),
      `95% CI` = format_ci(las$lower_ci, las$upper_ci),
      `Compared with England` = ifelse(is.na(las$compared_to_england), "Not compared",
                                       las$compared_to_england),
      check.names = FALSE
    )
    DT::datatable(shown, rownames = FALSE, extensions = "Buttons", style = "default",
                  options = list(dom = "Bfrtip", pageLength = 15, buttons = list("csv"),
                                 columnDefs = list(list(className = "dt-right", targets = 2:4))))
  })
}

shinyApp(ui, server)
