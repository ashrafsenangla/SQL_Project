/*
=====================================================
Stored Procedure : Load Silver Layer (Bronze-Silver)
=====================================================

Script Purpose: 
    This stored procedure performs the ETL (extract, transform, load) process to populate the silver schema tables from bronze schema
    Action performed:
    -Truncate silver table
    -Insert transformed and cleansed data from Bronze into silver tables.

Usage example:
EXECUTE silver.load_silver

*/

CREATE OR ALTER PROCEDURE silver.load_silver AS
BEGIN
    DECLARE @start_time DATETIME, @end_time DATETIME, @batch_start_time DATETIME, @batch_end_time DATETIME;
    BEGIN TRY
        SET @batch_start_time=GETDATE()
        PRINT '================================================================================================================'
        PRINT 'LOADING SILVER LAYER'
        PRINT '================================================================================================================'

        PRINT'-----------------------------------------------------------------------------------------------------------------'
        PRINT'LOADING CRM TABLE'
        PRINT'-----------------------------------------------------------------------------------------------------------------'
        
        SET @start_time=GETDATE()
        Print'>>Truncating  Table: Silver.crm_prd_info'
        Truncate table silver.crm_prd_info
        Print '>>Inserting Table :Silver.crm_prd_info'
        Insert into silver.crm_prd_info(
	        prd_id,	
	        cat_id , 
	        prd_key ,
	        prd_nm ,
	        prd_cost ,
	        prd_line ,
	        prd_start_dt ,
	        prd_end_dt )
        SELECT 
        prd_id,
        Replace (substring(prd_key,1,5),'-','_') as cat_id,  --extract category id
        substring (prd_key,7,LEN(prd_key)) as prd_key,    -- extract product id
        prd_nm,
        ISNULL( prd_cost,0) AS prd_cost,
        CASE UPPER (TRIM(prd_line))
	         WHEN  'M' THEN 'Mountain'
	         WHEN  'R' THEN 'Road'
	         WHEN  'S' THEN 'Other Sales'
	         WHEN  'T' THEN 'Touring'
	         ELSE 'n/a'
        END AS prd_line,   --map product line codes to descriptive values
        CAST (prd_start_dt as date) as prd_start_dt,
        CAST (LEAD (prd_start_dt) over (partition by prd_key order by prd_start_dt)-1 as date) AS prd_end_dt  --calculate end date as one before the next start date
        FROM bronze.crm_prd_info

        SET @end_time=GETDATE()
	    PRINT '>> Load Duration:' + CAST(DATEDIFF(second,@start_time,@end_time) AS NVARCHAR) + 'seconds';
    	PRINT'-----------------------------------------------------------------------------------';

        -----------------------------------------------------------------------------------------------------------------------------------------------------

        SET @start_time=GETDATE()
        Print'>>Truncating  Table: silver.crm_sales_details'
        Truncate table silver.crm_sales_details
        Print '>>Inserting Table :silver.crm_sales_details'

        /*
        Insert data from bronze crm sales into silver crm sales details with clean data
        */

        INSERT INTO silver.crm_sales_details(
            sls_ord_num ,
	        sls_prd_key ,
	        sls_cust_id ,
	        sls_order_dt ,
	        sls_ship_dt ,
	        sls_due_dt ,
	        sls_sales ,
	        sls_quantity ,
	        sls_price 
        )

        SELECT 
        sls_ord_num,
        sls_prd_key,
        sls_cust_id,
        CASE WHEN sls_order_dt=0 or LEN (sls_order_dt)!=8 THEN NULL
	        ELSE CAST(CAST(sls_order_dt AS varchar)AS DATE)
        END AS sls_order_dt,

        CASE WHEN sls_ship_dt=0 or LEN (sls_ship_dt)!=8 THEN NULL
	        ELSE CAST(CAST(sls_ship_dt AS varchar)AS DATE)
        END AS sls_ship_dt,

        CASE WHEN sls_due_dt=0 or LEN (sls_due_dt)!=8 THEN NULL
	        ELSE CAST(CAST(sls_due_dt AS varchar)AS DATE)
        END AS sls_due_dt,


        CASE WHEN sls_sales is null or sls_sales <=0 or sls_sales != sls_quantity *ABS(sls_price)
	        THEN sls_quantity * ABS (sls_price)
	        ELSE  sls_sales   --recalculate the sales if the original value is missing or incorrect
        END AS sls_sales,
        sls_quantity,
        CASE WHEN sls_price is null or sls_price<=0
	        THEN sls_sales/ NULLIF (sls_quantity,0)
	        else sls_price  --derive price if original value is invalid
        END sls_price
        FROM bronze.crm_sales_details

         SET @end_time=GETDATE()
	    PRINT '>> Load Duration:' + CAST(DATEDIFF(second,@start_time,@end_time) AS NVARCHAR) + 'seconds';
    	PRINT'-----------------------------------------------------------------------------------';


        ------------------------------------------------------------------------------------------------------------------------------------------------------
        SET @start_time=GETDATE()
        Print'>>Truncating  Table: silver.crm_cust_info'
        Truncate table silver.crm_cust_info
        Print '>>Inserting Table :silver.crm_cust_info'


        INSERT INTO silver.crm_cust_info (
            cst_id,
            cst_key,
            cst_firstname,
            cst_lastname,
            cst_marital_status,
            cst_gndr,
            cst_create_date
        )
        SELECT
            cst_id,
            cst_key,
            TRIM(cst_firstname) AS cst_firstname,
            TRIM(cst_lastname)  AS cst_lastname,   --remove unwanted spaces
            CASE WHEN UPPER(TRIM(cst_marital_status)) = 'S' THEN 'Single'
                 WHEN UPPER(TRIM(cst_marital_status)) = 'M' THEN 'Married'
                 ELSE 'n/a'  --handling missing data
            END AS cst_marital_status,   --normalize material status value to readable format
            CASE WHEN UPPER(TRIM(cst_gndr)) = 'F' THEN 'FEMALE'
                 WHEN UPPER(TRIM(cst_gndr)) = 'M' THEN 'MALE'
                 ELSE 'n/a'
            END AS cst_gndr,         --normalize gender value to readable format
            cst_create_date
        FROM (
            SELECT *,
                   ROW_NUMBER() OVER (PARTITION BY cst_id ORDER BY cst_create_date DESC) AS flag_last   --removes duplicates
            FROM bronze.crm_cust_info
            WHERE cst_id IS NOT NULL
        ) a
        WHERE flag_last = 1;  --data filtering where only choose the correct only rather than duplicates
        SET @end_time=GETDATE()
        PRINT '>>Load duration:'+ CAST(DATEDIFF(SECOND,@start_time, @end_time) AS VARCHAR) + ' seconds'
        PRINT '>>--------------------------------------------------------------------------------'


        ------------------------------------------------------------------------------------------------------------------------------------------------------
        SET @start_time=GETDATE()
        Print'>>Truncating  Table: silver.erp_cust_az12'
        Truncate table silver.erp_cust_az12
        Print '>>Inserting Table :silver.erp_cust_az12'

        INSERT INTO silver.erp_cust_az12(cid,bdate,gen)
        SELECT 
        CASE WHEN cid like 'NAS%' THEN  SUBSTRING  (cid, 4, LEN(cid))  --Remove  'NAS' prefix  if present
	        ELSE cid
        END AS cid,
        CASE WHEN bdate> GETDATE() THEN NULL   --set future birthdates to NULL 
	        ELSE bdate
        END AS bdate,
        CASE WHEN upper(TRIM(gen)) in ('F', 'FEMALE') THEN 'Female'
             WHEN upper(TRIM(gen)) in ('M', 'MALE') THEN 'Male'
             else 'n/a'
        END AS gen --Normalize gender  values and handle unknown cases
        FROM bronze.erp_cust_az12
        SET @end_time=GETDATE()
	    PRINT '>> Load Duration:' + CAST(DATEDIFF(second,@start_time,@end_time) AS NVARCHAR) + 'seconds';
    	PRINT'-----------------------------------------------------------------------------------';


        -----------------------------------------------------------------------------------------------------------------------------------------------------
        SET @start_time=GETDATE()
        Print'>>Truncating  Table: silver.erp_loc_a101'
        Truncate table silver.erp_loc_a101
        Print '>>Inserting Table :silver.erp_loc_a101'

        INSERT INTO silver.erp_loc_a101(cid,cntry)
        SELECT 
        REPLACE (cid,'-','') cid,
        CASE WHEN TRIM(cntry)='DE' THEN 'Germany'
             WHEN TRIM(cntry)='US' THEN 'United States'
             WHEN TRIM(cntry) IN ('US', 'USA') THEN 'United States'
             WHEN TRIM(cntry) = '' OR cntry IS NULL then 'n/a'
             else TRIM(cntry)
        END cntry   --normalize and handle missing or blank country codes
        FROM bronze.erp_loc_a101
        SET @end_time=GETDATE()
	    PRINT '>> Load Duration:' + CAST(DATEDIFF(second,@start_time,@end_time) AS NVARCHAR) + 'seconds';
    	PRINT'-----------------------------------------------------------------------------------';


        -----------------------------------------------------------------------------------------------------------------------------------------------------
        SET @start_time=GETDATE()
        Print'>>Truncating  Table: silver.erp_px_cat_g1v2'
        Truncate table silver.erp_px_cat_g1v2
        Print '>>Inserting Table :silver.erp_px_cat_g1v2'

        INSERT INTO silver.erp_px_cat_g1v2(id,cat,subcat,maintenance)
        SELECT id,cat,subcat,maintenance FROM bronze.erp_px_cat_g1v2

        SET @end_time=GETDATE()
	    PRINT '>> Load Duration:' + CAST(DATEDIFF(second,@start_time,@end_time) AS NVARCHAR) + 'seconds';
	    PRINT'-----------------------------------------------------------------------------------';

	    SET @batch_end_time=GETDATE();
	    PRINT'======================================================='
	    PRINT'Loading Silver Layer is completed';
	    PRINT'   - Total Load Duration: '+ CAST(DATEDIFF(SECOND,@batch_start_time,@batch_end_time) AS NVARCHAR )+ 'seconds';
	    PRINT'======================================================='

	    END TRY
	    BEGIN CATCH
		     PRINT'==============================================================================================';
		     PRINT'ERROR OCCURED DURING LOADING SILVER LAYER';
		     PRINT'ERROR MESSAGE'+ ERROR_MESSAGE();
		     PRINT'ERROR MESSAGE'+ CAST(ERROR_NUMBER() AS NVARCHAR);
		     PRINT'Error message'+ CAST (ERROR_NUMBER() AS NVARCHAR);
		     PRINT'==============================================================================================';

	    END CATCH
END

        
