#!/bin/bash
# 02-ssh-passwdless.sh —— 在 MASTER（默认 node1）上执行，可重复执行（幂等）
# 生成密钥并把公钥分发到 NODES 中的所有节点（含自身），实现节点间免密登录
set -e
SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
. "$SCRIPT_DIR/00-env.sh"

[ -f ~/.ssh/id_rsa ] || ssh-keygen -t rsa -N '' -f ~/.ssh/id_rsa

# 1) MASTER 免密登录所有节点（已能免密则跳过，不重复输入密码）
for h in $NODES; do
  if ! ssh -o BatchMode=yes -o ConnectTimeout=3 "$h" hostname >/dev/null 2>&1; then
    ssh-copy-id -i ~/.ssh/id_rsa.pub root@"$h"   # 仅首次需要输入一次 root 密码
  fi
done

# 2) 关闭首次连接的主机指纹询问（所有节点统一，已写过的行不重复追加）
for h in $NODES; do
  grep -q '^StrictHostKeyChecking no' /etc/ssh/ssh_config || echo 'StrictHostKeyChecking no' >> /etc/ssh/ssh_config
  grep -q '^UserKnownHostsFile /dev/null' /etc/ssh/ssh_config || echo 'UserKnownHostsFile /dev/null' >> /etc/ssh/ssh_config
  [ "$h" = "$MASTER" ] || scp -q /etc/ssh/ssh_config root@"$h":/etc/ssh/ssh_config
done

# 3) 节点之间也互相免密：MASTER 公钥追加到其他节点；其他节点公钥追加到 MASTER
for h in $WORKERS; do
  ssh "$h" "mkdir -p ~/.ssh; grep -qF '$(cat ~/.ssh/id_rsa.pub)' ~/.ssh/authorized_keys 2>/dev/null || echo '$(cat ~/.ssh/id_rsa.pub)' >> ~/.ssh/authorized_keys"
  ssh "$h" 'cat ~/.ssh/id_rsa.pub 2>/dev/null' >> ~/.ssh/authorized_keys || true
done
sort -u ~/.ssh/authorized_keys -o ~/.ssh/authorized_keys 2>/dev/null || true

# 4) 验证
for h in $NODES; do
  echo -n "$MASTER -> $h: "; ssh -o BatchMode=yes "$h" hostname
done