colours <- list(
  bar = "#257de0",
  line = "#1b64be",
  ribbon = "rgba(37, 125, 224, 0.18)",
  england = "#666666",
  text = "#191919",
  grid = "#e6e6e6",
  better = "#257de0",
  similar = "#9c9c9c",
  worse = "#ec4647"
)

comparison_style <- data.frame(
  compared_to_england = c("Better", "Similar", "Worse", "Not compared"),
  colour = c(colours$better, colours$similar, colours$worse, "#c8c8c8"),
  symbol = c("triangle-down", "circle", "triangle-up", "circle-open")
)

base_layout <- function(p, y_title, showlegend = FALSE,
                        margin = list(l = 60, r = 20, t = 10, b = 50), ...) {
  plotly::layout(
    p,
    font = list(family = "system-ui, -apple-system, Segoe UI, Roboto, Arial, sans-serif",
                size = 13, color = colours$text),
    yaxis = list(title = y_title, gridcolor = colours$grid, zeroline = FALSE,
                 rangemode = "tozero"),
    margin = margin,
    hoverlabel = list(bgcolor = "white", font = list(color = colours$text)),
    showlegend = showlegend,
    ...
  ) |>
    plotly::config(displaylogo = FALSE,
                   modeBarButtonsToRemove = c("select2d", "lasso2d", "autoScale2d"))
}

decile_labels <- c("1\nMost\ndeprived", 2:9, "10\nLeast\ndeprived")

decile_plot <- function(deciles, england_rate, unit) {
  d <- deciles[order(deciles$decile), ]
  d$label <- factor(decile_labels[d$decile], levels = decile_labels)
  d$hover <- sprintf(
    "Decile %s<br>%s %s<br>95%% CI %s<br>%s deaths",
    d$decile, format_rate(d$value), unit, format_ci(d$lower_ci, d$upper_ci),
    format_rate(d$count, 0)
  )
  p <- plotly::plot_ly(
    d, x = ~label, y = ~value, type = "bar",
    marker = list(color = colours$bar),
    error_y = list(type = "data", symmetric = FALSE,
                   array = ~upper_ci - value, arrayminus = ~value - lower_ci,
                   color = colours$text, thickness = 1.2, width = 4),
    hovertext = ~hover, hoverinfo = "text", textposition = "none"
  )
  if (!is.na(england_rate)) {
    p <- plotly::layout(
      p,
      shapes = list(list(type = "line", xref = "paper", x0 = 0, x1 = 1,
                         y0 = england_rate, y1 = england_rate,
                         line = list(color = colours$england, dash = "dash", width = 1.5))),
      annotations = list(list(xref = "paper", x = 1, y = england_rate, yanchor = "bottom",
                              xanchor = "right", showarrow = FALSE,
                              text = paste("England", format_rate(england_rate)),
                              font = list(color = colours$england, size = 12)))
    )
  }
  base_layout(p, unit, bargap = 0.35,
              xaxis = list(title = "Neighbourhood deprivation decile (IMD)",
                           tickfont = list(size = 11)))
}

trend_plot <- function(trend, value, lower, upper, y_title, hover_label,
                       digits = 1, reference = NULL) {
  d <- data.frame(year = trend$year, value = trend[[value]],
                  lower = trend[[lower]], upper = trend[[upper]])
  d$hover <- sprintf("%s<br>%s: %s<br>95%% CI %s", d$year, hover_label,
                     format_rate(d$value, digits), format_ci(d$lower, d$upper, digits))
  p <- plotly::plot_ly(d, x = ~year) |>
    plotly::add_ribbons(ymin = ~lower, ymax = ~upper, fillcolor = colours$ribbon,
                        line = list(width = 0), hoverinfo = "none") |>
    plotly::add_lines(y = ~value, line = list(color = colours$line, width = 2),
                      hoverinfo = "none") |>
    plotly::add_markers(y = ~value, marker = list(color = colours$line, size = 8,
                                                  line = list(color = "white", width = 2)),
                        hovertext = ~hover, hoverinfo = "text")
  shapes <- list()
  if (!is.null(reference)) {
    shapes <- list(list(type = "line", xref = "paper", x0 = 0, x1 = 1,
                        y0 = reference, y1 = reference,
                        line = list(color = colours$england, dash = "dot", width = 1)))
  }
  base_layout(p, y_title, shapes = shapes,
              xaxis = list(title = "", dtick = 2, gridcolor = colours$grid))
}

local_authority_plot <- function(las, england_rate, unit, highlight = character()) {
  d <- las[!is.na(las$value), ]
  d <- d[order(d$value), ]
  d$compared_to_england[is.na(d$compared_to_england)] <- "Not compared"
  d <- merge(d, comparison_style, by = "compared_to_england", sort = FALSE)
  d <- d[order(d$value), ]
  d$rank <- seq_len(nrow(d))
  d$hover <- sprintf(
    "<b>%s</b><br>%s<br>%s %s<br>95%% CI %s<br>%s than England",
    d$area_name, d$region, format_rate(d$value), unit,
    format_ci(d$lower_ci, d$upper_ci), d$compared_to_england
  )
  d$hover <- sub("Not compared than England", "Not compared with England", d$hover)
  show_names <- nrow(d) <= 40
  p <- plotly::plot_ly(d, x = ~rank)
  for (s in seq_len(nrow(comparison_style))) {
    ds <- d[d$compared_to_england == comparison_style$compared_to_england[s], ]
    if (nrow(ds) == 0) next
    p <- plotly::add_markers(
      p, data = ds, y = ~value,
      name = comparison_style$compared_to_england[s],
      marker = list(color = comparison_style$colour[s], symbol = comparison_style$symbol[s],
                    size = if (show_names) 10 else 8,
                    line = list(color = "white", width = 1)),
      error_y = list(type = "data", symmetric = FALSE,
                     array = ds$upper_ci - ds$value, arrayminus = ds$value - ds$lower_ci,
                     color = comparison_style$colour[s], thickness = 1, width = 0),
      hovertext = ~hover, hoverinfo = "text"
    )
  }
  hl <- d[d$area_code %in% highlight, ]
  annotations <- list()
  if (nrow(hl) > 0) {
    annotations <- lapply(seq_len(nrow(hl)), function(i) {
      list(x = hl$rank[i], y = hl$upper_ci[i], text = hl$area_name[i], showarrow = TRUE,
           arrowhead = 0, ax = 0, ay = -30, font = list(size = 12, color = colours$text),
           bgcolor = "white")
    })
  }
  shapes <- list()
  if (!is.na(england_rate)) {
    shapes <- list(list(type = "line", xref = "paper", x0 = 0, x1 = 1,
                        y0 = england_rate, y1 = england_rate,
                        line = list(color = colours$england, dash = "dash", width = 1.5)))
    annotations <- c(annotations, list(list(
      xref = "paper", x = 0, y = england_rate, yanchor = "bottom", xanchor = "left",
      showarrow = FALSE, text = paste("England", format_rate(england_rate)),
      font = list(color = colours$england, size = 12))))
  }
  xaxis <- if (show_names) {
    list(title = "", tickmode = "array", tickvals = d$rank, ticktext = d$area_name,
         tickangle = -45, tickfont = list(size = 11), zeroline = FALSE)
  } else {
    list(title = "Local authorities, ranked from lowest to highest rate",
         showticklabels = FALSE, showgrid = FALSE, zeroline = FALSE)
  }
  base_layout(p, unit, shapes = shapes, annotations = annotations, xaxis = xaxis,
              showlegend = TRUE,
              legend = list(orientation = "h", x = 0, y = 1.08, title = list(text = "Compared with England: ")),
              margin = list(l = 60, r = 20, t = 30, b = if (show_names) 140 else 50))
}
