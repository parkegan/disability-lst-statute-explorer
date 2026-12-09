# Export the "Statutes and Codes" sheet of the codebook workbook to data/disability_statutes.csv
# Run from the repo root; workbook lives in data-raw/ and is gitignored
# One row per statute x code category (a statute coded in two categories appears twice)

library(readxl); library(dplyr)

WORKBOOK <- "data-raw/Disability_Statutes_Update_11.2026.xlsx"
raw <- read_excel(WORKBOOK, sheet = "Statutes and Codes", col_names = FALSE, col_types = "text", .name_repair = "minimal")
names(raw) <- c("jurisdiction", "statute", "full_text", "relevant_text", "history", "code", "category", "bars_lst_on_disability")
out <- raw |>
  filter(!is.na(statute), jurisdiction != "Jurisdiction") |>   # drop category title rows, header rows, spacers
  mutate(across(everything(), trimws),
         # statute text pasted from state sites carries en/em spaces and tabs; normalize to plain spaces
         across(c(full_text, relevant_text, history), \(x) gsub("[\u2002\u2003\t]", " ", x)))
write.csv(out, "data/disability_statutes.csv", row.names = FALSE, fileEncoding = "UTF-8", na = "")
