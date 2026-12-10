# Disability LST Statute Explorer

Statute text and coding for state laws that explicitly address patients with disabilities in life-sustaining treatment (LST) decision-making for incapacitated adults, in the 50 US states and Washington, DC.

**[Open the explorer](https://parkegan.github.io/disability-lst-statute-explorer/statute_explorer_disability.html)**

## Explorer content

The map has four views:

- Any Disability Provision
- Clinician Restrictions
- Decision-Maker Restrictions
- Capacity Determination

Click a jurisdiction to read each coded statute: citation, the excerpt containing the disability provision, the full statute text, the investigator code summary, code category, whether the statute bars an LST decision based on disability, and enactment and amendment history. In a category view, statutes in that category are shown first and the jurisdiction's other coded statutes are collapsed below them.

Code category definitions are in the sidebar. A statute coded in two categories (Oklahoma § 63-3080.5) is tagged with both.

## Files

| Path | Contents |
|---|---|
| `statute_explorer_disability.html` | The explorer (self-contained; data embedded) |
| `data/disability_statutes.csv` | Coded statutes, one row per statute × code category (33 rows; 32 statutes; 26 jurisdictions) |
| `build/build_explorer.R` | Builds the HTML from the CSV and `build/explorer_template.html` |
| `build/us_map.json` | SVG paths for the state map and the DC tile |
| `data-raw/export_codebook.R` | Exports the CSV from the team codebook workbook (workbook not tracked) |

Rebuild after editing the CSV or template: `Rscript build/build_explorer.R` from the repo root (needs R with `dplyr` and `jsonlite`).

## Sources and limitations

Statute text was taken from official state legislative websites and is current as of the authors' final review in November 2026.

We do not plan to update this repository with statutes enacted after 2026.
This is research data and not legal advice.
Please check the current official code for up-to-date text.
