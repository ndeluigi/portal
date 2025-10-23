# Check if required packages are installed
required_packages <- c("shiny", "DT", "ggplot2", "plotly")

missing_packages <- c()

for (pkg in required_packages) {
  if (!require(pkg, character.only = TRUE, quietly = TRUE)) {
    missing_packages <- c(missing_packages, pkg)
  }
}

if (length(missing_packages) > 0) {
  cat("Missing packages:", paste(missing_packages, collapse = ", "), "\n")
  cat("Please install them using:\n")
  cat("install.packages(c(", paste(paste0("'", missing_packages, "'"), collapse = ", "), "))\n")
} else {
  cat("All required packages are installed!\n")
  cat("You can now run the Shiny app with: shiny::runApp('app.R')\n")
}
