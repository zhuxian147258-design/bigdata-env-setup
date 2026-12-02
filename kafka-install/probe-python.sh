#!/usr/bin/env bash
set -uo pipefail
echo "== pythons =="
ls -1 /usr/bin/python3* /usr/local/bin/python3* 2>/dev/null
ls -1 /usr/local/soft/python3.11/bin 2>/dev/null | head
for p in /usr/bin/python3 /usr/local/soft/python3.11/bin/python3 /usr/local/bin/python3; do
  [ -x "$p" ] || continue
  echo "--- $p"
  $p -V 2>&1
  $p -c "import ssl; print('ssl ok', ssl.OPENSSL_VERSION)" 2>&1 | tail -1
done
echo "== pip configure =="
python3 -m pip config list 2>/dev/null
cat /etc/pip.conf 2>/dev/null; cat ~/.pip/pip.conf 2>/dev/null
