#!/bin/bash
# 在 node1 上执行：把仓库 config/ 下的配置文件分发到三节点 hadoop 配置目录，并校验 md5
# 前置：JDK 已解压到 /opt/bigdata/jdk1.8.0_201，Hadoop 已解压到 /opt/bigdata/hadoop（三节点）
set -e
REPO_DIR=$(cd "$(dirname "$0")/.." && pwd)
CONF_SRC=$REPO_DIR/config
CONF_DIR=/opt/bigdata/hadoop/etc/hadoop
FILES="core-site.xml hdfs-site.xml mapred-site.xml yarn-site.xml hadoop-env.sh workers"

for f in $FILES; do
  cp -f "$CONF_SRC/$f" "$CONF_DIR/$f"
done
for h in node2 node3; do
  for f in $FILES; do
    scp -q "$CONF_SRC/$f" root@"$h":"$CONF_DIR/$f"
  done
done

echo '--- md5 校验（三节点应完全一致）'
for h in node1 node2 node3; do
  echo "--- $h"
  ssh "$h" "md5sum $CONF_DIR/core-site.xml $CONF_DIR/hdfs-site.xml $CONF_DIR/mapred-site.xml $CONF_DIR/yarn-site.xml $CONF_DIR/workers $CONF_DIR/hadoop-env.sh"
done

echo '--- 各节点 /etc/hosts 应包含 192.168.148.11/12/13 三行'
for h in node1 node2 node3; do
  ssh "$h" "grep -c '192.168.148.' /etc/hosts"
done