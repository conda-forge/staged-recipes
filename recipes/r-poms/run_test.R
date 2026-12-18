suppressPackageStartupMessages(library(POMS))
stopifnot(as.character(packageVersion("POMS")) == "1.0.1")
stopifnot(is.function(POMS::POMS_pipeline))

imports <- c("ape", "data.table", "MASS", "parallel", "phangorn",
             "phylolm", "utils", "XNomial")
stopifnot(all(vapply(imports, requireNamespace, logical(1), quietly=TRUE)))

results <- testthat::test_dir(
    "tests/testthat",
    package="POMS",
    load_package="installed",
    reporter="summary",
    stop_on_failure=TRUE
)
summary <- as.data.frame(results)
cat("POMS upstream tests passed:", nrow(summary), "test cases,",
    sum(summary$passed), "passing assertions.\n")
