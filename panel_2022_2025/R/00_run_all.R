script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
if (length(script_arg) > 0) {
  script_path <- normalizePath(sub("^--file=", "", script_arg[1]))
  script_dir <- dirname(script_path)
} else {
  script_dir <- normalizePath(getwd())
}

rscript <- file.path(R.home("bin"), "Rscript.exe")

run_script <- function(nombre) {
  cat("\n===", nombre, "===\n")
  status <- system2(rscript, args = shQuote(file.path(script_dir, nombre)),
                    stdout = "", stderr = "")
  if (!identical(status, 0L)) stop("Falló ", nombre)
}

run_script("01_construir_panel.R")
run_script("02_descriptivos_mapas.R")
cat("\nPipeline completado.\n")
