#!/usr/bin/env Rscript
# run_all.R -- run the public analysis pipeline in order.
#
# Requirements: R >= 4.4, catboost (>= 1.2.5), pROC.
# This is the pure-R pipeline. The separate five-minute dependency-free demo is
# ./quickstart/run_demo.sh and is not invoked here.
#
# Usage (from the repository root):
#   Rscript run_all.R
#   Rscript run_all.R --skip-figures
#
args <- commandArgs(trailingOnly = TRUE)
skip_figures <- "--skip-figures" %in% args

script_path <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE)[1])
REPO_ROOT <- if (!is.na(script_path)) {
  normalizePath(dirname(normalizePath(script_path)))
} else {
  normalizePath(".")
}
assign("REPO_ROOT", REPO_ROOT, envir = .GlobalEnv)
setwd(REPO_ROOT)

required_dirs <- c("01_qc", "02_features", "03_model", "04_thresholds", "05_figures")
missing_dirs <- required_dirs[!dir.exists(file.path(REPO_ROOT, required_dirs))]
if (length(missing_dirs) > 0) {
  stop(
    "run_all.R must be run from a full repository checkout. Missing: ",
    paste(missing_dirs, collapse = ", "),
    ". Run: cd /path/to/Catboost-model-for-AIH-prediction-from-DILI && Rscript run_all.R",
    call. = FALSE
  )
}

message("Repository root: ", REPO_ROOT)
message("R: ", R.version.string)

steps <- c(
  "01_qc/01_qc.R",
  "02_features/02_build_feature_table.R",
  "03_model/03_train_catboost.R"
)

steps <- c(steps, "03_model/03_apply_final_model.R", "04_thresholds/04_thresholds.R")
if (!skip_figures) steps <- c(steps, "05_figures/05_figures.R")

for (step in steps) {
  message("\n================================================================")
  message("Running ", step)
  message("================================================================")
  t0 <- Sys.time()
  source(file.path(REPO_ROOT, step), echo = FALSE)
  dt <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
  message(sprintf("Finished %s in %.1f s", step, dt))
}

message("\n================================================================")
message("Pipeline complete.")
message("Key outputs:")
for (f in c(
  "results/qc_report.csv",
  "results/baseline_by_split.csv",
  "results/performance_locked_model_R.csv",
  "results/thresholds.csv",
  "results/feature_importance_locked_model.csv"
)) {
  path <- file.path(REPO_ROOT, f)
  message(sprintf("  %-52s %s", f, if (file.exists(path)) "OK" else "missing"))
}
message("Figures: results/figures/")
