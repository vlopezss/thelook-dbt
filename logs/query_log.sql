-- created_at: 2026-12-07T21:50:23.368040+00:00
-- finished_at: 2026-12-07T21:50:24.329693+00:00
-- elapsed: 961ms
-- outcome: error
-- error vendor code: -2147483648
-- error message: Unknown: [BigQuery] googleapi: Error 403: Access Denied: Table thelook-dbt-517021:region-us.INFORMATION_SCHEMA.TABLE_STORAGE: User does not have the required permissions ('bigquery.tables.get', 'bigquery.tables.list' permission(s) at the project level) to query system entity thelook-dbt-517021:region-us.INFORMATION_SCHEMA.TABLE_STORAGE., accessDenied (Query: https://console.cloud.google.com/bigquery?project=thelook-dbt-517021&j=bq:US:km84BWwsafiuVwv2Ej5kb5e9a3k&page=queryresults)
-- dialect: bigquery
-- node_id: not available
-- query_id: not available
-- desc: execute adapter call
/* {"app": "dbt", "connection_name": "", "dbt_version": "2.0.0", "profile_name": "thelook_dbt", "target_name": "dev"} */

    with
                table_shards_stage as (
    
    select
        info_tables.table_catalog as table_catalog,
        info_tables.table_schema as table_schema,
        coalesce(REGEXP_EXTRACT(info_tables.table_name, '^(.+)[0-9]{8}$'), info_tables.table_name) as table_name,
        info_tables.table_name as shard_name,
        REGEXP_EXTRACT(info_tables.table_name, '^.+([0-9]{8})$') as shard_index,
        REGEXP_CONTAINS(info_tables.table_name, '^.+[0-9]{8}$') and  info_tables.table_type = 'BASE TABLE' as is_date_shard,
        info_tables.table_type as table_type,
        info_tables.table_type = 'BASE TABLE' as is_table,
        JSON_VALUE(table_description.option_value) as table_comment,
        table_storage.total_logical_bytes as size_bytes,
        table_storage.total_rows as row_count
    from `thelook-dbt-517021`.`thelook_analytics`.INFORMATION_SCHEMA.TABLES info_tables
    left join `thelook-dbt-517021`.`thelook_analytics`.INFORMATION_SCHEMA.MATERIALIZED_VIEWS materialized_views
        on materialized_views.table_catalog = info_tables.table_catalog
        and materialized_views.table_schema = info_tables.table_schema
        and materialized_views.table_name = info_tables.table_name
    left join `thelook-dbt-517021`.`thelook_analytics`.INFORMATION_SCHEMA.TABLE_OPTIONS table_description
        on table_description.table_catalog = info_tables.table_catalog
        and table_description.table_schema = info_tables.table_schema
        and table_description.table_name = info_tables.table_name
        and table_description.option_name = 'description'
    left join `thelook-dbt-517021`.`region-us`.INFORMATION_SCHEMA.TABLE_STORAGE table_storage
        on table_storage.table_catalog = info_tables.table_catalog
        and table_storage.table_schema = info_tables.table_schema
        and table_storage.table_name = info_tables.table_name
),
                table_shards as (
                    select * from table_shards_stage
                    where ((
                                upper(table_schema) = upper('thelook_analytics')
                            and upper(table_name) = upper('dim_customers')
                            ) or (
                                upper(table_schema) = upper('thelook_analytics')
                            and upper(table_name) = upper('dim_date')
                            ) or (
                                upper(table_schema) = upper('thelook_analytics')
                            and upper(table_name) = upper('dim_products')
                            ) or (
                                upper(table_schema) = upper('thelook_analytics')
                            and upper(table_name) = upper('fct_order_items')
                            ) or (
                                upper(table_schema) = upper('thelook_analytics')
                            and upper(table_name) = upper('fct_sessions')
                            ) or (
                                upper(table_schema) = upper('thelook_analytics')
                            and upper(table_name) = upper('stg_events')
                            ) or (
                                upper(table_schema) = upper('thelook_analytics')
                            and upper(table_name) = upper('stg_order_items')
                            ) or (
                                upper(table_schema) = upper('thelook_analytics')
                            and upper(table_name) = upper('stg_orders')
                            ) or (
                                upper(table_schema) = upper('thelook_analytics')
                            and upper(table_name) = upper('stg_products')
                            ) or (
                                upper(table_schema) = upper('thelook_analytics')
                            and upper(table_name) = upper('stg_users')
                            ))
                ),
                tables as (
    select distinct
        table_catalog,
        table_schema,
        table_name,
        is_date_shard,
        table_type,
        is_table,
        table_comment
    from table_shards
),
                table_stats as (
    select
        table_catalog,
        table_schema,
        table_name,
        max(shard_name) as latest_shard_name,
        min(shard_index) as shard_min,
        max(shard_index) as shard_max,
        count(shard_index) as shard_count,
        sum(size_bytes) as size_bytes,
        sum(row_count) as row_count
    from table_shards
    group by 1, 2, 3
),

                columns as (
    select
        columns.table_catalog,
        columns.table_schema,
        columns.table_name as shard_name,
        coalesce(paths.field_path, '<unknown>') as column_name,
        -- invent a row number to account for nested fields
        -- BQ does not treat these nested properties as independent fields
        row_number() over (
            partition by
                columns.table_catalog,
                columns.table_schema,
                columns.table_name
            order by
                columns.ordinal_position,
                paths.field_path
        ) as column_index,
        coalesce(paths.data_type, '<unknown>') as column_type,
        paths.description as column_comment,
        case when columns.is_partitioning_column = 'YES' then 1 else 0 end as is_partitioning_column,
        case when columns.is_partitioning_column = 'YES' then paths.field_path end as partition_column,
        case when columns.clustering_ordinal_position is not null then 1 else 0 end as is_clustering_column,
        case when columns.clustering_ordinal_position is not null then paths.field_path end as cluster_column,
        columns.clustering_ordinal_position
    
    from `thelook-dbt-517021`.`thelook_analytics`.INFORMATION_SCHEMA.COLUMNS columns
    join `thelook-dbt-517021`.`thelook_analytics`.INFORMATION_SCHEMA.COLUMN_FIELD_PATHS paths
    
        on paths.table_catalog = columns.table_catalog
        and paths.table_schema = columns.table_schema
        and paths.table_name = columns.table_name
        and paths.column_name = columns.column_name
    where columns.ordinal_position is not null
),
                column_stats as (
    select
        table_catalog,
        table_schema,
        shard_name,
        max(is_partitioning_column) = 1 as is_partitioned,
        max(partition_column) as partition_column,
        max(is_clustering_column) = 1 as is_clustered,
        array_to_string(
            array_agg(
                cluster_column ignore nulls
                order by clustering_ordinal_position
            ), ', '
        ) as clustering_columns
    from columns
    group by 1, 2, 3
)

            
    select
        tables.table_catalog as table_database,
        tables.table_schema,
        case
            when tables.is_date_shard then concat(tables.table_name, '*')
            else tables.table_name
        end as table_name,
        tables.table_type,
        tables.table_comment,
        -- coalesce column metadata fields to ensure they are non-null for catalog generation
        -- external table columns are not present in COLUMN_FIELD_PATHS
        coalesce(columns.column_name, '<unknown>') as column_name,
        coalesce(columns.column_index, 1) as column_index,
        coalesce(columns.column_type, '<unknown>') as column_type,
        coalesce(columns.column_comment, '') as column_comment,

        'Shard count' as `stats__date_shards__label`,
        table_stats.shard_count as `stats__date_shards__value`,
        'The number of date shards in this table' as `stats__date_shards__description`,
        tables.is_date_shard as `stats__date_shards__include`,

        'Shard (min)' as `stats__date_shard_min__label`,
        table_stats.shard_min as `stats__date_shard_min__value`,
        'The first date shard in this table' as `stats__date_shard_min__description`,
        tables.is_date_shard as `stats__date_shard_min__include`,

        'Shard (max)' as `stats__date_shard_max__label`,
        table_stats.shard_max as `stats__date_shard_max__value`,
        'The last date shard in this table' as `stats__date_shard_max__description`,
        tables.is_date_shard as `stats__date_shard_max__include`,

        '# Rows' as `stats__num_rows__label`,
        table_stats.row_count as `stats__num_rows__value`,
        'Approximate count of rows in this table' as `stats__num_rows__description`,
        tables.is_table as `stats__num_rows__include`,

        'Approximate Size' as `stats__num_bytes__label`,
        table_stats.size_bytes as `stats__num_bytes__value`,
        'Approximate size of table as reported by BigQuery' as `stats__num_bytes__description`,
        tables.is_table as `stats__num_bytes__include`,

        'Partitioned By' as `stats__partitioning_type__label`,
        column_stats.partition_column as `stats__partitioning_type__value`,
        'The partitioning column for this table' as `stats__partitioning_type__description`,
        column_stats.is_partitioned as `stats__partitioning_type__include`,

        'Clustered By' as `stats__clustering_fields__label`,
        column_stats.clustering_columns as `stats__clustering_fields__value`,
        'The clustering columns for this table' as `stats__clustering_fields__description`,
        column_stats.is_clustered as `stats__clustering_fields__include`

    from tables
    join table_stats
        on table_stats.table_catalog = tables.table_catalog
        and table_stats.table_schema = tables.table_schema
        and table_stats.table_name = tables.table_name
    left join column_stats
        on column_stats.table_catalog = tables.table_catalog
        and column_stats.table_schema = tables.table_schema
        and column_stats.shard_name = table_stats.latest_shard_name
    left join columns
        on columns.table_catalog = tables.table_catalog
        and columns.table_schema = tables.table_schema
        and columns.shard_name = table_stats.latest_shard_name

  ;
-- created_at: 2026-12-07T21:50:23.368040+00:00
-- finished_at: 2026-12-07T21:50:24.475535+00:00
-- elapsed: 1.1s
-- outcome: error
-- error vendor code: -2147483648
-- error message: Unknown: [BigQuery] googleapi: Error 403: Access Denied: Table bigquery-public-data:region-us.INFORMATION_SCHEMA.TABLE_STORAGE: User does not have the required permissions ('bigquery.tables.get', 'bigquery.tables.list' permission(s) at the project level) to query system entity bigquery-public-data:region-us.INFORMATION_SCHEMA.TABLE_STORAGE., accessDenied (Query: https://console.cloud.google.com/bigquery?project=thelook-dbt-517021&j=bq:US:Tcdh7WzvQ2ecSPwIzVjATdR4TYP&page=queryresults)
-- dialect: bigquery
-- node_id: not available
-- query_id: not available
-- desc: execute adapter call
/* {"app": "dbt", "connection_name": "", "dbt_version": "2.0.0", "profile_name": "thelook_dbt", "target_name": "dev"} */

    with
                table_shards_stage as (
    
    select
        info_tables.table_catalog as table_catalog,
        info_tables.table_schema as table_schema,
        coalesce(REGEXP_EXTRACT(info_tables.table_name, '^(.+)[0-9]{8}$'), info_tables.table_name) as table_name,
        info_tables.table_name as shard_name,
        REGEXP_EXTRACT(info_tables.table_name, '^.+([0-9]{8})$') as shard_index,
        REGEXP_CONTAINS(info_tables.table_name, '^.+[0-9]{8}$') and  info_tables.table_type = 'BASE TABLE' as is_date_shard,
        info_tables.table_type as table_type,
        info_tables.table_type = 'BASE TABLE' as is_table,
        JSON_VALUE(table_description.option_value) as table_comment,
        table_storage.total_logical_bytes as size_bytes,
        table_storage.total_rows as row_count
    from `bigquery-public-data`.`thelook_ecommerce`.INFORMATION_SCHEMA.TABLES info_tables
    left join `bigquery-public-data`.`thelook_ecommerce`.INFORMATION_SCHEMA.MATERIALIZED_VIEWS materialized_views
        on materialized_views.table_catalog = info_tables.table_catalog
        and materialized_views.table_schema = info_tables.table_schema
        and materialized_views.table_name = info_tables.table_name
    left join `bigquery-public-data`.`thelook_ecommerce`.INFORMATION_SCHEMA.TABLE_OPTIONS table_description
        on table_description.table_catalog = info_tables.table_catalog
        and table_description.table_schema = info_tables.table_schema
        and table_description.table_name = info_tables.table_name
        and table_description.option_name = 'description'
    left join `bigquery-public-data`.`region-us`.INFORMATION_SCHEMA.TABLE_STORAGE table_storage
        on table_storage.table_catalog = info_tables.table_catalog
        and table_storage.table_schema = info_tables.table_schema
        and table_storage.table_name = info_tables.table_name
),
                table_shards as (
                    select * from table_shards_stage
                    where ((
                                upper(table_schema) = upper('thelook_ecommerce')
                            and upper(table_name) = upper('events')
                            ) or (
                                upper(table_schema) = upper('thelook_ecommerce')
                            and upper(table_name) = upper('order_items')
                            ) or (
                                upper(table_schema) = upper('thelook_ecommerce')
                            and upper(table_name) = upper('orders')
                            ) or (
                                upper(table_schema) = upper('thelook_ecommerce')
                            and upper(table_name) = upper('products')
                            ) or (
                                upper(table_schema) = upper('thelook_ecommerce')
                            and upper(table_name) = upper('users')
                            ))
                ),
                tables as (
    select distinct
        table_catalog,
        table_schema,
        table_name,
        is_date_shard,
        table_type,
        is_table,
        table_comment
    from table_shards
),
                table_stats as (
    select
        table_catalog,
        table_schema,
        table_name,
        max(shard_name) as latest_shard_name,
        min(shard_index) as shard_min,
        max(shard_index) as shard_max,
        count(shard_index) as shard_count,
        sum(size_bytes) as size_bytes,
        sum(row_count) as row_count
    from table_shards
    group by 1, 2, 3
),

                columns as (
    select
        columns.table_catalog,
        columns.table_schema,
        columns.table_name as shard_name,
        coalesce(paths.field_path, '<unknown>') as column_name,
        -- invent a row number to account for nested fields
        -- BQ does not treat these nested properties as independent fields
        row_number() over (
            partition by
                columns.table_catalog,
                columns.table_schema,
                columns.table_name
            order by
                columns.ordinal_position,
                paths.field_path
        ) as column_index,
        coalesce(paths.data_type, '<unknown>') as column_type,
        paths.description as column_comment,
        case when columns.is_partitioning_column = 'YES' then 1 else 0 end as is_partitioning_column,
        case when columns.is_partitioning_column = 'YES' then paths.field_path end as partition_column,
        case when columns.clustering_ordinal_position is not null then 1 else 0 end as is_clustering_column,
        case when columns.clustering_ordinal_position is not null then paths.field_path end as cluster_column,
        columns.clustering_ordinal_position
    
    from `bigquery-public-data`.`thelook_ecommerce`.INFORMATION_SCHEMA.COLUMNS columns
    join `bigquery-public-data`.`thelook_ecommerce`.INFORMATION_SCHEMA.COLUMN_FIELD_PATHS paths
    
        on paths.table_catalog = columns.table_catalog
        and paths.table_schema = columns.table_schema
        and paths.table_name = columns.table_name
        and paths.column_name = columns.column_name
    where columns.ordinal_position is not null
),
                column_stats as (
    select
        table_catalog,
        table_schema,
        shard_name,
        max(is_partitioning_column) = 1 as is_partitioned,
        max(partition_column) as partition_column,
        max(is_clustering_column) = 1 as is_clustered,
        array_to_string(
            array_agg(
                cluster_column ignore nulls
                order by clustering_ordinal_position
            ), ', '
        ) as clustering_columns
    from columns
    group by 1, 2, 3
)

            
    select
        tables.table_catalog as table_database,
        tables.table_schema,
        case
            when tables.is_date_shard then concat(tables.table_name, '*')
            else tables.table_name
        end as table_name,
        tables.table_type,
        tables.table_comment,
        -- coalesce column metadata fields to ensure they are non-null for catalog generation
        -- external table columns are not present in COLUMN_FIELD_PATHS
        coalesce(columns.column_name, '<unknown>') as column_name,
        coalesce(columns.column_index, 1) as column_index,
        coalesce(columns.column_type, '<unknown>') as column_type,
        coalesce(columns.column_comment, '') as column_comment,

        'Shard count' as `stats__date_shards__label`,
        table_stats.shard_count as `stats__date_shards__value`,
        'The number of date shards in this table' as `stats__date_shards__description`,
        tables.is_date_shard as `stats__date_shards__include`,

        'Shard (min)' as `stats__date_shard_min__label`,
        table_stats.shard_min as `stats__date_shard_min__value`,
        'The first date shard in this table' as `stats__date_shard_min__description`,
        tables.is_date_shard as `stats__date_shard_min__include`,

        'Shard (max)' as `stats__date_shard_max__label`,
        table_stats.shard_max as `stats__date_shard_max__value`,
        'The last date shard in this table' as `stats__date_shard_max__description`,
        tables.is_date_shard as `stats__date_shard_max__include`,

        '# Rows' as `stats__num_rows__label`,
        table_stats.row_count as `stats__num_rows__value`,
        'Approximate count of rows in this table' as `stats__num_rows__description`,
        tables.is_table as `stats__num_rows__include`,

        'Approximate Size' as `stats__num_bytes__label`,
        table_stats.size_bytes as `stats__num_bytes__value`,
        'Approximate size of table as reported by BigQuery' as `stats__num_bytes__description`,
        tables.is_table as `stats__num_bytes__include`,

        'Partitioned By' as `stats__partitioning_type__label`,
        column_stats.partition_column as `stats__partitioning_type__value`,
        'The partitioning column for this table' as `stats__partitioning_type__description`,
        column_stats.is_partitioned as `stats__partitioning_type__include`,

        'Clustered By' as `stats__clustering_fields__label`,
        column_stats.clustering_columns as `stats__clustering_fields__value`,
        'The clustering columns for this table' as `stats__clustering_fields__description`,
        column_stats.is_clustered as `stats__clustering_fields__include`

    from tables
    join table_stats
        on table_stats.table_catalog = tables.table_catalog
        and table_stats.table_schema = tables.table_schema
        and table_stats.table_name = tables.table_name
    left join column_stats
        on column_stats.table_catalog = tables.table_catalog
        and column_stats.table_schema = tables.table_schema
        and column_stats.shard_name = table_stats.latest_shard_name
    left join columns
        on columns.table_catalog = tables.table_catalog
        and columns.table_schema = tables.table_schema
        and columns.shard_name = table_stats.latest_shard_name

  ;
