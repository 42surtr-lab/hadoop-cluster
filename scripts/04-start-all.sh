#!/bin/bash
# 在 node1 上执行：首次格式化 NameNode（仅当元数据目录不存在），再启动 HDFS 与 YARN
set -e
export JAVA_HOME=/opt/bigdata/jdk1.8.0_201
export HADOOP_HOME=/opt/bigdata/hadoop
export PATH=$PATH:$JAVA_HOME/bin:$HADOOP_HOME/bin:$HADOOP_HOME/sbin

if [ ! -d /opt/bigdata/hadoop/dfs/name/current ]; then
  hdfs namenode -format -nonInteractive
fi

# 若已在运行先停再启，保证配置改动生效
stop-yarn.sh >/dev/null 2>&1 || true
stop-dfs.sh >/dev/null 2>&1 || true
start-dfs.sh
start-yarn.sh
sleep 5

for h in node1 node2 node3; do
  echo "===== $h ====="
  ssh "$h" "export JAVA_HOME=$JAVA_HOME; $JAVA_HOME/bin/jps"
done