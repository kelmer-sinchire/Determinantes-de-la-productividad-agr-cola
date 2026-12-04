# Ficha metodológica de la base 2025

Esta ficha documenta la construcción del indicador dependiente, la trazabilidad de las variables y la cobertura de los precios utilizados en la base provincial de 2025. Su propósito es que cualquier lector pueda replicar el cálculo y juzgar sus límites. El mismo protocolo se aplicará a los años 2022, 2023 y 2024 del panel; la cobertura de precios deberá reportarse año por año.

## 1. Indicador dependiente: productividad agrícola por hectárea

### 1.1 Definición

`productividad_usd_ha` es el valor bruto de la producción agrícola, incluidas las flores, por hectárea cosechada. Se calcula con la producción y los precios al productor de 2025 y se interpreta como el rendimiento económico de la tierra agrícola de cada provincia.

Formalmente, para cada registro de cultivo $i$ de la provincia $p$:

$$
productividad_{p} = \frac{\sum_{i \in p} prod\_exp_{i} \times precio\_usd\_t_{i}}{\sum_{i \in p} sup\_exp_{i}}
$$

donde `prod_exp` es la producción expandida con el factor de expansión de la ESPAC y topada en el percentil 99 del rendimiento por cultivo, `sup_exp` es la superficie cosechada expandida y `precio_usd_t` es el precio al productor en USD por tonelada.

La base de 2025 contiene 26 231 registros de cultivo, 2 153 255 hectáreas cosechadas expandidas y un valor bruto de producción de USD 10 249 704 687. El indicador resume, por tanto, la combinación de superficie, composición de cultivos, rendimiento físico y precios relativos.

### 1.2 Límites

- **No es eficiencia técnica ni valor agregado.** Al incluir precios y composición de cultivos, una provincia puede aparecer con mayor productividad por cultivar productos de alto valor, aunque su rendimiento físico por hectárea no sea mayor.
- **No es productividad laboral.** El denominador es la tierra cosechada, no el empleo ni las horas trabajadas.
- **Depende de la calidad de los precios.** El 5,95 % de la superficie y el 3,44 % del valor usan un precio imputado; en provincias como Chimborazo, Pastaza y Tungurahua la imputación supera el 35 % de la superficie (sección 3).
- **El precio de las flores es implícito.** Se calcula por tallo y se calibra con exportaciones del BCE; no distingue especie, calidad ni destino. Las flores se incorporan porque la ESPAC las registra como parte de la producción provincial.
- **Los topes del percentil 99 corrigen valores extremos, no errores de medición.** En 2025 se toparon 195 registros de 35 cultivos, principalmente cacao (53), arroz (19), maíz suave seco (18) y maíz duro seco (16).
- **Es un valor corriente de 2025.** No está deflactado, por lo que no debe compararse directamente con años anteriores sin un deflactor agrícola.
- **Cobertura geográfica.** Se excluyen Galápagos, ausente en la ESPAC, y el código 90 sin provincia. La base final tiene 23 provincias.
- **No captura producción no registrada.** La ESPAC cubre unidades de producción agrícola; la producción de subsistencia y los flujos no comercializados pueden estar subrepresentados.

## 2. Fuentes, unidades, fechas, ponderaciones y transformaciones

El detalle completo, variable por variable, está en `base_oficial/diccionario_variables_2025.csv`. La siguiente tabla resume los insumos y el tratamiento aplicado.

| Variable | Fuente | Unidad | Fecha | Ponderación | Transformación principal |
|---|---|---|---|---|---|
| `productividad_usd_ha` | ESPAC 2025 (INEC); precios SIPA-MAG 2025; BCE para flores | USD/ha cosechada | 2025 | `fact_exp_fin` de la ESPAC | Producción topada en p99; precio provincial > nacional > media del tipo; sin deflactar |
| `riego_pct` | ESPAC 2025 (INEC) | % (0–100) | 2025 | `fact_exp_fin` | Vacíos como 0; superficie regada acotada a la cosechada; flores incluidas |
| `credito_usd_ha` | SIPA (BanEcuador, CFN); Superintendencia de Bancos; SEPS; ESPAC | USD/ha cosechada | Flujo anual 2025 | Suma de montos; superficie expandida | Filtro de sector agrícola; separación de flores; sin deflactar |
| `vias_km_100km2` | MTOP, inventario vial 2024; INEC, áreas | km por 100 km² | Inventario 2024 | No aplica; suma de tramos | Arteriales + colectoras; descuento de tramo duplicado en Rumichaca |
| `vias_arterial_km_100km2` | MTOP 2024; INEC | km por 100 km² | Inventario 2024 | No aplica; suma de tramos | Solo tramos arteriales |
| `vias_colectora_km_100km2` | MTOP 2024; INEC | km por 100 km² | Inventario 2024 | No aplica; suma de tramos | Solo tramos colectores |
| `pobreza_rural_pct` | ENEMDU 2025 (INEC) | % de personas | 2025 | Factor de expansión poblacional | Selección del área rural; cálculo ponderado |
| `escolaridad_rural_anios` | ENEMDU 2025 (INEC) | Años | 2025 | Factor de expansión poblacional | Años construidos desde nivel y año aprobado; truncados en el nivel declarado |

Notas de alcance:

- La ESPAC 2025 es la fuente de superficie, producción y riego; su factor de expansión permite inferir al total provincial.
- Los precios son promedios al productor de 2025 del SIPA-MAG. No se usan precios de años previos ni deflactores.
- La red vial es un stock de 2024, el dato más reciente disponible al cierre de la base; no mide flujos ni congestión.
- El crédito es un flujo del año, no un saldo; en Pichincha puede reflejar la sede administrativa de las entidades financieras.
- La pobreza y la escolaridad son características de la población rural, no de las unidades productivas; actúan como controles de contexto.

## 3. Cobertura de precios

### 3.1 Jerarquía de imputación

Para cada registro de cultivo se asigna el precio en este orden:

1. **Provincial:** promedio del precio del grupo de cultivo en la provincia, si existe en el SIPA 2025.
2. **Nacional:** si no hay precio provincial, se usa el promedio nacional del mismo grupo.
3. **Imputado:** si no hay precio provincial ni nacional, se usa la media ponderada por producción del tipo de cultivo (transitorio o permanente).

El precio de las flores se construye aparte, por tallo, y se calibra con el valor de exportaciones del BCE.

### 3.2 Cobertura por fuente

| Fuente del precio | Registros | Superficie (ha) | % superficie | Valor (USD) | % valor |
|---|---:|---:|---:|---:|---:|
| Provincial | 14 252 | 1 721 158 | 79,93 | 8 816 476 515 | 86,02 |
| Nacional | 6 681 | 303 904 | 14,11 | 1 080 490 129 | 10,54 |
| Imputado | 5 298 | 128 194 | 5,95 | 352 738 043 | 3,44 |
| **Total** | **26 231** | **2 153 255** | **100,00** | **10 249 704 687** | **100,00** |

Lectura: el 94,05 % de la superficie y el 96,56 % del valor tienen un precio observado, sea provincial o nacional. La imputación afecta al 5,95 % de la superficie y al 3,44 % del valor. El 20,20 % de los registros usa precio imputado, pero se trata de registros pequeños: por eso su peso económico es mucho menor que su peso en el conteo.

### 3.3 Cultivos y provincias con mayor imputación

| Cultivo imputado | Superficie (ha) | % de la superficie imputada | Registros |
|---|---:|---:|---:|
| Otros transitorios | 36 717 | 28,64 | 1 990 |
| Otros permanentes | 33 523 | 26,15 | 1 851 |
| Mango (fruta fresca) | 29 040 | 22,65 | 70 |
| Frejol tierno (vaina) | 8 390 | 6,54 | 263 |
| Tabaco | 6 811 | 5,31 | 14 |
| Orito (fruta fresca) | 3 576 | 2,79 | 68 |
| Cebada | 3 510 | 2,74 | 117 |
| Trigo | 2 539 | 1,98 | 56 |

Las categorías "otros transitorios" y "otros permanentes" concentran el 54,79 % de la superficie imputada; son agregados heterogéneos, de modo que su precio imputado debe interpretarse con cautela. El mango, el tabaco y el orito son cultivos con poca presencia en el SIPA provincial y explican la mayor parte del resto.

| Provincia | Superficie total (ha) | Superficie imputada (ha) | % imputado |
|---|---:|---:|---:|
| Chimborazo | 22 302 | 9 384 | 42,07 |
| Pastaza | 11 812 | 4 544 | 38,47 |
| Tungurahua | 18 546 | 6 675 | 35,99 |
| Carchi | 16 667 | 5 732 | 34,39 |
| Morona Santiago | 14 299 | 3 393 | 23,73 |
| Santa Elena | 12 689 | 3 011 | 23,73 |
| Imbabura | 24 118 | 4 817 | 19,97 |
| Santo Domingo | 77 353 | 14 287 | 18,47 |

En el extremo opuesto, El Oro (0,003 %), Cañar (0,02 %), Los Ríos (0,23 %), Orellana (0,27 %) y Napo (0,28 %) tienen una imputación casi nula. Las provincias con mayor imputación son también las de mayor heterogeneidad de cultivos y menor presencia en el SIPA provincial, no necesariamente las de mayor peso agrícola.

### 3.4 Sensibilidad y topes

Se evaluó el efecto de multiplicar por 0,5 y por 1,5 el precio de todos los registros imputados, manteniendo todo lo demás constante. El cambio mediano absoluto en la productividad provincial es de 2,08 %; en 19 de 23 provincias el efecto no supera el 10 %.

| Provincia | Productividad (USD/ha) | Efecto con precio × 0,5 | Efecto con precio × 1,5 |
|---|---:|---:|---:|
| Pastaza | 4 054 | −22,80 % | +22,80 % |
| Chimborazo | 2 623 | −18,00 % | +18,00 % |
| Tungurahua | 4 702 | −15,49 % | +15,49 % |
| Morona Santiago | 2 131 | −10,44 % | +10,44 % |
| Carchi | 4 367 | −9,16 % | +9,16 % |
| Santa Elena | 5 606 | −7,10 % | +7,10 % |

La conclusión práctica es que la cobertura es alta a escala nacional, pero desigual entre provincias. Pastaza, Chimborazo y Tungurahua son las más sensibles; sus resultados deben presentarse con intervalos de sensibilidad o con una nota explícita. Morona Santiago también supera el 10 % (±10,4 %). El Oro, Cañar, Los Ríos, Orellana, Napo y Zamora Chinchipe son prácticamente insensibles a este supuesto.

Los topes del percentil 99 afectaron a 195 registros de 35 cultivos. El cacao concentra 53, el arroz 19, el maíz suave seco 18 y el maíz duro seco 16. El tope corrige rendimientos atípicos sin eliminar los registros, de modo que la superficie y el valor siguen contabilizados.

## 4. Reproducibilidad

Insumos de la base 2025:

- ESPAC 2025 (INEC): archivos `ctnac2025.sav` y `cpnac2025.sav`, con superficie, producción, riego y factor de expansión.
- SIPA-MAG: `precios-productor-ponderado.xlsx`, hoja `Nacional`, para precios al productor; registros de crédito de BanEcuador, CFN, Superintendencia de Bancos y SEPS.
- MTOP: inventario de la red vial estatal 2024.
- ENEMDU 2025 (INEC): bases anuales de personas para pobreza y escolaridad rural.
- BCE: valor de exportaciones de flores para calibrar el precio implícito por tallo.

Pasos y salidas:

- `bases_residuales/productividad_provincial.R` construye la base de precios, calcula la productividad y exporta las tablas de cobertura y sensibilidad a `resultados/tablas/`.
- `07_base_estudio.R` genera la base final de 23 provincias y el diccionario `base_oficial/diccionario_variables_2025.csv`.
- Salidas de cobertura: `cobertura_precios_2025.csv`, `cultivos_precio_imputado_2025.csv`, `cobertura_imputada_provincia_2025.csv`, `sensibilidad_precio_imputado_2025.csv` y `registros_topados_p99_2025.csv`.
- Las rutas de entrada de la ESPAC y del archivo de precios se configuran en las líneas 8–10 de `productividad_provincial.R`. En `07_base_estudio.R` debe ajustarse `setwd()` (línea 9) a la carpeta que contiene `datos_modelo_2025.rds`.
- Para el panel 2022–2025 se repetirá el mismo protocolo con las bases anuales y se reportará la cobertura de cada año; no se agregarán años sin verificar que la superficie, los precios y la red vial sean comparables.
