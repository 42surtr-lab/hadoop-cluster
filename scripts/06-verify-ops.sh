#!/bin/bash
# 06-verify-ops.sh —— 在 MASTER（默认 node1）上执行：运维验证（DataNode 宕机与恢复、检查点）；可重复执行（幂等）
# 说明：心跳参数已按 config/hdfs-site.xml 调小（dfs.heartbeat.interval=3，recheck-interval=5000ms），
#       因此下线约 30~60 秒即可在 fsck 中看到 under replicated；默认参数需等约 10.5 分钟。
# 被停/起的 DataNode 默认取 WORKERS 第一个节点，可用 TARGET=nodeX 覆盖；本脚本不清理任何数据目录。
set -e
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
. "$SCRIPT_DIR/00-env.sh"
TARGET=${TARGET:-$(echo "$WORKERS" | awk '{print $1}')}
[ -n "$TARGET" ] || { echo "WORKERS 为空，无法确定要停的 DataNode" >&2; exit 1; }

echo '===== 1. 基线 fsck（3 副本） ====='
hdfs fsck /user/root/test/hosts.txt -files -blocks -locations | grep -E 'Status:|Number of data-nodes|Live_repl|Under-replicated'

echo "===== 2. 停止 $TARGET 上的 DataNode ====="
ssh "$TARGET" "export JAVA_HOME=$JAVA_HOME; export PATH=\$PATH:$JAVA_HOME/bin:$HADOOP_HOME/bin:$HADOOP_HOME/sbin; jps | grep -v Jps; hdfs --daemon stop datanode; sleep 2; jps | grep -v Jps"
echo '等待 NameNode 判定节点失联（约 45 秒）...'
sleep 45
echo '----- 下线后 dfsadmin -report / fsck -----'
hdfs dfsadmin -report 2>/dev/null | grep -E 'Live datanodes|Under replicated blocks'
hdfs fsck /user/root/test/hosts.txt -files -blocks -locations | grep -E 'Under replicated|Live_repl|Number of data-nodes|Average block replication|Missing replicas|Status:'

echo "===== 3. 启动 $TARGET 上的 DataNode，等待其重新注册 ====="
ssh "$TARGET" "export JAVA_HOME=$JAVA_HOME; export PATH=\$PATH:$JAVA_HOME/bin:$HADOOP_HOME/bin:$HADOOP_HOME/sbin; hdfs --daemon start datanode; sleep 3; jps | grep -v Jps"
sleep 25
hdfs dfsadmin -report 2>/dev/null | grep -E 'Live datanodes|Under replicated blocks'
hdfs fsck /user/root/test/hosts.txt -files -blocks -locations | grep -E 'Live_repl|Number of data-nodes|Status:'

echo '===== 4. 检查点：rollEdits + saveNamespace ====='
echo '[before] NameNode current:'
ls -l $HADOOP_HOME/dfs/name/current/ | grep -E 'fsimage|edits|seen_txid' | cut -c24-
hdfs dfsadmin -rollEdits
hdfs dfsadmin -safemode enter
hdfs dfsadmin -saveNamespace
hdfs dfsadmin -safemode leave
echo '[after] NameNode current:'
ls -l $HADOOP_HOME/dfs/name/current/ | grep -E 'fsimage|edits|seen_txid' | cut -c24-

echo '===== 5. SecondaryNameNode 检查点目录与日志 ====='
ls -l $HADOOP_HOME/tmp/dfs/namesecondary/current/ | cut -c24-
grep -E 'Checkpoint Period|Log Size Trigger|Downloaded file|Checkpointer about to load|Checkpoint done' \
  $HADOOP_HOME/logs/hadoop-root-secondarynamenode-$(hostname).log | tail -8 | cut -c1-190

echo '===== 6. 最终状态 ====='
hdfs dfsadmin -report 2>/dev/null | grep -E 'Live datanodes|Under replicated blocks|Missing blocks' | head -5