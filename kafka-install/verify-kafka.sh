#!/usr/bin/env bash
source /etc/profile
set -x
kafka-topics.sh --bootstrap-server master:9092 --create --topic students --partitions 1 --replication-factor 1 2>&1
kafka-topics.sh --bootstrap-server master:9092 --list 2>&1
printf 'hello,kafka,1\nflink,sql,2\ntest,123,3\n' | kafka-console-producer.sh --broker-list master:9092 --topic students 2>&1
timeout 30 kafka-console-consumer.sh --bootstrap-server master:9092 --from-beginning --topic students --max-messages 3 --timeout-ms 20000 2>&1
set +x
echo "=== topic describe ==="
kafka-topics.sh --bootstrap-server master:9092 --describe --topic students 2>&1
echo "=== broker api versions (head) ==="
kafka-broker-api-versions.sh --bootstrap-server master:9092 2>&1 | head -3
