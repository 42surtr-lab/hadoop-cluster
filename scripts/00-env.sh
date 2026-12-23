#!/bin/bash
# 00-env.sh —— 公共环境，被 01~06 脚本 source。
# 节点清单、主节点、JDK/Hadoop 路径均可用环境变量覆盖，默认读取 ../config/hosts（参数化，换 IP/主机名只改该文件）：
#   HOSTS_FILE  节点清单文件，默认 ../config/hosts（每行 "IP 主机名"）
#   NODES       节点列表，默认由 HOSTS_FILE 解析
#   MASTER      主节点（NameNode/ResourceManager 所在），默认 NODES 第一个
#   JAVA_HOME / HADOOP_HOME  默认 /opt/bigdata/jdk1.8.0_201、/opt/bigdata/hadoop
REPO_DIR=${REPO_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}
HOSTS_FILE=${HOSTS_FILE:-$REPO_DIR/config/hosts}
if [ -z "$NODES" ]; then
  NODES=$(awk 'NF>=2 && $1 !~ /^#/ && $1 !~ /^127\./ {printf "%s ", $2}' "$HOSTS_FILE")
  NODES=${NODES% }
fi
MASTER=${MASTER:-$(echo "$NODES" | awk '{print $1}')}
WORKERS=${WORKERS:-$(echo "$NODES" | awk '{$1=""; print $0}' | sed 's/^ *//')}
JAVA_HOME=${JAVA_HOME:-/opt/bigdata/jdk1.8.0_201}
HADOOP_HOME=${HADOOP_HOME:-/opt/bigdata/hadoop}
export REPO_DIR HOSTS_FILE NODES MASTER WORKERS JAVA_HOME HADOOP_HOME
export PATH=$PATH:$JAVA_HOME/bin:$HADOOP_HOME/bin:$HADOOP_HOME/sbin