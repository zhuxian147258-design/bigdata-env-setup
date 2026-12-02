#!/usr/bin/env bash
export PATH="$PATH:/usr/local/soft/kafka-3.6.1/bin"
echo "=== login shell env ==="
bash -lc 'echo "KAFKA_HOME=$KAFKA_HOME"; command -v kafka-topics.sh; command -v kafka-console-producer.sh'
echo "=== cleanup test data ==="
kafka-topics.sh --bootstrap-server master:9092 --delete --topic cars 2>&1
sleep 3
kafka-topics.sh --bootstrap-server master:9092 --create --topic cars --partitions 1 --replication-factor 1 2>&1
kafka-topics.sh --bootstrap-server master:9092 --list
rm -rf /tmp/cars_test
echo "=== data dir ==="
ls -l /usr/local/soft/data
echo "=== python kafka module ==="
python3 -c "import kafka; print('kafka-python', kafka.__version__)"
