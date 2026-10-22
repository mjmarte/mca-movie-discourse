suppressPackageStartupMessages(library(ggplot2))

# A plain `Rscript` started from a shell without LANG runs in the C locale, and ggplot2 then
# hands non-ASCII label text (the "é" of Honoré) to the device as raw bytes, which render as
# two stray dots. Force a UTF-8 character locale before any label is drawn.
if (!isTRUE(l10n_info()[["UTF-8"]])) suppressWarnings(Sys.setlocale("LC_CTYPE", "en_US.UTF-8"))

HC_COL   <- "#3C5488"
PWA_COL  <- "#E64B35"
MC_COL   <- "#00A087"
INK      <- "#1a1a1a"
CONCEPT  <- "#9E9E9E"
CENTROID <- "#4D4D4D"

# Group is never encoded by colour alone (JMIR): circle = control group, triangle = aphasia
# group, wherever points or fills separate the two groups.
GROUP_SHAPES <- c(HC = 21, PWA = 24)

theme_marte <- function() {
  theme_minimal(base_size = 11, base_family = "Helvetica") +
    theme(
      axis.ticks       = element_blank(),
      panel.grid.minor = element_blank(),
      panel.grid.major = element_line(color = "#EBEBEB", linewidth = 0.25),
      strip.text       = element_text(face = "bold", size = 10),
      legend.position  = "bottom",
      legend.title     = element_text(size = 8.5),
      legend.text      = element_text(size = 8.5),
      axis.title       = element_text(size = 10, colour = "#222222"),
      axis.text        = element_text(size = 9, colour = "#666666"),
      plot.title       = element_text(face = "bold", size = 12, colour = "#222222",
                                      hjust = 0, margin = margin(b = 6)),
      plot.subtitle    = element_text(size = 9, color = "#666666", hjust = 0),
      plot.title.position = "panel"
    )
}

marte_defaults <- function() {
  theme_set(theme_marte())
  update_geom_defaults("point",
    list(shape = 21, colour = INK, stroke = 0.3, size = 2.5, fill = "gray35"))
  invisible(TRUE)
}

# Print renders: 300-dpi PNG plus PDF, kept under manuscript/figures/print/. The top-level
# manuscript/figures/*.png files are the JMIR renders written by save_fig_jmir().
save_fig <- function(plot, name, width, height, dir = file.path(FIGURES, "print")) {
  dir.create(dir, showWarnings = FALSE, recursive = TRUE)
  ggsave(file.path(dir, paste0(name, ".png")), plot,
         width = width, height = height, dpi = 300, bg = "white")
  ggsave(file.path(dir, paste0(name, ".pdf")), plot,
         width = width, height = height, bg = "white")
  cat(sprintf("wrote print/%s.png and print/%s.pdf (%.1f x %.1f in)\n", name, name, width, height))
}

# JMIR figure file: PNG only, no alpha channel, long side at most 1200 px, under 5 MB, and
# rendered natively at that pixel size (help-center articles 115002199367, 360013033312).
# `width`/`height` are inches; `dpi` sets the pixel size, so text set in points keeps the
# size the theme asks for (at 150 dpi a 9-pt tick label is about 19 px tall).
save_fig_jmir <- function(plot, name, width, height, dpi, dir = FIGURES) {
  px <- round(c(width, height) * dpi)
  if (max(px) > 1200)
    stop(sprintf("%s would be %d x %d px; JMIR allows at most 1200 px on the long side",
                 name, px[1], px[2]), call. = FALSE)
  dir.create(dir, showWarnings = FALSE, recursive = TRUE)
  path <- file.path(dir, paste0(name, ".png"))
  ragg::agg_png(path, width = width, height = height, units = "in", res = dpi,
                background = "white")
  tryCatch(print(plot), finally = grDevices::dev.off())
  bytes <- file.info(path)$size
  if (bytes >= 5e6) stop(sprintf("%s is %.1f MB; JMIR allows under 5 MB", name, bytes / 1e6),
                         call. = FALSE)
  cat(sprintf("wrote %s.png (%d x %d px at %d dpi, %.0f kB)\n", name, px[1], px[2], dpi,
              bytes / 1e3))
  invisible(path)
}
