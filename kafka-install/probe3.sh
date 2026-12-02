#!/usr/bin/env bash
for u in \
  https://mirrors.huaweicloud.com/apache/kafka/3.6.1/kafka_2.13-3.6.1.tgz \
  https://mirrors.tuna.tsinghua.edu.cn/apache/kafka/3.6.1/kafka_2.13-3.6.1.tgz \
  https://mirrors.ustc.edu.cn/apache/kafka/3.6.1/kafka_2.13-3.6.1.tgz \
  https://dlcdn.apache.org/kafka/3.6.1/kafka_2.13-3.6.1.tgz \
  https://archive.apache.org/dist/kafka/3.6.1/kafka_2.13-3.6.1.tgz ; do
  code=$(timeout 20 curl -sIL -o /dev/null -w '%{http_code} %{size_download}' "$u" 2>/dev/null)
  echo "$code  $u"
done
echo "== flink sql connectors on maven central =="
for a in \
  org/apache/flink/flink-sql-connector-kafka/3.1.0-1.17/flink-sql-connector-kafka-3.1.0-1.17.jar \
  org/apache/flink/flink-connector-jdbc/3.1.2-1.17/flink-connector-jdbc-3.1.2-1.17.jar \
  com/ververica/flink-sql-connector-mysql-cdc/2.4.2/flink-sql-connector-mysql-cdc-2.4.2.jar \
  org/apache/flink/flink-sql-connector-hive-3.1.3_2.12/1.17.2/flink-sql-connector-hive-3.1.3_2.12-1.17.2.jar ; do
  code=$(timeout 20 curl -sIL -o /dev/null -w '%{http_code}' "https://repo1.maven.org/maven2/$a" 2>/dev/null)
  echo "$code  $a"
done
