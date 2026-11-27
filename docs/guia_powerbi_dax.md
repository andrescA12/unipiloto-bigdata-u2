# Guía de Modelado, Medidas DAX y Diseño de Tablero — Power BI Desktop

Esta guía detalla la construcción del anexo analítico (`powerbi/tablero_online_retail_u2.pbix`) a partir de los **5 archivos CSV** exportados desde la Celda 6 del notebook en Databricks (`/Volumes/workspace/retail_u2/datos/exports/`).

---

## 1. Carga de Datos e Importación de CSV

En **Power BI Desktop** (`Inicio` → `Obtener datos` → `Texto o CSV`), carga los 5 archivos desde tu carpeta local `data/exports/` verificando **Origen del archivo: `65001: Unicode (UTF-8)`** y **Delimitador: Coma**:

1. `gold_fact_ventas.csv` → Tabla de hechos comercial (Capa Oro).
2. `gold_dim_productos.csv` → Dimensión de productos con SKU único.
3. `gold_dim_clientes_rfm.csv` → Dimensión de clientes con métricas RFM y normalización Min-Max 0–1 (incluye `CustomerID = -1` para `Invitado`).
4. `auditoria_calidad.csv` → Métricas Antes vs. Después (independiente).
5. `auditoria_distribucion.csv` → Trazabilidad 100 % de los registros de Bronce (independiente).

### Verificación rápida en Power Query (Tipos de Datos)
- `gold_fact_ventas`: `VentaKey` (Entero), `FechaFactura` (Fecha), `InvoiceDate` (Fecha/Hora), `Anio`/`Mes`/`Quantity`/`CustomerID` (Entero), `Price`/`TotalVenta` (Número decimal), `EsOutlierModeradoIQR` (Verdadero/Falso).
- `gold_dim_productos`: `StockCode` (Texto), `PrecioPromedio`/`PrecioMin`/`PrecioMax`/`IngresoTotal` (Número decimal), `UnidadesVendidas`/`NumFacturas`/`NumClientes` (Entero).
- `gold_dim_clientes_rfm`: `CustomerID`/`RecenciaDias`/`Frecuencia`/`UnidadesTotales` (Entero), `PrimeraCompra`/`UltimaCompra` (Fecha), `ValorMonetario`/`TicketPromedio`/`Recencia_Norm`/`Frecuencia_Norm`/`Monetario_Norm`/`ScoreRFM_Compuesto` (Número decimal).
- `auditoria_calidad`: `Orden` (Entero), `Valor_Antes_Bronce`/`Valor_Despues_Silver`/`Variacion_Absoluta` (Número decimal).
- `auditoria_distribucion`: `Orden`/`Registros` (Entero), `Porcentaje_Sobre_Bronce` (Número decimal).

---

## 2. Tabla de Calendario Recomendada (`dim_calendario`)

Crea una nueva tabla calculada (`Modelado` → `Nueva tabla`) para habilitar inteligencia de tiempo y gráficos mensuales ordenados cronológicamente:

```dax
dim_calendario = 
VAR FechaMin = MIN(gold_fact_ventas[FechaFactura])
VAR FechaMax = MAX(gold_fact_ventas[FechaFactura])
RETURN
ADDCOLUMNS(
    CALENDAR(FechaMin, FechaMax),
    "Anio", YEAR([Date]),
    "NumMes", MONTH([Date]),
    "NombreMes", FORMAT([Date], "mmmm", "es-ES"),
    "MesCorto", FORMAT([Date], "mmm yyyy", "es-ES"),
    "AnioMesOrden", YEAR([Date]) * 100 + MONTH([Date]),
    "Trimestre", "T" & FORMAT([Date], "Q")
)
```

> **Ordenación importante:** Selecciona la columna `MesCorto` → `Ordenar por columna` → `AnioMesOrden`. Marca la tabla `dim_calendario` como **Tabla de fechas** usando la columna `Date`.

---

## 3. Relaciones Exactas del Modelo en Estrella

Configura en la **Vista de Modelo** las siguientes relaciones (todas de **uno a varios `1:*`** con dirección de filtro **única** de la dimensión hacia la tabla de hechos):

| Tabla Origen (Lado `1`) | Columna Origen | Tabla Destino (Lado `*`) | Columna Destino | Cardinalidad | Dirección de Filtro |
| :--- | :--- | :--- | :--- | :---: | :---: |
| `gold_dim_productos` | `StockCode` | `gold_fact_ventas` | `StockCode` | `1 : *` | Única (Dim → Fact) |
| `gold_dim_clientes_rfm` | `CustomerID` | `gold_fact_ventas` | `CustomerID` | `1 : *` | Única (Dim → Fact) |
| `dim_calendario` | `Date` | `gold_fact_ventas` | `FechaFactura` | `1 : *` | Única (Dim → Fact) |

> **Tablas desconectadas intencionalmente (Auditoría):**  
> `auditoria_calidad` y `auditoria_distribucion` **NO** se relacionan con el esquema estrella comercial; alimentan de manera exclusiva los KPIs y visuales de trazabilidad de la **Página 1 (Auditoría de Calidad)**.

---

## 4. Medidas DAX Listas para Copiar y Pegar

Crea una tabla contenedora vacía llamada `_Medidas` (`Inicio` → `Especificar datos` → Nombre: `_Medidas`) y agrega las siguientes medidas organizadas en dos carpetas de visualización (**`01_Auditoría_Calidad`** y **`02_Comercial_RFM`**).

### 4.1 Medidas de Auditoría de Calidad (Página 1)

```dax
Registros Antes (Bronce) = 
CALCULATE(
    MAX(auditoria_calidad[Valor_Antes_Bronce]),
    auditoria_calidad[Metrica] = "Total de registros"
)
```

```dax
Registros Despues (Silver) = 
CALCULATE(
    MAX(auditoria_calidad[Valor_Despues_Silver]),
    auditoria_calidad[Metrica] = "Total de registros"
)
```

```dax
% Registros Retenidos = 
DIVIDE(
    [Registros Despues (Silver)],
    [Registros Antes (Bronce)],
    0
)
```

```dax
Duplicados Removidos = 
CALCULATE(
    MAX(auditoria_calidad[Valor_Antes_Bronce]),
    auditoria_calidad[Metrica] = "Duplicados exactos"
)
```

```dax
% Completitud Global Antes = 
DIVIDE(
    CALCULATE(
        MAX(auditoria_calidad[Valor_Antes_Bronce]),
        auditoria_calidad[Metrica] = "Completitud global promedio"
    ),
    100,
    0
)
```

```dax
% Completitud Global Despues = 
DIVIDE(
    CALCULATE(
        MAX(auditoria_calidad[Valor_Despues_Silver]),
        auditoria_calidad[Metrica] = "Completitud global promedio"
    ),
    100,
    0
)
```

```dax
% Completitud CustomerID Antes = 
DIVIDE(
    CALCULATE(
        MAX(auditoria_calidad[Valor_Antes_Bronce]),
        auditoria_calidad[Metrica] = "Completitud CustomerID"
    ),
    100,
    0
)
```

```dax
% Completitud CustomerID Despues = 
DIVIDE(
    CALCULATE(
        MAX(auditoria_calidad[Valor_Despues_Silver]),
        auditoria_calidad[Metrica] = "Completitud CustomerID"
    ),
    100,
    0
)
```

```dax
Mejora Completitud CustomerID (pp) = 
([% Completitud CustomerID Despues] - [% Completitud CustomerID Antes]) * 100
```

```dax
Total Anomalias Gestionadas = 
[Registros Antes (Bronce)] - [Registros Despues (Silver)]
```

### 4.2 Medidas Comerciales y RFM (Página 2)

```dax
Ventas Netas = 
SUM(gold_fact_ventas[TotalVenta])
```

```dax
Unidades Vendidas = 
SUM(gold_fact_ventas[Quantity])
```

```dax
Facturas Unicas = 
DISTINCTCOUNT(gold_fact_ventas[Invoice])
```

```dax
Ticket Promedio = 
DIVIDE(
    [Ventas Netas],
    [Facturas Unicas],
    0
)
```

```dax
Clientes Activos (Registrados) = 
CALCULATE(
    DISTINCTCOUNT(gold_fact_ventas[CustomerID]),
    gold_fact_ventas[TipoCliente] = "Registrado"
)
```

```dax
Ventas Clientes Invitados = 
CALCULATE(
    [Ventas Netas],
    gold_fact_ventas[TipoCliente] = "Invitado"
)
```

```dax
% Participacion Invitados (Ventas) = 
DIVIDE(
    [Ventas Clientes Invitados],
    [Ventas Netas],
    0
)
```

```dax
% Participacion Invitados (Lineas) = 
DIVIDE(
    CALCULATE(
        COUNTROWS(gold_fact_ventas),
        gold_fact_ventas[TipoCliente] = "Invitado"
    ),
    COUNTROWS(gold_fact_ventas),
    0
)
```

```dax
Lineas Outlier Moderado IQR = 
CALCULATE(
    COUNTROWS(gold_fact_ventas),
    gold_fact_ventas[EsOutlierModeradoIQR] = TRUE()
)
```

```dax
% Outliers Moderados IQR = 
DIVIDE(
    [Lineas Outlier Moderado IQR],
    COUNTROWS(gold_fact_ventas),
    0
)
```

> **Formato sugerido de medidas:**
> - `Ventas Netas`, `Ticket Promedio`, `Ventas Clientes Invitados`: Moneda (`£ #,##0.00` — el dataset Online Retail II es de un minorista del Reino Unido en libras esterlinas GBP).
> - `% ...`: Porcentaje con 2 decimales (`0.00%`).
> - Conteos (`Registros ...`, `Duplicados Removidos`, `Facturas Unicas`, `Clientes Activos`): Número entero con separador de miles (`#,##0`).

---

## 5. Diseño Exacto del Dashboard (2 Páginas — Lienzo 16:9 `1280 × 720`)

### Paleta Corporativa Sugerida
- **Azul oscuro (encabezados / Bronce):** `#1B365D`
- **Verde esmeralda (Silver limpio / validado):** `#1E8449`
- **Ámbar / Naranja (Cuarentena / Invitados):** `#D97706`
- **Rojo institucional (Devoluciones / Anomalías):** `#C0392B`
- **Gris neutro (fondos de tarjetas):** `#F4F6F9`

---

### Página 1: Auditoría de Calidad (Antes vs. Después)
*Objetivo: Evidenciar con rigor cuantitativo el criterio de **Validación de Calidad (30 % de la rúbrica)** y la conciliación exacta (`diferencia = 0`).*

```text
+----------------------------------------------------------------------------------+
| ENCABEZADO: Auditoría de Calidad de Datos — Online Retail II (Antes vs. Después) |
+---------------+---------------+---------------+----------------+-----------------+
| KPI 1         | KPI 2         | KPI 3         | KPI 4          | KPI 5           |
| Reg. Bronce   | Reg. Silver   | Duplicados    | Completitud    | Completitud     |
| (Antes)       | (Después)     | Removidos     | Global: A -> D | CustomerID: A->D|
+---------------+---------------+---------------+----------------+-----------------+
| VISUAL A (Izquierda — 45 % ancho)             | VISUAL B (Derecha — 55 % ancho)  |
| Barras horizontales: Trazabilidad 100 %       | Tabla Comparativa de Auditoría   |
| (auditoria_distribucion)                      | (auditoria_calidad ordenada por  |
| - Silver Ventas (Limpio)                      |  Orden: Métrica | Antes | Después|
| - Duplicados Eliminados                       |  | Variación | Estado)           |
| - Silver Devoluciones                         | con formato condicional verde en |
| - Cuarentena (Reglas) / (Outliers > P99.9)    | Estado_Validacion                |
+-----------------------------------------------+----------------------------------+
| PIE DE PÁGINA (Nota de Gobernanza):                                              |
| "Regla de conciliación verificada en Databricks (assert):                        |
|  Bronce = Duplicados + Devoluciones + Cuarentena + Silver Ventas (Diferencia = 0)"|
+----------------------------------------------------------------------------------+
```

- **Fila superior (5 Tarjetas KPI):**
  1. `Registros Antes (Bronce)`
  2. `Registros Despues (Silver)` (subtítulo con `% Registros Retenidos`)
  3. `Duplicados Removidos`
  4. `% Completitud Global Antes` vs. `% Completitud Global Despues` (tarjeta nueva con etiqueta de referencia)
  5. `% Completitud CustomerID Antes` vs. `% Completitud CustomerID Despues` (destacando el salto a `100.00%` por imputación controlada a `-1`)
- **Visual A (Gráfico de barras apiladas/horizontales):**
  - Eje Y: `auditoria_distribucion[Categoria]` (ordenado por `Orden`).
  - Eje X: `auditoria_distribucion[Registros]`.
  - Etiquetas de datos: valor + `auditoria_distribucion[Porcentaje_Sobre_Bronce]` en tooltip/detalle.
- **Visual B (Tabla detallada de auditoría):**
  - Columnas: `Metrica`, `Valor_Antes_Bronce`, `Valor_Despues_Silver`, `Variacion_Absoluta`, `Unidad`, `Estado_Validacion`.
  - Ordenar por `auditoria_calidad[Orden]` ascendente.

---

### Página 2: Análisis Comercial y Segmentación RFM
*Objetivo: Demostrar que la Capa Oro en esquema estrella y las variables RFM normalizadas están listas para toma de decisiones comerciales y modelado predictivo.*

```text
+----------------------------------------------------------------------------------+
| ENCABEZADO: Análisis Comercial y Segmentación RFM   [Año] [País] [TipoCliente]   |
+-------------------+-------------------+--------------------+---------------------+
| KPI 1             | KPI 2             | KPI 3              | KPI 4               |
| Ventas Netas (£)  | Ticket Promedio   | Clientes Activos   | % Partic. Invitados |
+-------------------+-------------------+--------------------+---------------------+
| VISUAL C (Izquierda — 55 % ancho)             | VISUAL D (Derecha — 45 % ancho)  |
| Gráfico de Área/Líneas: Evolución Mensual     | Barras horizontales: Top 10      |
| Eje X: dim_calendario[MesCorto]               | Países por Ventas Netas          |
| Eje Y: [Ventas Netas]                         | (evidencia países homologados:   |
|                                               |  Ireland, South Africa, US...)   |
+-----------------------------------------------+----------------------------------+
| VISUAL E (Izquierda — 50 % ancho)             | VISUAL F (Derecha — 50 % ancho)  |
| Barras/Treemap: Segmentación RFM              | Barras horizontales: Top 10      |
| Eje: gold_dim_clientes_rfm[SegmentoRFM]       | Productos por Ventas Netas       |
| Valores: [Ventas Netas] y Recuento de         | Eje Y: DescriptionPrincipal      |
| CustomerID en tooltip                         | Eje X: [Ventas Netas]            |
+-----------------------------------------------+----------------------------------+
```

- **Segmentadores (Barra superior derecha):**
  - `dim_calendario[Anio]` (mosaico horizontal: `2009`, `2010`, `2011`).
  - `gold_fact_ventas[TipoCliente]` (`Registrado` / `Invitado`).
  - `gold_fact_ventas[EsOutlierModeradoIQR]` (permite analizar sensibilidad con y sin outliers moderados IQR).
  - `gold_fact_ventas[Country]` (desplegable con búsqueda).
- **Recomendación para captura del informe:** Toma una captura completa de la **Página 1** y otra de la **Página 2** (sin filtros restrictivos aplicados) y guárdalas en `docs/capturas/`.
