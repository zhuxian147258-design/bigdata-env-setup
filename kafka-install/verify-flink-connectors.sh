#!/usr/bin/env bash
source /etc/profile
cat > /tmp/flink-ddl-test.sql <<'SQL'
SET 'sql-client.execution.result-mode' = 'tableau';
CREATE TABLE stu_jdbc (
  id STRING, name STRING, age INT, sex STRING, clazz STRING
) WITH (
  'connector' = 'jdbc',
  'url' = 'jdbc:mysql://master:3306/bigdata',
  'table-name' = 'students',
  'username' = 'root',
  'password' = '123456'
);
CREATE TABLE stu_cdc (
  clazz STRING, num BIGINT, PRIMARY KEY (clazz) NOT ENFORCED
) WITH (
  'connector' = 'mysql-cdc',
  'hostname' = 'master', 'port' = '3306',
  'username' = 'root', 'password' = '123456',
  'database-name' = 'bigdata', 'table-name' = 'clazz_num'
);
SHOW TABLES;
SQL
cd /opt/flink
timeout 240 ./bin/sql-client.sh -f /tmp/flink-ddl-test.sql 2>&1 | grep -E 'Execute statement|ERROR|Reason|stu_|words' | head -20
