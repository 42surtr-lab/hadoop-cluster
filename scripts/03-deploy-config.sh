#!/bin/bash
# 03-deploy-config.sh —— 在 MASTER（默认 node1）上执行，用仓库 config/ 覆盖三节点配置并做 md5 校验；可重复执行（幂等）
# 节点清单来自 ../config/hosts（或 HOSTS_FILE），Hadoop 配置目录可用 CONF_DIR 覆盖
# 前置：JDK 已解压到 $JAVA_HOME，Hadoop 已解压到 $HADOOP_HOME（三节点一致）
set -e
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
. "$SCRIPT_DIR/00-env.sh"
CONF_SRC=$REPO_DIR/config
CONF_DIR=${CONF_DIR:-$HADOOP_HOME/etc/hadoop}
FILES="core-site.xml hdfs-site.xml mapred-site.xml yarn-site.xml hadoop-env.sh workers"

# 本节点（MASTER）直接覆盖
for f in $FILES; do
  cp -f "$CONF_SRC/$f" "$CONF_DIR/$f"
done
# 其余节点 scp 覆盖（重复执行结果相同）
for h in $NODES; do
  [ "$h" = "$MASTER" ] && continue
  for f in $FILES; do
    scp -q "$CONF_SRC/$f" root@"$h":"$CONF_DIR/$f"
  done
done

echo '--- md5 校验（各节点应完全一致）'
for h in $NODES; do
  echo "--- $h"
  ssh "$h" "cd $CONF_DIR && md5sum $FILES"
done

echo '--- 各节点 /etc/hosts 中的集群条目（应为 HOSTS_FILE 的映射）'
for h in $NODES; do
  echo "--- $h"
  ssh "$h" "grep -E '^[0-9]' /etc/hosts | grep -v '^127\\.'"
done