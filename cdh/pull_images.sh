#!/bin/bash
# 起 dockerd（WSL 下 systemd 不可靠），并拉取 CDH 离线仓库镜像
set -u
if ! docker info >/dev/null 2>&1; then
  pkill -x dockerd >/dev/null 2>&1 || true
  sleep 1
  nohup /usr/bin/dockerd --host=unix:///var/run/docker.sock >/var/log/dockerd-manual.log 2>&1 &
  for _ in $(seq 1 40); do docker info >/dev/null 2>&1 && break; sleep 1; done
fi
docker info --format 'server={{.ServerVersion}}'

echo "=== pull parcels image ==="
timeout 3000 docker pull lencent/cdh:parcels-6.3.2 2>&1 | tail -3
echo "=== pull cm repo image ==="
timeout 1200 docker pull lencent/cdh:redhat7-cm-6.3.1 2>&1 | tail -3
echo "=== images ==="
docker images --format '{{.Repository}}:{{.Tag}} {{.Size}}' | grep -i cdh
