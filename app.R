# Disability LST Statute Explorer — Shiny
# Source: data/disability_statutes.csv (exported from the codebook by data-raw/export_codebook.R)
# Layout mirrors statute_explorer_alternate_decision_maker.html: sidebar controls + legend, US map, jurisdiction detail

library(shiny)
library(dplyr)
library(jsonlite)
library(htmltools)

# ---- Config -----------------------------------------------------------------
DATA_CSV <- "data/disability_statutes.csv"
MAP_JSON <- "www/us_map.json"
CATEGORY_ORDER <- c("Decision-Maker Restrictions", "Clinician Restrictions", "Capacity Determination")
CATEGORY_COLORS <- c("Decision-Maker Restrictions" = "#414287",
                   "Clinician Restrictions"      = "#306A8E",
                   "Capacity Determination"      = "#29AF7F")
NONE_COLOR <- "#e4e2dc"   # no explicit disability provision
ACCENT     <- "#3b6e8f"

# ---- Data -------------------------------------------------------------------
# Jurisdiction lookup; DC appended
JUR <- data.frame(state = c(state.name, "District of Columbia"),
                  abbr  = c(state.abb, "DC"), stringsAsFactors = FALSE) |> arrange(state)
NAME <- setNames(JUR$state, JUR$abbr)
ABBR <- setNames(JUR$abbr, JUR$state)

# Load codebook CSV
read_statutes <- function(path) {
  read.csv(path, encoding = "UTF-8", stringsAsFactors = FALSE, na.strings = "") |>
    rename(bars = bars_lst_on_disability) |>
    mutate(bars = toupper(substr(coalesce(bars, ""), 1, 1)),
           abbr = unname(ABBR[jurisdiction]))
}

# Long: one row per statute x category (OK § 63-3080.5 listed under two categories)
CODES <- read_statutes(DATA_CSV)
stopifnot(!any(is.na(CODES$abbr)))

# Wide: one row per statute; categories collapsed
STATUTES <- CODES |>
  group_by(abbr, jurisdiction, statute) |>
  summarise(full_text = first(full_text), relevant_text = first(relevant_text),
            history = first(history), code = first(code),
            bars = if (any(bars == "Y")) "Y" else "N",
            categories = list(unique(category)),
            .groups = "drop") |>
  mutate(primary = sapply(categories, function(b) CATEGORY_ORDER[CATEGORY_ORDER %in% b][1])) |>
  arrange(jurisdiction, match(primary, CATEGORY_ORDER), statute)

# Per jurisdiction: category set, any-Y flag, statute count
JSUM <- STATUTES |>
  group_by(abbr) |>
  summarise(categories = list(unique(unlist(categories))), any_bar = any(bars == "Y"),
            n_statutes = n(), .groups = "drop")

# Category definitions (Methods wording; edit here)
CATEGORY_DEFS <- c(
  "Decision-Maker Restrictions" = "Statutes barring, or imposing conditions on, an agent's, guardian's, or surrogate's decision to withhold or withdraw LST for a patient with a disability.",
  "Clinician Restrictions" = "Statutes limiting a clinician's, or a reviewing ethics or medical committee's, ability to refuse or withdraw LST on the basis of a patient's disability, or requiring disability-related training before completing portable medical orders.",
  "Capacity Determination" = "Statutes specifying that a disability diagnosis or mental illness does not, by itself, establish incapacity, or requiring that a clinician with specialized training make or confirm the determination."
)

MAP <- fromJSON(MAP_JSON, simplifyVector = FALSE)

# ---- Views ------------------------------------------------------------------
# Each view: title, source chip, levels (label/color/n), assign (abbr -> category)
jur_categories <- function(a) { i <- match(a, JSUM$abbr); if (is.na(i)) character(0) else JSUM$categories[[i]] }

make_view <- function(id, label, title, source, levels, assign_fn) {
  assign <- lapply(JUR$abbr, assign_fn); names(assign) <- JUR$abbr
  levels$n <- sapply(levels$label, function(l) sum(sapply(assign, function(a) a$category == l)))
  list(id = id, label = label, title = title, source = source, levels = levels, assign = assign)
}

# Binary category view: coded for that category vs. not
category_view <- function(b) {
  make_view(b, b, b, "Codebook",
            data.frame(label = c(b, "Not coded for this category"), color = c(unname(CATEGORY_COLORS[b]), NONE_COLOR), stringsAsFactors = FALSE),
            function(a) list(category = if (b %in% jur_categories(a)) b else "Not coded for this category", also = character(0)))
}

VIEWS <- c(list(
  make_view("any", "Any Disability Provision", "Any Disability Provision",
            "Codebook",
            data.frame(label = c("Explicit disability provision", "No explicit provision"),
                       color = c(ACCENT, NONE_COLOR), stringsAsFactors = FALSE),
            function(a) list(category = if (length(jur_categories(a))) "Explicit disability provision" else "No explicit provision",
                             also = character(0)))),
  lapply(c("Clinician Restrictions", "Decision-Maker Restrictions", "Capacity Determination"), category_view))
names(VIEWS) <- sapply(VIEWS, `[[`, "id")

# ---- Helpers ----------------------------------------------------------------
level_of <- function(view, label) {
  i <- match(label, view$levels$label)
  if (is.na(i)) list(label = label, color = "#d9d9d9", n = 0) else as.list(view$levels[i, ])
}
text_color <- function(hex) {
  m <- strtoi(substring(hex, c(2, 4, 6), c(3, 5, 7)), 16L)
  if ((0.299 * m[1] + 0.587 * m[2] + 0.114 * m[3]) / 255 < 0.5) "#fff" else "#2d2b28"
}
nz <- function(x) !is.null(x) && !is.na(x) && nzchar(trimws(x))

# ---- CSS (from the HTML explorer) ------------------------------------------
CSS <- "
:root { --bg:#fafaf8; --panel:#fff; --border:#e2e0db; --text:#2d2b28; --muted:#7a7670; --faint:#a19d96;
  --accent:#3b6e8f; --link:#2c6e91; --statute-bg:#f4f6f8; --summary-bg:#fbf6e9; --summary-bar:#c5993a;
  --tag-bg:#ecebe7; --tag-text:#4a4741; --hl:#c0392b; --hl-bg:#fbe3e0; --hl-text:#8e2a1f; --sel:#1f1d1a; }
*, *::before, *::after { box-sizing: border-box; }
body { margin:0; font-family:'Source Sans 3','Helvetica Neue',Arial,sans-serif; background:var(--bg); color:var(--text);
  font-size:14px; line-height:1.5; }
h1,h2,h3 { font-family:'Source Serif 4',Georgia,serif; font-weight:600; margin:0; }
a { color:var(--link); }
.app { display:grid; grid-template-columns:340px minmax(0,1fr); min-height:100vh; }
.sidebar { background:var(--panel); border-right:1px solid var(--border); padding:24px 20px; position:sticky; top:0;
  max-height:100vh; overflow-y:auto; }
.main { padding:24px 28px; min-width:0; }
h1 { font-size:21px; letter-spacing:-0.2px; }
.subtitle { color:var(--muted); font-size:13px; margin:4px 0 20px; }
.control { margin-bottom:16px; }
.control label, .control .control-label { display:block; font-size:11px; text-transform:uppercase; letter-spacing:.8px;
  color:var(--muted); margin-bottom:5px; font-weight:500; }
.control .form-group { margin-bottom:0; }
.control select, .control .form-control { width:100%; padding:8px 10px; border:1px solid var(--border); border-radius:4px;
  font:inherit; font-size:13px; background:#fff; color:var(--text); height:auto; box-shadow:none; }
.control select:focus { outline:2px solid var(--accent); outline-offset:-1px; }
hr { border:none; border-top:1px solid var(--border); margin:18px 0; }
.section-title { font-size:12px; font-weight:600; margin-bottom:8px; }
.legend-row { display:flex; align-items:flex-start; margin-bottom:4px; }
.legend-swatch { width:14px; height:14px; min-width:14px; border-radius:2px; margin:2px 8px 0 0; }
.legend-label { font-size:12px; line-height:1.35; flex:1; }
.legend-n { font-size:12px; color:var(--muted); margin-left:8px; white-space:nowrap; }
details.defs > summary { cursor:pointer; font-weight:600; font-size:13px; }
.def-term { font-weight:600; margin-top:10px; font-size:13px; }
.def-body { font-size:12.5px; }
.map-heading { display:flex; align-items:baseline; gap:10px; flex-wrap:wrap; }
.map-heading h2 { font-size:19px; }
.chip { font-size:11px; color:var(--accent); border:1px solid #c9d8e3; border-radius:10px; padding:1px 8px; }
#map { margin-top:6px; }
#map svg { width:100%; height:auto; display:block; }
.state-path { stroke:#fff; stroke-width:0.7; cursor:pointer; }
.state-path:hover { stroke:#555; stroke-width:1.2; }
.state-path:focus { outline:none; stroke:var(--accent); stroke-width:2; }
.outline { fill:none; pointer-events:none; stroke-linejoin:round; }
.outline.sel { stroke:var(--sel); stroke-width:2.8; }
.dc-label { font:600 13px 'Source Sans 3',Arial,sans-serif; fill:var(--text); pointer-events:none; }
.state-header { border-bottom:2px solid var(--text); padding-bottom:8px; margin:20px 0 6px; display:flex; align-items:center;
  flex-wrap:wrap; gap:10px; }
.state-header h2 { font-size:23px; }
.badge { display:inline-block; padding:3px 10px; border-radius:4px; font-size:12.5px; font-weight:400; }
.also { font-size:12.5px; color:var(--muted); margin-bottom:8px; }
.domain-heading { font-family:'Source Serif 4',Georgia,serif; font-size:16px; font-weight:600; margin:18px 0 6px; }
.block { margin-bottom:18px; }
.cite { font-weight:600; font-size:13.5px; margin-bottom:4px; }
.statute-text { background:var(--statute-bg); padding:10px 14px; border-left:3px solid var(--accent); font-size:13px;
  line-height:1.55; max-height:260px; overflow-y:auto; margin-bottom:6px; white-space:pre-wrap; overflow-wrap:anywhere; }
.code-summary { background:var(--summary-bg); padding:8px 12px; border-left:3px solid var(--summary-bar); font-size:13px;
  margin-bottom:6px; white-space:pre-wrap; }
details.full > summary { cursor:pointer; font-size:12.5px; color:var(--link); margin-bottom:6px; }
.tags { margin-bottom:4px; }
.tag { display:inline-block; background:var(--tag-bg); border-radius:3px; padding:2px 7px; margin:2px 4px 2px 0;
  font-size:11.5px; color:var(--tag-text); }
.history { font-size:12px; color:var(--muted); margin-top:2px; }
details.other > summary { cursor:pointer; font-weight:600; margin:18px 0 4px; }
.empty { color:var(--muted); font-style:italic; margin-top:18px; }
@media (max-width:900px) { .app { grid-template-columns:1fr; }
  .sidebar { position:static; max-height:none; border-right:none; border-bottom:1px solid var(--border); padding:18px 16px; }
  .main { padding:18px 16px; } }
"

# ---- UI ---------------------------------------------------------------------
ui <- tagList(
  tags$head(
    tags$title("Disability LST Statute Explorer"),
    tags$link(rel = "stylesheet",
              href = "https://fonts.googleapis.com/css2?family=Source+Sans+3:wght@400;500;600&family=Source+Serif+4:opsz,wght@8..60,400;8..60,600&display=swap"),
    tags$style(HTML(CSS))
  ),
  div(class = "app",
    tags$aside(class = "sidebar",
      h1("Disability LST Statute Explorer"),
      div(class = "subtitle", "State statutes with explicit disability provisions in life-sustaining treatment law, 50 states and Washington, DC"),
      div(class = "control", selectInput("view", "Map view", choices = setNames(names(VIEWS), sapply(VIEWS, `[[`, "label")), selectize = FALSE)),
      div(class = "control", selectInput("state", "Jurisdiction (or click the map)",
                                         choices = c("Choose a jurisdiction" = "", ABBR), selectize = FALSE)),
      hr(),
      div(class = "section-title", "Map legend"),
      uiOutput("legend"),
      hr(),
      tags$details(class = "defs", tags$summary("Code category definitions"),
        lapply(CATEGORY_ORDER, function(b) tagList(
          div(class = "def-term", b),
          div(class = "def-body", CATEGORY_DEFS[[b]]))))
    ),
    tags$main(class = "main",
      div(class = "map-heading", h2(textOutput("map_title", inline = TRUE)), span(class = "chip", textOutput("map_source", inline = TRUE))),
      div(id = "map", uiOutput("map_svg")),
      uiOutput("detail")
    )
  )
)

# ---- Server -----------------------------------------------------------------
server <- function(input, output, session) {
  view <- reactive(VIEWS[[input$view]])
  sel  <- reactive(if (nz(input$state)) input$state else NULL)

  # Map click -> jurisdiction select
  observeEvent(input$map_click, updateSelectInput(session, "state", selected = input$map_click))

  output$map_title  <- renderText(view()$title)
  output$map_source <- renderText(view()$source)

  # SVG map; fill per view, outline for selection
  output$map_svg <- renderUI({
    v <- view()
    shape <- function(abbr, d) {
      a <- v$assign[[abbr]]; lv <- level_of(v, a$category)
      tags$path(d = d, class = "state-path", tabindex = "0", fill = lv$color,
                onclick = sprintf("Shiny.setInputValue('map_click','%s',{priority:'event'})", abbr),
                onkeydown = sprintf("if(event.key==='Enter'||event.key===' '){event.preventDefault();Shiny.setInputValue('map_click','%s',{priority:'event'})}", abbr),
                tags$title(paste0(NAME[abbr], ": ", a$category)))
    }
    shapes <- c(lapply(MAP$states, function(s) shape(s$abbr, s$d)), list(shape("DC", MAP$dc_tile$d)))
    all_d <- c(setNames(lapply(MAP$states, `[[`, "d"), sapply(MAP$states, `[[`, "abbr")), list(DC = MAP$dc_tile$d))
    outline <- function(abbrs, cls) lapply(which(names(all_d) %in% abbrs), function(i) tags$path(d = all_d[[i]], class = paste("outline", cls)))
    tags$svg(viewBox = sprintf("0 0 %s %s", MAP$width, MAP$height), role = "group", `aria-label` = "Map of US jurisdictions",
             tags$g(shapes),
             tags$g(outline(sel(), "sel")),
             tags$text(x = MAP$dc_tile$label_x, y = MAP$dc_tile$label_y, class = "dc-label", `dominant-baseline` = "middle", "DC"))
  })

  output$legend <- renderUI({
    v <- view()
    rows <- lapply(seq_len(nrow(v$levels)), function(i) {
      lv <- v$levels[i, ]
      members <- sort(names(Filter(function(a) a$category == lv$label, v$assign)))
      div(class = "legend-row", title = if (length(members)) paste(members, collapse = ", ") else "None",
          span(class = "legend-swatch", style = paste0("background:", lv$color)),
          span(class = "legend-label", lv$label), span(class = "legend-n", paste0("n = ", lv$n)))
    })
    tagList(rows)
  })

  # One statute block: cite, relevant text, full text (collapsed), code summary, tags, history
  render_block <- function(s) {
    div(class = "block",
      div(class = "cite", s$statute),
      if (nz(s$relevant_text)) div(class = "statute-text", s$relevant_text),
      if (nz(s$full_text)) tags$details(class = "full", tags$summary("Full statute text"), div(class = "statute-text", s$full_text)),
      if (nz(s$code)) div(class = "code-summary", s$code),
      div(class = "tags",
          lapply(s$categories[[1]], function(b) span(class = "tag", b)),
          span(class = "tag", paste0("Bars LST decision based on disability: ", s$bars))),
      if (nz(s$history)) div(class = "history", paste0("History: ", s$history)))
  }

  # Statutes grouped under category headings
  render_groups <- function(sts) lapply(CATEGORY_ORDER[CATEGORY_ORDER %in% sts$primary], function(b) tagList(
    div(class = "domain-heading", b),
    lapply(which(sts$primary == b), function(i) render_block(sts[i, ]))))

  output$detail <- renderUI({
    a <- sel(); v <- view()
    if (is.null(a)) return(p(class = "empty", "Click a jurisdiction on the map or choose one from the list to read its statutes and coding."))
    asg <- v$assign[[a]]; lv <- level_of(v, asg$category)
    sts <- STATUTES[STATUTES$abbr == a, ]
    # Category view: statutes in that category first; rest collapsed
    in_view <- if (v$id == "any") rep(TRUE, nrow(sts)) else vapply(sts$categories, function(b) v$id %in% b, logical(1))
    rel <- sts[in_view, ]; other <- sts[!in_view, ]
    tagList(
      div(class = "state-header", h2(NAME[a]),
          span(class = "badge", style = sprintf("background:%s;color:%s", lv$color, text_color(lv$color)), asg$category)),
      if (!nrow(sts)) p(class = "empty", "No explicit disability provision coded for this jurisdiction.")
      else if (!nrow(rel)) p(class = "empty", "No provision coded for this view.")
      else render_groups(rel),
      if (nrow(other)) tags$details(class = "other",
        tags$summary(sprintf("Other coded provisions for %s (%d)", NAME[a], nrow(other))), render_groups(other))
    )
  })
}

shinyApp(ui, server)
