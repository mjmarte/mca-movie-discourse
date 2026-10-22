# Figure 2: metric MDS projection of the embedding space per clip (formerly panel B of the
# three-panel Figure 1). JMIR round, Oct 2026: stand-alone figure, no panel letter, full clip
# titles, group carried by shape as well as colour (circle = control, triangle = aphasia).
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

md <- fread(file.path(TABLES, "projection_coords.csv"))[method == "Metric MDS"]
md[, `:=`(x = x - mean(x), y = y - mean(y)), by = clip]
md[, s := max(sqrt(x^2 + y^2)), by = clip][, `:=`(x = x / s, y = y / s)]
# projection_coords.csv keys clips by their short titles; relabel with the full titles.
md[, clip := factor(clip, levels = CLIP_SHORT[CLIPS], labels = CLIP_FULL[CLIPS])]

LV <- c(PARTICIPANT_LABELS[["HC"]], PARTICIPANT_LABELS[["PWA"]],
        "Control mean embedding", "Aphasia mean embedding",
        "Inventory concept", "Inventory centroid")
LV_FILL  <- setNames(c(HC_COL, PWA_COL, HC_COL, PWA_COL, CONCEPT, CENTROID), LV)
LV_SHAPE <- setNames(c(GROUP_SHAPES[["HC"]], GROUP_SHAPES[["PWA"]],
                       GROUP_SHAPES[["HC"]], GROUP_SHAPES[["PWA"]], 22, 23), LV)

ppl <- md[kind %in% c("HC", "PWA")]
ppl[, layer := factor(fifelse(kind == "HC", LV[1], LV[2]), levels = LV)]
gc  <- ppl[, .(x = mean(x), y = mean(y)), by = .(clip, kind)]
gc [, layer := factor(fifelse(kind == "HC", LV[3], LV[4]), levels = LV)]
con <- md[kind == "Concept" ][, layer := factor(LV[5], levels = LV)]
inv <- md[kind == "Centroid"][, layer := factor(LV[6], levels = LV)]

key <- list(shape  = unname(LV_SHAPE),
            size   = c(2.6, 2.6, 3.4, 3.4, 2.6, 3.1),
            colour = c(INK, INK, "white", "white", INK, "white"),
            stroke = c(0.3, 0.3, 0.75, 0.75, 0.28, 0.75), alpha = 1)

p <- ggplot() +
  stat_ellipse(data = ppl, aes(x, y, colour = layer, fill = layer), type = "norm",
               level = 0.95, geom = "polygon", alpha = 0.10, linewidth = 0.40,
               show.legend = FALSE) +
  geom_point(data = ppl, aes(x, y, fill = layer, shape = layer), colour = INK,
             stroke = 0.15, size = 1.15, alpha = 0.75) +
  geom_point(data = con, aes(x, y, fill = layer, shape = layer), colour = INK,
             stroke = 0.28, size = 1.6) +
  geom_point(data = inv, aes(x, y, fill = layer, shape = layer), colour = "white",
             stroke = 0.75, size = 3.1) +
  geom_point(data = gc,  aes(x, y, fill = layer, shape = layer), colour = "white",
             stroke = 0.75, size = 3.4) +
  scale_fill_manual(values = LV_FILL, breaks = LV, name = NULL, drop = FALSE) +
  scale_shape_manual(values = LV_SHAPE, breaks = LV, name = NULL, drop = FALSE) +
  scale_colour_manual(values = LV_FILL[1:2], guide = "none") +
  facet_wrap(~clip, nrow = 2) + coord_equal() +
  labs(x = "MDS dimension 1", y = "MDS dimension 2") +
  theme_marte() +
  theme(legend.position = "bottom", panel.grid.minor = element_blank(),
        axis.text = element_blank(), strip.text = element_text(face = "bold", size = 9),
        legend.key.spacing.x = unit(10, "pt")) +
  # fill and shape share breaks and labels, so ggplot2 merges them into one legend;
  # override.aes goes on one of them only.
  guides(fill  = guide_legend(ncol = 3, byrow = FALSE, override.aes = key),
         shape = guide_legend(ncol = 3, byrow = FALSE))

W <- 8; H <- 4.9
save_fig(p, "figure02", width = W, height = H)
save_fig_jmir(p, "figure02", width = W, height = H, dpi = 150)
