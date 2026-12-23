#!/bin/bash
# 01-init-base.sh —— 三台节点各执行一次，可重复执行（幂等）
# 用法: bash 01-init-base.sh <本机主机名> [本机IP]
# 节点清单不在脚本里写死：默认读取 ../config/hosts，可用 HOSTS_FILE 指定其他文件
set -e
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
. "$SCRIPT_DIR/00-env.sh"

MY_HOST=${1:?用法: bash 01-init-base.sh <主机名> [本机IP]}
MY_IP=${2:-$(awk -v h="$MY_HOST" 'NF>=2 && $2==h {print $1}' "$HOSTS_FILE")}
[ -n "$MY_IP" ] || { echo "在 $HOSTS_FILE 中找不到主机 $MY_HOST" >&2; exit 1; }

# 主机名
hostnamectl set-hostname "$MY_HOST"

# /etc/hosts：先删旧块再写入（重复执行结果一致），映射条目全部来自 HOSTS_FILE
HOST_LINES=$(awk 'NF>=2 && $1 !~ /^#/ && $1 !~ /^127\./ {print $1 "\t" $2}' "$HOSTS_FILE")
sed -i '/^# BEGIN hadoop-cluster$/,/^# END hadoop-cluster$/d' /etc/hosts
printf '# BEGIN hadoop-cluster\n%s\n# END hadoop-cluster\n' "$HOST_LINES" >> /etc/hosts

# 关闭防火墙与 SELinux（教学环境）
systemctl stop firewalld 2>/dev/null || true
systemctl disable firewalld 2>/dev/null || true
setenforce 0 2>/dev/null || true
sed -i 's/^SELINUX=enforcing/SELINUX=disabled/' /etc/selinux/config

# 时间同步
yum install -y chrony
systemctl enable --now chronyd

mkdir -p /opt/bigdata
echo "base init done: host=$(hostname) ip=$(hostname -I | awk '{print $1}') expect=$MY_HOST/$MY_IP"
echo "nodes: $NODES"