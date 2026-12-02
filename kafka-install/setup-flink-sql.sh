#!/usr/bin/env bash
# =============================================================
#  Flink SQL 连接器安装（配合 /opt/flink 1.17.2）
#  安装: kafka / jdbc(mysql) / mysql-cdc 连接器 + mysql 驱动
#  用法: bash setup-flink-sql.sh
# =============================================================
set -uo pipefail
FLINK_HOME=/opt/flink
LIB=$FLINK_HOME/lib
M=https://repo1.maven.org/maven2

log()  { printf '\n\033[1;32m==> %s\033[0m\n' "$*"; }
die()  { printf '\033[1;31m[fail] %s\033[0m\n' "$*" >&2; exit 1; }

[ -d "$LIB" ] || die "找不到 $LIB, 请先安装 Flink"
[ "$(id -u)" -eq 0 ] || die "请用 root 执行"

fetch() { # url  filename
  local url="$1" f="$2"
  if [ -s "$LIB/$f" ]; then echo "[skip] 已存在 $f"; return 0; fi
  curl -fsSL --retry 3 --retry-delay 3 -o "$LIB/$f.part" "$url" && mv -f "$LIB/$f.part" "$LIB/$f" \
    && echo "[ok] $f" || { echo "[fail] $f"; rm -f "$LIB/$f.part"; return 1; }
}

log "1/4 下载 Flink SQL 连接器"
fetch "$M/org/apache/flink/flink-sql-connector-kafka/3.1.0-1.17/flink-sql-connector-kafka-3.1.0-1.17.jar" \
      flink-sql-connector-kafka-3.1.0-1.17.jar
fetch "$M/org/apache/flink/flink-connector-jdbc/3.1.2-1.17/flink-connector-jdbc-3.1.2-1.17.jar" \
      flink-connector-jdbc-3.1.2-1.17.jar
fetch "$M/com/mysql/mysql-connector-j/8.0.33/mysql-connector-j-8.0.33.jar" \
      mysql-connector-j-8.0.33.jar
fetch "$M/com/ververica/flink-sql-connector-mysql-cdc/2.4.2/flink-sql-connector-mysql-cdc-2.4.2.jar" \
      flink-sql-connector-mysql-cdc-2.4.2.jar

log "2/4 当前 lib 中的连接器"
ls -1 "$LIB" | grep -E 'connector|mysql' || true

log "3/4 顺带把 Hadoop 配置路径写入 profile (HDFS 访问用)"
if ! grep -q 'HADOOP_CONF_DIR' /etc/profile; then
  cat >> /etc/profile <<'EOF'

# >>> hadoop conf for flink >>>
export HADOOP_CONF_DIR=/usr/local/soft/hadoop-3.1.3/etc/hadoop
# <<< hadoop conf >>>
EOF
  echo "已追加 HADOOP_CONF_DIR"
else
  echo "HADOOP_CONF_DIR 已存在"
fi

log "4/4 完成"
