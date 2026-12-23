#!/bin/bash
# 在 node1 上执行：运维验证（DataNode 宕机与恢复、检查点）
# 说明：心跳参数已按 config/hdfs-site.xml 调小（dfs.heartbeat.interval=3，recheck-interval=5000ms），
#       因此下线约 30~60 秒即可在 fsck 中看到 under replicated；默认参数需等约 10.5 分钟。
export JAVA_HOME=/opt/bigdata/jdk1.8.0_201
export HADOOP_HOME=/opt/bigdata/hadoop
export PATH=$PATH:$JAVA_HOME/bin:$HADOOP_HOME/bin:$HADOOP_HOME/sbin

echo '===== 1. 基线 fsck（3 副本） ====='
hdfs fsck /user/root/test/hosts.txt -files -blocks -locations | grep -E 'Status:|Number of data-nodes|Live_repl|Under-replicated'

echo '===== 2. 停止 node2 DataNode ====='
ssh node2 "export JAVA_HOME=$JAVA_HOME; export PATH=\$PATH:$JAVA_HOME/bin:$HADOOP_HOME/bin:$HADOOP_HOME/sbin; jps | grep -v Jps; hdfs --daemon stop datanode; sleep 2; jps | grep -v Jps"
echo '等待 NameNode 判定节点失联（约 45 秒）...'
sleep 45
echo '----- 下线后 dfsadmin -report / fsck -----'
hdfs dfsadmin -report 2>/dev/null | grep -E 'Live datanodes|Under replicated blocks'
hdfs fsck /user/root/test/hosts.txt -files -blocks -locations | grep -E 'Under replicated|Live_repl|Number of data-nodes|Average block replication|Missing replicas|Status:'

echo '===== 3. 启动 node2 DataNode，等待其重新注册 ====='
ssh node2 "export JAVA_HOME=$JAVA_HOME; export PATH=\$PATH:$JAVA_HOME/bin:$HADOOP_HOME/bin:$HADOOP_HOME/sbin; hdfs --daemon start datanode; sleep 3; jps | grep -v Jps"
sleep 25
hdfs dfsadmin -report 2>/dev/null | grep -E 'Live datanodes|Under replicated blocks'
hdfs fsck /user/root/test/hosts.txt -files -blocks -locations | grep -E 'Live_repl|Number of data-nodes|Status:'

echo '===== 4. 检查点：rollEdits + saveNamespace ====='
echo '[before] NameNode current:'
ls -l /opt/bigdata/hadoop/dfs/name/current/ | grep -E 'fsimage|edits|seen_txid' | cut -c24-
hdfs dfsadmin -rollEdits
hdfs dfsadmin -safemode enter
hdfs dfsadmin -saveNamespace
hdfs dfsadmin -safemode leave
echo '[after] NameNode current:'
ls -l /opt/bigdata/hadoop/dfs/name/current/ | grep -E 'fsimage|edits|seen_txid' | cut -c24-

echo '===== 5. SecondaryNameNode 检查点目录与日志 ====='
ls -l /opt/bigdata/hadoop/tmp/dfs/namesecondary/current/ | cut -c24-
grep -E 'Checkpoint Period|Log Size Trigger|Downloaded file|Checkpointer about to load|Checkpoint done' \
  /opt/bigdata/hadoop/logs/hadoop-root-secondarynamenode-node1.log | tail -8 | cut -c1-190

echo '===== 6. 最终状态 ====='
hdfs dfsadmin -report 2>/dev/null | grep -E 'Live datanodes|Under replicated blocks|Missing blocks' | head -5