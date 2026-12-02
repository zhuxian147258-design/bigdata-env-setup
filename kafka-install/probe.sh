#!/usr/bin/env bash
H=/usr/local/soft/hadoop-3.1.3
echo "== core-site =="
sed -n '1,60p' $H/etc/hadoop/core-site.xml 2>/dev/null | grep -vE '^\s*$'
echo "== hdfs-site =="
grep -E 'name>|value>' $H/etc/hadoop/hdfs-site.xml 2>/dev/null | head -20
echo "== slaves =="
cat $H/etc/hadoop/slaves 2>/dev/null
echo "== profile =="
grep -E 'HADOOP|JAVA_HOME|KAFKA|FLINK|YARN' /etc/profile
echo "== hadoop dirs =="
ls -d $H/tmp/* 2>/dev/null; ls -d /data 2>/dev/null && ls /data
echo "== mysql =="
mysql --version 2>/dev/null; systemctl is-active mysqld 2>/dev/null
echo "== flink bin =="
ls /opt/flink/bin | head -20
echo "== zk? =="
ls /usr/local/soft | grep -i -E 'zoo|kafka'
echo "== selinux/firewall =="
getenforce 2>/dev/null; systemctl is-active firewalld 2>/dev/null
echo "== python =="
which python3; python3 -c 'import paramiko' 2>&1 | head -2
