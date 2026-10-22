HERE <- local({
  a <- commandArgs(trailingOnly = FALSE)
  f <- sub("^--file=", "", a[grep("^--file=", a)])
  if (length(f)) return(dirname(normalizePath(f)))
  normalizePath(".")
})

# JMIR figure set (Oct 2026): figure01-03 are the three panels of the former Figure 1,
# figure04 the former Figure 2, figure05 the former Figure 3; figureS1 is the pipeline.
for (fig in c("figure01.R", "figure02.R", "figure03.R", "figure04.R", "figure05.R", "figureS1.R")) {
  cat("\n==", fig, "==\n")

  ok <- tryCatch({ sys.source(file.path(HERE, fig), envir = new.env(parent = globalenv())); TRUE },
                 error = function(e) { cat("  failed:", conditionMessage(e), "\n"); FALSE })
  if (!ok) cat("  (continuing; see the error above for the missing input)\n")
}
