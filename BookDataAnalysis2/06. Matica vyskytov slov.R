# =============================================================================
# MATICA SPOLOCNEHO VYSKYTU KLUCOVYCH SLOV
# =============================================================================

options(stringsAsFactors = FALSE, scipen = 999)

# ______________________________
# NASTAVENIA
# ______________________________

TOP_N <- 30L
KEYWORD_SOURCE <- "DE+ID"   # DE, ID alebo DE+ID
TERM_ALIASES <- character(0)

WIDTH_PX <- 4200L
HEIGHT_PX <- 3400L
DPI <- 300L
FONT_FAMILY <- "Times New Roman"
CELL_FONT_SIZE <- 2.2
AXIS_FONT_SIZE <- 9.2
MAX_LABEL_CHARS <- 38L
WRAP_LABEL_WIDTH <- 19L
COLOR_CAP_QUANTILE <- 0.98

# ______________________________
# BALIKY
# ______________________________

needed <- c("bibliometrix", "ggplot2", "openxlsx", "scales")
missing <- needed[!vapply(needed, requireNamespace, logical(1), quietly = TRUE)]

if (length(missing)) {
  stop(
    "Chybaju R baliky: ", paste(missing, collapse = ", "),
    ". Nainstalujte ich cez install.packages().",
    call. = FALSE
  )
}

# ______________________________
# VSTUPNY SUBOR A CESTA
# ______________________________

bib_file <- getOption("bibliometria.wos_file", "")

if (!is.character(bib_file) || length(bib_file) != 1L ||
    !nzchar(bib_file) || !file.exists(bib_file)) {
  message("Vyberte Web of Science BibTeX subor (.bib).")
  bib_file <- normalizePath(file.choose(), winslash = "/", mustWork = TRUE)
}

if (!grepl("\\.bib$", bib_file, ignore.case = TRUE)) {
  stop("Vybrany subor nema priponu .bib.", call. = FALSE)
}

bib_file <- normalizePath(bib_file, winslash = "/", mustWork = TRUE)
WOS_DIR <- dirname(bib_file)
options(bibliometria.wos_file = bib_file, bibliometria.wos_dir = WOS_DIR)

png_path_sk <- file.path(WOS_DIR, "06_Matica_vyskytov_slov_SK_4K.png")
png_path_en <- file.path(WOS_DIR, "06_Keyword_cooccurrence_matrix_EN_4K.png")
xlsx_path <- file.path(WOS_DIR, "06_Matica_vyskytov_slov.xlsx")

# ______________________________
# IMPORT A DEDUPLIKACIA
# ______________________________

args <- list(file = bib_file, dbsource = "wos", format = "bibtex")
if ("remove.duplicates" %in% names(formals(bibliometrix::convert2df))) {
  args$remove.duplicates <- FALSE
}
M <- do.call(bibliometrix::convert2df, args)

if (!is.data.frame(M) || nrow(M) == 0L) {
  stop("BibTeX neobsahuje citatelne bibliograficke zaznamy.", call. = FALSE)
}

records_imported <- nrow(M)
duplicates_removed <- 0L

if ("UT" %in% names(M)) {
  ut <- trimws(as.character(M$UT))
  nonempty <- !is.na(ut) & nzchar(ut)
  duplicate_ut <- rep(FALSE, length(ut))
  duplicate_ut[nonempty] <- duplicated(ut[nonempty])
  duplicates_removed <- sum(duplicate_ut)
  M <- M[!duplicate_ut, , drop = FALSE]
}

# ______________________________
# OBDOBIE
# ______________________________

year_candidates <- c("PY", "Year", "YEAR")
year_hit <- year_candidates[year_candidates %in% names(M)]
year_field <- if (length(year_hit)) year_hit[1] else NA_character_

years <- if (!is.na(year_field)) {
  suppressWarnings(as.integer(gsub("[{}]", "", as.character(M[[year_field]]))))
} else {
  rep(NA_integer_, nrow(M))
}

valid_years <- years[!is.na(years)]
year_text <- if (length(valid_years)) {
  paste0(min(valid_years), "-", max(valid_years))
} else {
  "Nezistene"
}

# ______________________________
# KLUCOVE SLOVA
# ______________________________

if (!(KEYWORD_SOURCE %in% c("DE", "ID", "DE+ID"))) {
  stop("KEYWORD_SOURCE musi byt DE, ID alebo DE+ID.", call. = FALSE)
}

field_or_empty <- function(name) {
  if (!name %in% names(M)) return(rep("", nrow(M)))
  value <- as.character(M[[name]])
  value[is.na(value)] <- ""
  value
}

DE <- field_or_empty("DE")
ID <- field_or_empty("ID")

if (KEYWORD_SOURCE == "DE" && !"DE" %in% names(M)) {
  stop("Vo WoS exporte chyba pole DE.", call. = FALSE)
}
if (KEYWORD_SOURCE == "ID" && !"ID" %in% names(M)) {
  stop("Vo WoS exporte chyba pole ID.", call. = FALSE)
}
if (KEYWORD_SOURCE == "DE+ID" && !any(c("DE", "ID") %in% names(M))) {
  stop("WoS export neobsahuje DE ani ID.", call. = FALSE)
}

raw_kw <- switch(
  KEYWORD_SOURCE,
  "DE" = DE,
  "ID" = ID,
  "DE+ID" = paste(DE, ID, sep = ";")
)

normalize_term <- function(x) {
  x <- tolower(trimws(enc2utf8(as.character(x))))
  x <- gsub("[[:space:]]+", " ", x, perl = TRUE)
  x <- trimws(x)

  if (length(TERM_ALIASES)) {
    ix <- match(x, tolower(names(TERM_ALIASES)))
    wh <- !is.na(ix)
    if (any(wh)) x[wh] <- unname(TERM_ALIASES[ix[wh]])
  }
  x
}

split_terms <- function(one_record) {
  if (is.na(one_record) || !nzchar(trimws(one_record))) return(character(0))
  items <- strsplit(one_record, ";", fixed = TRUE)[[1]]
  items <- normalize_term(items)
  unique(items[!is.na(items) & nzchar(items)])
}

terms_by_record <- lapply(raw_kw, split_terms)
records_with_terms <- sum(lengths(terms_by_record) > 0L)

if (!records_with_terms) {
  stop("V zvolenom poli DE/ID neboli zistene ziadne klucove slova.", call. = FALSE)
}

freq <- sort(table(unlist(terms_by_record, use.names = FALSE)), decreasing = TRUE)
n_top <- min(TOP_N, length(freq))
if (n_top < 2L) stop("Na maticu potrebujeme aspon dve rozne klucove slova.", call. = FALSE)

top_terms <- names(freq)[seq_len(n_top)]
top_freq <- as.integer(freq[seq_len(n_top)])

# ______________________________
# MATICA SPOLOCNYCH VYSKYTOV
# ______________________________

mat <- matrix(0L, nrow = n_top, ncol = n_top, dimnames = list(top_terms, top_terms))

for (one_record in terms_by_record) {
  found <- intersect(one_record, top_terms)
  if (!length(found)) next
  mat[found, found] <- mat[found, found, drop = FALSE] + 1L
}

if (!identical(as.integer(diag(mat)), top_freq)) {
  stop("Kontrola matice zlyhala: diagonala sa nezhoduje s frekvenciami.", call. = FALSE)
}
if (!identical(mat, t(mat))) {
  stop("Kontrola matice zlyhala: matica nie je symetricka.", call. = FALSE)
}

# ______________________________
# FARBY A POPISKY
# ______________________________

off_diag_positive <- as.numeric(mat[row(mat) != col(mat) & mat > 0])
if (length(off_diag_positive)) {
  cap <- as.numeric(stats::quantile(
    off_diag_positive, probs = COLOR_CAP_QUANTILE, names = FALSE, na.rm = TRUE
  ))
} else {
  cap <- as.numeric(max(mat))
}
cap <- max(1, cap)
plot_mat <- pmin(mat, cap)

short_label <- function(x, max_n = MAX_LABEL_CHARS, wrap_n = WRAP_LABEL_WIDTH) {
  if (nchar(x, type = "chars") > max_n) x <- paste0(substr(x, 1, max_n - 3L), "...")
  paste(strwrap(x, width = wrap_n), collapse = "\n")
}

labels <- vapply(top_terms, short_label, character(1))
if (anyDuplicated(labels)) labels <- make.unique(labels, sep = " ")
label_lookup <- setNames(labels, top_terms)

plot_df <- expand.grid(
  keyword_row = top_terms,
  keyword_col = top_terms,
  stringsAsFactors = FALSE
)

i <- match(plot_df$keyword_row, top_terms)
j <- match(plot_df$keyword_col, top_terms)
plot_df$n <- mat[cbind(i, j)]
plot_df$fill_n <- plot_mat[cbind(i, j)]
plot_df$x <- factor(label_lookup[plot_df$keyword_col], levels = labels)
plot_df$y <- factor(label_lookup[plot_df$keyword_row], levels = rev(labels))
plot_df$cell_label <- as.character(plot_df$n)
plot_df$font_color <- ifelse(plot_df$fill_n >= 0.58 * cap, "#FFFFFF", "#152236")

breaks <- pretty(c(0, cap), n = 6)
breaks <- unique(c(0, breaks[breaks > 0 & breaks < cap], cap))

format_break <- function(x) {
  out <- scales::label_number(accuracy = 1, big.mark = " ")(x)
  out[x == cap] <- paste0("≥ ", ceiling(cap))
  out
}

# ______________________________
# GRAF - ROVNAKY DIZAJN PRE SK A EN
# ______________________________

make_plot <- function(language = c("SK", "EN")) {
  language <- match.arg(language)

  legend_title <- if (language == "SK") "Spoločné\nvýskyty" else "Co-occurrences"
  title_text <- if (language == "SK") {
    paste0("Matica spoločného výskytu TOP ", n_top, " kľúčových slov")
  } else {
    paste0("Co-occurrence matrix of TOP ", n_top, " keywords")
  }
  subtitle_text <- if (language == "SK") {
    paste0("Web of Science | ", year_text, " | pole ", KEYWORD_SOURCE)
  } else {
    paste0("Web of Science | ", year_text, " | field ", KEYWORD_SOURCE)
  }
  caption_text <- if (language == "SK") {
    "Čísla sú skutočné počty dokumentov; farba sa saturuje na zvolenom percentile."
  } else {
    "Numbers are actual document counts; colour is saturated at the selected percentile."
  }

  ggplot2::ggplot(plot_df, ggplot2::aes(x = x, y = y, fill = fill_n)) +
    ggplot2::geom_tile(colour = "#FFFFFF", linewidth = 0.25) +
    ggplot2::geom_text(
      ggplot2::aes(label = cell_label, colour = font_color),
      family = FONT_FAMILY,
      size = CELL_FONT_SIZE,
      show.legend = FALSE
    ) +
    ggplot2::scale_colour_identity() +
    ggplot2::scale_fill_gradientn(
      colours = c("#E8F0F9", "#91B4D8", "#4E7DB8", "#7F529B", "#B01B32"),
      values = c(0, 0.23, 0.50, 0.76, 1),
      limits = c(0, cap),
      trans = "sqrt",
      breaks = breaks,
      labels = format_break,
      name = legend_title
    ) +
    ggplot2::coord_fixed() +
    ggplot2::labs(title = title_text, subtitle = subtitle_text, caption = caption_text) +
    ggplot2::theme_minimal(base_family = FONT_FAMILY, base_size = 11) +
    ggplot2::theme(
      plot.background = ggplot2::element_rect(fill = "white", colour = NA),
      panel.background = ggplot2::element_rect(fill = "white", colour = NA),
      panel.grid = ggplot2::element_blank(),
      axis.title = ggplot2::element_blank(),
      axis.text.x = ggplot2::element_text(
        angle = 90, hjust = 1, vjust = 0.5, size = AXIS_FONT_SIZE,
        colour = "#182235", lineheight = 0.9
      ),
      axis.text.y = ggplot2::element_text(
        size = AXIS_FONT_SIZE + 0.5, colour = "#182235", lineheight = 0.9
      ),
      legend.position = "right",
      legend.title = ggplot2::element_text(face = "bold", size = 15,
                                           margin = ggplot2::margin(b = 20)),
      legend.text = ggplot2::element_text(size = 12, margin = ggplot2::margin(l = 15)),
      legend.margin = ggplot2::margin(t = 10, r = 20, b = 10, l = 20),
      plot.title = ggplot2::element_text(face = "bold", hjust = 0.5, size = 14,
                                         colour = "#173C77"),
      plot.subtitle = ggplot2::element_text(hjust = 0.5, size = 10.5,
                                            colour = "#526277"),
      plot.caption = ggplot2::element_text(hjust = 0, size = 8.8,
                                           colour = "#526277"),
      plot.margin = ggplot2::margin(t = 28, r = 88, b = 45, l = 110)
    ) +
    ggplot2::guides(fill = ggplot2::guide_colorbar(
      title.position = "top",
      title.hjust = 0.5,
      title.theme = ggplot2::element_text(
        face = "bold", size = 15, margin = ggplot2::margin(b = 22)
      ),
      label.theme = ggplot2::element_text(size = 12, margin = ggplot2::margin(l = 16)),
      barheight = grid::unit(9.4, "cm"),
      barwidth = grid::unit(1.3, "cm"),
      frame.colour = NA
    ))
}

# ______________________________
# EXPORT 4K PNG
# ______________________________

save_png <- function(plot, filename) {
  params <- list(
    filename = filename, width = WIDTH_PX, height = HEIGHT_PX,
    units = "px", res = DPI, bg = "white"
  )
  if (isTRUE(capabilities("cairo"))) params$type <- "cairo"

  opened <- try(do.call(grDevices::png, params), silent = TRUE)
  if (inherits(opened, "try-error")) {
    params$type <- NULL
    do.call(grDevices::png, params)
  }

  on.exit(grDevices::dev.off(), add = TRUE)
  print(plot)
}

save_png(make_plot("SK"), png_path_sk)
save_png(make_plot("EN"), png_path_en)

# ______________________________
# EXCEL
# ______________________________

wb <- openxlsx::createWorkbook(creator = "Bibliometria WoS")
openxlsx::addWorksheet(wb, "Metodika")
openxlsx::addWorksheet(wb, "TOP_keywords")
openxlsx::addWorksheet(wb, "Matica_vyskytov")
openxlsx::addWorksheet(wb, "TOP_vazby")

method <- data.frame(
  Parameter = c(
    "Vybrany subor / Input file", "Databaza / Database", "Obdobie / Period",
    "Importovane zaznamy / Imported records", "Odstranene duplicity UT / Removed UT duplicates",
    "Dokumenty po deduplikacii / Documents after deduplication",
    "Dokumenty s klucovymi slovami / Documents with keywords",
    "Analyzovane polia / Analysed fields", "Celkovy pocet slov / Total terms",
    "Pocet slov v matici / Terms in matrix", "Definicia diagonaly / Diagonal definition",
    "Definicia bunky / Cell definition", "Terminologia / Terminology",
    "Farebny percentil / Colour percentile", "Farebny strop / Colour cap"
  ),
  Hodnota = c(
    basename(bib_file), "Web of Science - BibTeX", year_text,
    records_imported, duplicates_removed, nrow(M), records_with_terms,
    KEYWORD_SOURCE, length(freq), n_top,
    "Pocet dokumentov obsahujucich dane klucove slovo",
    "Pocet dokumentov, v ktorych sa sucasne vyskytuju obe slova",
    "Originalne WoS terminy; bez automatickeho tematickeho prekladu",
    COLOR_CAP_QUANTILE, round(cap, 4)
  ),
  stringsAsFactors = FALSE
)

rankings <- data.frame(
  Poradie = seq_len(n_top),
  Klucove_slovo = top_terms,
  Pocet_dokumentov = top_freq,
  stringsAsFactors = FALSE
)

matrix_excel <- data.frame(
  Klucove_slovo = top_terms,
  as.data.frame(mat, check.names = FALSE),
  check.names = FALSE
)

edge_pairs <- utils::combn(seq_len(n_top), 2)
edge_counts <- mat[cbind(edge_pairs[1, ], edge_pairs[2, ])]
links <- data.frame(
  Slovo_1 = top_terms[edge_pairs[1, ]],
  Slovo_2 = top_terms[edge_pairs[2, ]],
  Spolocne_dokumenty = as.integer(edge_counts),
  stringsAsFactors = FALSE
)
links <- links[order(-links$Spolocne_dokumenty, links$Slovo_1, links$Slovo_2), ]
links <- head(links, min(100L, nrow(links)))

header_style <- openxlsx::createStyle(
  fontName = "Times New Roman", fontSize = 11,
  fontColour = "#FFFFFF", fgFill = "#173C77", textDecoration = "bold",
  valign = "center", wrapText = TRUE
)

for (sh in c("Metodika", "TOP_keywords", "Matica_vyskytov", "TOP_vazby")) {
  d <- switch(
    sh,
    "Metodika" = method,
    "TOP_keywords" = rankings,
    "Matica_vyskytov" = matrix_excel,
    "TOP_vazby" = links
  )

  openxlsx::writeData(wb, sheet = sh, x = d,
                      headerStyle = header_style, withFilter = sh != "Metodika")
  openxlsx::freezePane(wb, sheet = sh, firstRow = TRUE)
  openxlsx::setRowHeights(wb, sheet = sh, rows = 1, heights = 31)
  openxlsx::showGridLines(wb, sheet = sh, showGridLines = FALSE)
}

openxlsx::setColWidths(wb, "Metodika", cols = 1:2, widths = c(52, 88))
openxlsx::setColWidths(wb, "TOP_keywords", cols = 1:3, widths = c(12, 52, 20))
openxlsx::setColWidths(wb, "Matica_vyskytov", cols = 1:(n_top + 1L),
                       widths = c(52, rep(18, n_top)))
openxlsx::setColWidths(wb, "TOP_vazby", cols = 1:3, widths = c(52, 52, 22))

if (n_top >= 2L) {
  openxlsx::conditionalFormatting(
    wb, sheet = "Matica_vyskytov", cols = 2:(n_top + 1L), rows = 2:(n_top + 1L),
    type = "colourScale", style = c("#E8F0F9", "#779BCC", "#B01B32")
  )
}

openxlsx::saveWorkbook(wb, file = xlsx_path, overwrite = TRUE)

message("----------------------------------------------")
message("HOTOVO - MATICA KLUCOVYCH SLOV")
message("SK graf: ", png_path_sk)
message("EN graf: ", png_path_en)
message("Excel: ", xlsx_path)
message("----------------------------------------------")
