#!/bin/bash
# 04-start-all.sh —— 在 MASTER（默认 node1）上执行：首次格式化 NameNode（仅当元数据目录不存在），再启动 HDFS 与 YARN；可重复执行（幂等）
set -e
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
. "$SCRIPT_DIR/00-env.sh"
NAME_DIR=${NAME_DIR:-$HADOOP_HOME/dfs/name}

if [ ! -d "$NAME_DIR/current" ]; then
  hdfs namenode -format -nonInteractive
else
  echo "NameNode 已格式化（$NAME_DIR/current 存在），跳过 format"
fi

# 若已在运行先停再启，保证配置改动生效（未运行时忽略报错）
stop-yarn.sh >/dev/null 2>&1 || true
stop-dfs.sh >/dev/null 2>&1 || true
start-dfs.sh
start-yarn.sh
sleep 5

for h in $NODES; do
  echo "===== $h ====="
  ssh "$h" "export JAVA_HOME=$JAVA_HOME; $JAVA_HOME/bin/jps"
done