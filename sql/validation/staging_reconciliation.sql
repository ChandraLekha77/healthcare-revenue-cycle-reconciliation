WITH counts AS (
    SELECT 'patients' AS dataset,
           (SELECT count(*) FROM raw.patients) AS raw_rows,
           (SELECT count(*) FROM staging.stg_patients) AS staging_rows
    UNION ALL
    SELECT 'encounters',
           (SELECT count(*) FROM raw.encounters),
           (SELECT count(*) FROM staging.stg_encounters)
    UNION ALL
    SELECT 'procedures',
           (SELECT count(*) FROM raw.procedures),
           (SELECT count(*) FROM staging.stg_procedures)
    UNION ALL
    SELECT 'medications',
           (SELECT count(*) FROM raw.medications),
           (SELECT count(*) FROM staging.stg_medications)
    UNION ALL
    SELECT 'conditions',
           (SELECT count(*) FROM raw.conditions),
           (SELECT count(*) FROM staging.stg_conditions)
    UNION ALL
    SELECT 'claims',
           (SELECT count(*) FROM raw.claims),
           (SELECT count(*) FROM staging.stg_claims)
    UNION ALL
    SELECT 'claims_transactions',
           (SELECT count(*) FROM raw.claims_transactions),
           (SELECT count(*) FROM staging.stg_claims_transactions)
    UNION ALL
    SELECT 'payers',
           (SELECT count(*) FROM raw.payers),
           (SELECT count(*) FROM staging.stg_payers)
)
SELECT
    dataset,
    raw_rows,
    staging_rows,
    staging_rows - raw_rows AS row_difference
FROM counts
ORDER BY dataset;
