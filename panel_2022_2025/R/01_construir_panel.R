suppressPackageStartupMessages({
  library(dplyr)
  library(tidyr)
  library(stringi)
  library(stringr)
  library(haven)
  library(readxl)
  library(jsonlite)
  library(readr)
})

script_arg <- grep("^--file=", commandArgs(FALSE), value = TRUE)
if (length(script_arg) > 0) {
  script_path <- normalizePath(sub("^--file=", "", script_arg[1]))
  panel_dir <- dirname(dirname(script_path))
} else {
  panel_dir <- normalizePath(getwd())
}
data_dir_default <- normalizePath(file.path(panel_dir, "..", "..", "BASES CRUDAS_PRODUCT"),
                                  mustWork = FALSE)
data_dir <- Sys.getenv("BASES_CRUDAS_DIR", unset = data_dir_default)
if (!dir.exists(data_dir)) stop("No existe BASES CRUDAS_PRODUCT: ", data_dir)
data_dir <- normalizePath(data_dir)
out_dir <- file.path(panel_dir, "output")
dir.create(file.path(out_dir, "tablas"), recursive = TRUE, showWarnings = FALSE)
dir.create(file.path(out_dir, "validacion"), recursive = TRUE, showWarnings = FALSE)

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

cod_key <- c(
  "1" = "AZUAY", "2" = "BOLIVAR", "3" = "CANAR", "4" = "CARCHI",
  "5" = "COTOPAXI", "6" = "CHIMBORAZO", "7" = "EL ORO", "8" = "ESMERALDAS",
  "9" = "GUAYAS", "10" = "IMBABURA", "11" = "LOJA", "12" = "LOS RIOS",
  "13" = "MANABI", "14" = "MORONA SANTIAGO", "15" = "NAPO", "16" = "PASTAZA",
  "17" = "PICHINCHA", "18" = "TUNGURAHUA", "19" = "ZAMORA CHINCHIPE",
  "20" = "GALAPAGOS", "21" = "SUCUMBIOS", "22" = "ORELLANA",
  "23" = "SANTO DOMINGO DE LOS TSACHILAS", "24" = "SANTA ELENA"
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

map_prov_espac <- function(x) {
  if (is.numeric(x)) {
    unname(cod_key[as.character(as.integer(x))])
  } else {
    map_prov_texto(x)
  }
}

anios <- 2022:2025

cod_ct <- c(
  "507" = "ARROZ (EN CÁSCARA)",
  "509" = "ARVEJA SECA (GRANO SECO)",
  "511" = "ARVEJA TIERNA (VAINA)",
  "516" = "BROCOLI",
  "519" = "CEBADA",
  "520" = "CEBOLLA BLANCA",
  "530" = "FREJOL SECO (GRANO SECO)",
  "532" = "FREJOL TIERNO (VAINA)",
  "537" = "HABA SECA (GRANO SECO)",
  "539" = "HABA TIERNA (VAINA)",
  "547" = "MAIZ DURO CHOCLO (CHOCLO)",
  "548" = "MAIZ DURO SECO (GRANO SECO)",
  "550" = "MAIZ SUAVE CHOCLO (CHOCLO)",
  "551" = "MAIZ SUAVE SECO (GRANO SECO)",
  "554" = "MANI",
  "561" = "PAPA",
  "567" = "QUINUA",
  "573" = "SOYA",
  "575" = "TABACO",
  "576" = "TOMATE RIÑON",
  "577" = "TRIGO",
  "579" = "YUCA",
  "599" = "OTROS TRANSITORIOS"
)

cod_cp <- c(
  "402" = "AGUACATE (FRUTA FRESCA)",
  "407" = "BANANO DE EXPORTACIÓN (FRUTA FRESCA)",
  "411" = "CACAO (ALMENDRA SECA)",
  "416" = "CAFÉ (GRANO ORO)",
  "419" = "CAÑA DE AZÚCAR / AZÚCAR (TALLO FRESCO)",
  "420" = "CAÑA DE AZÚCAR / OTROS USOS (TALLO FRESCO)",
  "440" = "LIMÓN (FRUTA FRESCA)",
  "444" = "MANGO (FRUTA FRESCA)",
  "446" = "MARACUYÁ (FRUTA FRESCA)",
  "450" = "NARANJA (FRUTA FRESCA)",
  "453" = "ORITO (FRUTA FRESCA)",
  "456" = "PALMA AFRICANA (FRUTA FRESCA)",
  "457" = "PALMITO (TALLO FRESCO)",
  "464" = "PIÑA (FRUTA FRESCA)",
  "466" = "PLÁTANO (FRUTA FRESCA)",
  "472" = "TOMATE DE ÁRBOL (FRUTA FRESCA)",
  "499" = "OTROS PERMANENTES"
)

map_ct <- c(
  "ARROZ (EN CÁSCARA)" = "Arroz Cáscara",
  "ARVEJA SECA (GRANO SECO)" = NA_character_,
  "ARVEJA TIERNA (VAINA)" = "Arveja Tierna",
  "BROCOLI" = "Brócoli",
  "CEBADA" = "Cebada",
  "CEBOLLA BLANCA" = "Cebolla En Rama",
  "FREJOL SECO (GRANO SECO)" = "Fréjol Seco",
  "FREJOL TIERNO (VAINA)" = "Fréjol Tierno",
  "HABA SECA (GRANO SECO)" = NA_character_,
  "HABA TIERNA (VAINA)" = "Haba Tierna",
  "MAIZ DURO CHOCLO (CHOCLO)" = NA_character_,
  "MAIZ DURO SECO (GRANO SECO)" = "Maíz Duro Seco",
  "MAIZ SUAVE CHOCLO (CHOCLO)" = "Maíz Suave Choclo",
  "MAIZ SUAVE SECO (GRANO SECO)" = "Maíz Suave Seco",
  "MANI" = "Maní Pelado",
  "PAPA" = "Papa",
  "QUINUA" = "Quinua",
  "SOYA" = "Soya",
  "TABACO" = NA_character_,
  "TOMATE RIÑON" = "Tomate Riñón",
  "TRIGO" = "Trigo",
  "YUCA" = "Yuca",
  "OTROS TRANSITORIOS" = NA_character_
)

map_cp <- c(
  "AGUACATE (FRUTA FRESCA)" = "Aguacate",
  "BANANO (FRUTA FRESCA)" = "Banano",
  "BANANO DE EXPORTACIÓN (FRUTA FRESCA)" = "Banano",
  "CACAO (ALMENDRA SECA)" = "Cacao Almendra Seca",
  "CAFÉ (GRANO ORO)" = "Café Grano Oro",
  "CAÑA DE AZÚCAR / AZÚCAR (TALLO FRESCO)" = "Caña Azúcar",
  "CAÑA DE AZÚCAR / OTROS USOS (TALLO FRESCO)" = "Caña Otros Usos",
  "LIMÓN (FRUTA FRESCA)" = "Limón",
  "MANGO (FRUTA FRESCA)" = NA_character_,
  "MARACUYÁ (FRUTA FRESCA)" = "Maracuyá",
  "NARANJA (FRUTA FRESCA)" = "Naranja",
  "ORITO (FRUTA FRESCA)" = NA_character_,
  "PALMA AFRICANA (FRUTA FRESCA)" = "Palma De Aceite",
  "PALMITO (TALLO FRESCO)" = "Palmito",
  "PIÑA (FRUTA FRESCA)" = "Piña",
  "PLÁTANO (FRUTA FRESCA)" = "Plátano",
  "TOMATE DE ÁRBOL (FRUTA FRESCA)" = "Tomate de Árbol",
  "OTROS PERMANENTES" = NA_character_
)

map_ct_n <- setNames(map_ct, norm(names(map_ct)))
map_cp_n <- setNames(map_cp, norm(names(map_cp)))

pat_grupo <- c(
  "Arroz Cáscara" = "^Arroz Cáscara",
  "Arveja Tierna" = "^Arveja Tierna",
  "Brócoli" = "^Brócoli",
  "Cebada" = "^Cebada",
  "Cebolla En Rama" = "^Cebolla En Rama",
  "Fréjol Seco" = "^Fréjol Seco",
  "Fréjol Tierno" = "^Fréjol Tierno",
  "Haba Tierna" = "^Haba Tierna",
  "Maíz Duro Seco" = "^Maíz Duro Seco",
  "Maíz Suave Choclo" = "^Maíz Suave Choclo",
  "Maíz Suave Seco" = "^Maíz Suave Seco",
  "Maní Pelado" = "^Maní Pelado",
  "Papa" = "^Papa",
  "Quinua" = "^Quinua",
  "Soya" = "^Soya",
  "Tomate Riñón" = "^Tomate Riñón",
  "Trigo" = "^Trigo",
  "Yuca" = "^Yuca",
  "Aguacate" = "^Aguacate",
  "Banano" = "^Banano",
  "Cacao Almendra Seca" = "^Cacao .* Almendra Seca",
  "Café Grano Oro" = "^Café .* Grano Oro",
  "Caña Azúcar" = "^Caña De Azúcar para Azúcar",
  "Caña Otros Usos" = "^Caña De Azúcar Otros Usos",
  "Limón" = "^Limón",
  "Maracuyá" = "^Maracuyá",
  "Naranja" = "^Naranja",
  "Palma De Aceite" = "^Palma De Aceite",
  "Palmito" = "^Palmito",
  "Piña" = "^Piña",
  "Plátano" = "^Plátano",
  "Tomate de Árbol" = "^Tomate de Árbol"
)
pat_grupo_n <- setNames(norm(pat_grupo), names(pat_grupo))

asignar_grupo <- function(x) {
  xn <- norm(x)
  out <- rep(NA_character_, length(xn))
  for (g in names(pat_grupo_n)) {
    hit <- str_detect(xn, regex(pat_grupo_n[[g]], ignore_case = TRUE))
    out[is.na(out) & hit] <- g
  }
  out
}

leer_espac_anio <- function(anio) {
  z <- list.files(file.path(data_dir, "ESPAC"), pattern = paste0(anio, "\\.zip$"),
                  full.names = TRUE)
  if (length(z) != 1) stop("No se encontró un único ZIP ESPAC para ", anio)
  td <- tempfile()
  dir.create(td)
  nm <- utils::unzip(z, list = TRUE)[["Name"]]
  inner <- nm[grepl("BD_", nm) & grepl("\\.zip$", nm)]
  unzip(z, files = inner, exdir = td)
  files <- utils::unzip(file.path(td, inner), list = TRUE)[["Name"]]
  target <- files[grepl("(ctnac|cpnac|sunac).*\\.csv$", files)]
  unzip(file.path(td, inner), files = target, exdir = td)
  rd <- function(tipo) {
    p <- file.path(td, target[grepl(tipo, target)])
    read.csv(p, sep = ";", fileEncoding = "UTF-8", check.names = FALSE,
             dec = ",", na.strings = c("", "NA"), stringsAsFactors = FALSE)
  }
  list(ct = rd("ctnac"), cp = rd("cpnac"), su = rd("sunac"))
}

preparar_ct <- function(d, anio) {
  d %>%
    filter(!is.na(ct_nclavr), str_squish(as.character(ct_nclavr)) != "") %>%
    mutate(
      anio = anio,
      provincia_key = map_prov_espac(ual_prov),
      cultivo = if (is.numeric(ct_nclavr)) {
        unname(cod_ct[as.character(as.integer(ct_nclavr))])
      } else {
        str_squish(as.character(ct_nclavr))
      },
      grupo_precio = unname(map_ct_n[norm(cultivo)]),
      area_plantada_ha = ct_k510ha * fact_exp_fin,
      area_cosechada_ha = ct_k511ha * fact_exp_fin,
      produccion_t = ct_prod * fact_exp_fin,
      riego_ha = if_else(norm(ct_riego) == "NO", 0,
                         coalesce(ct_superf_regada_ha, 0) * fact_exp_fin),
      tipo = "transitorio"
    ) %>%
    filter(fact_exp_fin > 0, !is.na(provincia_key)) %>%
    select(anio, provincia_key, cultivo, grupo_precio, tipo, area_plantada_ha,
           area_cosechada_ha, produccion_t, riego_ha)
}

preparar_cp <- function(d, anio) {
  d %>%
    filter(!is.na(cp_nclavr), str_squish(as.character(cp_nclavr)) != "") %>%
    mutate(
      anio = anio,
      provincia_key = map_prov_espac(ual_prov),
      cultivo = if (is.numeric(cp_nclavr)) {
        unname(cod_cp[as.character(as.integer(cp_nclavr))])
      } else {
        str_squish(as.character(cp_nclavr))
      },
      grupo_precio = unname(map_cp_n[norm(cultivo)]),
      area_plantada_ha = cp_k409ha * fact_exp_fin,
      area_cosechada_ha = cp_k411ha * fact_exp_fin,
      produccion_t = cp_prod * fact_exp_fin,
      riego_ha = if_else(norm(cp_riego) == "NO", 0,
                         coalesce(cp_superf_regada_ha, 0) * fact_exp_fin),
      tipo = "permanente"
    ) %>%
    filter(fact_exp_fin > 0, !is.na(provincia_key)) %>%
    select(anio, provincia_key, cultivo, grupo_precio, tipo, area_plantada_ha,
           area_cosechada_ha, produccion_t, riego_ha)
}

preparar_sunac <- function(d, anio) {
  d %>%
    mutate(
      anio = anio,
      provincia_key = map_prov_espac(ual_prov),
      sup_agricola_ha = (coalesce(us_k301ha, 0) + coalesce(us_k302ha, 0)) * fact_exp_fin,
      sup_agricola_amp_ha = (coalesce(us_k301ha, 0) + coalesce(us_k302ha, 0) +
                               coalesce(us_k303ha, 0) + coalesce(us_k304ha, 0)) * fact_exp_fin
    ) %>%
    filter(fact_exp_fin > 0, !is.na(provincia_key)) %>%
    group_by(anio, provincia_key) %>%
    summarise(sup_agricola_sunac_ha = sum(sup_agricola_ha, na.rm = TRUE),
              sup_agricola_amp_sunac_ha = sum(sup_agricola_amp_ha, na.rm = TRUE),
              .groups = "drop")
}

espac <- lapply(anios, function(a) {
  d <- leer_espac_anio(a)
  list(ct = preparar_ct(d$ct, a), cp = preparar_cp(d$cp, a), su = preparar_sunac(d$su, a))
})

base_cultivos <- bind_rows(
  bind_rows(lapply(espac, `[[`, "ct")),
  bind_rows(lapply(espac, `[[`, "cp"))
)
sunac <- bind_rows(lapply(espac, `[[`, "su"))

precios_raw <- read.csv(
  file.path(data_dir, "PRECIO DEL PRODUCTOR", "precios_productor_2022_2025.csv"),
  fileEncoding = "UTF-8", check.names = FALSE, stringsAsFactors = FALSE
)
names(precios_raw) <- c("anio", "mes", "provincia", "producto", "presentacion",
                        "equivalencia", "unidad", "precio_usd", "precio_kg")
precios <- precios_raw %>%
  transmute(
    anio = as.integer(anio),
    provincia_key = map_prov_texto(provincia),
    producto = str_squish(producto),
    grupo_precio = asignar_grupo(producto),
    precio_kg = suppressWarnings(as.numeric(precio_kg))
  ) %>%
  filter(anio %in% anios, !is.na(provincia_key), !is.na(grupo_precio),
         is.finite(precio_kg), precio_kg > 0)

precio_prov_anio <- precios %>%
  group_by(provincia_key, anio, grupo_precio) %>%
  summarise(p_prov = mean(precio_kg, na.rm = TRUE), .groups = "drop")
precio_nac_anio <- precios %>%
  group_by(anio, grupo_precio) %>%
  summarise(p_nac = mean(precio_kg, na.rm = TRUE), .groups = "drop")

grupos <- sort(unique(na.omit(c(map_ct, map_cp))))
lookup_base <- expand.grid(
  provincia_key = prov_objetivo,
  anio = anios,
  grupo_precio = grupos,
  stringsAsFactors = FALSE
)

precio_lookup <- bind_rows(lapply(seq_len(nrow(lookup_base)), function(i) {
  pk <- lookup_base$provincia_key[i]
  aa <- lookup_base$anio[i]
  gg <- lookup_base$grupo_precio[i]
  sp <- precio_prov_anio %>% filter(provincia_key == pk, grupo_precio == gg)
  sn <- precio_nac_anio %>% filter(grupo_precio == gg)
  p <- sp$p_prov[sp$anio == aa]
  fuente <- "provincial"
  if (length(p) == 0 || is.na(p)) {
    p <- sn$p_nac[sn$anio == aa]
    fuente <- "nacional"
  }
  if (length(p) == 0 || is.na(p)) {
    if (nrow(sp) > 0) {
      p <- sp$p_prov[which.min(abs(sp$anio - aa))]
      fuente <- "provincial_temporal"
    }
  }
  if (length(p) == 0 || is.na(p)) {
    if (nrow(sn) > 0) {
      p <- sn$p_nac[which.min(abs(sn$anio - aa))]
      fuente <- "nacional_temporal"
    }
  }
  if (length(p) == 0 || is.na(p)) {
    p <- NA_real_
    fuente <- "sin_precio"
  }
  data.frame(provincia_key = pk, anio = aa, grupo_precio = gg,
             precio_kg = as.numeric(p)[1], fuente_precio = fuente,
             stringsAsFactors = FALSE)
}))

base_precios <- base_cultivos %>%
  left_join(precio_lookup, by = c("provincia_key", "anio", "grupo_precio")) %>%
  mutate(
    fuente_precio = coalesce(fuente_precio, "sin_precio"),
    valorado = !is.na(precio_kg),
    valor_usd = produccion_t * precio_kg * 1000
  )

panel_productividad <- base_precios %>%
  group_by(provincia_key, anio) %>%
  summarise(
    valor_agricola_usd = sum(valor_usd, na.rm = TRUE),
    area_plantada_total_ha = sum(area_plantada_ha, na.rm = TRUE),
    area_cosechada_total_ha = sum(area_cosechada_ha, na.rm = TRUE),
    area_cosechada_valorada_ha = sum(area_cosechada_ha[valorado], na.rm = TRUE),
    produccion_total_t = sum(produccion_t, na.rm = TRUE),
    produccion_valorada_t = sum(produccion_t[valorado], na.rm = TRUE),
    riego_ha = sum(riego_ha, na.rm = TRUE),
    n_cultivos = n_distinct(cultivo),
    n_cultivos_valorados = n_distinct(cultivo[valorado]),
    .groups = "drop"
  ) %>%
  mutate(
    productividad_usd_ha = valor_agricola_usd / area_cosechada_valorada_ha,
    productividad_piso_usd_ha = valor_agricola_usd / area_cosechada_total_ha,
    cobertura_area_pct = 100 * area_cosechada_valorada_ha / area_cosechada_total_ha,
    cobertura_produccion_pct = 100 * produccion_valorada_t / produccion_total_t,
    riego_pct = 100 * riego_ha / area_plantada_total_ha
  )

leer_credito <- function(archivo, tipo) {
  d <- read_excel(file.path(data_dir, "CREDITO", archivo), skip = 7)
  if (tipo == "privado") {
    names(d) <- c("anio", "mes", "subsistema", "provincia", "canton", "sector",
                  "subsector", "prod_orig", "prod_hom", "genero", "operaciones",
                  "valor_usd", "fuente")
  } else {
    names(d) <- c("anio", "mes", "provincia", "canton", "sector", "subsector",
                  "prod_orig", "prod_hom", "genero", "operaciones", "valor_usd",
                  "institucion")
  }
  d %>%
    transmute(
      anio = as.integer(anio),
      provincia_key = map_prov_texto(provincia),
      sector_n = norm(sector),
      valor_usd = suppressWarnings(as.numeric(valor_usd)),
      origen = tipo
    ) %>%
    filter(anio %in% anios, sector_n == "AGRICOLA", !is.na(provincia_key),
           is.finite(valor_usd))
}

credito <- bind_rows(
  leer_credito("credito-privado-agropecuario.xlsx", "privado"),
  leer_credito("credito-publico-agropecuario.xlsx", "publico")
)

panel_credito <- credito %>%
  group_by(provincia_key, anio) %>%
  summarise(
    credito_agricola_usd = sum(valor_usd, na.rm = TRUE),
    credito_publico_usd = sum(valor_usd[origen == "publico"], na.rm = TRUE),
    credito_privado_usd = sum(valor_usd[origen == "privado"], na.rm = TRUE),
    .groups = "drop"
  )

leer_enemdu_anio <- function(anio) {
  f <- list.files(file.path(data_dir, "ENEMDU"), pattern = paste0(anio, ".*\\.sav$"),
                  full.names = TRUE)
  if (length(f) != 1) stop("No se encontró un único SAV ENEMDU para ", anio)
  d <- read_sav(f)
  cod_de <- function(x, patron) {
    lab <- attr(x, "labels")
    if (is.null(lab)) return(NA_real_)
    cod <- unname(lab[str_detect(norm(names(lab)), patron)])
    if (length(cod) == 1) as.numeric(cod) else NA_real_
  }
  cod_pobre <- cod_de(d$pobreza, "^POBRE$")
  cod_ext <- cod_de(d$epobreza, "^INDIGENTE$|^POBRE EXTREMO$")
  nivel_cod <- suppressWarnings(as.numeric(d$p10a))
  p10b <- suppressWarnings(as.numeric(d$p10b))
  edad <- suppressWarnings(as.numeric(d$p03))
  edad[edad == 99] <- NA_real_
  anios_esc <- case_when(
    nivel_cod %in% c(1, 2, 3) ~ 0,
    nivel_cod == 4 ~ pmin(p10b, 6),
    nivel_cod == 5 ~ pmin(p10b, 10),
    nivel_cod == 6 ~ 6 + pmin(p10b, 6),
    nivel_cod == 7 ~ 10 + pmin(p10b, 3),
    nivel_cod == 8 ~ 13 + pmin(p10b, 3),
    nivel_cod == 9 ~ 13 + pmin(p10b, 7),
    nivel_cod == 10 ~ 18 + pmin(p10b, 3),
    TRUE ~ NA_real_
  )
  rural <- suppressWarnings(as.numeric(d$area)) == 2
  adulto <- !is.na(edad) & edad >= 25
  fexp <- suppressWarnings(as.numeric(d$fexp))
  tibble(
    anio = anio,
    provincia_key = map_prov_espac(d$prov),
    rural = rural,
    fexp = fexp,
    edad = edad,
    adulto = adulto,
    pobre = if_else(is.na(d$pobreza), NA_real_,
                    as.numeric(as.numeric(d$pobreza) == cod_pobre)),
    pobre_ext = if_else(is.na(d$epobreza), NA_real_,
                        as.numeric(as.numeric(d$epobreza) == cod_ext)),
    anios_esc = anios_esc,
    anios_ad = if_else(adulto, anios_esc, NA_real_),
    sec_ad = if_else(adulto & !is.na(anios_esc), as.numeric(anios_esc >= 12), NA_real_)
  ) %>%
    filter(rural, !is.na(provincia_key), is.finite(fexp), fexp > 0)
}

enemdu <- bind_rows(lapply(anios, leer_enemdu_anio))

panel_enemdu <- enemdu %>%
  group_by(provincia_key, anio) %>%
  summarise(
    poblacion_rural = sum(fexp, na.rm = TRUE),
    pobreza_rural = 100 * weighted.mean(pobre, fexp, na.rm = TRUE),
    pobreza_extrema_rural = 100 * weighted.mean(pobre_ext, fexp, na.rm = TRUE),
    escolaridad_rural = weighted.mean(anios_ad, fexp, na.rm = TRUE),
    secundaria_completa_rural = 100 * weighted.mean(sec_ad, fexp, na.rm = TRUE),
    n_rural = n(),
    n_adultos = sum(adulto, na.rm = TRUE),
    .groups = "drop"
  )

vias_file <- list.files(file.path(data_dir, "VIAS"), pattern = "2024.*\\.xls$",
                        full.names = TRUE)
vias_raw <- read_excel(vias_file[1], col_types = "text")
names(vias_raw)[1:9] <- c("anio", "provincia", "tramo", "codigo", "jerarquia",
                          "km", "ancho", "carriles", "estado")
vias <- vias_raw %>%
  transmute(
    anio = suppressWarnings(as.integer(anio)),
    provincia_key = map_prov_texto(provincia),
    tramo_n = norm(tramo),
    jerarquia_n = norm(jerarquia),
    km = suppressWarnings(as.numeric(km))
  ) %>%
  filter(anio %in% 2022:2024, !is.na(provincia_key), is.finite(km)) %>%
  filter(!(provincia_key == "CARCHI" &
             str_detect(coalesce(tramo_n, ""),
                        "^PUENTE INTERNACIONAL RUMICHACA - ENTRADA TULCAN")))

panel_vias <- vias %>%
  group_by(provincia_key, anio) %>%
  summarise(
    km_vial = sum(km, na.rm = TRUE),
    km_arterial = sum(km[jerarquia_n == "ARTERIAL"], na.rm = TRUE),
    km_colectora = sum(km[jerarquia_n == "COLECTORA"], na.rm = TRUE),
    .groups = "drop"
  )

vias_2025 <- panel_vias %>% filter(anio == 2024) %>% mutate(anio = 2025L)
panel_vias <- bind_rows(panel_vias, vias_2025) %>%
  mutate(vias_anio_fuente = if_else(anio == 2025L, 2024L, anio))

url_area <- paste0(
  "https://services7.arcgis.com/iFGeGXTAJXnjq0YN/ArcGIS/rest/services/",
  "Cantones_del_Ecuador/FeatureServer/0/query?where=1%3D1",
  "&outFields=DPA_DESPRO,AREA_KM2&returnGeometry=false&f=json"
)
area_cant <- fromJSON(url_area)$features$attributes
area_prov <- area_cant %>%
  mutate(provincia_key = map_prov_texto(DPA_DESPRO)) %>%
  filter(!is.na(provincia_key)) %>%
  group_by(provincia_key) %>%
  summarise(area_km2 = sum(AREA_KM2, na.rm = TRUE), .groups = "drop")

panel_vias <- panel_vias %>%
  left_join(area_prov, by = "provincia_key") %>%
  mutate(
    densidad_vial_km_100km2 = 100 * km_vial / area_km2,
    densidad_arterial_km_100km2 = 100 * km_arterial / area_km2,
    densidad_colectora_km_100km2 = 100 * km_colectora / area_km2
  )

panel <- expand.grid(
  provincia_key = prov_objetivo,
  anio = anios,
  stringsAsFactors = FALSE
) %>%
  left_join(panel_productividad, by = c("provincia_key", "anio")) %>%
  left_join(sunac, by = c("provincia_key", "anio")) %>%
  left_join(panel_credito, by = c("provincia_key", "anio")) %>%
  left_join(panel_enemdu, by = c("provincia_key", "anio")) %>%
  left_join(panel_vias, by = c("provincia_key", "anio")) %>%
  mutate(
    provincia = unname(key_nombre[provincia_key]),
    riego_pct_sunac = 100 * riego_ha / sup_agricola_sunac_ha,
    credito_agricola_usd_ha = credito_agricola_usd / sup_agricola_sunac_ha,
    credito_agricola_usd_ha_cosechada = credito_agricola_usd / area_cosechada_total_ha
  ) %>%
  arrange(provincia_key, anio) %>%
  select(
    provincia, provincia_key, anio,
    productividad_usd_ha, productividad_piso_usd_ha,
    valor_agricola_usd, area_plantada_total_ha, area_cosechada_total_ha,
    area_cosechada_valorada_ha, produccion_total_t, produccion_valorada_t,
    cobertura_area_pct, cobertura_produccion_pct, n_cultivos, n_cultivos_valorados,
    riego_ha, riego_pct, riego_pct_sunac, sup_agricola_sunac_ha,
    sup_agricola_amp_sunac_ha,
    credito_agricola_usd, credito_agricola_usd_ha, credito_agricola_usd_ha_cosechada,
    credito_publico_usd, credito_privado_usd,
    poblacion_rural, pobreza_rural, pobreza_extrema_rural, escolaridad_rural,
    secundaria_completa_rural, n_rural, n_adultos,
    km_vial, km_arterial, km_colectora, area_km2, densidad_vial_km_100km2,
    densidad_arterial_km_100km2, densidad_colectora_km_100km2, vias_anio_fuente
  )

saveRDS(panel, file.path(out_dir, "tablas", "panel_provincial_2022_2025.rds"))
readr::write_csv(panel, file.path(out_dir, "tablas", "panel_provincial_2022_2025.csv"))
readr::write_csv(precio_lookup, file.path(out_dir, "tablas", "precios_lookup_2022_2025.csv"))

cobertura_cultivos <- base_precios %>%
  group_by(anio, provincia_key, cultivo, tipo, grupo_precio, valorado) %>%
  summarise(
    area_cosechada_ha = sum(area_cosechada_ha, na.rm = TRUE),
    produccion_t = sum(produccion_t, na.rm = TRUE),
    valor_usd = sum(valor_usd, na.rm = TRUE),
    .groups = "drop"
  ) %>%
  mutate(provincia = unname(key_nombre[provincia_key])) %>%
  arrange(anio, provincia_key, desc(area_cosechada_ha))
readr::write_csv(cobertura_cultivos,
                 file.path(out_dir, "tablas", "cobertura_cultivos_2022_2025.csv"))

resumen_sin_precio <- base_precios %>%
  filter(!valorado) %>%
  group_by(anio, cultivo, tipo) %>%
  summarise(
    area_cosechada_ha = sum(area_cosechada_ha, na.rm = TRUE),
    produccion_t = sum(produccion_t, na.rm = TRUE),
    provincias = n_distinct(provincia_key),
    .groups = "drop"
  ) %>%
  arrange(anio, desc(area_cosechada_ha))
readr::write_csv(resumen_sin_precio,
                 file.path(out_dir, "tablas", "cultivos_sin_precio_2022_2025.csv"))

cobertura_precios <- base_precios %>%
  group_by(anio, fuente_precio) %>%
  summarise(
    registros = n(),
    area_cosechada_ha = sum(area_cosechada_ha, na.rm = TRUE),
    valor_usd = sum(valor_usd, na.rm = TRUE),
    .groups = "drop"
  ) %>%
  group_by(anio) %>%
  mutate(
    pct_area = 100 * area_cosechada_ha / sum(area_cosechada_ha),
    pct_valor = if_else(fuente_precio == "sin_precio", NA_real_,
                        100 * valor_usd / sum(valor_usd[fuente_precio != "sin_precio"],
                                              na.rm = TRUE))
  ) %>%
  ungroup() %>%
  arrange(anio, desc(area_cosechada_ha))
readr::write_csv(cobertura_precios,
                 file.path(out_dir, "tablas", "cobertura_precios_2022_2025.csv"))

validacion <- tibble(
  indicador = c(
    "filas_panel", "provincias", "anios", "duplicados_provincia_anio",
    "na_productividad", "na_riego_pct", "na_credito", "na_pobreza",
    "na_escolaridad", "na_densidad_vial",
    "rango_productividad_min", "rango_productividad_max",
    "rango_riego_pct_min", "rango_riego_pct_max",
    "rango_cobertura_area_min", "rango_cobertura_area_max",
    "suma_area_cosechada_total_ha", "suma_sup_agricola_sunac_ha"
  ),
  valor = c(
    nrow(panel), n_distinct(panel$provincia_key), n_distinct(panel$anio),
    sum(duplicated(panel[c("provincia_key", "anio")])),
    sum(is.na(panel$productividad_usd_ha)), sum(is.na(panel$riego_pct)),
    sum(is.na(panel$credito_agricola_usd)), sum(is.na(panel$pobreza_rural)),
    sum(is.na(panel$escolaridad_rural)), sum(is.na(panel$densidad_vial_km_100km2)),
    min(panel$productividad_usd_ha, na.rm = TRUE),
    max(panel$productividad_usd_ha, na.rm = TRUE),
    min(panel$riego_pct, na.rm = TRUE), max(panel$riego_pct, na.rm = TRUE),
    min(panel$cobertura_area_pct, na.rm = TRUE),
    max(panel$cobertura_area_pct, na.rm = TRUE),
    sum(panel$area_cosechada_total_ha, na.rm = TRUE),
    sum(panel$sup_agricola_sunac_ha, na.rm = TRUE)
  )
)
readr::write_csv(validacion, file.path(out_dir, "validacion", "validacion_panel.csv"))
writeLines(capture.output(sessionInfo()),
           file.path(out_dir, "validacion", "sessionInfo.txt"))

cat("Panel construido:", nrow(panel), "filas\n")
cat("Provincias:", n_distinct(panel$provincia_key), "| Años:", paste(sort(unique(panel$anio)), collapse = ", "), "\n")
cat("Productividad USD/ha:", round(min(panel$productividad_usd_ha, na.rm = TRUE), 1),
    "-", round(max(panel$productividad_usd_ha, na.rm = TRUE), 1), "\n")
cat("Riego %:", round(min(panel$riego_pct, na.rm = TRUE), 1),
    "-", round(max(panel$riego_pct, na.rm = TRUE), 1), "\n")
