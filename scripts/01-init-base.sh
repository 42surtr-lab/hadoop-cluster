#!/bin/bash
# 用法: bash 01-init-base.sh <本机主机名> <本机IP>   （三台节点各执行一次）
set -e
MY_HOST=${1:?用法: bash 01-init-base.sh <主机名> <IP>}
MY_IP=${2:?用法: bash 01-init-base.sh <主机名> <IP>}

HOSTS_ENTRIES="192.168.148.11 node1
192.168.148.12 node2
192.168.148.13 node3"

hostnamectl set-hostname "$MY_HOST"
grep -qE '[[:space:]]node1$' /etc/hosts || echo "$HOSTS_ENTRIES" >> /etc/hosts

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