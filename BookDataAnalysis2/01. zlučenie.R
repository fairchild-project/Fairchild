# =====================================================
# ZLUCENIE WEB OF SCIENCE BIBTEX SUBOROV
# =====================================================

library(bibliometrix)

# ______________________________
# VYBER PRIECINKA CEZ BIB SUBOR
# ______________________________

message("Vyberte jeden WoS .bib export z priecinka, ktory chcete zlucit.")
selected_file <- normalizePath(file.choose(), winslash = "/", mustWork = TRUE)

if (!grepl("\\.bib$", selected_file, ignore.case = TRUE)) {
  stop("Vybrany subor nema priponu .bib.", call. = FALSE)
}

WOS_DIR <- dirname(selected_file)

# ______________________________
# VYHLADANIE VSETKYCH BIB SUBOROV
# ______________________________

files <- sort(list.files(
  path = WOS_DIR,
  pattern = "\\.bib$",
  full.names = TRUE,
  ignore.case = TRUE
))

# Uz vytvoreny finalny subor sa pri opakovanom spusteni znovu nepridava.
files <- files[tolower(basename(files)) != "wos_final.bib"]

if (!length(files)) {
  stop("V zvolenom priecinku sa nenasli ziadne WoS .bib subory.", call. = FALSE)
}

cat("\nNajdenych suborov:", length(files), "\n")
print(basename(files))

# ______________________________
# ZLUCENIE SUBOROV
# ______________________________

bib_lines <- unlist(
  lapply(files, readLines, warn = FALSE, encoding = "UTF-8"),
  use.names = FALSE
)

final_file <- file.path(WOS_DIR, "WoS_FINAL.bib")
writeLines(bib_lines, con = final_file, useBytes = TRUE)

# ______________________________
# KONTROLNY IMPORT
# ______________________________

args <- list(
  file = final_file,
  dbsource = "wos",
  format = "bibtex"
)

if ("remove.duplicates" %in% names(formals(bibliometrix::convert2df))) {
  args$remove.duplicates <- FALSE
}

M_raw <- do.call(bibliometrix::convert2df, args)

required <- c("AU", "TI", "SO", "PY", "DE", "AB", "C1", "CR", "UT")

cat("\nPocet importovanych zaznamov:", nrow(M_raw), "\n")
print(setNames(required %in% names(M_raw), required))

# ______________________________
# ZAPAMATANIE CESTY
# ______________________________

WOS_FILE <- normalizePath(final_file, winslash = "/", mustWork = TRUE)
options(
  bibliometria.wos_file = WOS_FILE,
  bibliometria.wos_dir = WOS_DIR
)


cat("\nZLUCENIE DOKONCENE\n")
cat("Finalny BibTeX:", WOS_FILE, "\n")
cat("Vsetko je ulozene priamo v priecinku s WoS exportmi.\n")
