#!/usr/bin/env bash
set -uo pipefail
echo "=== python ==="
which python3; python3 -V
echo "=== pip index test ==="
timeout 15 curl -sI -o /dev/null -w 'tuna-pypi:%{http_code}\n' https://pypi.tuna.tsinghua.edu.cn/simple/kafka-python/
timeout 15 curl -sI -o /dev/null -w 'aliyun-pypi:%{http_code}\n' https://mirrors.aliyun.com/pypi/simple/kafka-python/
echo "=== pip install kafka-python ==="
python3 -m pip install -q kafka-python -i https://pypi.tuna.tsinghua.edu.cn/simple 2>&1 | tail -5
python3 -c "import kafka, sys; print('kafka-python', kafka.__version__, sys.version)" 2>&1 | tail -2
