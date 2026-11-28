# Guía UI/UX Ejecutiva, Modelado y Medidas DAX — Power BI Desktop

Esta guía permite construir el tablero ejecutivo **`powerbi/tablero_online_retail_u2.pbix`** (Equipo de trabajo Big Data 14 — Módulo Big Data CSE10C2) con acabado profesional en menos de 20 minutos, utilizando el kit de diseño ya incluido en `powerbi/`:

- **Tema JSON corporativo:** `powerbi/tema_ejecutivo_bigdata14.json`
- **Fondos HD 16:9 listos para aplicar (`Fondo del lienzo`):**
  - `powerbi/assets/bg_p1_auditoria_calidad.png` (fuente vectorial `.svg` incluida)
  - `powerbi/assets/bg_p2_comercial_rfm.png` (fuente vectorial `.svg` incluida)
- **Scripts Power Query (M) parametrizados con cultura `en-US`:** `powerbi/power_query_carga_5_tablas.m`

---

## 1. Carga Segura de los 5 CSV (Sin Errores de Decimales en Windows Español)

> **Regla crítica en Windows `es-CO`:** Spark exporta decimales con **punto** (`17.85`), mientras que Power BI en español espera coma. Usar el script de `powerbi/power_query_carga_5_tablas.m` con cultura **`"en-US"`** evita que `17.85` se convierta por error en `1785`.

1. Descarga los 5 archivos CSV desde Databricks (`Catalog → workspace → retail_u2 → Volumes → datos → exports/`) a tu carpeta local `E:\unipiloto-bigdata-u2\data\exports\`.
2. Abre **Power BI Desktop** → `Inicio` → `Transformar datos`.
3. Crea un parámetro (`Administrar parámetros` → `Nuevo parámetro`):
   - **Nombre:** `RutaExports` | **Tipo:** Texto | **Valor actual:** `E:\unipiloto-bigdata-u2\data\exports` *(cada integrante solo cambia esta ruta por la suya al editar)*.
4. Crea 5 **Consultas en blanco** (`Nuevo origen` → `Consulta en blanco`), nómbralas exactamente así y pega en el **Editor avanzado** su bloque de `powerbi/power_query_carga_5_tablas.m`:
   - `gold_fact_ventas`
   - `gold_dim_productos`
   - `gold_dim_clientes_rfm`
   - `auditoria_calidad`
   - `auditoria_distribucion`
5. Haz clic en **Cerrar y aplicar**.

---

## 2. Tabla de Calendario (`dim_calendario`) y Modelo en Estrella

### 2.1 Crear `dim_calendario` (`Modelado` → `Nueva tabla`)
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
> Selecciona `dim_calendario[MesCorto]` → `Ordenar por columna` → `AnioMesOrden`. Marca `dim_calendario` como **Tabla de fechas** (`Date`).

### 2.2 Relaciones exactas (Vista de Modelo)
Todas las relaciones son **uno a varios (`1:*`)** con dirección de filtro **única (Dimensión → Hechos)**:

| Tabla Origen (`1`) | Columna Origen | Tabla Destino (`*`) | Columna Destino | Cardinalidad | Filtro |
| :--- | :--- | :--- | :--- | :---: | :---: |
| `gold_dim_productos` | `StockCode` | `gold_fact_ventas` | `StockCode` | `1 : *` | Única |
| `gold_dim_clientes_rfm` | `CustomerID` | `gold_fact_ventas` | `CustomerID` | `1 : *` | Única |
| `dim_calendario` | `Date` | `gold_fact_ventas` | `FechaFactura` | `1 : *` | Única |

> `auditoria_calidad` y `auditoria_distribucion` **NO se relacionan** con el esquema estrella comercial; alimentan en exclusiva la Página 1.

---

## 3. Medidas DAX (Copiar y Pegar en tabla `_Medidas`)

Crea una tabla vacía `_Medidas` (`Inicio` → `Especificar datos`) y agrega las siguientes medidas:

### 3.1 Medidas de Auditoría de Calidad (Página 1)
```dax
Registros Antes (Bronce) = 
CALCULATE(MAX(auditoria_calidad[Valor_Antes_Bronce]), auditoria_calidad[Metrica] = "Total de registros")
```

```dax
Registros Despues (Silver) = 
CALCULATE(MAX(auditoria_calidad[Valor_Despues_Silver]), auditoria_calidad[Metrica] = "Total de registros")
```

```dax
% Registros Retenidos = 
DIVIDE([Registros Despues (Silver)], [Registros Antes (Bronce)], 0)
```

```dax
Duplicados Removidos = 
CALCULATE(MAX(auditoria_calidad[Valor_Antes_Bronce]), auditoria_calidad[Metrica] = "Duplicados exactos")
```

```dax
% Completitud Global Antes = 
DIVIDE(CALCULATE(MAX(auditoria_calidad[Valor_Antes_Bronce]), auditoria_calidad[Metrica] = "Completitud global promedio"), 100, 0)
```

```dax
% Completitud Global Despues = 
DIVIDE(CALCULATE(MAX(auditoria_calidad[Valor_Despues_Silver]), auditoria_calidad[Metrica] = "Completitud global promedio"), 100, 0)
```

```dax
% Completitud CustomerID Antes = 
DIVIDE(CALCULATE(MAX(auditoria_calidad[Valor_Antes_Bronce]), auditoria_calidad[Metrica] = "Completitud CustomerID"), 100, 0)
```

```dax
% Completitud CustomerID Despues = 
DIVIDE(CALCULATE(MAX(auditoria_calidad[Valor_Despues_Silver]), auditoria_calidad[Metrica] = "Completitud CustomerID"), 100, 0)
```

```dax
Subtitulo Retencion = 
FORMAT([% Registros Retenidos], "0.00%") & " retenido · Conciliación = 0"
```

```dax
Subtitulo Completitud Global = 
"Antes: " & FORMAT([% Completitud Global Antes], "0.00%") & "  →  +2,90 pp"
```

```dax
Subtitulo Completitud CustomerID = 
"Antes: " & FORMAT([% Completitud CustomerID Antes], "0.00%") & "  →  +22,77 pp (-1 Invitado)"
```

```dax
Color Barra Trazabilidad = 
SWITCH(
    SELECTEDVALUE(auditoria_distribucion[Categoria]),
    "Silver Ventas (Limpio)", "#0D9488",
    "Duplicados Eliminados", "#B91C1C",
    "Silver Devoluciones", "#D97706",
    "Silver Cuarentena (Reglas de Integridad)", "#475569",
    "Silver Cuarentena (Outliers > P99.9)", "#6366F1",
    "#0F2544"
)
```

```dax
Color Estado Validacion = 
VAR Estado = SELECTEDVALUE(auditoria_calidad[Estado_Validacion])
RETURN
SWITCH(
    TRUE(),
    CONTAINSSTRING(Estado, "Validado") || CONTAINSSTRING(Estado, "Corregido") || CONTAINSSTRING(Estado, "Homologado") || CONTAINSSTRING(Estado, "Conciliado"), "#0D9488",
    CONTAINSSTRING(Estado, "Imputado") || CONTAINSSTRING(Estado, "Etiquetado"), "#2563EB",
    "#D97706"
)
```

### 3.2 Medidas Comerciales y RFM (Página 2)
```dax
Ventas Netas = SUM(gold_fact_ventas[TotalVenta])
```

```dax
Unidades Vendidas = SUM(gold_fact_ventas[Quantity])
```

```dax
Facturas Unicas = DISTINCTCOUNT(gold_fact_ventas[Invoice])
```

```dax
Ticket Promedio = DIVIDE([Ventas Netas], [Facturas Unicas], 0)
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
CALCULATE([Ventas Netas], gold_fact_ventas[TipoCliente] = "Invitado")
```

```dax
% Participacion Invitados (Ventas) = 
DIVIDE([Ventas Clientes Invitados], [Ventas Netas], 0)
```

```dax
Lineas Outlier Moderado IQR = 
CALCULATE(COUNTROWS(gold_fact_ventas), gold_fact_ventas[EsOutlierModeradoIQR] = TRUE())
```

```dax
% Outliers Moderados IQR = 
DIVIDE([Lineas Outlier Moderado IQR], COUNTROWS(gold_fact_ventas), 0)
```

```dax
Color Segmento RFM = 
SWITCH(
    SELECTEDVALUE(gold_dim_clientes_rfm[SegmentoRFM]),
    "Campeones", "#0D9488",
    "Leales", "#2563EB",
    "Potenciales", "#6366F1",
    "Invitado", "#D97706",
    "En Riesgo", "#EA580C",
    "Inactivos", "#94A3B8",
    "#0F2544"
)
```

> **Formato de medidas:** `Ventas Netas`, `Ticket Promedio`, `Ventas Clientes Invitados` → `£ #,##0.00` (o `£ #,##0` en tarjetas con unidades automáticas); porcentajes → `0.00%`; conteos → `#,##0`.

---

## 4. Aplicación del Diseño UI/UX (Tema + Fondos + Coordenadas Exactas)

### Paso A — Importar el Tema Ejecutivo
1. En Power BI Desktop: pestaña **`Ver`** → flecha de **`Temas`** → **`Explorar temas`**.
2. Selecciona **`powerbi/tema_ejecutivo_bigdata14.json`**.
   - Esto configura automáticamente la paleta institucional, fuentes `Segoe UI`, tarjetas transparentes (para fundirse con las sombras del fondo HD), tablas limpias sin bordes verticales y encabezados azul marino `#0F2544`.

### Paso B — Aplicar los Fondos de Lienzo HD (16:9 `1280 × 720`)
1. Crea dos páginas: **`01 · Auditoría de Calidad`** y **`02 · Comercial y RFM`**.
2. En cada página (sin seleccionar ningún visual): panel **`Visualizaciones`** → **`Dar formato a la página del informe`**:
   - **`Configuración del lienzo`**: Tipo = `16:9` (`720 × 1280`).
   - **`Fondo del lienzo`**: Imagen → selecciona:
     - Página 1: `powerbi/assets/bg_p1_auditoria_calidad.png`
     - Página 2: `powerbi/assets/bg_p2_comercial_rfm.png`
   - **Ajuste de imagen:** `Ajustar` | **Transparencia:** `0%`.

### Paso C — Botones de Navegación Interactivos (En ambas páginas)
Inserta 2 botones **En blanco** (`Insertar` → `Botones` → `En blanco`) con fondo/borde/icono desactivados y **`Acción = Activado → Navegación de páginas`** exactamente sobre las píldoras del encabezado:
- **Botón 1 (Ir a Página 1):** `X=866`, `Y=22`, `Ancho=192`, `Alto=36` → Destino: `01 · Auditoría de Calidad`.
- **Botón 2 (Ir a Página 2):** `X=1068`, `Y=22`, `Ancho=188`, `Alto=36` → Destino: `02 · Comercial y RFM`.

---

### Paso D — Coordenadas Pixel-Exactas de Página 1 (`01 · Auditoría de Calidad`)

Selecciona cada visual y en **`General → Propiedades → Tamaño y Posición`** coloca estos valores exactos (encajan milimétricamente dentro de las tarjetas del fondo):

| Visual | Tipo | Campos / Configuración clave | X | Y | Ancho | Alto |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: |
| **KPI 1** | Tarjeta (nueva) | `[Registros Antes (Bronce)]` · Etiqueta: `REGISTROS BRONCE (ANTES)` · Subtítulo: `100,00% crudo UCI` | 32 | 102 | 218 | 88 |
| **KPI 2** | Tarjeta (nueva) | `[Registros Despues (Silver)]` · Etiqueta: `SILVER VENTAS (DESPUÉS)` · Etiqueta ref.: `[Subtitulo Retencion]` | 282 | 102 | 218 | 88 |
| **KPI 3** | Tarjeta (nueva) | `[Duplicados Removidos]` · Etiqueta: `DUPLICADOS ELIMINADOS` · Subtítulo: `3,22% sobre Bronce` | 532 | 102 | 218 | 88 |
| **KPI 4** | Tarjeta (nueva) | `[% Completitud Global Despues]` · Etiqueta: `COMPLETITUD GLOBAL` · Etiqueta ref.: `[Subtitulo Completitud Global]` | 782 | 102 | 218 | 88 |
| **KPI 5** | Tarjeta (nueva) | `[% Completitud CustomerID Despues]` · Etiqueta: `COMPLETITUD CUSTOMER ID` · Etiqueta ref.: `[Subtitulo Completitud CustomerID]` | 1032 | 102 | 216 | 88 |
| **Visual A** | Gráfico de barras agrupadas | **Título:** `Trazabilidad 100 % de Registros de Bronce` · Eje Y: `auditoria_distribucion[Categoria]` (ordenar por `Orden`) · Eje X: `Registros` · Tooltip: `Porcentaje_Sobre_Bronce` · **Color barras (fx):** Valor de campo → `[Color Barra Trazabilidad]` | 36 | 222 | 486 | 424 |
| **Visual B** | Tabla | **Título:** `Matriz Comparativa de Auditoría (Antes vs. Después)` · Columnas: `Metrica`, `Valor_Antes_Bronce`, `Valor_Despues_Silver`, `Variacion_Absoluta`, `Estado_Validacion` (ordenar por `Orden` asc.) · **Formato condicional color fuente en `Estado_Validacion`:** Valor de campo → `[Color Estado Validacion]` | 562 | 222 | 682 | 424 |

---

### Paso E — Coordenadas Pixel-Exactas de Página 2 (`02 · Comercial y RFM`)

| Visual | Tipo | Campos / Configuración clave | X | Y | Ancho | Alto |
| :--- | :--- | :--- | :---: | :---: | :---: | :---: |
| **Filtro 1** | Segmentación (Mosaico) | `dim_calendario[Anio]` (sin encabezado, selección múltiple) | 108 | 96 | 240 | 36 |
| **Filtro 2** | Segmentación (Mosaico) | `gold_fact_ventas[TipoCliente]` (`Registrado` / `Invitado`) | 364 | 96 | 240 | 36 |
| **Filtro 3** | Segmentación (Desplegable) | `gold_fact_ventas[Country]` (búsqueda habilitada) | 620 | 96 | 300 | 36 |
| **Filtro 4** | Segmentación (Mosaico) | `gold_fact_ventas[EsOutlierModeradoIQR]` (sensibilidad IQR) | 936 | 96 | 308 | 36 |
| **KPI 1** | Tarjeta (nueva) | `[Ventas Netas]` · Etiqueta: `VENTAS NETAS (£)` · Etiqueta ref.: `[Facturas Unicas]` (`39.312 facturas`) | 32 | 162 | 280 | 80 |
| **KPI 2** | Tarjeta (nueva) | `[Ticket Promedio]` · Etiqueta: `TICKET PROMEDIO POR FACTURA` | 344 | 162 | 280 | 80 |
| **KPI 3** | Tarjeta (nueva) | `[Clientes Activos (Registrados)]` · Etiqueta: `CLIENTES ACTIVOS (REGISTRADOS)` | 656 | 162 | 280 | 80 |
| **KPI 4** | Tarjeta (nueva) | `[% Participacion Invitados (Ventas)]` · Etiqueta: `PARTICIPACIÓN CLIENTES INVITADOS` · Etiqueta ref.: `[Ventas Clientes Invitados]` | 968 | 162 | 280 | 80 |
| **Visual C** | Gráfico de áreas | **Título:** `Evolución Mensual de Ventas Netas (2009–2011)` · Eje X: `dim_calendario[MesCorto]` · Eje Y: `[Ventas Netas]` · Color línea: `#2563EB` | 36 | 268 | 656 | 196 |
| **Visual D** | Gráfico de barras agrupadas | **Título:** `Top 10 Países por Ventas Netas (Homologados)` · Eje Y: `gold_fact_ventas[Country]` (Filtro Top N = 10 por `[Ventas Netas]`) · Eje X: `[Ventas Netas]` · Color: `#0F2544` | 732 | 268 | 512 | 196 |
| **Visual E** | Gráfico de barras agrupadas | **Título:** `Ingresos por Segmento RFM (Normalización Min-Max 0–1)` · Eje Y: `gold_dim_clientes_rfm[SegmentoRFM]` · Eje X: `[Ventas Netas]` · Tooltip: Recuento de `CustomerID`, Promedio de `RecenciaDias` · **Color barras (fx):** `[Color Segmento RFM]` | 36 | 494 | 584 | 202 |
| **Visual F** | Gráfico de barras agrupadas | **Título:** `Top 10 Productos por Ingresos (Catálogo Limpio)` · Eje Y: `gold_dim_productos[DescriptionPrincipal]` (Filtro Top N = 10 por `[Ventas Netas]`) · Eje X: `[Ventas Netas]` · Color: `#0D9488` | 660 | 494 | 584 | 202 |

---

## 5. Checklist Final de Calidad Visual (Antes de Tomar Capturas)
- [ ] En **Página 1**, verifica que `Registros Antes = 1,07 mill.` (`1.067.371`), `Silver Ventas = 1,00 mill.` (`1.002.176`), `Completitud Global = 100,00%` y `Completitud CustomerID = 100,00%`.
- [ ] En **Página 2** (sin filtros activos), verifica que `Ventas Netas = £17,89 mill.` (`£17.891.564,03`), `Ticket Promedio = £455,12`, `Clientes Activos = 5.844` y `% Invitados = 13,49%`.
- [ ] Guarda el tablero como **`powerbi/tablero_online_retail_u2.pbix`**.
- [ ] Toma capturas en pantalla completa de Página 1 y Página 2 en `docs/capturas/` para la **Figura 3** del informe técnico.
