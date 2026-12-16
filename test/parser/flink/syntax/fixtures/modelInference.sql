CREATE TEMPORARY TABLE consultation_source (
    consult_id BIGINT,
    customer_id BIGINT,
    message STRING,
    consult_time TIMESTAMP(3),
    WATERMARK FOR consult_time AS consult_time - INTERVAL '5' SECOND
) WITH (
    'connector' = 'datagen',
    'rows-per-second' = '10'
);

CREATE TEMPORARY MODEL consultation_classifier
INPUT (`message` STRING)
OUTPUT (`category` STRING, `confidence` DOUBLE)
WITH (
    'provider' = 'dashscope',
    'task' = 'chat/completions',
    'model' = 'qwen3.5-flash',
    'system-prompt' = '你是一个客户咨询分类器。将用户消息分类为：[售后问题, 产品咨询, 价格咨询, 物流查询, 投诉建议, 其他]。仅输出 JSON：{"category":"类别","confidence":0.95}'
);

CREATE TEMPORARY TABLE consultation_sink (
    consult_id BIGINT,
    customer_id BIGINT,
    message STRING,
    category STRING,
    confidence DOUBLE
) WITH (
    'connector' = 'print',
    'logger' = 'true'
);

INSERT INTO consultation_sink
SELECT s.consult_id, s.customer_id, s.message, p.category, p.confidence
FROM consultation_source AS s,
LATERAL TABLE(
    ML_PREDICT(
        TABLE consultation_source,
        MODEL consultation_classifier,
        DESCRIPTOR(`message`)
    )
) AS p;
