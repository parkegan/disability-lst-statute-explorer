# Disability LST Statute Explorer

Interactive map and statute reader for state laws that explicitly address patients with disabilities in life-sustaining treatment (LST) decision-making for incapacitated adults. Covers the 50 US states and Washington, DC.

Companion to the authors' brief report on state-level statutory disability protections in LST decisions (citation to be added on publication).

## What it shows

- **Map views**: Any Disability Provision; Clinician Restrictions; Decision-Maker Restrictions; Capacity Determination
- **Jurisdiction detail**: statute citation, relevant text, full statute text, investigator code, code category, whether the statute bars an LST decision based on disability, and enactment/amendment history
- **Code category definitions** in the sidebar

## Run locally

```r
install.packages(c("shiny", "dplyr", "jsonlite", "htmltools"))
shiny::runApp()
```

## Files

| Path | Contents |
|---|---|
| `app.R` | Shiny app (UI, server, data loading) |
| `data/disability_statutes.csv` | Coded statutes, one row per statute × code category (33 rows; 32 statutes; 26 jurisdictions) |
| `data-raw/export_codebook.R` | Exports the CSV from the team codebook workbook (workbook not tracked) |
| `www/us_map.json` | SVG paths for the state map and the DC tile |

## Data

Columns in `data/disability_statutes.csv`:

- `jurisdiction`, `statute` — state and statutory citation
- `full_text` — statute section as retrieved
- `relevant_text` — excerpt containing the disability provision
- `history` — enactment and amendment history (codified, amended)
- `code` — investigator summary of the provision
- `category` — Capacity Determination, Clinician Restrictions, or Decision-Maker Restrictions
- `bars_lst_on_disability` — Y if the statute contains operative language that an LST or health care decision shall not be based on, because of, or influenced by disability; otherwise N

Statutes current as of the authors' final review in November 2026. A statute coded in two categories (Oklahoma § 63-3080.5) appears on two rows.

## Deploy to shinyapps.io

```r
install.packages("rsconnect")
rsconnect::deployApp(appName = "disability-lst-statute-explorer")
```
