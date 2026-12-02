#!/usr/bin/env bash
# =============================================================
#  Kafka 3.6.1 单机安装（ZooKeeper 模式）
#  目标: CentOS 7 / master(192.168.93.100) / root / JDK8
#  安装路径: /usr/local/soft/kafka-3.6.1
#  用法: bash install-kafka.sh [/tmp/kafka_2.13-3.6.1.tgz]
#  幂等: 可重复执行, 会停止并重装
# =============================================================
set -uo pipefail

VER=3.6.1
KAFKA_HOME=/usr/local/soft/kafka-3.6.1
TGZ="${1:-/tmp/kafka_2.13-3.6.1.tgz}"
URL="https://mirrors.huaweicloud.com/apache/kafka/${VER}/kafka_2.13-${VER}.tgz"
HOSTNAME_FQDN=$(hostname -s)

log()  { printf '\n\033[1;32m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m[warn] %s\033[0m\n' "$*"; }
die()  { printf '\033[1;31m[fail] %s\033[0m\n' "$*" >&2; exit 1; }

[ "$(id -u)" -eq 0 ] || die "请用 root 执行"

# ---------- 1. 安装包 ----------
log "1/7 准备安装包"
if [ ! -s "$TGZ" ] || [ "$(stat -c%s "$TGZ")" -lt 100000000 ]; then
  warn "本地包不存在或不完整($(stat -c%s "$TGZ" 2>/dev/null || echo 0) 字节), 从华为云镜像下载"
  curl -L --retry 3 --retry-delay 3 -o "$TGZ" "$URL" || die "下载失败: $URL"
fi
SZ=$(stat -c%s "$TGZ")
[ "$SZ" -gt 100000000 ] || die "安装包大小异常: $SZ 字节"
echo "安装包: $TGZ ($((SZ/1024/1024)) MB)"

# ---------- 2. Java 检查 ----------
log "2/7 检查 Java"
command -v java >/dev/null 2>&1 || die "未找到 java"
java -version 2>&1 | head -1

# ---------- 3. 解压 ----------
log "3/7 解压到 $KAFKA_HOME"
# 先停旧进程, 释放文件句柄
if [ -x "$KAFKA_HOME/bin/kafka-server-stop.sh" ]; then
  "$KAFKA_HOME/bin/kafka-server-stop.sh" >/dev/null 2>&1
  "$KAFKA_HOME/bin/zookeeper-server-stop.sh" >/dev/null 2>&1
  sleep 3
fi
pkill -f 'kafka\.Kafka' >/dev/null 2>&1
pkill -f 'org\.apache\.zookeeper\.server\.quorum\.QuorumPeerMain' >/dev/null 2>&1
sleep 2

rm -rf "/usr/local/soft/kafka-${VER}" 
mkdir -p /usr/local/soft
tar -xzf "$TGZ" -C /usr/local/soft || die "解压失败(文件可能损坏)"
[ -d "/usr/local/soft/kafka_2.13-${VER}" ] || die "解压目录名不是 kafka_2.13-${VER}"
# 统一成文档里的 kafka-3.6.1
mv -f "/usr/local/soft/kafka_2.13-${VER}" "$KAFKA_HOME"
echo "KAFKA_HOME=$KAFKA_HOME"

# ---------- 4. 配置文件 ----------
log "4/7 写配置"
DATA="$KAFKA_HOME/data"
mkdir -p "$DATA/kafka-logs" "$DATA/zookeeper"

SP="$KAFKA_HOME/config/server.properties"
cat > "$SP" <<EOF
# ============ written by install-kafka.sh ($(date '+%F %T')) ============
broker.id=0
listeners=PLAINTEXT://${HOSTNAME_FQDN}:9092
advertised.listeners=PLAINTEXT://${HOSTNAME_FQDN}:9092
num.network.threads=3
num.io.threads=8
socket.send.buffer.bytes=102400
socket.receive.buffer.bytes=102400
socket.request.max.bytes=104857600
log.dirs=${DATA}/kafka-logs
num.partitions=1
num.recovery.threads.per.data.dir=1
offsets.topic.replication.factor=1
transaction.state.log.replication.factor=1
transaction.state.log.min.isr=1
default.replication.factor=1
log.retention.hours=168
log.segment.bytes=1073741824
log.retention.check.interval.ms=300000
zookeeper.connect=${HOSTNAME_FQDN}:2181
zookeeper.connection.timeout.ms=18000
group.initial.rebalance.delay.ms=0
auto.create.topics.enable=true
delete.topic.enable=true
EOF

ZP="$KAFKA_HOME/config/zookeeper.properties"
cat > "$ZP" <<EOF
# ============ written by install-kafka.sh ($(date '+%F %T')) ============
dataDir=${DATA}/zookeeper
clientPort=2181
maxClientCnxns=0
admin.enableServer=false
4lw.commands.whitelist=*
EOF

# ---------- 5. 环境变量 ----------
log "5/7 写 /etc/profile"
if ! grep -q '^export KAFKA_HOME=' /etc/profile; then
  cat >> /etc/profile <<EOF

# >>> kafka (added by install-kafka.sh) >>>
export KAFKA_HOME=${KAFKA_HOME}
export PATH=\$PATH:\$KAFKA_HOME/bin
# <<< kafka <<<
EOF
  echo "已追加 KAFKA_HOME 到 /etc/profile"
else
  sed -i "s|^export KAFKA_HOME=.*|export KAFKA_HOME=${KAFKA_HOME}|" /etc/profile
  echo "/etc/profile 已有 KAFKA_HOME, 已更新路径"
fi

# ---------- 6. 防火墙 ----------
log "6/7 放行端口 9092 / 2181"
if systemctl is-active --quiet firewalld 2>/dev/null; then
  firewall-cmd --add-port=9092/tcp --add-port=2181/tcp >/dev/null 2>&1
  firewall-cmd --permanent --add-port=9092/tcp --add-port=2181/tcp >/dev/null 2>&1
  firewall-cmd --reload >/dev/null 2>&1
  echo "firewalld: 9092/tcp 2181/tcp 已放行"
else
  warn "firewalld 未运行, 跳过"
fi

# ---------- 7. 启动 ----------
log "7/7 启动 ZooKeeper + Kafka"
"$KAFKA_HOME/bin/zookeeper-server-start.sh" -daemon "$ZP" >/dev/null 2>&1
for i in $(seq 1 30); do
  ss -lnt 2>/dev/null | grep -q ':2181 ' && break
  sleep 1
done
ss -lnt | grep -q ':2181 ' && echo "ZooKeeper: 2181 已监听" || warn "ZooKeeper 2181 未监听"

"$KAFKA_HOME/bin/kafka-server-start.sh" -daemon "$SP" >/dev/null 2>&1
for i in $(seq 1 45); do
  ss -lnt 2>/dev/null | grep -q ':9092 ' && break
  sleep 1
done
ss -lnt | grep -q ':9092 ' && echo "Kafka: 9092 已监听" || { warn "Kafka 9092 未监听, 日志:"; tail -20 "$KAFKA_HOME/logs/server.log"; }

log "完成"
echo "KAFKA_HOME=$KAFKA_HOME   停止: \$KAFKA_HOME/bin/kafka-server-stop.sh ; \$KAFKA_HOME/bin/zookeeper-server-stop.sh"
