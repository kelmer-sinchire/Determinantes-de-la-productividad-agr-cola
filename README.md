# Determinantes_productividad_agricola_en_Ecuador

En este trabajo se muestran los determinantes de la productividad agrícola en Ecuador, desde el acceso al crédito hasta la accesibilidad vial.

## Metodología y trazabilidad

- La definición operativa del indicador dependiente, sus límites y su fórmula están en [`base_oficial/ficha_metodologica_2025.md`](base_oficial/ficha_metodologica_2025.md).
- Las fuentes, unidades, fechas, ponderaciones y transformaciones de cada variable están en [`base_oficial/diccionario_variables_2025.csv`](base_oficial/diccionario_variables_2025.csv).
- La cobertura de precios (provincial, nacional e imputada) y los análisis de sensibilidad se exportan a `resultados/tablas/` con `bases_residuales/productividad_provincial.R`.

## Panel provincial 2022–2025

El panel reproducible de 23 provincias continentales y cuatro años está en [`panel_2022_2025/`](panel_2022_2025/). Incluye scripts, tablas, mapas, diccionario y metodología. Para ejecutarlo desde la raíz del repositorio:

```powershell
Rscript panel_2022_2025/R/00_run_all.R
```

Los datos fuente se leen desde `BASES_CRUDAS_DIR` o, por defecto, desde `../BASES CRUDAS_PRODUCT`. Los productos principales son `panel_2022_2025/output/tablas/panel_provincial_2022_2025.csv` y `.rds`.
