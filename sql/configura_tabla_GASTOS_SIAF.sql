USE [SIAF_DB];
GO

/* 1. Si existe la tabla, la borramos para recrearla bien */
IF OBJECT_ID('dbo.GASTOS_SIAF', 'U') IS NOT NULL 
  DROP TABLE dbo.GASTOS_SIAF; 
GO

/* 2. Creamos la tabla "Tanque" (Blindada para textos largos) */
CREATE TABLE [dbo].[GASTOS_SIAF](
    [ANO_EJE] INT,
    [MES_EJE] INT,
    [NIVEL_GOBIERNO] VARCHAR(50),
    [NIVEL_GOBIERNO_NOMBRE] VARCHAR(MAX), -- MAX es vital
    [SECTOR] VARCHAR(50),
    [SECTOR_NOMBRE] VARCHAR(MAX),
    [PLIEGO] VARCHAR(50),
    [PLIEGO_NOMBRE] VARCHAR(MAX),
    [SEC_EJEC] VARCHAR(50),
    [EJECUTORA] VARCHAR(50),          -- Agregado porque a veces viene separado
    [EJECUTORA_NOMBRE] VARCHAR(MAX),
    [DEPARTAMENTO_EJECUTORA] VARCHAR(MAX),
    [DEPARTAMENTO_EJECUTORA_NOMBRE] VARCHAR(MAX),
    [PROVINCIA_EJECUTORA] VARCHAR(MAX),
    [PROVINCIA_EJECUTORA_NOMBRE] VARCHAR(MAX),
    [DISTRITO_EJECUTORA] VARCHAR(MAX),
    [DISTRITO_EJECUTORA_NOMBRE] VARCHAR(MAX),
    [SEC_FUNC] VARCHAR(50),
    [PROGRAMA_PPTO] VARCHAR(50),
    [PROGRAMA_PPTO_NOMBRE] VARCHAR(MAX),
    [TIPO_ACT_PROY] VARCHAR(50),
    [TIPO_ACT_PROY_NOMBRE] VARCHAR(MAX),
    [PRODUCTO_PROYECTO] VARCHAR(50),
    [PRODUCTO_PROYECTO_NOMBRE] VARCHAR(MAX),
    [ACTIVIDAD_ACCION_OBRA] VARCHAR(50),
    [ACTIVIDAD_ACCION_OBRA_NOMBRE] VARCHAR(MAX),
    [FUNCION] VARCHAR(50),
    [FUNCION_NOMBRE] VARCHAR(MAX),
    [DIVISION_FUNCIONAL] VARCHAR(50),
    [DIVISION_FUNCIONAL_NOMBRE] VARCHAR(MAX),
    [GRUPO_FUNCIONAL] VARCHAR(50),
    [GRUPO_FUNCIONAL_NOMBRE] VARCHAR(MAX),
    [META] VARCHAR(50),
    [FINALIDAD] VARCHAR(50),
    [META_NOMBRE] VARCHAR(MAX),
    [DEPARTAMENTO_META] VARCHAR(MAX),
    [DEPARTAMENTO_META_NOMBRE] VARCHAR(MAX),
    [FUENTE_FINANCIAMIENTO] VARCHAR(50),
    [FUENTE_FINANCIAMIENTO_NOMBRE] VARCHAR(MAX),
    [RUBRO] VARCHAR(50),
    [RUBRO_NOMBRE] VARCHAR(MAX),
    [TIPO_RECURSO] VARCHAR(50),
    [TIPO_RECURSO_NOMBRE] VARCHAR(MAX),
    [CATEGORIA_GASTO] VARCHAR(50),
    [CATEGORIA_GASTO_NOMBRE] VARCHAR(MAX),
    [TIPO_TRANSACCION] VARCHAR(MAX),
    [GENERICA] VARCHAR(50),
    [GENERICA_NOMBRE] VARCHAR(MAX),
    [SUBGENERICA] VARCHAR(50),
    [SUBGENERICA_NOMBRE] VARCHAR(MAX),
    [SUBGENERICA_DET] VARCHAR(50),
    [SUBGENERICA_DET_NOMBRE] VARCHAR(MAX),
    [ESPECIFICA] VARCHAR(50),
    [ESPECIFICA_NOMBRE] VARCHAR(MAX),
    [ESPECIFICA_DET] VARCHAR(50),
    [ESPECIFICA_DET_NOMBRE] VARCHAR(MAX),
    
    -- Montos
    [MONTO_PIA] DECIMAL(20, 2),
    [MONTO_PIM] DECIMAL(20, 2),
    [MONTO_CERTIFICADO] DECIMAL(20, 2),
    [MONTO_COMPROMETIDO_ANUAL] DECIMAL(20, 2),
    [MONTO_COMPROMETIDO] DECIMAL(20, 2),
    [MONTO_DEVENGADO] DECIMAL(20, 2),
    [MONTO_GIRADO] DECIMAL(20, 2)
) ON [PRIMARY];
GO

/* 3. Creamos el índice Columnstore para que vuele al consultar */
CREATE CLUSTERED COLUMNSTORE INDEX [CCI_GASTOS_SIAF] ON [dbo].[GASTOS_SIAF];
GO

--  Amiguitos nunca hagan select * a una tabla con millones de datos porque el archivo log colapsa 

-- SELECT * FROM dbo.GASTOS_SIAF

-- Limpieza del log:

use SIAF_DB;
GO

-- 1. Cambiar el modelo de recuperación a SIMPLE 
-- (Esto le dice a SQL: "No guardes histórico de cada insert, solo guarda la data final")
ALTER DATABASE [SIAF_DB] SET RECOVERY SIMPLE;
GO

-- 2. Identificar el nombre lógico del archivo de log
-- Ejecuta esto y mira la columna "Name" donde "type_desc" sea "LOG"

SELECT name, type_desc, physical_name, size/128.0 AS SizeMB
FROM sys.database_files;
GO

-- 3. Reducir el archivo de Log (Asumiendo que se llama 'SIAF_DB_log')
-- Si en el paso 2 te salió otro nombre (ej. 'SIAF_DB_log'), cámbialo aquí.
DBCC SHRINKFILE (N'SIAF_DB_log', 1);
GO

-- 4. Verificar espacio recuperado
EXEC sp_spaceused;
GO

USE [SIAF_DB];
GO
EXEC sp_spaceused N'dbo.GASTOS_SIAF';
GO

-- Acà hacemos un select controlado con top 100
SELECT TOP 100 * FROM dbo.GASTOS_SIAF
ORDER BY ANO_EJE ASC;

SELECT 
	ANO_EJE,
	FORMAT(SUM(MONTO_PIA), 'N2', 'es-PE') AS [PIA (S/)],
	FORMAT(SUM(MONTO_PIM),'N2', 'es-PE') AS [PIM (S/)],
	FORMAT(SUM(MONTO_COMPROMETIDO),'N2', 'es-PE') AS [COMPROMETIDO (S/)],
	FORMAT(SUM(MONTO_DEVENGADO), 'N2', 'es-PE') AS [DEVENGADO (S/)]
FROM dbo.GASTOS_SIAF
GROUP BY ANO_EJE
ORDER BY ANO_EJE;

-- % de Ejecución
USE [SIAF_DB];
GO

SELECT 
    ANO_EJE AS [Año],
    FORMAT(SUM(MONTO_PIA)/1000000, 'N0', N'es-PE') + ' M' AS [PIA (Millones S/)],
    FORMAT(SUM(MONTO_PIM)/1000000, 'N0', N'es-PE') + ' M' AS [PIM (Millones S/)],
    FORMAT(SUM(MONTO_DEVENGADO)/1000000, 'N0', N'es-PE') + ' M' AS [Devengado (Millones S/)],
    
    CAST(
        (SUM(MONTO_DEVENGADO) / NULLIF(SUM(MONTO_PIM), 0)) * 100 
        AS DECIMAL(10,1)
    ) AS [% Avance]
FROM dbo.GASTOS_SIAF
GROUP BY ANO_EJE
ORDER BY ANO_EJE DESC;   


-- ANEXO: El siguiente script es solo para corregir el error generado por abrir el csv en excel y darle guardar. Truncó la cantidad de datos y los rebajó al millón de filas que puede manejar excel

USE SIAF_DB;
GO

-- 1) Verificamos cuantas filas hay en 2021 antes de borrar
select count(*) from dbo.GASTOS_SIAF where ANO_EJE = 2021;

-- 2) Borramos los datos de 2021 (por el truncado)
delete from dbo.GASTOS_SIAF where ANO_EJE = 2021;
go

-- verificar cuantas filas ahora hay en 2021
select FORMAT(count(*), 'N2', 'es-PE') from dbo.GASTOS_SIAF where ANO_EJE = 2021;