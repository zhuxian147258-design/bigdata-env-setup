#!/usr/bin/env bash
echo "== hadoop data dir =="
ls -la /usr/local/soft/hadoop-3.1.3/data 2>&1 | head
find /usr/local/soft/hadoop-3.1.3 -maxdepth 4 -name VERSION 2>/dev/null | head
echo "== other hadoop homes =="
ls -d /usr/local/soft/hadoop* /opt/hadoop* 2>/dev/null
echo "== history: hdfs formatted? =="
ls /usr/local/soft/hadoop-3.1.3/logs 2>/dev/null | head
echo "== maven reachability =="
timeout 15 curl -sI -o /dev/null -w 'maven-central:%{http_code}\n' https://repo1.maven.org/maven2/
timeout 15 curl -sI -o /dev/null -w 'aliyun-maven:%{http_code}\n' https://maven.aliyun.com/repository/public/
timeout 15 curl -sI -o /dev/null -w 'aliyun-apache:%{http_code}\n' https://mirrors.aliyun.com/apache/kafka/3.6.1/
echo "== disk =="
df -h /usr/local | tail -1
echo "== doris/clickhouse =="
ls -d /usr/local/soft/doris* /opt/doris* 2>/dev/null
echo "== kafka anywhere =="
find / -maxdepth 4 -name 'kafka-server-start.sh' 2>/dev/null | head
