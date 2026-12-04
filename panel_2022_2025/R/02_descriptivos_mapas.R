suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(stringi)
  library(stringr)
  library(ggplot2)
  library(sf)
  library(scales)
  library(readr)
})

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
if (length(script_arg) > 0) {
  script_path <- normalizePath(sub("^--file=", "", script_arg[1]))
  panel_dir <- dirname(dirname(script_path))
} else {
  panel_dir <- normalizePath(getwd())
}
out_dir <- file.path(panel_dir, "output")
dir.create(file.path(out_dir, "mapas"), recursive = TRUE, showWarnings = FALSE)
dir.create(file.path(out_dir, "tablas"), recursive = TRUE, showWarnings = FALSE)

norm <- function(x) stri_trans_general(str_to_upper(str_squish(x)), "Latin-ASCII")

key_nombre <- c(
  "AZUAY" = "Azuay",
  "BOLIVAR" = "Bolívar",
  "CANAR" = "Cañar",
  "CARCHI" = "Carchi",
  "COTOPAXI" = "Cotopaxi",
  "CHIMBORAZO" = "Chimborazo",
  "EL ORO" = "El Oro",
  "ESMERALDAS" = "Esmeraldas",
  "GUAYAS" = "Guayas",
  "IMBABURA" = "Imbabura",
  "LOJA" = "Loja",
  "LOS RIOS" = "Los Ríos",
  "MANABI" = "Manabí",
  "MORONA SANTIAGO" = "Morona Santiago",
  "NAPO" = "Napo",
  "PASTAZA" = "Pastaza",
  "PICHINCHA" = "Pichincha",
  "TUNGURAHUA" = "Tungurahua",
  "ZAMORA CHINCHIPE" = "Zamora Chinchipe",
  "GALAPAGOS" = "Galápagos",
  "SUCUMBIOS" = "Sucumbíos",
  "ORELLANA" = "Orellana",
  "SANTO DOMINGO DE LOS TSACHILAS" = "Santo Domingo de los Tsáchilas",
  "SANTA ELENA" = "Santa Elena"
)

prov_objetivo <- setdiff(names(key_nombre), "GALAPAGOS")

map_prov_texto <- function(x) {
  k <- norm(x)
  k <- case_when(
    str_detect(k, "^STO\\.? DOMINGO|^SANTO DOMINGO") ~ "SANTO DOMINGO DE LOS TSACHILAS",
    TRUE ~ k
  )
  k[is.na(k) | !(k %in% prov_objetivo)] <- NA_character_
  k
}

panel <- readRDS(file.path(out_dir, "tablas", "panel_provincial_2022_2025.rds"))

vars_num <- c(
  "productividad_usd_ha",
  "riego_pct",
  "credito_agricola_usd_ha",
  "pobreza_rural",
  "escolaridad_rural",
  "poblacion_rural",
  "densidad_vial_km_100km2"
)

etiquetas <- c(
  "productividad_usd_ha" = "Productividad agrícola (USD/ha)",
  "riego_pct" = "Superficie regada (%)",
  "credito_agricola_usd_ha" = "Crédito agrícola (USD/ha)",
  "pobreza_rural" = "Pobreza rural (%)",
  "escolaridad_rural" = "Escolaridad rural (años)",
  "poblacion_rural" = "Población rural",
  "densidad_vial_km_100km2" = "Densidad vial (km/100 km²)"
)

desc_long <- bind_rows(lapply(vars_num, function(v) {
  x <- panel[[v]]
  tibble(
    variable = v,
    etiqueta = etiquetas[[v]],
    n = sum(!is.na(x)),
    media = mean(x, na.rm = TRUE),
    desv_est = sd(x, na.rm = TRUE),
    minimo = min(x, na.rm = TRUE),
    p25 = quantile(x, 0.25, na.rm = TRUE),
    mediana = median(x, na.rm = TRUE),
    p75 = quantile(x, 0.75, na.rm = TRUE),
    maximo = max(x, na.rm = TRUE)
  )
}))
readr::write_csv(desc_long, file.path(out_dir, "tablas", "descriptivos_panel.csv"))

desc_anio <- bind_rows(lapply(vars_num, function(v) {
  panel %>%
    group_by(anio) %>%
    summarise(
      variable = v,
      etiqueta = etiquetas[[v]],
      n = sum(!is.na(.data[[v]])),
      media = mean(.data[[v]], na.rm = TRUE),
      desv_est = sd(.data[[v]], na.rm = TRUE),
      minimo = min(.data[[v]], na.rm = TRUE),
      mediana = median(.data[[v]], na.rm = TRUE),
      maximo = max(.data[[v]], na.rm = TRUE),
      .groups = "drop"
    ) %>%
    select(variable, etiqueta, anio, n, media, desv_est, minimo, mediana, maximo)
}))
readr::write_csv(desc_anio, file.path(out_dir, "tablas", "descriptivos_por_anio.csv"))

cor_panel <- cor(panel[vars_num], use = "pairwise.complete.obs", method = "pearson")
cor_df <- data.frame(variable = rownames(cor_panel), cor_panel, check.names = FALSE)
readr::write_csv(cor_df, file.path(out_dir, "tablas", "correlaciones_panel.csv"))

resumen_nacional <- panel %>%
  group_by(anio) %>%
  summarise(
    valor_agricola_usd = sum(valor_agricola_usd, na.rm = TRUE),
    area_cosechada_valorada_ha = sum(area_cosechada_valorada_ha, na.rm = TRUE),
    area_cosechada_total_ha = sum(area_cosechada_total_ha, na.rm = TRUE),
    produccion_valorada_t = sum(produccion_valorada_t, na.rm = TRUE),
    produccion_total_t = sum(produccion_total_t, na.rm = TRUE),
    riego_ha = sum(riego_ha, na.rm = TRUE),
    area_plantada_total_ha = sum(area_plantada_total_ha, na.rm = TRUE),
    credito_agricola_usd = sum(credito_agricola_usd, na.rm = TRUE),
    poblacion_rural = sum(poblacion_rural, na.rm = TRUE),
    km_vial = sum(km_vial, na.rm = TRUE),
    area_km2 = sum(area_km2, na.rm = TRUE),
    .groups = "drop"
  ) %>%
  mutate(
    productividad_usd_ha = valor_agricola_usd / area_cosechada_valorada_ha,
    cobertura_area_pct = 100 * area_cosechada_valorada_ha / area_cosechada_total_ha,
    cobertura_produccion_pct = 100 * produccion_valorada_t / produccion_total_t,
    riego_pct = 100 * riego_ha / area_plantada_total_ha,
    densidad_vial_km_100km2 = 100 * km_vial / area_km2
  )
readr::write_csv(resumen_nacional,
                 file.path(out_dir, "tablas", "resumen_nacional_2022_2025.csv"))

serie <- panel %>%
  group_by(anio) %>%
  summarise(across(all_of(vars_num), \(x) mean(x, na.rm = TRUE)), .groups = "drop") %>%
  pivot_longer(-anio, names_to = "variable", values_to = "valor") %>%
  mutate(etiqueta = unname(etiquetas[variable]))

g_serie <- ggplot(serie, aes(x = anio, y = valor)) +
  geom_line(color = "#1f6f8b", linewidth = 0.9) +
  geom_point(color = "#1f6f8b", size = 1.6) +
  facet_wrap(~ etiqueta, scales = "free_y", ncol = 3) +
  scale_x_continuous(breaks = 2022:2025) +
  labs(x = NULL, y = NULL, title = "Promedios provinciales, 2022–2025") +
  theme_minimal(base_size = 10) +
  theme(panel.grid.minor = element_blank(),
        strip.text = element_text(face = "bold", size = 9),
        plot.title = element_text(face = "bold"))
ggsave(file.path(out_dir, "mapas", "evolucion_promedios_2022_2025.png"),
       g_serie, width = 10, height = 7, dpi = 300)

url_geo <- paste0(
  "https://services7.arcgis.com/iFGeGXTAJXnjq0YN/ArcGIS/rest/services/",
  "Cantones_del_Ecuador/FeatureServer/0/query?where=1%3D1",
  "&outFields=DPA_DESPRO&returnGeometry=true&outSR=4326&f=geojson"
)
sf_use_s2(FALSE)
geo <- st_read(url_geo, quiet = TRUE)
geo$provincia_key <- map_prov_texto(geo$DPA_DESPRO)
geo <- geo %>%
  filter(!is.na(provincia_key)) %>%
  st_make_valid() %>%
  st_transform(6933) %>%
  group_by(provincia_key) %>%
  summarise(geometry = st_union(geometry), .groups = "drop") %>%
  st_simplify(dTolerance = 500, preserveTopology = TRUE) %>%
  st_transform(4326) %>%
  mutate(provincia = unname(key_nombre[provincia_key]))

st_write(geo, file.path(out_dir, "mapas", "provincias_continentales.geojson"),
         delete_dsn = TRUE, quiet = TRUE)

geo_2025 <- geo %>% left_join(panel %>% filter(anio == 2025), by = "provincia_key")

paleta <- c("#f7fbff", "#c6dbef", "#6baed6", "#2171b5", "#08306b")

map_var <- function(datos, var, titulo, subtitulo, trans = "identity", log = FALSE) {
  p <- ggplot(datos) +
    geom_sf(aes(fill = .data[[var]]), color = "white", linewidth = 0.25) +
    coord_sf(xlim = c(-81.6, -75.0), ylim = c(-5.3, 1.8), expand = FALSE) +
    labs(title = titulo, subtitle = subtitulo, fill = NULL) +
    theme_void(base_size = 11) +
    theme(legend.position = "right",
          legend.key.height = unit(1.1, "cm"),
          legend.key.width = unit(0.35, "cm"),
          plot.title = element_text(face = "bold", size = 12),
          plot.subtitle = element_text(color = "grey35", size = 9),
          plot.margin = margin(8, 8, 8, 8))
  if (log) {
    p <- p + scale_fill_gradientn(
      colors = paleta, trans = "log10",
      labels = function(x) format(x, big.mark = ",", scientific = FALSE, digits = 4)
    )
  } else {
    p <- p + scale_fill_gradientn(
      colors = paleta,
      labels = function(x) format(x, big.mark = ",", scientific = FALSE, digits = 4)
    )
  }
  p
}

mapas_2025 <- list(
  productividad_usd_ha = list(titulo = etiquetas[["productividad_usd_ha"]], log = TRUE),
  riego_pct = list(titulo = etiquetas[["riego_pct"]], log = FALSE),
  credito_agricola_usd_ha = list(titulo = etiquetas[["credito_agricola_usd_ha"]], log = TRUE),
  pobreza_rural = list(titulo = etiquetas[["pobreza_rural"]], log = FALSE),
  escolaridad_rural = list(titulo = etiquetas[["escolaridad_rural"]], log = FALSE),
  poblacion_rural = list(titulo = etiquetas[["poblacion_rural"]], log = TRUE),
  densidad_vial_km_100km2 = list(titulo = etiquetas[["densidad_vial_km_100km2"]], log = FALSE)
)

for (v in names(mapas_2025)) {
  p <- map_var(geo_2025, v, mapas_2025[[v]]$titulo, "2025",
               log = mapas_2025[[v]]$log)
  ggsave(file.path(out_dir, "mapas", paste0("mapa_", v, "_2025.png")),
         p, width = 7, height = 6, dpi = 300)
}

geo_prom <- geo %>%
  left_join(
    panel %>%
      group_by(provincia_key) %>%
      summarise(across(all_of(vars_num), \(x) mean(x, na.rm = TRUE)), .groups = "drop"),
    by = "provincia_key"
  )

for (v in vars_num) {
  p <- map_var(geo_prom, v, etiquetas[[v]], "Promedio 2022–2025",
               log = v %in% c("productividad_usd_ha", "credito_agricola_usd_ha",
                              "poblacion_rural"))
  ggsave(file.path(out_dir, "mapas", paste0("mapa_", v, "_promedio.png")),
         p, width = 7, height = 6, dpi = 300)
}

cat("Descriptivos y mapas generados en", file.path(out_dir, "mapas"), "\n")
