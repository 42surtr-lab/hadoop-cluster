#!/bin/bash
# 在 node1 上执行：生成密钥并把 node1 公钥分发到三台节点（含自身），实现免密登录
set -e
[ -f ~/.ssh/id_rsa ] || ssh-keygen -t rsa -N '' -f ~/.ssh/id_rsa

for h in node1 node2 node3; do
  if ! ssh -o BatchMode=yes -o ConnectTimeout=3 "$h" hostname >/dev/null 2>&1; then
    ssh-copy-id -i ~/.ssh/id_rsa.pub root@"$h"   # 首次需要输入 root 密码
  fi
done

# 关闭首次连接的主机指纹询问（三节点统一）
for h in node1 node2 node3; do
  grep -q '^StrictHostKeyChecking no' /etc/ssh/ssh_config || echo 'StrictHostKeyChecking no' >> /etc/ssh/ssh_config
  grep -q '^UserKnownHostsFile /dev/null' /etc/ssh/ssh_config || echo 'UserKnownHostsFile /dev/null' >> /etc/ssh/ssh_config
  [ "$h" = node1 ] || scp -q /etc/ssh/ssh_config root@"$h":/etc/ssh/ssh_config
done

# 节点之间也互相免密：把 node1 公钥追加到 node2/node3，node2/node3 公钥追加到 node1
for h in node2 node3; do
  ssh "$h" "mkdir -p ~/.ssh; grep -qF '$(cat ~/.ssh/id_rsa.pub)' ~/.ssh/authorized_keys || echo '$(cat ~/.ssh/id_rsa.pub)' >> ~/.ssh/authorized_keys"
  ssh "$h" 'cat ~/.ssh/id_rsa.pub 2>/dev/null' >> ~/.ssh/authorized_keys || true
done

for h in node2 node3; do
  echo -n "$h -> "; ssh -o BatchMode=yes "$h" hostname
done