#!/bin/bash
set -u
echo "=== current images ==="
docker images --format '{{.Repository}}:{{.Tag}} {{.Size}}'
echo "=== pull parcels-6.3.1 ==="
timeout 3000 docker pull lencent/cdh:parcels-6.3.1 2>&1 | tail -4
echo "=== pull centos:7 ==="
timeout 900 docker pull centos:7 2>&1 | tail -3
echo "=== images after ==="
docker images --format '{{.Repository}}:{{.Tag}} {{.Size}}'
