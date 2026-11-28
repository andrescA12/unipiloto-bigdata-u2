// ==============================================================================
// SCRIPTS POWER QUERY (M) — CARGA LIMPIA Y PORTABLE DE LOS 5 CSV (CULTURA en-US)
// Equipo de trabajo Big Data 14 — Big Data (CSE10C2) — UniPiloto
//
// IMPORTANTE: En Windows/Power BI en español (es-CO), los CSV de Spark usan
// punto (.) como separador decimal. Usar cultura "en-US" evita que 17.85 se
// convierta por error en 1785.
//
// CÓMO USARLO (2 minutos):
// 1. En Power BI Desktop: Transformar datos -> Administrar parámetros -> Nuevo parámetro:
//      Nombre: RutaExports
//      Tipo: Texto
//      Valor actual: E:\unipiloto-bigdata-u2\data\exports
// 2. Crea 5 "Consultas en blanco", abre el Editor avanzado en cada una y pega
//    el bloque correspondiente de abajo.
// ==============================================================================


// ------------------------------------------------------------------------------
// CONSULTA 1: gold_fact_ventas
// ------------------------------------------------------------------------------
let
    Origen = Csv.Document(File.Contents(RutaExports & "\gold_fact_ventas.csv"), [Delimiter=",", Columns=15, Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Encabezados = Table.PromoteHeaders(Origen, [PromoteAllScalars=true]),
    Tipos = Table.TransformColumnTypes(
        Encabezados,
        {
            {"VentaKey", Int64.Type},
            {"Invoice", type text},
            {"InvoiceDate", type datetimezone},
            {"FechaFactura", type date},
            {"Anio", Int64.Type},
            {"Mes", Int64.Type},
            {"AnioMes", type text},
            {"StockCode", type text},
            {"CustomerID", Int64.Type},
            {"TipoCliente", type text},
            {"Country", type text},
            {"Quantity", Int64.Type},
            {"Price", type number},
            {"TotalVenta", type number},
            {"EsOutlierModeradoIQR", type logical}
        },
        "en-US"
    )
in
    Tipos


// ------------------------------------------------------------------------------
// CONSULTA 2: gold_dim_productos
// ------------------------------------------------------------------------------
let
    Origen = Csv.Document(File.Contents(RutaExports & "\gold_dim_productos.csv"), [Delimiter=",", Columns=9, Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Encabezados = Table.PromoteHeaders(Origen, [PromoteAllScalars=true]),
    Tipos = Table.TransformColumnTypes(
        Encabezados,
        {
            {"StockCode", type text},
            {"DescriptionPrincipal", type text},
            {"PrecioPromedio", type number},
            {"PrecioMin", type number},
            {"PrecioMax", type number},
            {"UnidadesVendidas", Int64.Type},
            {"IngresoTotal", type number},
            {"NumFacturas", Int64.Type},
            {"NumClientes", Int64.Type}
        },
        "en-US"
    )
in
    Tipos


// ------------------------------------------------------------------------------
// CONSULTA 3: gold_dim_clientes_rfm
// ------------------------------------------------------------------------------
let
    Origen = Csv.Document(File.Contents(RutaExports & "\gold_dim_clientes_rfm.csv"), [Delimiter=",", Columns=15, Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Encabezados = Table.PromoteHeaders(Origen, [PromoteAllScalars=true]),
    Tipos = Table.TransformColumnTypes(
        Encabezados,
        {
            {"CustomerID", Int64.Type},
            {"TipoCliente", type text},
            {"PrimeraCompra", type date},
            {"UltimaCompra", type date},
            {"RecenciaDias", Int64.Type},
            {"Frecuencia", Int64.Type},
            {"ValorMonetario", type number},
            {"UnidadesTotales", Int64.Type},
            {"TicketPromedio", type number},
            {"PaisPrincipal", type text},
            {"Recencia_Norm", type number},
            {"Frecuencia_Norm", type number},
            {"Monetario_Norm", type number},
            {"ScoreRFM_Compuesto", type number},
            {"SegmentoRFM", type text}
        },
        "en-US"
    )
in
    Tipos


// ------------------------------------------------------------------------------
// CONSULTA 4: auditoria_calidad
// ------------------------------------------------------------------------------
let
    Origen = Csv.Document(File.Contents(RutaExports & "\auditoria_calidad.csv"), [Delimiter=",", Columns=7, Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Encabezados = Table.PromoteHeaders(Origen, [PromoteAllScalars=true]),
    Tipos = Table.TransformColumnTypes(
        Encabezados,
        {
            {"Orden", Int64.Type},
            {"Metrica", type text},
            {"Valor_Antes_Bronce", type number},
            {"Valor_Despues_Silver", type number},
            {"Variacion_Absoluta", type number},
            {"Unidad", type text},
            {"Estado_Validacion", type text}
        },
        "en-US"
    )
in
    Tipos


// ------------------------------------------------------------------------------
// CONSULTA 5: auditoria_distribucion
// ------------------------------------------------------------------------------
let
    Origen = Csv.Document(File.Contents(RutaExports & "\auditoria_distribucion.csv"), [Delimiter=",", Columns=4, Encoding=65001, QuoteStyle=QuoteStyle.Csv]),
    Encabezados = Table.PromoteHeaders(Origen, [PromoteAllScalars=true]),
    Tipos = Table.TransformColumnTypes(
        Encabezados,
        {
            {"Orden", Int64.Type},
            {"Categoria", type text},
            {"Registros", Int64.Type},
            {"Porcentaje_Sobre_Bronce", type number}
        },
        "en-US"
    )
in
    Tipos
