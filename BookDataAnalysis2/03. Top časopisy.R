# =============================================================================
# TOP CASOPISY A PUBLIKACNE ZDROJE
# =============================================================================

options(stringsAsFactors = FALSE, scipen = 999)

# ______________________________
# BALIKY
# ______________________________

required_packages <- c("bibliometrix", "ggplot2", "openxlsx")
missing_packages <- required_packages[
  !vapply(required_packages, requireNamespace, logical(1), quietly = TRUE)
]

if (length(missing_packages)) {
  stop(
    "Chybaju R baliky: ", paste(missing_packages, collapse = ", "),
    ". Nainstalujte ich cez install.packages().",
    call. = FALSE
  )
}

# ______________________________
# NASTAVENIA
# ______________________________

TOP_N <- 20L
FONT <- "Times New Roman"
NAVY <- "#102B64"
BLUE <- "#215BA6"
RED <- "#B2182B"

# ______________________________
# VSTUPNY SUBOR A CESTA
# ______________________________

WOS_FILE <- getOption("bibliometria.wos_file", "")

if (!is.character(WOS_FILE) || length(WOS_FILE) != 1L ||
    !nzchar(WOS_FILE) || !file.exists(WOS_FILE)) {
  message("Vyberte Web of Science BibTeX subor (.bib).")
  WOS_FILE <- normalizePath(file.choose(), winslash = "/", mustWork = TRUE)
}

if (!grepl("\\.bib$", WOS_FILE, ignore.case = TRUE)) {
  stop("Vybrany subor nema priponu .bib.", call. = FALSE)
}

WOS_FILE <- normalizePath(WOS_FILE, winslash = "/", mustWork = TRUE)
WOS_DIR <- dirname(WOS_FILE)
options(bibliometria.wos_file = WOS_FILE, bibliometria.wos_dir = WOS_DIR)

OUTPUT_SK <- file.path(WOS_DIR, "03_Top_casopisy_SK_4K.png")
OUTPUT_EN <- file.path(WOS_DIR, "03_Top_journals_EN_4K.png")
OUTPUT_XLSX <- file.path(WOS_DIR, "03_Top_casopisy.xlsx")

# ______________________________
# IMPORT A DEDUPLIKACIA
# ______________________________

args <- list(file = WOS_FILE, dbsource = "wos", format = "bibtex")
if ("remove.duplicates" %in% names(formals(bibliometrix::convert2df))) {
  args$remove.duplicates <- FALSE
}
M <- do.call(bibliometrix::convert2df, args)

if (!is.data.frame(M) || !nrow(M)) {
  stop("WoS import neobsahuje ziadne publikacie.", call. = FALSE)
}

records_imported <- nrow(M)
duplicates_removed <- 0L

if ("UT" %in% names(M)) {
  ut <- trimws(as.character(M$UT))
  known <- !is.na(ut) & nzchar(ut)
  dup <- rep(FALSE, length(ut))
  dup[known] <- duplicated(ut[known])
  duplicates_removed <- sum(dup)
  M <- M[!dup, , drop = FALSE]
}

if (!"SO" %in% names(M)) {
  stop("Vo WoS datach chyba pole SO - nazov casopisu alebo zdroja.", call. = FALSE)
}

# ______________________________
# TOP ZDROJE
# ______________________________

source_name <- trimws(as.character(M$SO))
source_name[is.na(source_name)] <- ""
source_name <- source_name[nzchar(source_name)]

if (!length(source_name)) {
  stop("Pole SO neobsahuje ziadne pouzitelne nazvy zdrojov.", call. = FALSE)
}

source_counts <- sort(table(source_name), decreasing = TRUE)
n_top <- min(TOP_N, length(source_counts))

top_df <- data.frame(
  Poradie = seq_len(n_top),
  Zdroj = names(source_counts)[seq_len(n_top)],
  Pocet_publikacii = as.integer(source_counts[seq_len(n_top)]),
  stringsAsFactors = FALSE
)

top_df$Zdroj_graf <- factor(top_df$Zdroj, levels = rev(top_df$Zdroj))

# ______________________________
# EXCEL
# ______________________________

wb <- openxlsx::createWorkbook(creator = "Bibliometria WoS")
openxlsx::addWorksheet(wb, "Top_casopisy", gridLines = FALSE)
openxlsx::addWorksheet(wb, "Metodika", gridLines = FALSE)

header_style <- openxlsx::createStyle(
  fontName = FONT, fontSize = 11, fontColour = "#FFFFFF",
  fgFill = NAVY, textDecoration = "bold", valign = "center",
  halign = "center", wrapText = TRUE
)

excel_df <- data.frame(
  "Poradie / Rank" = top_df$Poradie,
  "Casopis alebo zdroj / Journal or source" = top_df$Zdroj,
  "Pocet publikacii / Publications" = top_df$Pocet_publikacii,
  check.names = FALSE
)

openxlsx::writeData(wb, "Top_casopisy", excel_df, headerStyle = header_style, withFilter = TRUE)
openxlsx::freezePane(wb, "Top_casopisy", firstRow = TRUE)
openxlsx::setColWidths(wb, "Top_casopisy", cols = 1:3, widths = c(12, 70, 25))

period_text <- "Nezistene"
if ("PY" %in% names(M)) {
  yy <- suppressWarnings(as.integer(gsub("[{}]", "", as.character(M$PY))))
  yy <- yy[!is.na(yy)]
  if (length(yy)) period_text <- paste0(min(yy), "-", max(yy))
}

method <- data.frame(
  Parameter = c(
    "Zdroj / Source", "Vstupny subor / Input file", "Obdobie / Period",
    "Importovane zaznamy / Imported records", "Odstranene duplicity UT / Removed UT duplicates",
    "Analyzovane pole / Analysed field", "Pocet zobrazenych zdrojov / Displayed sources",
    "Datum spracovania / Processing date"
  ),
  Hodnota = c(
    "Web of Science - BibTeX", basename(WOS_FILE), period_text,
    records_imported, duplicates_removed, "SO", n_top, as.character(Sys.Date())
  ),
  stringsAsFactors = FALSE
)

openxlsx::writeData(wb, "Metodika", method, headerStyle = header_style)
openxlsx::setColWidths(wb, "Metodika", cols = 1:2, widths = c(52, 75))
openxlsx::saveWorkbook(wb, OUTPUT_XLSX, overwrite = TRUE)

# ______________________________
# GRAF - ROVNAKY DIZAJN PRE SK A EN
# ______________________________

make_chart <- function(language = c("SK", "EN")) {
  language <- match.arg(language)

  if (language == "SK") {
    title_text <- paste0("TOP ", n_top, " časopisov a publikačných zdrojov")
    subtitle_text <- "Web of Science - počet publikácií podľa poľa SO"
    x_text <- "Počet publikácií"
    y_text <- NULL
    caption_text <- "Zdroj: Web of Science; vlastné spracovanie."
  } else {
    title_text <- paste0("TOP ", n_top, " journals and publication sources")
    subtitle_text <- "Web of Science - number of publications by SO field"
    x_text <- "Number of publications"
    y_text <- NULL
    caption_text <- "Source: Web of Science; own processing."
  }

  ggplot2::ggplot(top_df, ggplot2::aes(x = Pocet_publikacii, y = Zdroj_graf,
                                       fill = Pocet_publikacii)) +
    ggplot2::geom_col(width = 0.72, colour = "#FFFFFF", linewidth = 0.25) +
    ggplot2::geom_text(
      ggplot2::aes(label = Pocet_publikacii),
      hjust = -0.18, family = FONT, size = 3.8, colour = "#24334E"
    ) +
    ggplot2::scale_fill_gradientn(
      colours = c("#081D58", "#1C5BA3", "#71A8D2", "#E7E5E6",
                  "#EFA69E", "#C44A56", "#851B3D"),
      guide = "none"
    ) +
    ggplot2::scale_x_continuous(
      expand = ggplot2::expansion(mult = c(0, 0.12))
    ) +
    ggplot2::labs(
      title = title_text,
      subtitle = subtitle_text,
      x = x_text,
      y = y_text,
      caption = caption_text
    ) +
    ggplot2::theme_bw(base_family = FONT, base_size = 11) +
    ggplot2::theme(
      plot.background = ggplot2::element_rect(fill = "#FFFFFF", colour = NA),
      panel.background = ggplot2::element_rect(fill = "#FFFFFF", colour = NA),
      panel.grid.major.y = ggplot2::element_blank(),
      panel.grid.minor = ggplot2::element_blank(),
      panel.grid.major.x = ggplot2::element_line(colour = "#DEE4EB", linewidth = 0.25),
      panel.border = ggplot2::element_rect(colour = "#2C3548", fill = NA, linewidth = 0.35),
      plot.title = ggplot2::element_text(face = "bold", size = 14, hjust = 0.5,
                                         colour = NAVY, margin = ggplot2::margin(b = 8)),
      plot.subtitle = ggplot2::element_text(size = 11, hjust = 0.5,
                                            colour = "#43506B", margin = ggplot2::margin(b = 14)),
      plot.caption = ggplot2::element_text(size = 9, hjust = 0, colour = "#687589",
                                           margin = ggplot2::margin(t = 10)),
      axis.title.x = ggplot2::element_text(face = "bold", colour = NAVY,
                                           margin = ggplot2::margin(t = 10)),
      axis.text.x = ggplot2::element_text(colour = "#1B2942"),
      axis.text.y = ggplot2::element_text(colour = "#1B2942", size = 10),
      plot.margin = ggplot2::margin(18, 35, 15, 18)
    )
}

# ______________________________
# EXPORT 4K PNG
# ______________________________

save_png <- function(plot, filename) {
  params <- list(
    filename = filename, width = 3840L, height = 2160L,
    units = "px", res = 300L, bg = "white"
  )
  if (isTRUE(capabilities("cairo"))) params$type <- "cairo"

  opened <- try(do.call(grDevices::png, params), silent = TRUE)
  if (inherits(opened, "try-error")) {
    params$type <- NULL
    do.call(grDevices::png, params)
  }

  on.exit(grDevices::dev.off(), add = TRUE)
  print(plot)
  invisible(filename)
}

save_png(make_chart("SK"), OUTPUT_SK)
save_png(make_chart("EN"), OUTPUT_EN)

cat("\nHOTOVO\n")
cat("SK graf:", OUTPUT_SK, "\n")
cat("EN graf:", OUTPUT_EN, "\n")
cat("Excel:", OUTPUT_XLSX, "\n")
