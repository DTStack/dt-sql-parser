CREATE MODEL IF NOT EXISTS cat.db.text_model
INPUT (message STRING COMMENT 'input', flags ARRAY<BOOLEAN NOT NULL>)
OUTPUT (category STRING, confidence DOUBLE)
COMMENT 'text classification' WITH ('provider' = 'test');

CREATE TEMPORARY MODEL db.text_model WITH ('provider' = 'test')
AS SELECT message, category FROM training_data;

CREATE MODEL db.text_model
INPUT (message STRING) OUTPUT (category STRING) WITH ('provider' = 'test')
AS SELECT message, category FROM training_data;

CREATE MODEL input_only INPUT (message STRING) WITH ('provider' = 'test');

CREATE MODEL output_only OUTPUT (category STRING) WITH ('provider' = 'test');

ALTER MODEL IF EXISTS cat.db.text_model SET ('model' = 'v2', 'batch-size' = '32');

ALTER MODEL db.text_model RESET ('model', 'batch-size');

ALTER MODEL db.text_model RENAME TO db.classifier_v2;

DROP TEMPORARY MODEL IF EXISTS cat.db.text_model;

DROP MODEL cat.db.text_model;

SHOW MODELS FROM cat.db LIKE 'test%';

SHOW MODELS IN db NOT LIKE '%old%';

SHOW CREATE MODEL cat.db.text_model;

DESCRIBE MODEL text_model;

DESC MODEL EXTENDED cat.db.text_model;

SELECT * FROM ML_PREDICT(TABLE cat.db.features, MODEL cat.db.text_model, DESCRIPTOR(x, y));

SELECT * FROM ML_PREDICT(
    INPUT => TABLE features, MODEL => MODEL text_model, ARGS => DESCRIPTOR(x, y),
    CONFIG => MAP['async', 'true', 'timeout', '100s']
) AS predictions;

SELECT * FROM TABLE(ML_PREDICT(TABLE features, MODEL text_model));

SELECT * FROM TABLE(ML_PREDICT(INPUT => TABLE features, MODEL => MODEL text_model));

SELECT * FROM ML_PREDICT(
    MODEL => MODEL text_model, ARGS => DESCRIPTOR(x), INPUT => (SELECT x FROM features)
);

SELECT * FROM func(TABLE cat.db.features, MODEL cat.db.text_model);

SELECT model, models, input, output, args, ml_predict FROM model;

SELECT * FROM input_table, LATERAL TABLE(VECTOR_SEARCH(
    TABLE vector_table, DESCRIPTOR(index_column), input_table.embedding, 10
));

SELECT * FROM input_table, LATERAL TABLE(VECTOR_SEARCH(
    TABLE vector_table, DESCRIPTOR(index_column), input_table.embedding, 10,
    MAP['async', 'true', 'timeout', '100s']
));

SELECT * FROM input_table, LATERAL TABLE(VECTOR_SEARCH(
    SEARCH_TABLE => TABLE vector_table, COLUMN_TO_QUERY => input_table.embedding,
    COLUMN_TO_SEARCH => DESCRIPTOR(index_column), TOP_K => 10,
    CONFIG => MAP['async', 'true']
));

SELECT * FROM TABLE(VECTOR_SEARCH(TABLE vector_table, DESCRIPTOR(index_column), ARRAY[10, 20], 10));

SELECT * FROM VECTOR_SEARCH(TABLE cat.db.vector_table, DESCRIPTOR(index_column), ARRAY[10, 20], 10) AS results;

SELECT * FROM VECTOR_SEARCH(
    TOP_K => 10, COLUMN_TO_SEARCH => DESCRIPTOR(index_column), CONFIG => DEFAULT,
    SEARCH_TABLE => TABLE vector_table, COLUMN_TO_QUERY => ARRAY[10, 20]
);

SELECT * FROM cat.db.vector_search() AS custom_results;

SELECT * FROM TABLE(enrich(TABLE src PARTITION BY (a, b) ORDER BY (ts, id), 'x')) AS results;

SELECT * FROM T, LATERAL TABLE(parse_text(T.payload)) AS f(word);

CREATE MATERIALIZED TABLE catalog1.db1.mv AS SELECT id FROM src;

CREATE MATERIALIZED TABLE stats (
    CONSTRAINT pk PRIMARY KEY (id) NOT ENFORCED
) COMMENT 'hourly stats'
DISTRIBUTED BY HASH(id) INTO 4 BUCKETS
PARTITIONED BY (region)
WITH ('connector' = 'test')
FRESHNESS = INTERVAL '1' HOUR REFRESH_MODE = FULL
AS SELECT id, region, COUNT(*) AS visits FROM src GROUP BY id, region;

CREATE MATERIALIZED TABLE stats DISTRIBUTED INTO 4 BUCKETS REFRESH_MODE = CONTINUOUS
AS SELECT id FROM src;

ALTER MATERIALIZED TABLE stats ADD DISTRIBUTION BY RANGE(id);

ALTER MATERIALIZED TABLE stats MODIFY DISTRIBUTION INTO 8 BUCKETS;

ALTER MATERIALIZED TABLE stats DROP DISTRIBUTION;

ALTER MATERIALIZED TABLE stats SUSPEND;

ALTER MATERIALIZED TABLE stats RESUME WITH ('sink.parallelism' = '10');

ALTER MATERIALIZED TABLE stats REFRESH PARTITION (region = 'East');

ALTER MATERIALIZED TABLE stats SET FRESHNESS = INTERVAL '15' MINUTE;

ALTER MATERIALIZED TABLE stats SET REFRESH_MODE = CONTINUOUS;

ALTER MATERIALIZED TABLE stats SET ('sink.parallelism' = '2');

ALTER MATERIALIZED TABLE stats RESET ('sink.parallelism');

ALTER MATERIALIZED TABLE stats AS SELECT id FROM replacement;

DROP MATERIALIZED TABLE IF EXISTS catalog1.db1.stats;

SHOW MATERIALIZED TABLES IN catalog1.db1 NOT LIKE 'tmp%';

SHOW CREATE MATERIALIZED TABLE catalog1.db1.stats;

SHOW VIEWS FROM catalog1.db1 LIKE 'v%';

CREATE TABLE src (id INT, region STRING) DISTRIBUTED BY (id) INTO 4 BUCKETS PARTITIONED BY (region)
WITH ('connector' = 'test');

CREATE TABLE copy LIKE src (INCLUDING DISTRIBUTION INCLUDING METADATA);

CREATE TEMPORARY TABLE names (id, region) DISTRIBUTED INTO 2 BUCKETS AS SELECT id, region FROM src;

CREATE OR REPLACE TABLE dst (id INT, region STRING) AS SELECT * FROM src;

ALTER TABLE src MODIFY DISTRIBUTION BY HASH(region, id);

ALTER TABLE src ADD DISTRIBUTION INTO 6 BUCKETS;

ALTER TABLE src DROP DISTRIBUTION;

ALTER TABLE src MODIFY (region STRING NOT NULL, id INT FIRST);

ALTER TABLE src ADD (rate DOUBLE AFTER region, updated TIMESTAMP(3));

ALTER TABLE src ADD (payload.f2 ARRAY<INT> AFTER payload.f0, meta STRING METADATA VIRTUAL COMMENT 'origin');

ALTER TABLE src DROP (payload.f2, payload.f3);

ALTER TABLE src ADD IF NOT EXISTS PARTITION (region = 'East') WITH ('path' = 'local');

ALTER TABLE src DROP IF EXISTS PARTITION (region = 'East'), PARTITION (region = 'West');

ALTER TABLE src RESET ('connector');

ALTER TABLE src RESET ();

INSERT INTO dst(optional_col BOOLEAN) PARTITION (optional_col='true') (id) SELECT id FROM src;

CREATE FUNCTION enrich AS 'com.example.Enrich' LANGUAGE JAVA USING JAR 'file:///local/udf.jar'
WITH ('provider' = 'test');

CREATE TEMPORARY FUNCTION enrich AS 'com.example.Enrich' WITH ('mode' = 'async');

CREATE TEMPORARY FUNCTION test_func AS 'x -> x + 2' LANGUAGE SQL WITH ('param' = 'example');

EXPLAIN PLAN FOR EXECUTE SELECT * FROM src;

EXPLAIN PLAN_ADVICE EXECUTE INSERT INTO sink SELECT * FROM src;

EXPLAIN EXECUTE STATEMENT SET BEGIN
    INSERT INTO sink SELECT * FROM src;
    INSERT INTO other_sink SELECT * FROM src;
END;

EXPLAIN CREATE TABLE dst AS SELECT * FROM src;

COMPILE AND EXECUTE PLAN 'file:///local/plan.json' FOR INSERT INTO sink SELECT * FROM src;

COMPILE PLAN 'file:///local/plan.json' IF NOT EXISTS FOR STATEMENT SET BEGIN
    INSERT INTO sink SELECT * FROM src;
END;

EXECUTE PLAN 'file:///local/plan.json';

EXECUTE SELECT * FROM src;

WITH RECURSIVE series(n) AS (SELECT 1 UNION ALL SELECT n + 1 FROM series WHERE n < 10)
SELECT n FROM series;

SELECT TRY_CAST(payload AS STRING), SAFE_CAST(payload AS BIGINT), CAST(payload AS ROW<id INT NOT NULL, vals ARRAY<INT>>)
FROM src;

SELECT ARRAY[1, 2][OFFSET(0)], arr[ORDINAL(1)], arr[SAFE_OFFSET(2)], arr[SAFE_ORDINAL(3)],
    DECIMAL '1.2', EXTRACT(DAYOFWEEK FROM ts), EXTRACT(DAYOFYEAR FROM ts), EXTRACT(YEAR FROM ts) FROM src;

SELECT ARRAY(1, 2), MAP('region', 1), MAP['region', 1];

SELECT ARRAY_AGG(region RESPECT NULLS ORDER BY id), COUNT(*) FILTER (WHERE id > 3) FROM src;

SELECT * FROM src ORDER BY id OFFSET 1 ROWS FETCH NEXT 2 ROWS ONLY;

SELECT * FROM src, LATERAL UNNEST(ARRAY[1, 2]) WITH ORDINALITY AS vals (n, pos);

SELECT * FROM src AS before_match MATCH_RECOGNIZE (
    ORDER BY ts MEASURES FINAL SUM(A.price) + 2 AS total
    ONE ROW PER MATCH PATTERN (A B) DEFINE A AS A.price > 0, B AS B.price <= 0
) AS mr WHERE total > 0;

CREATE TABLE types (
    nested ROW<a MAP<STRING, INT NOT NULL> NOT NULL, b INT ARRAY>,
    inline_record STRUCTURED<'com.example.Record', a INT NOT NULL>,
    ts TIME(3), payload VARBINARY(8), md STRING NOT NULL METADATA VIRTUAL,
    doc VARIANT NOT NULL, custom cat1.db1.MyType, rate DOUBLE PRECISION
);

CREATE TABLE watermarked (WATERMARK FOR ts AS ts - INTERVAL '3' SECOND)
WITH ('connector' = 'test');

CREATE TABLE constraints_test (a INT NOT NULL PRIMARY KEY ENFORCED, b INT CONSTRAINT uq UNIQUE NOT ENFORCED);

TABLE src ORDER BY id LIMIT 10;

CREATE CATALOG IF NOT EXISTS cat1 COMMENT 'catalog' WITH ('type' = 'generic_in_memory');

CREATE DATABASE IF NOT EXISTS cat1.db1 COMMENT 'example';

ALTER CATALOG cat1 RESET ('default-database');

DESCRIBE CATALOG cat1;

DESC CATALOG EXTENDED cat1;

DESCRIBE DATABASE EXTENDED cat1.db1;

SHOW PROCEDURES IN cat1.db1 NOT ILIKE 'temporary%';

CALL cat1.db1.cleanup(namespace => 'local');

SHOW PARTITIONS src PARTITION (region = 'East');

ANALYZE TABLE src PARTITION (region) COMPUTE STATISTICS FOR ALL COLUMNS;

TRUNCATE TABLE src;

UPSERT INTO dst SELECT * FROM src;

SHOW JOBS;

DESCRIBE JOB '00000000000000000000000000000000';

STOP JOB '00000000000000000000000000000000' WITH SAVEPOINT WITH DRAIN;

begin statement set;

END;
