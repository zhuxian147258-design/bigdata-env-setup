# Kafka 3.6.1 + Flink SQL 环境安装记录

> 虚拟机：`master` 192.168.93.100（CentOS 7.9 / JDK 8 / root）
> 完成时间：2026-11-07

## 1. Kafka 3.6.1（ZooKeeper 模式）

| 项 | 值 |
| --- | --- |
| 安装包 | 华为云镜像 `kafka_2.13-3.6.1.tgz`（113,466,638 字节） |
| 安装目录 | `/usr/local/soft/kafka-3.6.1` |
| 配置 | `config/server.properties`、`config/zookeeper.properties`（脚本生成） |
| 数据目录 | `/usr/local/soft/kafka-3.6.1/data/{kafka-logs,zookeeper}` |
| 环境变量 | `/etc/profile` 已追加 `KAFKA_HOME` + `PATH` |
| 监听 | `PLAINTEXT://master:9092`，ZK `master:2181` |
| 防火墙 | 9092/tcp、2181/tcp 已放行 |

启动 / 停止：

```bash
source /etc/profile
# 启动
zookeeper-server-start.sh -daemon $KAFKA_HOME/config/zookeeper.properties
kafka-server-start.sh -daemon $KAFKA_HOME/config/server.properties
# 停止
kafka-server-stop.sh
zookeeper-server-stop.sh
```

验证过：建 topic `students`（1 分区 1 副本）→ 生产 3 条 → 消费 3 条，全部成功。
当前 topic：`students`（3 条测试消息）、`words`（9 条测试消息）、`__consumer_offsets`。

## 2. Flink SQL 连接器（Flink 1.17.2 @ /opt/flink）

已放入 `/opt/flink/lib`：

- `flink-sql-connector-kafka-3.1.0-1.17.jar`
- `flink-connector-jdbc-3.1.2-1.17.jar`
- `mysql-connector-j-8.0.33.jar`
- `flink-sql-connector-mysql-cdc-2.4.2.jar`

`/etc/profile` 已追加 `HADOOP_CONF_DIR`（HDFS 访问用）。

验证过：Flink SQL 从 Kafka topic `words` 读到 9 行；jdbc / mysql-cdc 两种表 DDL 均能创建。
非交互执行 SQL 时需要在脚本第一行加 `SET 'sql-client.execution.result-mode' = 'tableau';`。

集群：

```bash
/opt/flink/bin/start-cluster.sh     # Web UI: http://192.168.93.100:8081
/opt/flink/bin/stop-cluster.sh
```

## 3. HDFS

NameNode/DataNode 已启动（9000 RPC、9870 WebUI，已过 safe mode），数据目录
`/usr/local/soft/hadoop-3.1.3/data` 是之前就格式化好的，未重新 format。

```bash
start-dfs.sh
hdfs dfs -ls /
```

## 4. cars.json → Kafka 生产者

| 项 | 值 |
| --- | --- |
| 脚本 | `/usr/local/soft/data/cars_to_kafka.py`（来自微信群文件） |
| 依赖 | kafka-python 2.0.2（pip 无 SSL，用 wheel 离线装） |
| topic | `cars`（1 分区 1 副本，当前 0 条，等真实数据） |
| 启停脚本 | `/usr/local/soft/data/run-cars.sh start\|stop\|status` |

用 50 条模拟数据验证过：producer 写入 → consumer 读取 → offset 50，链路正常。
真实数据 `cars.json`（342.8M）需先在微信里点下载，再上传到 `/usr/local/soft/data/`。

注意：脚本每条 `sleep 0.1s`，数据量大时会很慢（按 34 万行算约 9.5 小时）。

## 未处理 / 已知差异

1. **YARN**：当前 Flink 是 standalone 模式。文档里的 `yarn-session.sh -d` 需要先起 YARN，
   否则用 `/opt/flink/bin/start-cluster.sh` 代替。
2. **MySQL 库**：文档用 `jdbc:mysql://master:3306/bigdata`，但 master 上还没有 `bigdata` 库
   （现有库：hive / myemployees / retail_exam_large / szt）。
3. **Doris**：master 上没有 Doris，`flink-doris-connector` 未安装。
4. **HDFS 数据**：`/data/students` 目录和 CSV 数据还没有。

## 脚本

- `install-kafka.sh`：Kafka 安装/重装（幂等）
- `setup-flink-sql.sh`：连接器下载安装（幂等）
- `verify-kafka.sh` / `verify-flink-kafka.sh` / `verify-flink-connectors.sh`：验证脚本
