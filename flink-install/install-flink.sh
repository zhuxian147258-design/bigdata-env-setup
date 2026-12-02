#!/usr/bin/env bash
# =============================================================
#  Flink 1.17.2 单机安装 / 配置脚本
#  目标环境: CentOS/RHEL 7+ , JDK 8 , 已通网, root 执行
#  用法:  bash install-flink.sh [/tmp/flink-1.17.2-bin-scala_2.12.tgz]
#  幂等: 可重复执行, 每次都会重装 /opt/flink 并重启集群
# =============================================================
set -uo pipefail

VER=1.17.2
FLINK_HOME=/opt/flink
TGZ="${1:-/tmp/flink-1.17.2-bin-scala_2.12.tgz}"

log()  { printf '\n\033[1;32m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33m[warn] %s\033[0m\n' "$*"; }
die()  { printf '\033[1;31m[fail] %s\033[0m\n' "$*" >&2; exit 1; }

[ "$(id -u)" -eq 0 ] || die "请用 root 执行"
[ -f "$TGZ" ] || die "找不到安装包: $TGZ （先上传到 /tmp 再执行）"

# ---------- 1. Java 检查 ----------
log "1/6 检查 Java"
command -v java >/dev/null 2>&1 || die "未找到 java, 请先安装 JDK 8"
JLINE=$(java -version 2>&1 | head -1)
echo "$JLINE"
JMAIN=$(echo "$JLINE" | sed -n 's/.*version "1\.\([0-9]*\).*/\1/p')
[ -z "$JMAIN" ] && JMAIN=$(echo "$JLINE" | sed -n 's/.*version "\([0-9]*\).*/\1/p')
[ "${JMAIN:-0}" -le 11 ] || warn "当前 Java 主版本 $JMAIN, Flink $VER 官方支持 8/11"

# ---------- 2. 校验 + 解压 ----------
log "2/6 校验安装包"
if [ -f "${TGZ}.sha512" ]; then
  ( cd "$(dirname "$TGZ")" && sha512sum -c "$(basename "$TGZ").sha512" ) \
    || die "sha512 校验失败: 文件不完整, 请重新上传/下载"
else
  warn "同目录没有 $(basename "$TGZ").sha512, 跳过校验"
fi

log "3/6 解压到 $FLINK_HOME"
mkdir -p /opt
rm -rf "/opt/flink-${VER}" "$FLINK_HOME"
tar -xzf "$TGZ" -C /opt || die "解压失败(文件可能损坏)"
[ -d "/opt/flink-${VER}" ] || die "解压后目录名不是 flink-${VER}, 请检查包"
mv "/opt/flink-${VER}" "$FLINK_HOME"

# ---------- 4. 写配置 ----------
log "4/6 写配置 $FLINK_HOME/conf/flink-conf.yaml"
CONF="$FLINK_HOME/conf/flink-conf.yaml"
cp -f "$CONF" "${CONF}.bak.$(date +%Y%m%d%H%M%S)"

# 把可能已存在的同名非注释行注释掉, 避免重复键
for k in jobmanager.rpc.address jobmanager.rpc.port \
         jobmanager.memory.process.size taskmanager.memory.process.size \
         taskmanager.numberOfTaskSlots parallelism.default rest.bind-address; do
  sed -i "s|^${k}[[:space:]]*:.*$|# [covered by installer] &|" "$CONF"
done

# 内存按物理内存自适应: <3.8G 用 1G, 否则用默认量级
MEM_KB=$(awk '/^MemTotal/{print $2}' /proc/meminfo)
if [ "${MEM_KB:-0}" -lt 3800000 ]; then JM=1024m; TM=1024m; else JM=1600m; TM=1728m; fi

cat >> "$CONF" <<EOF

# ================= added by install-flink.sh =================
jobmanager.rpc.address: localhost
jobmanager.rpc.port: 6123
jobmanager.memory.process.size: ${JM}
taskmanager.memory.process.size: ${TM}
taskmanager.numberOfTaskSlots: 2
parallelism.default: 2
rest.bind-address: 0.0.0.0
EOF
echo "内存: JM=${JM} TM=${TM} (MemTotal=${MEM_KB}KB)"

# ---------- 5. 防火墙 ----------
log "5/6 放行 8081"
if systemctl is-active --quiet firewalld 2>/dev/null; then
  firewall-cmd --add-port=8081/tcp        >/dev/null 2>&1
  firewall-cmd --permanent --add-port=8081/tcp >/dev/null 2>&1
  firewall-cmd --reload                   >/dev/null 2>&1
  echo "firewalld: 8081/tcp 已放行"
else
  warn "firewalld 未运行, 跳过"
fi

# ---------- 6. 启动 + 验证 ----------
log "6/6 启动集群"
"$FLINK_HOME/bin/stop-cluster.sh" >/dev/null 2>&1
"$FLINK_HOME/bin/start-cluster.sh" || warn "start-cluster.sh 返回非 0, 下面看验证结果"
sleep 6

echo
echo "----- 进程 -----"
ps -ef | grep -E 'StandaloneSessionClusterEntrypoint|TaskManagerRunner' | grep -v grep \
  || warn "没抓到 Flink 进程, 请看 $FLINK_HOME/log/ 下的日志"

echo
echo "----- 端口 / WebUI -----"
curl -s -m 5 -o /dev/null -w "REST http://localhost:8081 : %{http_code}\n" http://localhost:8081/overview \
  || warn "REST 未响应"
IPADDR=$(hostname -I 2>/dev/null | awk '{print $1}')
echo "Web UI:  http://${IPADDR:-<本机IP>}:8081"

echo
echo "----- TaskManager 是否注册上 -----"
curl -s -m 5 http://localhost:8081/taskmanagers 2>/dev/null | head -c 400
echo

log "完成. 停止集群: $FLINK_HOME/bin/stop-cluster.sh"
