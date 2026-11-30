USE [HospitalBD];
GO
SET XACT_ABORT ON;
SET ANSI_NULLS ON;
SET ANSI_PADDING ON;
SET ANSI_WARNINGS ON;
SET ARITHABORT ON;
SET CONCAT_NULL_YIELDS_NULL ON;
SET QUOTED_IDENTIFIER ON;
SET NUMERIC_ROUNDABORT OFF;
BEGIN TRY
    BEGIN TRANSACTION;

    IF COL_LENGTH(N'dbo.Patients', N'Паспорт') IS NULL
        ALTER TABLE dbo.Patients ADD [Паспорт] nvarchar(11) NULL;
    IF COL_LENGTH(N'dbo.Patients', N'Полис_ОМС') IS NULL
        ALTER TABLE dbo.Patients ADD [Полис_ОМС] nvarchar(16) NULL;
    IF COL_LENGTH(N'dbo.Patients', N'ИНН') IS NULL
        ALTER TABLE dbo.Patients ADD [ИНН] nvarchar(12) NULL;
    IF COL_LENGTH(N'dbo.Patients', N'СНИЛС') IS NULL
        ALTER TABLE dbo.Patients ADD [СНИЛС] nvarchar(14) NULL;
    IF COL_LENGTH(N'dbo.Patients', N'Телефон') IS NULL
        ALTER TABLE dbo.Patients ADD [Телефон] nvarchar(18) NULL;

    -- Only missing values are populated. Existing values are never overwritten.
    -- All generated identifiers are fictional teaching examples, not verified documents.
    EXEC sys.sp_executesql N'
        IF EXISTS (SELECT 1 FROM dbo.Patients WHERE [Id_пациента] < 1 OR [Id_пациента] > 999999)
            THROW 51001, N''Нужен отдельный набор учебных реквизитов для этих идентификаторов.'', 1;

        UPDATE p SET
            [Паспорт] = CASE WHEN NULLIF(LTRIM(RTRIM([Паспорт])), N'''') IS NULL
                THEN N''0000 '' + n.SixDigits ELSE [Паспорт] END,
            [Полис_ОМС] = CASE WHEN NULLIF(LTRIM(RTRIM([Полис_ОМС])), N'''') IS NULL
                THEN N''0000000000'' + n.SixDigits ELSE [Полис_ОМС] END,
            [ИНН] = CASE WHEN NULLIF(LTRIM(RTRIM([ИНН])), N'''') IS NULL
                THEN N''000000'' + n.SixDigits ELSE [ИНН] END,
            [СНИЛС] = CASE WHEN NULLIF(LTRIM(RTRIM([СНИЛС])), N'''') IS NULL
                THEN N''000-'' + LEFT(n.SixDigits,3) + N''-'' + RIGHT(n.SixDigits,3) + N'' 00'' ELSE [СНИЛС] END,
            [Телефон] = CASE WHEN NULLIF(LTRIM(RTRIM([Телефон])), N'''') IS NULL
                THEN N''+7 (000) 0'' + LEFT(n.SixDigits,2) + N''-'' + SUBSTRING(n.SixDigits,3,2) + N''-'' + RIGHT(n.SixDigits,2) ELSE [Телефон] END
        FROM dbo.Patients p
        CROSS APPLY (SELECT RIGHT(N''000000'' + CONVERT(nvarchar(10),p.[Id_пациента]),6) AS SixDigits) n
        WHERE NULLIF(LTRIM(RTRIM([Паспорт])),N'''') IS NULL
           OR NULLIF(LTRIM(RTRIM([Полис_ОМС])),N'''') IS NULL
           OR NULLIF(LTRIM(RTRIM([ИНН])),N'''') IS NULL
           OR NULLIF(LTRIM(RTRIM([СНИЛС])),N'''') IS NULL
           OR NULLIF(LTRIM(RTRIM([Телефон])),N'''') IS NULL;
    ';

    IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name=N'CHK_Patients_PassportFormat' AND parent_object_id=OBJECT_ID(N'dbo.Patients'))
        EXEC(N'ALTER TABLE dbo.Patients WITH CHECK ADD CONSTRAINT CHK_Patients_PassportFormat CHECK ([Паспорт] IS NULL OR (LEN([Паспорт])=11 AND [Паспорт] LIKE N''[0-9][0-9][0-9][0-9] [0-9][0-9][0-9][0-9][0-9][0-9]''));');
    IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name=N'CHK_Patients_OmsFormat' AND parent_object_id=OBJECT_ID(N'dbo.Patients'))
        EXEC(N'ALTER TABLE dbo.Patients WITH CHECK ADD CONSTRAINT CHK_Patients_OmsFormat CHECK ([Полис_ОМС] IS NULL OR (LEN([Полис_ОМС])=16 AND [Полис_ОМС] NOT LIKE N''%[^0-9]%''));');
    IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name=N'CHK_Patients_InnFormat' AND parent_object_id=OBJECT_ID(N'dbo.Patients'))
        EXEC(N'ALTER TABLE dbo.Patients WITH CHECK ADD CONSTRAINT CHK_Patients_InnFormat CHECK ([ИНН] IS NULL OR (LEN([ИНН])=12 AND [ИНН] NOT LIKE N''%[^0-9]%''));');
    IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name=N'CHK_Patients_SnilsFormat' AND parent_object_id=OBJECT_ID(N'dbo.Patients'))
        EXEC(N'ALTER TABLE dbo.Patients WITH CHECK ADD CONSTRAINT CHK_Patients_SnilsFormat CHECK ([СНИЛС] IS NULL OR (LEN([СНИЛС])=14 AND [СНИЛС] LIKE N''[0-9][0-9][0-9]-[0-9][0-9][0-9]-[0-9][0-9][0-9] [0-9][0-9]''));');
    IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name=N'CHK_Patients_PhoneFormat' AND parent_object_id=OBJECT_ID(N'dbo.Patients'))
        EXEC(N'ALTER TABLE dbo.Patients WITH CHECK ADD CONSTRAINT CHK_Patients_PhoneFormat CHECK ([Телефон] IS NULL OR (LEN([Телефон])=18 AND [Телефон] LIKE N''+7 ([0-9][0-9][0-9]) [0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]''));');

    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.Patients') AND name=N'UX_Patients_Passport')
        EXEC(N'CREATE UNIQUE INDEX UX_Patients_Passport ON dbo.Patients([Паспорт]) WHERE [Паспорт] IS NOT NULL;');
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.Patients') AND name=N'UX_Patients_Oms')
        EXEC(N'CREATE UNIQUE INDEX UX_Patients_Oms ON dbo.Patients([Полис_ОМС]) WHERE [Полис_ОМС] IS NOT NULL;');
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.Patients') AND name=N'UX_Patients_Inn')
        EXEC(N'CREATE UNIQUE INDEX UX_Patients_Inn ON dbo.Patients([ИНН]) WHERE [ИНН] IS NOT NULL;');
    IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID(N'dbo.Patients') AND name=N'UX_Patients_Snils')
        EXEC(N'CREATE UNIQUE INDEX UX_Patients_Snils ON dbo.Patients([СНИЛС]) WHERE [СНИЛС] IS NOT NULL;');

    COMMIT TRANSACTION;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW;
END CATCH;
GO
