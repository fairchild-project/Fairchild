# =====================================================
# NACITANIE WEB OF SCIENCE BIBTEX SUBORU
# =====================================================

library(bibliometrix)

# ______________________________
# VYBER VSTUPNEHO SUBORU
# ______________________________

message("Vyberte Web of Science BibTeX subor (.bib).")
WOS_FILE <- normalizePath(file.choose(), winslash = "/", mustWork = TRUE)

if (!grepl("\\.bib$", WOS_FILE, ignore.case = TRUE)) {
  stop("Vybrany subor nema priponu .bib.", call. = FALSE)
}

WOS_DIR <- dirname(WOS_FILE)
options(
  bibliometria.wos_file = WOS_FILE,
  bibliometria.wos_dir = WOS_DIR
)

# ______________________________
# IMPORT DO BIBLIOMETRIX
# ______________________________

args <- list(
  file = WOS_FILE,
  dbsource = "wos",
  format = "bibtex"
)

if ("remove.duplicates" %in% names(formals(bibliometrix::convert2df))) {
  args$remove.duplicates <- FALSE
}

M_raw <- do.call(bibliometrix::convert2df, args)

if (!is.data.frame(M_raw) || nrow(M_raw) == 0L) {
  stop("BibTeX subor neobsahuje citatelne zaznamy.", call. = FALSE)
}

# ______________________________
# KONTROLA NACITANIA
# ______________________________

cat("\nVstupny subor:", WOS_FILE, "\n")
cat("Priecinok dat:", WOS_DIR, "\n")
cat("Pocet importovanych zaznamov:", nrow(M_raw), "\n")
print(colnames(M_raw))

cat("\nHOTOVO - dalsie skripty pouziju rovnaky subor v tejto R relacii.\n")
