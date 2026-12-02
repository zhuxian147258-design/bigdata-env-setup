#!/usr/bin/env bash
source /etc/profile
echo "=== mysql bigdata ==="
mysql -uroot -p123456 -N -e "show databases;" 2>/dev/null
echo "--- tables in bigdata ---"
mysql -uroot -p123456 -N -e "show tables from bigdata;" 2>/dev/null
echo "=== ports ==="
ss -lnt | grep -E ':(9092|2181|8081|3306) '
echo "=== processes ==="
jps 2>/dev/null | head -10
echo "=== firewall ports ==="
firewall-cmd --list-ports 2>/dev/null
echo "=== kafka home ==="
ls -ld /usr/local/soft/kafka-3.6.1; du -sh /usr/local/soft/kafka-3.6.1
