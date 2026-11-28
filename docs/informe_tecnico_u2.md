# Informe Técnico — Unidad 2: Preparación y Limpieza de Datos sobre Online Retail II

> **Guía de formato antes de entregar (eliminar esta caja al exportar a Word/PDF):**
> - **Extensión obligatoria de la rúbrica:** entre **3 y 5 páginas** (sin exceder 5 páginas).
> - **Normas APA 7.ª edición:** fuente legible (Calibri 11 pt o Times New Roman 12 pt), márgenes de 2,54 cm, interlineado 1,15–1,5 (compacto para respetar el límite de 5 páginas), títulos numerados, tablas en formato APA (sin bordes verticales) y referencias con sangría francesa.
> - **Métricas ya verificadas en Databricks Serverless:** todos los valores cuantitativos fueron extraídos directamente de la ejecución del notebook `01_limpieza_online_retail_u2.ipynb` (commit `c6d4101`). Solo resta insertar las capturas finales de Databricks y Power BI en los marcadores `[INSERTAR CAPTURA]`.

---

**Programa:** Especialización en Inteligencia Artificial — Universidad Piloto de Colombia  
**Módulo:** Big Data (CSE10C2)  
**Actividad:** Unidad 2. Preparación y limpieza de datos  
**Docente:** Sergio David Diaz Veru  
**Grupo:** Equipo de trabajo Big Data 14  
**Integrantes:** Daniel Felipe Rodríguez, Juan Camilo Vega, Andrés Camilo Rojas Pinto y Karen Linares  
**Fecha:** Noviembre de 2026  

---

## 1. Introducción

La calidad de los datos constituye el cimiento operativo de cualquier iniciativa analítica o de inteligencia artificial. En el marco conceptual abordado en la Unidad 1 —especialmente en las **5V del Big Data**—, el **Volumen** carece de utilidad estratégica si no está respaldado por la **Veracidad** necesaria para generar **Valor** confiable para el negocio. Los conjuntos de datos transaccionales del mundo real suelen presentar duplicidades, registros incompletos, códigos administrativos mezclados con ventas, cancelaciones contables y valores atípicos que sesgan tanto los indicadores descriptivos como el entrenamiento de modelos predictivos (DAMA International, 2017).

El presente informe documenta el proceso integral de exploración, depuración, estandarización, validación estadística y modelado dimensional aplicado al conjunto de datos empresarial **Online Retail II** (Chen, 2019), compuesto por **1.067.371** líneas transaccionales reales registradas entre diciembre de 2009 y diciembre de 2011 por un comercio minorista electrónico del Reino Unido. El objetivo técnico es garantizar un conjunto de datos limpio, auditado y trazable, habilitado simultáneamente para la analítica descriptiva en **Power BI Desktop** y para modelos predictivos de segmentación de clientes mediante ingeniería de características **RFM** normalizada.

---

## 2. Arquitectura Tecnológica y Gobernanza de Datos

Para procesar de forma reproducible y escalable el volumen transaccional del caso de estudio, se implementó un flujo híbrido moderno basado en control de versiones (**GitHub**), procesamiento distribuido con **Apache Spark (PySpark)** sobre **Databricks Free Edition** (cómputo *Serverless* y gobierno de metadatos con **Unity Catalog**) y consumo analítico en **Power BI Desktop** (Zaharia et al., 2016).

El pipeline adopta la **Arquitectura Medallón** sobre **Delta Lake** (Armbrust et al., 2020) en el esquema `workspace.retail_u2`:

1. **Capa Bronce (`bronze_online_retail`):** ingesta inmutable del dataset oficial (`online_retail_II.xlsx`, hojas `Year 2009-2010` y `Year 2010-2011`, consolidadas a CSV UTF-8 sin pérdida de formato) como texto plano (`inferSchema=False`), preservando los 1.067.371 registros originales para fines de auditoría y trazabilidad.
2. **Capa Plata (`silver_ventas`, `silver_devoluciones`, `silver_cuarentena`):** aplicación de deduplicación exacta, tipado seguro compatible con modo ANSI, estandarización de textos y países, imputación controlada y enrutamiento estrictamente excluyente bajo una política de **cero pérdida silenciosa**.
3. **Capa de Auditoría (`auditoria_calidad`, `auditoria_distribucion`):** consolidación automatizada de métricas comparativas *Antes vs. Después* y validación mediante 12 compuertas de calidad (`assert`).
4. **Capa Oro (`gold_fact_ventas`, `gold_dim_productos`, `gold_dim_clientes_rfm`):** modelado dimensional en **esquema estrella** y cálculo de atributos RFM con normalización **Min-Max [0, 1]** listos para algoritmos de aprendizaje automático.

---

## 3. Exploración y Diagnóstico Inicial de Calidad (Capa Bronce — Antes)

El conjunto de datos original cuenta con **1.067.371** registros distribuidos en ocho atributos (`Invoice`, `StockCode`, `Description`, `Quantity`, `InvoiceDate`, `Price`, `CustomerID` y `Country`), abarcando **53.628** facturas distintas y **43** denominaciones geográficas. El perfilamiento inicial ejecutado en la Celda 2 del notebook reveló múltiples deficiencias de veracidad e integridad que comprometen cualquier análisis directo:

**Tabla 1**  
*Diagnóstico inicial de problemas de calidad detectados en la Capa Bronce*

| Problema de calidad detectado | Registros afectados | % sobre Bronce | Impacto en análisis descriptivo y predictivo |
| :--- | :---: | :---: | :--- |
| Duplicados exactos | 34.335 | 3,22 % | Inflación artificial de ingresos, unidades y frecuencias de compra. |
| `CustomerID` nulo o vacío | 243.007 | 22,77 % | Pérdida severa de cobertura si se elimina; impide atribución individual RFM. |
| `Description` nula o vacía | 4.382 | 0,41 % | Fragmentación en reportes de catálogo de productos. |
| Facturas canceladas (prefijo `'C'`) | 19.494 | 1,83 % | Distorsión de ventas brutas y conteo de pedidos efectivos. |
| `Quantity <= 0` o no numérica | 22.950 | 2,15 % | Mezcla devoluciones y ajustes de inventario con demanda comercial (mín. `-80.995`). |
| `Price <= 0` o no numérico | 6.207 | 0,58 % | Incluye entregas sin costo y 5 ajustes contables negativos (mín. `-£53.594,36`). |
| `StockCode` no-SKU (fuera de regex) | 6.093 | 0,57 % | Contamina ventas de producto con cargos administrativos (`POST`, `DOT`, `M`, `C2`, `D`, `BANK CHARGES`, `ADJUST`). |
| Países sin homologar (`EIRE`, `RSA`, `USA`, `Unspecified`) | 19.326 | 1,81 % | Fragmenta la agregación geográfica en mapas y rankings regionales. |

*Nota.* Elaboración propia a partir de la ejecución de la Celda 2 sobre `workspace.retail_u2.bronze_online_retail` (Chen, 2019).

`[INSERTAR CAPTURA: Figura 1 — Diagnóstico y Data Profile Nativo de la Capa Bronce (Antes) en Databricks]`

*Figura 1.* Perfilamiento inicial de distribuciones, nulidad (`22,77 %` en `CustomerID`) y anomalías sobre la tabla cruda `bronze_online_retail`.

---

## 4. Decisiones de Limpieza, Transformación y Preparación Analítica

Cada transformación implementada en PySpark (exclusivamente API de DataFrames `pyspark.sql.functions`) responde directamente a una anomalía diagnosticada en la sección anterior, priorizando la trazabilidad y la coherencia de negocio:

**Tabla 2**  
*Matriz de decisiones de limpieza, transformación y justificación técnica*

| Hallazgo / Problema | Técnica aplicada (Capa Plata / Oro) | Justificación técnica y de negocio |
| :--- | :--- | :--- |
| Filas idénticas repetidas (34.335) | `dropDuplicates()` exacto sobre Bronce. | Elimina el doble conteo de líneas transaccionales sin alterar compras legítimas distintas. |
| Formatos heterogéneos y modo ANSI Serverless | Conversión limpia de enteros desde `.xlsx` y casteos seguros `try_cast` / `try_to_timestamp`. | Evita errores de conversión estricta y previene la contaminación de códigos SKU numéricos con sufijos decimales `.0`. |
| `CustomerID` faltante (243.007; 22,77 %) | Imputación a `-1` y creación de columna `TipoCliente` (`Invitado` vs. `Registrado`). | **Evita descartar £2.412.878,44 en ingresos reales (13,49 % de las ventas netas)**, manteniendo transparencia entre clientes identificables y compras de invitados. |
| Inconsistencias léxicas y geográficas (19.326) | Normalización a mayúsculas, colapso de espacios, imputación de `Description` a `"SIN DESCRIPCION"` y homologación de países (`EIRE`→`Ireland`, `RSA`→`South Africa`, `USA`→`United States`, `Unspecified`→`No Especificado`). | Asegura integridad semántica en dimensiones de producto (`4.704` SKUs únicos) y geografía para BI. |
| Facturas `'C'` y cantidades negativas | Enrutamiento excluyente hacia `silver_devoluciones` (22.497 filas) con `MotivoDevolucion`. | Separa notas crédito y devoluciones de las ventas netas sin perder historial contable. |
| Precios/cantidades `<= 0` y `StockCode` no-SKU (`^[0-9]{5}[A-Za-z]*$`) | Aislamiento en `silver_cuarentena` (7.325 filas por reglas de integridad) con `MotivoCuarentena`. | Permite auditar cargos operativos (`POST`: 2.115; `DOT`: 1.444; `M`: 1.426) y errores de captura por separado. |
| Valores atípicos en `TotalVenta` | Doble estrategia: aislamiento en cuarentena de **1.038 outliers extremos (`> P99.9`, umbral = £745,00)** y bandera `EsOutlierModeradoIQR` (**81.095** registros marcados con límite superior $Q_3 + 1,5 \times \text{IQR} = £38,05$) en `silver_ventas`. | Elimina errores de digitación o pedidos extremos (hasta £168.469,60) que distorsionan promedios y escalas, mientras conserva compras mayoristas legítimas etiquetadas para análisis de sensibilidad. |
| Escalado heterogéneo para modelado predictivo | Cálculo de **Recencia, Frecuencia y Valor Monetario (RFM)** con **normalización Min-Max [0, 1]** en `gold_dim_clientes_rfm` aplicada **exclusivamente sobre los 5.844 clientes registrados (`CustomerID != -1`)**. | Prepara variables homogéneas para *clustering* o predicción de fuga evitando que el volumen agregado del bucket `Invitado (-1)` comprima la escala de clientes reales, manteniendo integridad referencial `1:*` en Power BI. |

*Nota.* Elaboración propia a partir del pipeline implementado en `notebooks/01_limpieza_online_retail_u2.ipynb`.

---

## 5. Validación Estadística y Auditoría de Calidad (Antes vs. Después)

Para dar cumplimiento riguroso a la gobernanza de datos, se estableció una **regla de conciliación exacta** verificada automáticamente mediante `assert` en PySpark:

$$\text{Bronce} = \text{Duplicados Eliminados} + \text{Silver Devoluciones} + \text{Silver Cuarentena} + \text{Silver Ventas} \quad (\text{Diferencia} = 0)$$

El balance obtenido confirmó la contabilización del **100,00 %** de los registros originales: de **1.067.371** filas crudas, se removieron **34.335** duplicados exactos (**3,22 %**), se derivaron **22.497** devoluciones (**2,11 %**), se aislaron **8.363** registros en cuarentena (**0,78 %**, compuestos por **7.325** por reglas de integridad y **1.038** outliers extremos `> P99.9`) y se certificaron **1.002.176** líneas limpias en `silver_ventas` (**93,89 %**), con **diferencia = 0**.

Adicionalmente, las **12 compuertas automáticas (`assert`)** de la Celda 4 verificaron con éxito la ausencia total de cantidades/precios no positivos, nulos en campos críticos, códigos no-SKU, facturas canceladas, países sin homologar y duplicados remanentes en Capa Plata, así como la unicidad estricta de claves primarias (`4.704` SKUs en `gold_dim_productos` y `5.845` registros en `gold_dim_clientes_rfm`) y el rango `[0, 1]` de las variables normalizadas en Capa Oro.

**Tabla 3**  
*Comparativa de indicadores de calidad y estadísticas descriptivas (Antes vs. Después)*

| Dimensión / Indicador | Antes (Capa Bronce) | Después (Capa Plata — `silver_ventas`) | Resultado / Verificación |
| :--- | :---: | :---: | :--- |
| Total de registros | 1.067.371 | 1.002.176 | Conciliado (93,89 % retenido; diferencia = 0) |
| Duplicados exactos | 34.335 | 0 | Eliminados al 100 % |
| Completitud global promedio (%) | 97,10 % | 100,00 % | +2,90 pp — Validado (`assert`) |
| Completitud de `CustomerID` (%) | 77,23 % | 100,00 % | +22,77 pp — Imputado (`-1 = Invitado`) |
| Facturas `'C'` / `Qty <= 0` / `Price <= 0` / No-SKU | 19.494 / 22.950 / 6.207 / 6.093 | 0 / 0 / 0 / 0 | Separadas en Devoluciones y Cuarentena |
| Países sin homologar | 19.326 | 0 | Homologados al 100 % |
| `Quantity` — Mín. / Máx. (Desv. Est.) | -80.995 / 80.995 (172,71) | 1 / 7.128 (43,64) | Eliminación de negativos y extremos |
| `Price` — Mín. / Máx. (Desv. Est.) (£) | -53.594,36 / 38.970,00 (123,55) | 0,03 / 649,50 (4,48) | Reducción de 96,4 % en desviación estándar |
| `TotalVenta` — Mín. / Máx. (£) | -168.469,60 / 168.469,60 | 0,06 / 745,00 | Rango estrictamente positivo y acotado a P99.9 |
| `TotalVenta` — Media / Desv. Est. (£) | 18,07 / 292,42 | 17,85 / 36,55 | **Reducción del 87,5 % en dispersión espuria** |
| `TotalVenta` — Mediana P50 (£) | 9,90 | 10,04 | Distribución comercial central estable |

*Nota.* Métricas extraídas de las tablas Delta `auditoria_calidad`, `auditoria_distribucion` y del perfilamiento descriptivo de las Celdas 2 y 4.

`[INSERTAR CAPTURA: Figura 2 — Auditoría de Calidad y Data Profile Nativo de la Capa Plata (Después) en Databricks]`

*Figura 2.* Validación automatizada (`12 asserts`), tabla `auditoria_calidad` y perfilamiento de `silver_ventas` confirmando 0 % de nulos y rangos estrictamente positivos.

`[INSERTAR CAPTURA: Figura 3 — Tablero Ejecutivo en Power BI (Vistas: Auditoría de Calidad, Ventas y Catálogo, y Segmentación RFM)]`

*Figura 3.* Aplicación analítica de cuatro vistas construida en Power BI Desktop (*Resumen General*, *Auditoría de Calidad*, *Ventas y Catálogo* y *Segmentación RFM*), reportando ventas netas de **£17.891.564,03** distribuidas en **39.312** facturas únicas, un ticket promedio de **£455,12**, **5.844** clientes registrados activos (donde el segmento *Campeones* —1.169 clientes— concentra £9.844.478,27, equivalente al **55,02 %** del ingreso; y los pedidos mayoristas atípicos marcados por IQR representan el **45,31 %**) y una participación de clientes invitados de **£2.412.878,44 (13,49 %)** sobre las ventas netas.

---

## 6. Conclusiones

1. **Veracidad cuantificable y cero pérdida silenciosa:** La aplicación de la arquitectura Medallón en Databricks Serverless transformó 1.067.371 registros crudos en 1.002.176 transacciones certificadas, elevando la completitud global del **97,10 % al 100,00 %** y reduciendo la desviación estándar de `TotalVenta` en un **87,5 %** (de £292,42 a £36,55) bajo conciliación matemática exacta (`diferencia = 0`).
2. **Decisiones guiadas por el valor de negocio:** Conservar las compras sin `CustomerID` mediante la categoría explícita `Invitado (-1)` preservó £2,41 millones en ventas reales (13,49 % del total), mientras que la doble estrategia para outliers (`1.038` extremos `> P99.9` en cuarentena y `81.095` moderados etiquetados por IQR) equilibró estabilidad estadística y visibilidad de compras mayoristas.
3. **Alistamiento para analítica descriptiva y predictiva:** La Capa Oro en esquema estrella (`gold_fact_ventas`, `gold_dim_productos`, `gold_dim_clientes_rfm`) habilitó la exportación de cinco archivos CSV listos para Power BI y dejó disponibles las métricas RFM normalizadas en `[0, 1]` sobre 5.844 clientes registrados, preparadas para algoritmos de segmentación (*K-Means*) o predicción de abandono (*churn*).
4. **Recomendación de gobernanza en origen:** Para reducir el costo recurrente de depuración, se recomienda incorporar validaciones en el sistema transaccional de comercio electrónico que exijan captura de identificador de cliente (o bandera explícita de *guest checkout*), separen los conceptos administrativos (`POST`, `DOT`, `BANK CHARGES`) del maestro de SKUs y estandaricen países bajo la norma ISO 3166.

---

## 7. Referencias

Armbrust, M., Das, T., Sun, L., Yavuz, B., Zhu, S., Murthy, M., Torres, J., van Hovell, H., Ionescu, A., Łuszczak, A., Świtakowski, M., Szafrański, M., Li, X., Ueshin, T., Mokhtar, M., Boncz, P., Ghodsi, A., Paranjpye, S., Senster, P., ... Zaharia, M. (2020). Delta Lake: High-performance ACID table storage over cloud object stores. *Proceedings of the VLDB Endowment*, *13*(12), 3411–3424. https://doi.org/10.14778/3415478.3415560

Chen, D. (2019). *Online Retail II* [Conjunto de datos]. UCI Machine Learning Repository. https://doi.org/10.24432/C5CG6D

DAMA International. (2017). *DAMA-DMBOK: Data management body of knowledge* (2.ª ed.). Technics Publications.

Zaharia, M., Xin, R. S., Wendell, P., Das, T., Armbrust, M., Dave, A., Meng, X., Rosen, J., Venkataraman, S., Franklin, M. J., Ghodsi, A., Gonzalez, J., Shenker, S., & Stoica, I. (2016). Apache Spark: A unified engine for big data processing. *Communications of the ACM*, *59*(11), 56–65. https://doi.org/10.1145/2934664
