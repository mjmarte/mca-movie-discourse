# Figure 4: LASSO classification (formerly Figure 2). JMIR round, Oct 2026: panel B is a
# dot-and-whisker plot (JMIR does not permit simple bar graphs), the former panel D (% of
# folds selecting each feature) is dropped from the figure and goes to an appendix table,
# no person-centred abbreviations, non-possessive eponyms, group carried by shape as well
# as colour (circle = control, triangle = aphasia).
suppressPackageStartupMessages({
  library(data.table); library(tidyverse); library(patchwork); library(pROC); library(glmnet); library(jsonlite)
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
select <- dplyr::select
HCcol <- HC_COL; PWAcol <- PWA_COL; STABLE <- MC_COL
set.seed(SEED)

NAME <- FEATURE_LABELS

pred <- fread(file.path(TABLES,"lasso_predictions.csv"))
stab <- fread(file.path(TABLES,"lasso_coefficients_stability.csv"))[, lab := NAME[feature]]
perf <- fread(file.path(TABLES,"lasso_performance.csv"))

r  <- roc(pred$true, pred$pred_prob, quiet = TRUE)
ci_auc <- ci.auc(r, method = "bootstrap", boot.n = 2000, progress = "none")
sg  <- seq(0, 1, length.out = 201)
cse <- ci.se(r, specificities = sg, boot.n = 2000, progress = "none")
band <- data.frame(fpr = 1 - sg, lo = cse[,1], hi = cse[,3])
mci <- jsonlite::fromJSON(file.path(TABLES,"lasso_metric_cis.json"))

# CIs written as JMIR prints them in the text ("0.948 (95% CI 0.897-0.986)"); figures are not copyedited
lab <- sprintf(paste0("AUC %.3f (%.3f-%.3f)\nAccuracy %.3f (%.3f-%.3f)\n",
                      "Sensitivity %.3f (%.3f-%.3f)\nSpecificity %.3f (%.3f-%.3f)\n",
                      "Youden J %.2f (%.2f-%.2f)\nValues in parentheses: 95%% CI"),
               as.numeric(auc(r)), as.numeric(ci_auc)[1], as.numeric(ci_auc)[3],
               mci$accuracy[1], mci$accuracy[2], mci$accuracy[3],
               mci$sensitivity[1], mci$sensitivity[2], mci$sensitivity[3],
               mci$specificity[1], mci$specificity[2], mci$specificity[3],
               mci[["Youden's J"]][1], mci[["Youden's J"]][2], mci[["Youden's J"]][3])

jsonlite::write_json(list(auc=as.numeric(auc(r)), ci_lo=as.numeric(ci_auc)[1],
                          ci_hi=as.numeric(ci_auc)[3]),
                     file.path(TABLES,"lasso_auc_ci.json"), auto_unbox=TRUE, pretty=TRUE)
pA <- ggplot() +
  geom_abline(intercept=0, slope=1, linetype=2, colour="#BBBBBB", linewidth=0.35) +
  geom_ribbon(data=band, aes(fpr, ymin=lo, ymax=hi), fill=PWAcol, alpha=0.20) +
  geom_line(data=data.frame(fpr=1-r$specificities, tpr=r$sensitivities),
            aes(fpr,tpr), colour=PWAcol, linewidth=0.8) +
  annotate("label", x=0.97, y=0.03, hjust=1, vjust=0, label=lab, size=2.6,
           colour="#222222", fill="white", linewidth=0.25, lineheight=1.15) +
  coord_equal(xlim=c(0,1), ylim=c(0,1), expand=FALSE) +
  labs(title="A.", x="1 \u2212 specificity", y="Sensitivity") + theme_marte()

agg  <- fread(file.path(TABLES,"participant_level.csv"))
kept <- readLines(file.path(TABLES,"retained_features.txt")); kept <- kept[nzchar(kept)]
dat  <- agg %>% select(Participant, Group, all_of(kept)) %>% drop_na(all_of(kept))
X <- as.matrix(dat %>% select(all_of(kept))); y <- as.numeric(dat$Group=="PWA")
iP <- which(y==1); iH <- which(y==0); LAM <- LAMBDA_OPT
grid <- glmnet(X, y, family="binomial", alpha=1)$lambda
B <- 2000
bt <- matrix(NA_real_, B, length(kept), dimnames=list(NULL,kept))
for (b in 1:B) {
  idx <- c(sample(iP,length(iP),TRUE), sample(iH,length(iH),TRUE))
  bt[b,] <- as.matrix(coef(glmnet(X[idx,],y[idx],family="binomial",alpha=1,lambda=grid), s=LAM))[-1,1]
  if (b %% 500 == 0) cat(sprintf("  bootstrap %d/%d\n", b, B))
}
qs <- t(apply(bt,2,quantile,c(.025,.975),na.rm=TRUE))
se <- apply(bt,2,sd,na.rm=TRUE)
ci <- data.table(feature=kept, ci_lo=qs[,1], ci_hi=qs[,2], se=se,
                 pct_zero = apply(bt,2,function(v) 100*mean(v==0,na.rm=TRUE)),
                 pct_flip = sapply(kept,function(f){v<-bt[,f];v<-v[!is.na(v)&v!=0]
                   pt<-stab$coefficient[stab$feature==f]
                   if(!length(v)||pt==0) NA_real_ else 100*mean(sign(v)!=sign(pt))}))
cf <- merge(stab[coefficient!=0], ci, by="feature")[order(abs(coefficient))]
cf[, `:=`(lab = factor(lab, levels=lab), lo = coefficient - se, hi = coefficient + se)]
fwrite(cf, file.path(TABLES,"lasso_coef_bootstrap_ci.csv"))
cat(sprintf("max %% sign flip: %.2f | median SE %.2f vs median 95%% CI width %.2f\n",
    max(cf$pct_flip,na.rm=TRUE), median(cf$se), median(cf$ci_hi-cf$ci_lo)))

# Dot-and-whisker: point estimate, horizontal whisker = +/- 1 bootstrap SE, value printed
# to 2 decimals beyond the whisker end on the side away from zero.
DIR_LABELS <- c(HC = "Higher in control group", PWA = "Higher in aphasia group")
cf[, Direction := factor(ifelse(coefficient > 0, "PWA", "HC"), levels = c("HC", "PWA"))]
cf[, `:=`(txt = sub("-", "\u2212", sprintf("%.2f", coefficient), fixed = TRUE),
          tx  = ifelse(coefficient > 0, hi + 0.12, lo - 0.12),
          th  = ifelse(coefficient > 0, 0, 1))]
pB <- ggplot(cf, aes(coefficient, lab)) +
  geom_vline(xintercept=0, colour="#666666", linewidth=0.3) +
  geom_errorbar(aes(xmin=lo, xmax=hi), width=0, linewidth=0.45, colour=INK,
                orientation="y") +
  geom_point(aes(fill=Direction, shape=Direction), colour=INK, stroke=0.3, size=2.8) +
  geom_text(aes(x=tx, label=txt, hjust=th), size=2.7, colour="#222222", family="Helvetica") +
  scale_fill_manual(values=c(HC=HCcol, PWA=PWAcol), labels=DIR_LABELS, name=NULL, drop=FALSE) +
  scale_shape_manual(values=GROUP_SHAPES, labels=DIR_LABELS, name=NULL, drop=FALSE) +
  scale_x_continuous(expand=expansion(mult=c(0.22, 0.22)),
                     labels=function(x) sub("-", "\u2212", format(x), fixed = TRUE)) +
  guides(fill=guide_legend(nrow=2), shape=guide_legend(nrow=2)) +
  labs(title="B.", x="LASSO coefficient (log-odds)", y=NULL) +
  theme_marte() + theme(legend.position="bottom")

cm <- pred[, .N, by=.(true,pred_class)]
cm[, `:=`(True      = factor(CLASS_LABELS[ifelse(true==1,"PWA","HC")],       levels=CLASS_LABELS),
          Predicted = factor(CLASS_LABELS[ifelse(pred_class==1,"PWA","HC")], levels=CLASS_LABELS))]
cm[, Correct := ifelse(True == Predicted, "Correctly classified", "Misclassified")]
pC <- ggplot(cm, aes(Predicted, True, fill=Correct)) +
  geom_tile(colour="white", linewidth=1.2) +
  geom_text(aes(label=N, colour=Correct), size=4.6, fontface="bold", show.legend=FALSE) +
  scale_fill_manual(values=c(`Correctly classified`=STABLE, `Misclassified`="#E0E0E0"), name=NULL) +
  scale_colour_manual(values=c(`Correctly classified`="white", `Misclassified`="#1a1a1a")) +
  labs(title="C.", x="Predicted class", y="True class") +
  theme_marte() + theme(legend.position="bottom")

# A and C stacked on the left, B on the right; JMIR allows up to 1200 x 1200 px, so the
# height is spent on making the two square panels larger.
f <- ((pA / pC) | pB) + plot_layout(widths = c(1.05, 1))
W <- 8; H <- 7.0
save_fig(f, "figure04", width = W, height = H)
save_fig_jmir(f, "figure04", width = W, height = H, dpi = 150)
