#!/bin/bash
for u in https://docker.m.daocloud.io/v2/lencent/cdh/tags/list \
         https://docker.1ms.run/v2/lencent/cdh/tags/list \
         https://hub.rat.dev/v2/lencent/cdh/tags/list ; do
  echo "== $u"
  curl -s -m 25 "$u" | head -c 800
  echo
done
