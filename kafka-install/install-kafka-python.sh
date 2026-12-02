#!/usr/bin/env bash
set -uo pipefail
cd /tmp
rm -rf kafka_py && mkdir kafka_py && cd kafka_py
echo "== index =="
curl -s --max-time 30 https://pypi.tuna.tsinghua.edu.cn/simple/kafka-python/ -o idx.html
grep -oE 'href="[^"]+"' idx.html | sed 's/href="//;s/"$//' | grep -E 'whl' | tail -5
URL=$(grep -oE 'href="[^"]+"' idx.html | sed 's/href="//;s/"$//' | grep -E 'kafka_python-2\.0\.2.*whl' | head -1)
echo "URL=$URL"
if [ -n "$URL" ]; then
  case "$URL" in http*) ;; *) URL="https://pypi.tuna.tsinghua.edu.cn/simple/kafka-python/$URL";; esac
  curl -sSL --max-time 120 -o kafka_python.whl "$URL" && ls -l kafka_python.whl
  python3 -m pip install --no-index kafka_python.whl 2>&1 | tail -3
  python3 -c "import kafka; print('kafka-python', kafka.__version__)" 2>&1 | tail -2
fi
