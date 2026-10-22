# Figure 1: concept retention (formerly panel A of the three-panel Figure 1).
# JMIR round, Oct 2026: stand-alone figure, no panel letter, full clip titles, no
# person-centred abbreviations.
suppressPackageStartupMessages({
  library(data.table); library(ggplot2)
})

HERE <- local({
  a <- commandArgs(trailingOnly = FALSE)
  f <- sub("^--file=", "", a[grep("^--file=", a)])
  if (length(f)) return(dirname(normalizePath(f)))
  for (i in rev(seq_len(sys.nframe()))) {
    of <- sys.frame(i)$ofile
    if (!is.null(of)) return(dirname(normalizePath(of)))
  }
  normalizePath(".")
})
source(file.path(HERE, "..", "config.R"))
source(file.path(HERE, "_style.R"))
marte_defaults()
set.seed(SEED)

pan <- fread(file.path(TABLES, "panel_clusters_all.csv"))
pan[, clip := factor(clip, levels = rev(CLIPS), labels = CLIP_FULL[rev(CLIPS)])]
pan[, Stage2 := ifelse(retained, "Retained", "Removed")]
pan[, Support := factor(support_runs, levels = c(3, 4, 5),
                        labels = c("3 of 5", "4 of 5", "5 of 5"))]

p <- ggplot(pan, aes(pct_hc, clip)) +
  geom_vline(xintercept = 20, linetype = 3, colour = "#777777", linewidth = 0.45) +
  geom_point(aes(fill = Stage2, size = Support), shape = 21, colour = INK, stroke = 0.3,
             alpha = 0.9, position = position_jitter(height = 0.14, width = 0, seed = 42)) +
  scale_fill_manual(values = c(Retained = MC_COL, Removed = "#D9D9D9"), name = NULL) +
  scale_size_manual(values = c(`3 of 5` = 1.7, `4 of 5` = 2.7, `5 of 5` = 3.7),
                    name = "VLM runs proposing\nthe concept") +
  annotate("text", x = 20.5, y = 8.75, label = "20% threshold", size = 2.7,
           colour = "#666666", hjust = 0, vjust = 0) +
  scale_x_continuous(limits = c(0, 100), breaks = seq(0, 100, 25),
                     expand = expansion(mult = c(0.03, 0.03))) +
  coord_cartesian(ylim = c(0.5, 9.4), clip = "off") +
  guides(fill = guide_legend(order = 1, override.aes = list(size = 3)),
         size = guide_legend(order = 2)) +
  labs(x = "Control participants producing the concept (%)", y = NULL) +
  theme_marte() + theme(legend.position = "right", legend.box = "vertical")

W <- 8; H <- 3.2
save_fig(p, "figure01", width = W, height = H)
save_fig_jmir(p, "figure01", width = W, height = H, dpi = 150)
