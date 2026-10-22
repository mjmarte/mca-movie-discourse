.config_dir <- local({
  for (i in rev(seq_len(sys.nframe()))) {
    of <- sys.frame(i)$ofile
    if (!is.null(of)) return(dirname(normalizePath(of)))
  }
  normalizePath(".")
})

REPO   <- normalizePath(file.path(.config_dir, ".."), mustWork = FALSE)
TABLES <- file.path(REPO, "results", "tables")

FIGURES <- file.path(REPO, "manuscript", "figures")

data_root <- function() {
  root <- Sys.getenv("MCA_DATA", unset = "")
  if (!nzchar(root)) {
    stop("MCA_DATA is not set. This step reads the restricted study data, which is not ",
         "distributed with this repository. See README.md.", call. = FALSE)
  }
  if (!dir.exists(root)) stop("MCA_DATA points at ", root, ", which is not a directory.", call. = FALSE)
  normalizePath(root)
}

CLIPS <- c("CMIYC", "PC", "PT", "MOON", "AKB", "MIR", "GWH", "NCOM")

CLIP_SHORT <- c(AKB = "Akeelah", CMIYC = "Catch Me", GWH = "Good Will", MIR = "Miracle",
                MOON = "Moonlight", NCOM = "No Country", PT = "Parent Trap",
                PC = "Partly Cloudy")

# Full clip titles, used on figure axes and strips (JMIR round, Oct 2026); the short forms
# remain the keys of results/tables/projection_coords.csv.
CLIP_FULL <- c(AKB = "Akeelah and the Bee", CMIYC = "Catch Me If You Can",
               GWH = "Good Will Hunting", MIR = "Miracle", MOON = "Moonlight",
               NCOM = "No Country for Old Men", PT = "The Parent Trap",
               PC = "Partly Cloudy")

# Group wording for figures. JMIR does not allow person-centred abbreviations (HC, PWA)
# anywhere in an image; the data keep "HC"/"PWA" as internal codes only.
GROUP_LABELS       <- c(HC = "Control group",       PWA = "Aphasia group")
PARTICIPANT_LABELS <- c(HC = "Control participant", PWA = "Participant with aphasia")
CLASS_LABELS       <- c(HC = "Control",             PWA = "Aphasia")

FEATURE_LABELS <- c(
  mc_coverage_percentage       = "MC completeness",
  mc_avg_distance_to_centroid  = "MC distance to centroid",
  mc_semantic_coherence        = "MC semantic coherence",
  sentiment_rating             = "Sentiment rating",
  disfluencies_per_100_words   = "Disfluency rate",
  total_filled_pauses          = "Nonverbal utterances count",
  word_count                   = "Word count",
  mlu_morphemes                = "MLU morphemes",
  honore_statistic             = "Honoré statistic",   # non-possessive eponym (JMIR)
  frequency_range              = "Frequency range",
  high_freq_word_ratio         = "High-frequency word ratio",
  mean_log_frequency           = "Mean log frequency",
  mean_content_word_frequency  = "Mean content word frequency",
  content_word_ratio           = "Content word ratio",
  clauses_per_sentence         = "Clauses per sentence",
  noun_ratio                   = "Noun ratio",
  adv_ratio                    = "Adverb ratio",
  adj_ratio                    = "Adjective ratio",
  verb_ratio                   = "Verb ratio"
)

CORR_THRESHOLD <- 0.60

LAMBDA_OPT <- 0.00904

SEED <- 42
