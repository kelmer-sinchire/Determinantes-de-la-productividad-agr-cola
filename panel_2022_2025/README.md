# Panel provincial 2022–2025

Panel provincial-anual para las 23 provincias continentales del Ecuador con las variables del estudio de determinantes de la productividad agrícola. No incluye Galápagos ni zonas no delimitadas y no estima regresiones.

## Estructura

```text
panel_2022_2025/
  R/
    00_run_all.R
    01_construir_panel.R
    02_descriptivos_mapas.R
  output/
    tablas/
    mapas/
    validacion/
  docs/
    metodologia.md
    diccionario_variables.csv
```

Los datos fuente se leen desde `BASES_CRUDAS_DIR` o, por defecto, desde `../../BASES CRUDAS_PRODUCT`. El pipeline usa rutas relativas y no depende de rutas absolutas del equipo.

## Ejecución

Desde `panel_2022_2025/`:

```powershell
Rscript R/00_run_all.R
```

También se pueden ejecutar por separado `Rscript R/01_construir_panel.R` y `Rscript R/02_descriptivos_mapas.R`.

Dependencias principales: `dplyr`, `tidyr`, `stringi`, `stringr`, `haven`, `readxl`, `jsonlite`, `readr`, `ggplot2`, `sf`, `scales`.

## Productos

- `output/tablas/panel_provincial_2022_2025.csv` y `.rds`: panel balanceado de 92 filas (23 provincias × 4 años), 40 variables.
- `output/tablas/cobertura_cultivos_2022_2025.csv`: área, producción y valor por provincia-año-cultivo.
- `output/tablas/cobertura_precios_2022_2025.csv`: cobertura por fuente de precio.
- `output/tablas/cultivos_sin_precio_2022_2025.csv`: cultivos excluidos por falta de precio.
- `output/tablas/precios_lookup_2022_2025.csv`: precios provincial-año-grupo y fuente usada.
- `output/tablas/descriptivos_panel.csv` y `descriptivos_por_anio.csv`.
- `output/tablas/resumen_nacional_2022_2025.csv`.
- `output/tablas/correlaciones_panel.csv`.
- `output/mapas/*.png` y `provincias_continentales.geojson`.
- `output/validacion/validacion_panel.csv`.

## Decisiones metodológicas principales

- **Productividad principal**: valor bruto de producción de cultivos valorados / superficie cosechada de esos mismos cultivos, en USD/ha. Se reporta `productividad_piso_usd_ha` como cota inferior usando toda la superficie cosechada.
- **Riego**: `riego_pct = 100 × superficie regada / superficie plantada ESPAC`. Se usa SUNAC solo como sensibilidad (`riego_pct_sunac`), porque la superficie física puede ser menor que la superficie de ciclos de cultivo. Con SUNAC, 10 provincia-año superan 100 %.
- **Precios**: promedio provincial-año por grupo de producto. Si falta provincia-año se usa el promedio nacional-año; si falta el año se usa el año más cercano y se registra `fuente_precio`.
- **Cultivos sin precio**: se excluyen del numerador y del denominador principal; se documenta su área y producción. No se imputan precios para grupos sin ninguna referencia.
- **Crédito**: suma de crédito público y privado del sector agrícola, 2022–2025, excluyendo Galápagos. Se reporta total USD y USD/ha.
- **ENEMDU**: pobreza, pobreza extrema, escolaridad y secundaria completa para población rural; se usa el ponderador `fexp`.
- **Vías**: se usa el archivo 2024 para 2022–2024 y se replica 2024 para 2025, registrando `vias_anio_fuente`. La densidad se calcula con área provincial de ArcGIS REST.

## Validación rápida

- 92 filas, 23 provincias, 4 años, sin duplicados provincia-año.
- Sin valores perdidos en productividad, riego, crédito, pobreza, escolaridad ni densidad vial.
- Productividad 2025: 825,8–19.280,1 USD/ha; riego 0–88,2 %.
- Cobertura de área valorada 2025: 94,56 %; cobertura de producción valorada: 96,55 %.
- Riego nacional 2025: 41,79 %.
- Los resultados son consistentes con el pilot 2025 y con las tablas previas de cobertura; la tabla previa agrupaba fallback temporal y cultivos sin precio bajo “imputado”.

## Limitaciones

- La cobertura de precios varía por año y provincia; revisar `cobertura_precios_2022_2025.csv` antes de usar comparaciones interanuales.
- La población rural y los indicadores ENEMDU son estimaciones muestrales; no se calculan intervalos de confianza.
- La densidad vial 2025 es una aproximación con la red 2024.
- Las flores no se valoran por falta de producción/precio en parte del período y quedan fuera del cálculo.
