#!/usr/bin/env bash
# 启动 / 停止 cars.json -> kafka 生产者
# 用法: bash run-cars.sh start|stop|status
set -uo pipefail
export KAFKA_HOME=/usr/local/soft/kafka-3.6.1
export PATH="$PATH:$KAFKA_HOME/bin"
DIR=/usr/local/soft/data
PID=$DIR/cars_to_kafka.pid
LOG=$DIR/cars_to_kafka.log

case "${1:-start}" in
  start)
    cd "$DIR" || exit 1
    [ -s cars.json ] || { echo "缺少 $DIR/cars.json"; exit 1; }
    if [ -f "$PID" ] && kill -0 "$(cat "$PID")" 2>/dev/null; then
      echo "已在运行, pid=$(cat "$PID")"; exit 0
    fi
    nohup python3 cars_to_kafka.py >> "$LOG" 2>&1 &
    echo $! > "$PID"
    sleep 2
    echo "已启动, pid=$(cat "$PID"), 日志: $LOG"
    ;;
  stop)
    if [ -f "$PID" ]; then
      kill "$(cat "$PID")" 2>/dev/null && echo "已停止 pid=$(cat "$PID")"
      rm -f "$PID"
    else
      pkill -f cars_to_kafka.py && echo "已停止" || echo "未在运行"
    fi
    ;;
  status)
    if [ -f "$PID" ] && kill -0 "$(cat "$PID")" 2>/dev/null; then
      echo "运行中 pid=$(cat "$PID")"
    else
      echo "未运行"
    fi
    echo "--- topic cars 当前 offset ---"
    kafka-run-class.sh kafka.tools.GetOffsetShell --broker-list master:9092 --topic cars 2>/dev/null
    ;;
esac
