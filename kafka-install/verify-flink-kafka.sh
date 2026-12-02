#!/usr/bin/env bash
source /etc/profile
printf 'hello\nflink\nkafka\n' | kafka-console-producer.sh --broker-list master:9092 --topic words 2>/dev/null
cat > /tmp/flink-kafka-test.sql <<'SQL'
SET 'sql-client.execution.result-mode' = 'tableau';
SET 'execution.runtime-mode' = 'batch';
SET 'parallelism.default' = '1';
CREATE TABLE words (
  word STRING
) WITH (
  'connector' = 'kafka',
  'topic' = 'words',
  'properties.bootstrap.servers' = 'master:9092',
  'properties.group.id' = 'flink_sql_test',
  'scan.startup.mode' = 'earliest-offset',
  'scan.bounded.mode' = 'latest-offset',
  'format' = 'csv'
);
SELECT * FROM words;
SQL
cd /opt/flink
timeout 300 ./bin/sql-client.sh -f /tmp/flink-kafka-test.sql 2>&1 | grep -vE '^\s*$' | tail -30
echo "[sql-client exit=${PIPESTATUS[0]}]"
