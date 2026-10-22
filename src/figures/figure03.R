# Figure 3: cosine distance of each participant's narration to the inventory centroid, by
# clip and group (formerly panel C of the three-panel Figure 1). JMIR round, Oct 2026:
# stand-alone figure, no panel letter, full clip titles, group carried by shape as well as
# colour (circle = control, triangle = aphasia).
suppressPackageStartupMessages({
  library(data.table); library(ggplot2); library(gghalves)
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

EMB <- data_root()
ue  <- fread(file.path(EMB, "utterance_embeddings.csv"))
ce  <- fread(file.path(TABLES, "concept_embeddings.csv"))
# Participant -> Group map. The original build read it from `features.csv` in MCA_DATA; that
# file is no longer in the data folder, so the map comes from results/tables/participant_level.csv,
# which has the same Participant and Group columns for the 105 analytic participants
# (51 control, 54 aphasia). utterance_embeddings.csv also lists 17 participants outside the
# analytic sample; restricting to the map drops them, as the original did.
ana <- fread(file.path(TABLES, "participant_level.csv"))[, .(Participant, Group)]
hc  <- unique(ana[Group == "HC"]$Participant); pw <- unique(ana[Group == "PWA"]$Participant)
ec  <- grep("^emb_", names(ue), value = TRUE); unit <- function(v) v / sqrt(sum(v^2))
dd  <- rbindlist(lapply(CLIPS, function(cl) {
  V <- as.matrix(ce[clip == cl, ..ec]); M <- unit(colMeans(V))
  S <- ue[clip == cl & participant_id %in% c(hc, pw)]
  U <- as.matrix(S[, ..ec]); U <- U / sqrt(rowSums(U^2))
  P <- data.table(pid = S$participant_id, du = as.numeric(1 - U %*% M))[, .(d = mean(du)), by = pid]
  data.table(clip = cl, Group = ifelse(P$pid %in% hc, "HC", "PWA"), d = P$d)
}))
cat(sprintf("participant-by-clip narrations in the distance figure: control %d, aphasia %d\n",
            dd[Group == "HC", .N], dd[Group == "PWA", .N]))
dd[, clip := factor(clip, levels = CLIPS, labels = CLIP_FULL[CLIPS])]
dd[, xnum := as.integer(clip)][, grp := interaction(clip, Group, drop = TRUE)]
dd[, xpt  := xnum + ifelse(Group == "HC", -0.34, 0.06) + runif(.N, -0.045, 0.045)]
dd[, xbox := xnum + ifelse(Group == "HC", -0.24, 0.16)]
dd[, xvio := xnum + ifelse(Group == "HC", -0.19, 0.21)]

p <- ggplot(dd, aes(xnum, d)) +
  gghalves::geom_half_violin(aes(x = xvio, group = grp, fill = Group), side = "r",
                             colour = INK, linewidth = 0.28, alpha = 0.45, width = 0.30,
                             show.legend = FALSE) +
  geom_boxplot(aes(x = xbox, group = grp), width = 0.085, outlier.shape = NA, alpha = 0.9,
               fill = "white", linewidth = 0.28) +
  geom_point(aes(x = xpt, fill = Group, shape = Group), colour = INK, stroke = 0.2,
             size = 1.25, alpha = 0.8) +
  scale_fill_manual(values = c(HC = HC_COL, PWA = PWA_COL), labels = PARTICIPANT_LABELS,
                    name = NULL) +
  scale_shape_manual(values = GROUP_SHAPES, labels = PARTICIPANT_LABELS, name = NULL) +
  scale_x_continuous(breaks = seq_along(levels(dd$clip)),
                     labels = vapply(levels(dd$clip), function(s)
                       paste(strwrap(s, width = 12), collapse = "\n"), character(1))) +
  labs(x = NULL, y = "Cosine distance to inventory centroid") +
  theme_marte() + theme(legend.position = "bottom") +
  guides(fill  = guide_legend(override.aes = list(size = 2.6, alpha = 1, stroke = 0.3)),
         shape = guide_legend())   # merges with the fill legend (same breaks and labels)

W <- 8; H <- 3.9
save_fig(p, "figure03", width = W, height = H)
save_fig_jmir(p, "figure03", width = W, height = H, dpi = 150)
