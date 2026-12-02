#!/usr/bin/env bash
set -uo pipefail
export KAFKA_HOME=/usr/local/soft/kafka-3.6.1
export PATH="$PATH:$KAFKA_HOME/bin"

echo "== 1. install kafka-python =="
cd /tmp/kafka_py 2>/dev/null && mv -f kafka_python.whl kafka_python-2.0.2-py2.py3-none-any.whl 2>/dev/null
python3 -m pip install --no-index /tmp/kafka_py/kafka_python-2.0.2-py2.py3-none-any.whl 2>&1 | tail -2
python3 -c "import kafka; print('kafka-python', kafka.__version__)"

echo "== 2. topic cars =="
kafka-topics.sh --bootstrap-server master:9092 --create --topic cars --partitions 1 --replication-factor 1 2>&1 || true
kafka-topics.sh --bootstrap-server master:9092 --list

echo "== 3. sample produce test =="
rm -rf /tmp/cars_test && mkdir -p /tmp/cars_test && cd /tmp/cars_test
cp /usr/local/soft/data/cars_to_kafka.py . 2>/dev/null || cp /tmp/cars_to_kafka.py .
python3 - <<'PY'
import json, random
brands = ["大众","丰田","本田","比亚迪","吉利","特斯拉","宝马","奔驰"]
models = ["朗逸","卡罗拉","雅阁","汉EV","星越L","ModelY","3系","C级"]
with open("cars.json","w",encoding="utf-8") as f:
    for i in range(50):
        f.write(json.dumps({
            "id": i+1,
            "brand": random.choice(brands),
            "model": random.choice(models),
            "price": round(random.uniform(8, 60), 2),
            "sale_date": "2024-%02d-%02d" % (random.randint(1,12), random.randint(1,28)),
            "city": random.choice(["北京","上海","广州","成都","杭州"])
        }, ensure_ascii=False) + "\n")
print("sample lines:", sum(1 for _ in open("cars.json", encoding="utf-8")))
PY
timeout 120 python3 cars_to_kafka.py 2>&1 | tail -5
echo "--- consume 3 ---"
timeout 40 kafka-console-consumer.sh --bootstrap-server master:9092 --topic cars --from-beginning --max-messages 3 --timeout-ms 15000 2>&1 | tail -5
echo "--- end offsets ---"
kafka-run-class.sh kafka.tools.GetOffsetShell --broker-list master:9092 --topic cars 2>/dev/null
