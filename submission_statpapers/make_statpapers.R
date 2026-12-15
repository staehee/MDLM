## Statistical Papers (Springer) version of the manuscript and supplement.
## The Statistics in Medicine sources (paper/MDLM.qmd, paper/MDLM_supplement.qmd) stay the master copies;
## this script derives the Springer version from them, so edits are made once, in paper/.
## Run from the project folder: Rscript submission_statpapers/make_statpapers.R
##
## Changes for Statistical Papers:
##   - references: Springer Basic author-date (cited by name and year, list in alphabetical order)
##   - citations moved in front of punctuation, and author names followed by a citation made narrative
##     ("Shah et al [@shah2022]" -> "@shah2022" -> "Shah et al (2022)")
##   - figures cited as "Fig."; Mathematics Subject Classification after the keywords
##   - end matter grouped under "Statements and Declarations"

## ---- narrative citations: author names in the text that are followed by their citation ----------
narr <- c("Shah et al" = "shah2022", "Kim" = "kim2018", "Box and Cox" = "box1982", "Bickel and Doksum" = "bickel1981",
          "Griffiths and Miller" = "griffiths1973", "Bacon and Watts" = "bacon1971", "Dupont" = "dupont2009")

to_springer <- function(txt) {
  for (nm in names(narr)) {
    # "Shah et al [@shah2022]", "Shah et al.[@shah2022]", "Dupont,[@dupont2009]" -> "@key" + the punctuation
    txt <- gsub(paste0(nm, "(\\.?)(,?)\\s*\\[@", narr[[nm]], "\\]"), paste0("@", narr[[nm]], "\\2\\1"), txt, perl = TRUE)
  }
  # punctuation before a parenthetical citation goes after it: "mortality,[@bmi2016]" -> "mortality [@bmi2016],"
  txt <- gsub("([,.;:])(\\[@[A-Za-z0-9]+(?:;\\s*@[A-Za-z0-9]+)*\\])", " \\2\\1", txt, perl = TRUE)
  # a citation glued to the preceding word gets a space: "(version 4.6.1)[@rcore2026]"
  txt <- gsub("([^\\s\\[])(\\[@[A-Za-z0-9]+)", "\\1 \\2", txt, perl = TRUE)
  txt <- sub("csl: american-medical-association.csl", "csl: springer-basic-author-date.csl", txt, fixed = TRUE)
  txt <- sub("  fig-prefix: Figure", "  fig-prefix: Fig.\n  fig-title: Fig.", txt, fixed = TRUE)
  txt
}

## ---- manuscript ------------------------------------------------------------------------------
ms <- paste(readLines("paper/MDLM.qmd", encoding = "UTF-8"), collapse = "\n")
ms <- to_springer(ms)
if (!grepl("fig-title: Fig.", ms, fixed = TRUE)) stop("crossref block not found")

kw <- "**Keywords:** U-shaped association; nadir; misspecification; power link; Fieller interval; parameter orthogonality"
if (!grepl(kw, ms, fixed = TRUE)) stop("keyword line not found")
ms <- sub(kw, paste0(kw, "\n\n**Mathematics Subject Classification (2020):** 62J02; 62J12; 62F12; 62P10"), ms, fixed = TRUE)

heads <- c("# Data and code availability {.unnumbered}" =
             "# Statements and Declarations {.unnumbered}\n\n## Data and code availability {.unnumbered}",
           "# Author contributions {.unnumbered}" = "## Author contributions {.unnumbered}",
           "# Funding {.unnumbered}" = "## Funding {.unnumbered}",
           "# Conflict of interest {.unnumbered}" = "## Competing interests {.unnumbered}",
           "# Use of artificial intelligence {.unnumbered}" = "## Use of artificial intelligence {.unnumbered}")
for (h in names(heads)) {
  if (!grepl(h, ms, fixed = TRUE)) stop("heading not found: ", h)
  ms <- sub(h, heads[[h]], ms, fixed = TRUE)
}

## ---- supplement ------------------------------------------------------------------------------
su <- to_springer(paste(readLines("paper/MDLM_supplement.qmd", encoding = "UTF-8"), collapse = "\n"))

## ---- render: the qmd files must sit in paper/ to find figures, bibliography and CSL ----------
## They are not in the render list of _quarto.yml, so the project folder is passed as --execute-dir;
## quarto then writes the docx to the project folder, from where it is moved.
jobs <- c(MDLM_statpapers = ms, MDLM_supplement_statpapers = su)
for (nm in names(jobs)) {
  src <- file.path("paper", paste0("tmp_", nm, ".qmd"))
  writeLines(jobs[[nm]], src, useBytes = TRUE)
  res <- system2("quarto", c("render", src, "--to", "docx", "--output", paste0(nm, ".docx"), "--execute-dir", getwd()))
  if (res != 0) stop("render failed: ", nm)
  out <- c(paste0(nm, ".docx"), file.path("paper", paste0(nm, ".docx")))
  out <- out[file.exists(out)][1]
  if (is.na(out)) stop("rendered file not found: ", nm)
  file.rename(out, file.path("submission_statpapers", paste0(nm, ".docx")))
  file.remove(src)
}
