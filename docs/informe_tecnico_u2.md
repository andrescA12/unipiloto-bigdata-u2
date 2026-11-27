# Informe Técnico — Unidad 2: Preparación y Limpieza de Datos sobre Online Retail II

> **Guía de formato antes de entregar (eliminar esta caja al exportar a Word/PDF):**
> - **Extensión obligatoria de la rúbrica:** entre **3 y 5 páginas** (sin exceder 5 páginas).
> - **Normas APA 7.ª edición:** fuente legible (Calibri 11 pt o Times New Roman 12 pt), márgenes de 2,54 cm, interlineado 1,15–1,5 (compacto para respetar el límite de 5 páginas), títulos numerados, tablas en formato APA (sin bordes verticales) y referencias con sangría francesa.
> - **Cómo completar:** reemplaza cada marcador `[PEGAR MÉTRICA DE DATABRICKS]` con los valores exactos de las Celdas 2, 3, 4 y 5, e inserta las capturas de `docs/capturas/` en cada marcador `[INSERTAR CAPTURA]`.

---

**Programa:** Especialización en Inteligencia Artificial — Universidad Piloto de Colombia  
**Asignatura / Unidad:** Big Data — Unidad 2: Preparación y Limpieza de Datos  
**Autores:** Andrés [Apellido] y Camilo [Apellido]  
**Fecha:** [Mes y Año]  

---

## 1. Introducción

La calidad de los datos constituye el cimiento operativo de cualquier iniciativa analítica o de inteligencia artificial. En el marco conceptual abordado en la Unidad 1 —especialmente en las **5V del Big Data**—, el **Volumen** carece de utilidad estratégica si no está respaldado por la **Veracidad** necesaria para generar **Valor** confiable para el negocio. Los conjuntos de datos transaccionales del mundo real suelen presentar duplicidades, registros incompletos, códigos administrativos mezclados con ventas, cancelaciones contables y valores atípicos que sesgan tanto los indicadores descriptivos como el entrenamiento de modelos predictivos (DAMA International, 2017).

El presente informe documenta el proceso integral de exploración, depuración, estandarización, validación estadística y modelado dimensional aplicado al conjunto de datos empresarial **Online Retail II** (Chen, 2019), compuesto por más de un millón de líneas transaccionales reales registradas entre diciembre de 2009 y diciembre de 2011 por un comercio minorista electrónico del Reino Unido. El objetivo técnico es garantizar un conjunto de datos limpio, auditado y trazable, habilitado simultáneamente para la analítica descriptiva en **Power BI Desktop** y para modelos predictivos de segmentación de clientes mediante ingeniería de características **RFM** normalizada.

---

## 2. Arquitectura Tecnológica y Gobernanza de Datos

Para procesar de forma reproducible y escalable el volumen transaccional del caso de estudio, se implementó un flujo híbrido moderno basado en control de versiones (**GitHub**), procesamiento distribuido con **Apache Spark (PySpark)** sobre **Databricks Free Edition** (cómputo *Serverless* y gobierno de metadatos con **Unity Catalog**) y consumo analítico en **Power BI Desktop** (Zaharia et al., 2016).

El pipeline adopta la **Arquitectura Medallón** sobre **Delta Lake** (Armbrust et al., 2020) en el esquema `workspace.retail_u2`:

1. **Capa Bronce (`bronze_online_retail`):** ingesta inmutable del archivo crudo `online_retail_II.csv` como texto plano (`inferSchema=False`), preservando los valores originales sin alteración para fines de auditoría y trazabilidad.
2. **Capa Plata (`silver_ventas`, `silver_devoluciones`, `silver_cuarentena`):** aplicación de deduplicación exacta, tipado seguro compatible con modo ANSI, estandarización de textos y países, imputación controlada y enrutamiento estrictamente excluyente bajo una política de **cero pérdida silenciosa**.
3. **Capa de Auditoría (`auditoria_calidad`, `auditoria_distribucion`):** consolidación automatizada de métricas comparativas *Antes vs. Después* y validación mediante 12 compuertas de calidad (`assert`).
4. **Capa Oro (`gold_fact_ventas`, `gold_dim_productos`, `gold_dim_clientes_rfm`):** modelado dimensional en **esquema estrella** y cálculo de atributos RFM con normalización **Min-Max [0, 1]** listos para algoritmos de aprendizaje automático.

---

## 3. Exploración y Diagnóstico Inicial de Calidad (Capa Bronce — Antes)

El conjunto de datos original cuenta con **`[PEGAR MÉTRICA DE DATABRICKS: n_bronce]`** registros distribuidos en ocho atributos: `Invoice`, `StockCode`, `Description`, `Quantity`, `InvoiceDate`, `Price`, `CustomerID` y `Country`. El perfilamiento inicial ejecutado en la Celda 2 del notebook reveló múltiples deficiencias de veracidad e integridad que comprometen cualquier análisis directo:

**Tabla 1**  
*Diagnóstico inicial de problemas de calidad detectados en la Capa Bronce*

| Problema de calidad detectado | Registros afectados | % sobre Bronce | Impacto en análisis descriptivo y predictivo |
| :--- | :---: | :---: | :--- |
| Duplicados exactos | `[PEGAR MÉTRICA]` | `[PEGAR %]` | Inflación artificial de ingresos, unidades y frecuencias de compra. |
| `CustomerID` nulo o vacío | `[PEGAR MÉTRICA]` | `[PEGAR %]` | Pérdida severa de cobertura si se elimina; impide atribución individual RFM. |
| `Description` nula o vacía | `[PEGAR MÉTRICA]` | `[PEGAR %]` | Fragmentación en reportes de catálogo de productos. |
| Facturas canceladas (prefijo `'C'`) | `[PEGAR MÉTRICA]` | `[PEGAR %]` | Distorsión de ventas brutas y conteo de pedidos efectivos. |
| `Quantity <= 0` o no numérica | `[PEGAR MÉTRICA]` | `[PEGAR %]` | Mezcla devoluciones y ajustes de inventario con demanda comercial. |
| `Price <= 0` o no numérico | `[PEGAR MÉTRICA]` | `[PEGAR %]` | Incluye entregas sin costo y ajustes contables (e. g., deudas incobrables). |
| `StockCode` no-SKU (fuera de regex) | `[PEGAR MÉTRICA]` | `[PEGAR %]` | Contamina ventas de producto con cargos administrativos (`POST`, `DOT`, `M`, `BANK CHARGES`). |
| Países sin homologar (`EIRE`, `RSA`, `USA`, `Unspecified`) | `[PEGAR MÉTRICA]` | `[PEGAR %]` | Fragmenta la agregación geográfica en mapas y rankings regionales. |

*Nota.* Elaboración propia a partir de la ejecución de la Celda 2 sobre `workspace.retail_u2.bronze_online_retail` (Chen, 2019).

`[INSERTAR CAPTURA: Figura 1 — Data Profile de la Capa Bronce (Antes) en Databricks]`

*Figura 1.* Perfilamiento inicial de distribuciones, nulidad y valores extremos sobre la tabla cruda `bronze_online_retail`.

---

## 4. Decisiones de Limpieza, Transformación y Preparación Analítica

Cada transformación implementada en PySpark (exclusivamente API de DataFrames `pyspark.sql.functions`) responde directamente a una anomalía diagnosticada en la sección anterior, priorizando la trazabilidad y la coherencia de negocio:

**Tabla 2**  
*Matriz de decisiones de limpieza, transformación y justificación técnica*

| Hallazgo / Problema | Técnica aplicada (Capa Plata / Oro) | Justificación técnica y de negocio |
| :--- | :--- | :--- |
| Filas idénticas repetidas | `dropDuplicates()` exacto sobre Bronce. | Elimina el doble conteo de líneas transaccionales sin alterar compras legítimas distintas. |
| Errores de formato en `CustomerID` (`13085.0`) y fechas | Casteos seguros `try_cast` y `try_to_timestamp` multi-formato (ANSI-safe). | Garantiza compatibilidad con Databricks Serverless y evita fallos por conversión estricta. |
| `CustomerID` faltante (~22 %) | Imputación a `-1` y creación de columna `TipoCliente` (`Invitado` vs. `Registrado`). | **Evita descartar más de una quinta parte de los ingresos reales**, manteniendo transparencia entre clientes identificables y compras de invitados. |
| Inconsistencias léxicas y geográficas | Normalización a mayúsculas, colapso de espacios, imputación de `Description` a `"SIN DESCRIPCION"` y homologación de países (`EIRE`→`Ireland`, `RSA`→`South Africa`, `USA`→`United States`, `Unspecified`→`No Especificado`). | Asegura integridad semántica en dimensiones de producto y geografía para BI. |
| Facturas `'C'` y cantidades negativas | Enrutamiento excluyente hacia `silver_devoluciones` con `MotivoDevolucion`. | Separa notas crédito y devoluciones de las ventas netas sin perder historial contable. |
| Precios/cantidades `<= 0` y `StockCode` no-SKU (`^[0-9]{5}[A-Za-z]*$`) | Aislamiento en `silver_cuarentena` con columna explícita `MotivoCuarentena`. | Permite auditar cargos operativos (`POST`, `M`, `ADJUST`) y errores de captura por separado. |
| Valores atípicos en `TotalVenta` | Doble estrategia: aislamiento en cuarentena de **outliers extremos (`> P99.9`, umbral = `[PEGAR P99.9]`)** y bandera `EsOutlierModeradoIQR` (regla $Q_3 + 1.5 \times \text{IQR}$) en `silver_ventas`. | Elimina errores de digitación o pedidos atípicos extremos que distorsionan promedios y escalas, mientras conserva compras mayoristas legítimas etiquetadas para análisis de sensibilidad. |
| Escalado heterogéneo para modelado predictivo | Cálculo de **Recencia, Frecuencia y Valor Monetario (RFM)** con **normalización Min-Max [0, 1]** en `gold_dim_clientes_rfm` aplicada **exclusivamente sobre clientes registrados (`CustomerID != -1`)**. | Prepara variables en escala homogénea para algoritmos sensibles a distancia (e. g., *K-Means*) evitando que el volumen agregado del bucket `Invitado (-1)` comprima la escala de clientes reales. |

*Nota.* Elaboración propia a partir del pipeline implementado en `notebooks/01_limpieza_online_retail_u2.ipynb`.

---

## 5. Validación Estadística y Auditoría de Calidad (Antes vs. Después)

Para dar cumplimiento riguroso a la gobernanza de datos, se estableció una **regla de conciliación exacta** verificada automáticamente mediante `assert` en PySpark:

$$\text{Bronce} = \text{Duplicados Eliminados} + \text{Silver Devoluciones} + \text{Silver Cuarentena} + \text{Silver Ventas} \quad (\text{Diferencia} = 0)$$

El balance obtenido confirmó la contabilización del **100,00 %** de los registros originales: de **`[PEGAR n_bronce]`** filas crudas, se removieron **`[PEGAR n_duplicados]`** duplicados exactos (**`[PEGAR %]`**), se derivaron **`[PEGAR n_devoluciones]`** devoluciones (**`[PEGAR %]`**), se aislaron **`[PEGAR n_cuarentena]`** registros en cuarentena (**`[PEGAR %]`**, incluyendo **`[PEGAR n_cuar_outliers]`** outliers extremos `> P99.9`) y se certificaron **`[PEGAR n_silver]`** líneas limpias en `silver_ventas` (**`[PEGAR %]`**), con **diferencia = 0**.

Adicionalmente, las **12 compuertas automáticas (`assert`)** de la Celda 4 verificaron con resultado exitoso la ausencia total de cantidades/precios no positivos, nulos en campos críticos, códigos no-SKU, facturas canceladas, países sin homologar y duplicados remanentes en Capa Plata, así como la unicidad estricta de claves primarias (`StockCode` y `CustomerID`) y el rango `[0, 1]` de las variables normalizadas en Capa Oro.

**Tabla 3**  
*Comparativa de indicadores de calidad y estadísticas descriptivas (Antes vs. Después)*

| Dimensión / Indicador | Antes (Capa Bronce) | Después (Capa Plata — `silver_ventas`) | Resultado / Verificación |
| :--- | :---: | :---: | :--- |
| Total de registros | `[PEGAR MÉTRICA]` | `[PEGAR MÉTRICA]` | Conciliado (diferencia = 0) |
| Duplicados exactos | `[PEGAR MÉTRICA]` | `0` | Eliminados al 100 % |
| Completitud global promedio (%) | `[PEGAR %]` | `100,00 %` | Validado (`assert`) |
| Completitud de `CustomerID` (%) | `[PEGAR %]` | `100,00 %` | Imputado (`-1 = Invitado`) |
| Anomalías de dominio (negativos, `<= 0`, `'C'`, no-SKU) | `[PEGAR MÉTRICA]` | `0` | Separadas en Devoluciones/Cuarentena |
| `TotalVenta` — Mínimo / Máximo (£) | `[PEGAR MIN]` / `[PEGAR MAX]` | `[PEGAR MIN]` / `[PEGAR MAX]` | Eliminación de negativos y extremos `> P99.9` |
| `TotalVenta` — Media / Desv. Estándar (£) | `[PEGAR MEDIA]` / `[PEGAR STD]` | `[PEGAR MEDIA]` / `[PEGAR STD]` | Reducción drástica de dispersión espuria |
| `TotalVenta` — Mediana (P50) (£) | `[PEGAR P50]` | `[PEGAR P50]` | Distribución comercial estable |

*Nota.* Métricas extraídas de las tablas Delta `auditoria_calidad`, `auditoria_distribucion` y del perfilamiento descriptivo de las Celdas 2 y 4.

`[INSERTAR CAPTURA: Figura 2 — Data Profile de la Capa Plata (Después) en Databricks]`

*Figura 2.* Distribución saneada de `silver_ventas` confirmando 0 % de nulos, rangos estrictamente positivos y homogeneidad tipológica.

`[INSERTAR CAPTURA: Figura 3 — Tablero Power BI (Página 1: Auditoría de Calidad y Página 2: Análisis Comercial y RFM)]`

*Figura 3.* Visualización en Power BI Desktop de la trazabilidad Antes vs. Después (Página 1) y del comportamiento comercial por país, producto y segmento RFM (Página 2), reportando ventas netas de **`[PEGAR VENTAS NETAS]`**, un ticket promedio de **`[PEGAR TICKET PROMEDIO]`**, **`[PEGAR CLIENTES ACTIVOS]`** clientes registrados activos y una participación de clientes invitados del **`[PEGAR % INVITADOS]`** sobre los ingresos.

---

## 6. Conclusiones

1. **Veracidad cuantificable y cero pérdida silenciosa:** La aplicación de la arquitectura Medallón en Databricks Serverless permitió transformar más de un millón de registros crudos en un activo analítico confiable, logrando **100 % de completitud** en los campos críticos y **0 % de anomalías de dominio** bajo una conciliación matemática exacta (`diferencia = 0`).
2. **Decisiones guiadas por el valor de negocio:** Conservar los registros sin `CustomerID` mediante la categoría explícita `Invitado (-1)` evitó sesgar los ingresos totales a la baja, mientras que la separación entre outliers extremos (`> P99.9` en cuarentena) y outliers moderados etiquetados por IQR equilibró estabilidad estadística y fidelidad frente a compras mayoristas.
3. **Alistamiento para analítica descriptiva y predictiva:** La Capa Oro en esquema estrella (`gold_fact_ventas`, `gold_dim_productos`, `gold_dim_clientes_rfm`) habilitó un tablero ejecutivo reproducible en Power BI y dejó disponibles las métricas RFM normalizadas en `[0, 1]` sobre clientes registrados, listas para alimentar modelos de segmentación (*clustering*) o predicción de fuga (*churn*) en fases posteriores.
4. **Recomendación de gobernanza en origen:** Para reducir el costo recurrente de limpieza, se recomienda implementar validaciones de entrada en el sistema transaccional de comercio electrónico que exijan captura de identificador de cliente (o bandera explícita de *guest checkout*), restrinjan códigos contables fuera del catálogo SKU y estandaricen países bajo el estándar ISO 3166.

---

## 7. Referencias

Armbrust, M., Das, T., Sun, L., Yavuz, B., Zhu, S., Murthy, M., Torres, J., van Hovell, H., Ionescu, A., Łuszczak, A., Świtakowski, M., Szafrański, M., Li, X., Ueshin, T., Mokhtar, M., Boncz, P., Ghodsi, A., Paranjpye, S., Senster, P., ... Zaharia, M. (2020). Delta Lake: High-performance ACID table storage over cloud object stores. *Proceedings of the VLDB Endowment*, *13*(12), 3411–3424. https://doi.org/10.14778/3415478.3415560

Chen, D. (2019). *Online Retail II* [Conjunto de datos]. UCI Machine Learning Repository. https://doi.org/10.24432/C5CG6D

DAMA International. (2017). *DAMA-DMBOK: Data management body of knowledge* (2.ª ed.). Technics Publications.

Zaharia, M., Xin, R. S., Wendell, P., Das, T., Armbrust, M., Dave, A., Meng, X., Rosen, J., Venkataraman, S., Franklin, M. J., Ghodsi, A., Gonzalez, J., Shenker, S., & Stoica, I. (2016). Apache Spark: A unified engine for big data processing. *Communications of the ACM*, *59*(11), 56–65. https://doi.org/10.1145/2934664
