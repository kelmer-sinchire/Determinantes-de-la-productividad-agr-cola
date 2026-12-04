# ============================================================
# 07_base_estudio.R
# Base final del estudio (23 provincias, 2025) + diccionario de variables
# Requiere: datos_modelo_2025.rds generado con los scripts 01 a 05
# Guarda:   modelo_2025.rds, modelo_2025.csv, diccionario_variables_2025.csv
# ============================================================
library(tidyverse)

setwd("D:/Documents/GITHUB/rendimiento_por_h")
datos <- readRDS("datos_modelo_2025.rds")

necesarias <- c("provincia", "provincia_nom",
                "prod_usd_ha_flores", "pct_riego_flores", "credito_ha_con_flores",
                "km_100km2", "km_100km2_arterial", "km_100km2_colectora",
                "pobreza_rural", "educ_rural")
faltan <- setdiff(necesarias, names(datos))
if (length(faltan)) stop("Faltan columnas: ", paste(faltan, collapse = ", "),
                         ". Corre antes los scripts 01 a 05.")

# ---- 1. Base del estudio ----
modelo <- datos %>%
  transmute(provincia, provincia_nom,
            productividad_usd_ha     = prod_usd_ha_flores,
            riego_pct                = pct_riego_flores,
            credito_usd_ha           = credito_ha_con_flores,
            vias_km_100km2           = km_100km2,
            vias_arterial_km_100km2  = km_100km2_arterial,
            vias_colectora_km_100km2 = km_100km2_colectora,
            pobreza_rural_pct        = pobreza_rural,
            escolaridad_rural_anios  = educ_rural) %>%
  arrange(provincia)

stopifnot(nrow(modelo) == 23)
cat("Valores faltantes por variable:\n"); print(colSums(is.na(modelo)))

# ---- 2. Diccionario ----
diccionario <- tribble(
  ~variable, ~definicion_operativa, ~formula, ~unidad, ~periodo, ~fuente, ~ponderacion, ~transformacion, ~rol, ~limites, ~relacion_esperada,
  "provincia",
  "Código DPA de dos dígitos de la provincia donde se registra la unidad de producción agrícola en la ESPAC 2025.",
  "Código DPA de 2 dígitos (ual_prov).",
  "Código",
  "2025",
  "INEC, División Político-Administrativa (DPA)",
  "No aplica",
  "Conversión a texto; se conservan 23 provincias continentales.",
  "Identificador",
  "Excluye Galápagos (20), ausente en la ESPAC, y el código 90 sin provincia, que se descarta.",
  "—",
  "provincia_nom",
  "Nombre oficial de la provincia.",
  "Etiqueta asociada al código DPA.",
  "Texto",
  "2025",
  "INEC (DPA)",
  "No aplica",
  "Ninguna.",
  "Identificador",
  "Se usa solo para presentación; no entra al modelo.",
  "—",
  "productividad_usd_ha",
  "Valor bruto de la producción agrícola, incluidas flores, por hectárea cosechada y valuada a precios al productor de 2025. Mide el rendimiento económico de la tierra, no la eficiencia física ni el valor agregado.",
  "Σ_i (prod_exp_i × precio_usd_t_i) / Σ_i sup_exp_i, con producción expandida topada en el p99 y superficie cosechada expandida.",
  "USD por hectárea cosechada (USD/ha)",
  "2025 (producción y precios del mismo año)",
  "ESPAC 2025 (INEC); precios al productor SIPA-MAG 2025; flores con precio implícito por tallo calibrado con exportaciones del BCE",
  "Factor de expansión fact_exp_fin de la ESPAC, aplicado a superficie y producción.",
  "Rendimiento por cultivo topado en el percentil 99; precio provincial, luego nacional y luego media ponderada del tipo; suma de valores y superficies expandidas; sin deflactar (USD corrientes de 2025).",
  "Dependiente",
  "Incluye composición de cultivos y precios, por lo que no aísla eficiencia técnica; no es valor agregado ni productividad laboral; excluye Galápagos y el código 90; no es comparable con años previos sin deflactor; el precio de flores es implícito y agregado; la cobertura de precios no es total (ver ficha metodológica).",
  "—",
  "riego_pct",
  "Porcentaje de la superficie cosechada que recibió riego, incluidas las flores.",
  "100 × Σ (sup_regada_i × fexp_i) / Σ (sup_cosechada_i × fexp_i).",
  "% (0 a 100)",
  "2025",
  "ESPAC 2025 (INEC)",
  "Fact_exp_fin.",
  "Respuestas vacías se imputan como 0; la superficie regada se acota a la cosechada; flores incorporadas desde el formulario 02b.",
  "Independiente",
  "Autodeclarado; mide acceso declarado, no riego efectivo ni infraestructura; posible causalidad inversa con productividad.",
  "Positiva",
  "credito_usd_ha",
  "Crédito agrícola desembolsado en 2025 (público y privado) por hectárea cosechada, incluidas flores.",
  "Crédito agrícola 2025 (USD) / Σ (sup_cosechada_i × fexp_i).",
  "USD por hectárea cosechada (USD/ha)",
  "Flujo anual 2025",
  "SIPA: BanEcuador y CFN; Superintendencia de Bancos; SEPS; superficie ESPAC 2025",
  "Suma simple de montos provinciales; la superficie se expande con fact_exp_fin.",
  "Filtro de sector agrícola; separación de flores; montos sin deflactar; agregación provincial.",
  "Independiente",
  "Es un flujo del año, no un saldo; puede reflejar la sede administrativa de la entidad y no el destino final; no distingue el uso del crédito.",
  "Positiva",
  "vias_km_100km2",
  "Densidad de la red vial estatal (arterial más colectora) por cada 100 km² de superficie provincial.",
  "100 × (km arteriales + km colectoras) / área provincial (km²).",
  "km por 100 km²",
  "Inventario vial 2024; área INEC vigente",
  "MTOP, inventario de red vial estatal 2024; INEC, área provincial",
  "No aplica; los kilómetros se suman por tramo.",
  "Suma de arteriales y colectoras; descuento de un tramo duplicado en Rumichaca; área provincial sumada desde cantones en ArcGIS.",
  "Independiente",
  "Solo red estatal, no caminos vecinales ni vías de tercer orden; mide stock, no flujo; dato de 2024, no de 2025.",
  "Positiva",
  "vias_arterial_km_100km2",
  "Densidad de la red vial arterial estatal por cada 100 km² de superficie provincial.",
  "100 × km arteriales / área provincial (km²).",
  "km por 100 km²",
  "Inventario vial 2024; área INEC vigente",
  "MTOP, inventario de red vial estatal 2024; INEC, área provincial",
  "No aplica; los kilómetros se suman por tramo.",
  "Solo se conservan los tramos arteriales; misma depuración que la densidad total.",
  "Independiente (alternativa)",
  "Subconjunto de vias_km_100km2; no incluye colectoras; stock de 2024.",
  "Positiva",
  "vias_colectora_km_100km2",
  "Densidad de la red vial colectora estatal por cada 100 km² de superficie provincial.",
  "100 × km colectoras / área provincial (km²).",
  "km por 100 km²",
  "Inventario vial 2024; área INEC vigente",
  "MTOP, inventario de red vial estatal 2024; INEC, área provincial",
  "No aplica; los kilómetros se suman por tramo.",
  "Solo se conservan los tramos colectores; misma depuración que la densidad total.",
  "Independiente (alternativa)",
  "Zamora Chinchipe y Pastaza no registran colectoras; subconjunto de vias_km_100km2; stock de 2024.",
  "Positiva",
  "pobreza_rural_pct",
  "Porcentaje de personas en situación de pobreza por ingresos en el área rural.",
  "100 × Σ (personas rurales pobres × fexp) / Σ (personas rurales × fexp).",
  "% de personas",
  "ENEMDU anual 2025",
  "ENEMDU 2025 (INEC)",
  "Factor de expansión poblacional.",
  "Decodificación de etiquetas; selección del área rural; cálculo ponderado.",
  "Control",
  "Pobreza por ingresos, no multidimensional; no mide pobreza específicamente agrícola.",
  "Negativa",
  "escolaridad_rural_anios",
  "Años promedio de educación formal de las personas de 25 años o más en el área rural.",
  "Promedio ponderado de años de estudio según nivel y año aprobado.",
  "Años",
  "ENEMDU anual 2025",
  "ENEMDU 2025 (INEC)",
  "Factor de expansión poblacional.",
  "Construcción desde nivel de instrucción y año aprobado; truncamiento en el nivel declarado.",
  "Control",
  "Autodeclarado; no mide calidad educativa ni formación agrícola.",
  "Positiva")

stopifnot(setequal(names(modelo), diccionario$variable))

# ---- 3. Guardar ----
saveRDS(modelo, "modelo_2025.rds")
write_excel_csv(modelo, "modelo_2025.csv")
write_excel_csv(diccionario, "diccionario_variables_2025.csv")

# ---- 4. Revisión rápida ----
summary(modelo %>% select(-provincia, -provincia_nom))
modelo %>% select(-provincia, -provincia_nom) %>% cor(use = "complete.obs") %>% round(2)