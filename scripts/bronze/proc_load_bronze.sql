/*
====================================================
Stored Procedure: Load Bronze Laye(Source->Bronze)
====================================================

This stored procedure loads data into the bronze schema from external csv files.
It performs action:
-Truncates the bronze tables before loading data,
-Uses the 'bulk insert' command to load data from csv files into bronze tables


Example:

EXEC bronze.load_bronze
*/

CREATE OR ALTER PROCEDURE bronze.load_bronze AS

BEGIN
	DECLARE @start_time DATETIME, @end_time DATETIME,@batch_start_time DATETIME,@batch_end_time DATETIME;
	BEGIN TRY

	SET @batch_start_time=GETDATE();
	PRINT'========================================================';
	PRINT' LOADING BRONZE LAYER';
	PRINT'========================================================';

	PRINT'--------------------------------------------------------';
	PRINT'Loading CRM tables';
	PRINT'--------------------------------------------------------';

	--customer info
	SET @start_time=GETDATE()
	PRINT'>> Truncating Table: bronze.crm_cust_info';
	TRUNCATE TABLE bronze.crm_cust_info
	PRINT'>> Inserting data';
	BULK INSERT bronze.crm_cust_info
		FROM 'D:\Learning\Database SQL\source_crm\cust_info.csv'
		WITH (
			FIRSTROW=2,
			FIELDTERMINATOR=',',
			TABLOCK
		);
	SET @end_time=GETDATE()
	PRINT '>> Load Duration:' + CAST(DATEDIFF(second,@start_time,@end_time) AS NVARCHAR) + 'seconds';
	PRINT'-----------------------------------------------------------------------------------';


	--prod info
	SET @start_time=GETDATE()
	PRINT'>> Truncating Table: bronze.crm_prd_info';
	TRUNCATE TABLE bronze.crm_prd_info
	PRINT'>> Inserting data';
	BULK INSERT bronze.crm_prd_info
		FROM 'D:\Learning\Database SQL\source_crm\prd_info.csv'
		WITH (
			FIRSTROW=2,
			FIELDTERMINATOR=',',
			TABLOCK
		);
	SET @end_time=GETDATE()
	PRINT '>> Load Duration:' + CAST(DATEDIFF(second,@start_time,@end_time) AS NVARCHAR) + 'seconds';
	PRINT'-----------------------------------------------------------------------------------';

	
	--sale details
	SET @start_time=GETDATE()
	PRINT'>> Truncating Table: bronze.crm_sales_details';
	SET @start_time=GETDATE()
	TRUNCATE TABLE bronze.crm_sales_details
	PRINT'>> Inserting data';
	BULK INSERT bronze.crm_sales_details
		FROM 'D:\Learning\Database SQL\source_crm\sales_details.csv'
		WITH (
			FIRSTROW=2,
			FIELDTERMINATOR=',',
			TABLOCK
		);


	PRINT'--------------------------------------------------------';
	PRINT'Loading CRM tables';
	PRINT'--------------------------------------------------------';
	
	SET @end_time=GETDATE()
	PRINT '>> Load Duration:' + CAST(DATEDIFF(second,@start_time,@end_time) AS NVARCHAR) + 'seconds';
	PRINT'-----------------------------------------------------------------------------------';

	--cust az12
	SET @start_time=GETDATE()
	PRINT'>> Truncating Table: bronze.erp_cust_az12';
	TRUNCATE TABLE bronze.erp_cust_az12
	PRINT'>> Inserting data';
	BULK INSERT bronze.erp_cust_az12
		FROM 'D:\Learning\Database SQL\source_erp\CUST_AZ12.csv'
		WITH (
			FIRSTROW=2,
			FIELDTERMINATOR=',',
			TABLOCK
		);
	SET @end_time=GETDATE()
	PRINT '>> Load Duration:' + CAST(DATEDIFF(second,@start_time,@end_time) AS NVARCHAR) + 'seconds';
	PRINT'-----------------------------------------------------------------------------------';

	--loc a101
	SET @start_time=GETDATE()
	PRINT'>> Truncating Table: bronze.erp_loc_a101';
	TRUNCATE TABLE bronze.erp_loc_a101
	PRINT'>> Inserting data';
	BULK INSERT bronze.erp_loc_a101
		FROM 'D:\Learning\Database SQL\source_erp\LOC_A101.csv'
		WITH (
			FIRSTROW=2,
			FIELDTERMINATOR=',',
			TABLOCK
		);
	SET @end_time=GETDATE()
	PRINT '>> Load Duration:' + CAST(DATEDIFF(second,@start_time,@end_time) AS NVARCHAR) + 'seconds';
	PRINT'-----------------------------------------------------------------------------------';


	--px cat g1z2
	SET @start_time=GETDATE()
	PRINT'>> Truncating Table: bronze.erp_px_cat_g1v2';
	TRUNCATE TABLE bronze.erp_px_cat_g1v2
	PRINT'>> Inserting data';
	BULK INSERT bronze.erp_px_cat_g1v2
		FROM 'D:\Learning\Database SQL\source_erp\PX_CAT_G1V2.csv'
		WITH (
			FIRSTROW=2,
			FIELDTERMINATOR=',',
			TABLOCK
		);

	SET @end_time=GETDATE()
	PRINT '>> Load Duration:' + CAST(DATEDIFF(second,@start_time,@end_time) AS NVARCHAR) + 'seconds';
	PRINT'-----------------------------------------------------------------------------------';

	SET @batch_end_time=GETDATE();
	PRINT'======================================================='
	PRINT'Loading Bronze Layer is completed';
	PRINT'   - Total Load Duration: '+ CAST(DATEDIFF(SECOND,@batch_start_time,@batch_end_time) AS NVARCHAR )+ 'seconds';
	PRINT'======================================================='

	END TRY
	BEGIN CATCH
		 PRINT'==============================================================================================';
		 PRINT'ERROR OCCURED DURING LOADING BRONZE LAYER';
		 PRINT'ERROR MESSAGE'+ ERROR_MESSAGE();
		 PRINT'ERROR MESSAGE'+ CAST(ERROR_NUMBER() AS NVARCHAR);
		 PRINT'Error message'+ CAST (ERROR_NUMBER() AS NVARCHAR);
		 PRINT'==============================================================================================';

	END CATCH
END
