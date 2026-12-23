#!/bin/bash
# 在 node1 上执行：功能验证（进程、HDFS 读写、fsck、WordCount、YARN 应用、Web UI）
export JAVA_HOME=/opt/bigdata/jdk1.8.0_201
export HADOOP_HOME=/opt/bigdata/hadoop
export PATH=$PATH:$JAVA_HOME/bin:$HADOOP_HOME/bin:$HADOOP_HOME/sbin

echo '===== 1. 三节点进程清单 ====='
for h in node1 node2 node3; do echo "--- $h"; ssh "$h" "export JAVA_HOME=$JAVA_HOME; $JAVA_HOME/bin/jps"; done

echo '===== 2. HDFS 建目录、上传、查看列表（副本数 3） ====='
hdfs dfs -mkdir -p /user/root/test
hdfs dfs -put -f /etc/hosts /user/root/test/hosts.txt
hdfs dfs -ls -h /user/root/test
echo '----- cat 读取 -----'
hdfs dfs -cat /user/root/test/hosts.txt

echo '===== 3. fsck 块与副本位置 ====='
hdfs fsck /user/root/test/hosts.txt -files -blocks -locations

echo '===== 4. WordCount MapReduce 作业（YARN） ====='
OUT=/user/root/wc/output_$(date +%H%M%S)
yarn jar $HADOOP_HOME/share/hadoop/mapreduce/hadoop-mapreduce-examples-3.3.6.jar \
  wordcount /user/root/wc/input $OUT > /tmp/wc_run.log 2>&1
echo "yarn exit code: $?"
grep -E 'Running job|completed successfully|map 100% reduce 100%|Map input records|Map output records|Reduce input groups|Reduce output records|Bytes Written' /tmp/wc_run.log | cut -c1-150
hdfs dfs -ls -h $OUT
hdfs dfs -cat $OUT/part-r-00000 | head -10
hdfs dfs -cat $OUT/part-r-00000 | wc -l

echo '===== 5. YARN 应用列表 ====='
yarn application -list -appStates ALL 2>/dev/null | head -8

echo '===== 6. Web UI 探测 ====='
for p in 9870 8088 9868; do echo -n "http://node1:$p -> HTTP "; curl -s -o /dev/null -w '%{http_code}\n' -L http://node1:$p/; done
curl -s http://node1:8088/ws/v1/cluster/metrics | head -c 400; echo