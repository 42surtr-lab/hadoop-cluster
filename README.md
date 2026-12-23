# Hadoop 三节点集群搭建与运维实践

## 一、技术栈与环境

| 项 | 配置 |
| --- | --- |
| 宿主机 | Windows 11，16GB 内存，VMware Workstation 17（17.0.0） |
| 操作系统 | CentOS 7.9.2009 minimal × 3（2 vCPU / 2GB 内存 / 25GB 磁盘） |
| 节点与 IP | node1 192.168.148.11、node2 192.168.148.12、node3 192.168.148.13（VMware NAT，VMnet8） |
| JDK | jdk1.8.0_201，安装于 `/opt/bigdata/jdk1.8.0_201`（华为云镜像 `jdk-8u201-linux-x64.tar.gz`） |
| Hadoop | 3.3.6，安装于 `/opt/bigdata/hadoop`（`hadoop-3.3.6.tar.gz`） |
| 集群规模 | 1 个主节点（node1）+ 2 个从节点（node2、node3），3 台全部为 DataNode |
| 运行账号 | root |

## 二、目录结构

```
hadoop-cluster/
├── config/                    与三节点线上生效配置逐字节一致的配置文件
│   ├── core-site.xml          fs.defaultFS=hdfs://node1:9000，hadoop.tmp.dir
│   ├── hdfs-site.xml          副本 3、name/data 目录、SNN 地址、心跳参数
│   ├── mapred-site.xml        yarn 框架 + HADOOP_MAPRED_HOME + 容器内存
│   ├── yarn-site.xml          RM 主机、mapreduce_shuffle、NM 内存/vcore
│   ├── hadoop-env.sh          JAVA_HOME/HADOOP_HOME 与 *_USER=root
│   ├── workers                node1 node2 node3
│   └── hosts                  192.168.148.11/12/13 三行映射
├── scripts/                   部署、启动、验证脚本（Linux bash，按顺序执行，可重复执行）
│   ├── 00-env.sh              公共环境：从 config/hosts 读取节点清单（HOSTS_FILE/NODES/MASTER 可覆盖）
│   ├── 01-init-base.sh        主机名、hosts、防火墙、SELinux、chrony
│   ├── 02-ssh-passwdless.sh   节点间 SSH 免密
│   ├── 03-deploy-config.sh    配置分发到三节点并校验 md5
│   ├── 04-start-all.sh        首次格式化 NameNode，启动 HDFS 与 YARN
│   ├── 05-verify-func.sh      功能验证：进程、HDFS 读写、fsck、WordCount、Web UI
│   └── 06-verify-ops.sh       运维验证：fsck、DataNode 宕机恢复、检查点
├── docs/
│   ├── 角色规划表-定稿.md       节点角色、IP、端口规划
│   └── 部署记录.md             本次真实部署记录、验证结果与复核命令
├── report/
│   ├── 技术报告.md             技术报告（Markdown 源）
│   └── Hadoop集群搭建与运维实践_技术报告.docx   技术报告 Word 版（内嵌 30 张截图）
└── evidence/                  过程证据包
    ├── env/ config/ func/ ops/   截图 PNG（按任务分目录）
    ├── transcripts/            每张终端截图对应的原始命令与回显（JSON）
    ├── logs/                   早期原始文本日志
    └── README.md               证据清单与说明
```

## 三、部署执行顺序（可复现）

1. 准备三台 CentOS 7 虚拟机：静态 IP 按上表，主机名 node1/node2/node3，关闭防火墙与 SELinux。
2. 每台执行 `bash scripts/01-init-base.sh <本机主机名> <本机IP>`。
3. 三台安装 JDK 与 Hadoop 到 `/opt/bigdata/`：`jdk1.8.0_201`、`hadoop`（node1 解压后 `tar cf - bigdata | ssh nodeX 'tar xf - -C /opt'` 分发）。
4. 把 `config/` 下 7 个文件复制到 node1 的 `/opt/bigdata/hadoop/etc/hadoop/`，在 node1 执行 `bash scripts/02-ssh-passwdless.sh`、`bash scripts/03-deploy-config.sh`（脚本会打印三节点 md5 校验）。
5. node1 执行 `bash scripts/04-start-all.sh`（`dfs/name/current` 不存在时才格式化，随后启动 HDFS/YARN 并查看 jps）。
6. 在 node1 执行 `bash scripts/05-verify-func.sh`、`bash scripts/06-verify-ops.sh` 留存结果；截图与 `evidence/` 一一对应。

> 说明：本次真实部署中，虚拟机由 kickstart 无人值守安装，宿主机侧的上传/下发通过 Python paramiko 完成（Windows 端 OpenSSH 私钥受限）；`scripts/` 是在集群就绪后按同一流程整理成的 Linux 侧脚本，便于按顺序复现。
>
> 脚本约定：节点清单只写在 `config/hosts` 一处（格式 `IP 主机名`），`00-env.sh` 解析出 `NODES / MASTER / WORKERS`；换网段或主机名时只改 `config/hosts`（以及 Hadoop 配置里的 `node1` 引用），不用改脚本。也可用环境变量覆盖：`HOSTS_FILE`（其他节点清单文件）、`NODES`、`MASTER`、`TARGET`（06 脚本要停的 DataNode，默认 node2）、`JAVA_HOME`、`HADOOP_HOME`。各脚本均为幂等：01 的 hosts 写入用 `# BEGIN/END hadoop-cluster` 标记块先删后写；02 已免密的节点自动跳过；03 `cp -f`/`scp` 覆盖；04 仅在 `dfs/name/current` 不存在时才 `format`；05 上传用 `-f`、WordCount 输出按时间戳建新目录；06 停/起同一个 DataNode 后复原。

## 四、验证清单（对应考核点）

- [x] 进程齐全：node1 有 NameNode、SecondaryNameNode、ResourceManager、NodeManager、DataNode；node2/node3 有 DataNode、NodeManager（evidence/func/01~03）
- [x] HDFS 读写：建目录、上传 `/etc/hosts` 到 `/user/root/test/hosts.txt`，副本数 3，`cat` 回显一致（func/04~05）
- [x] MapReduce：WordCount 作业 `job_1798009675513_0003` 成功，输出 23118 个词（func/07~09）
- [x] Web UI：NameNode 9870、YARN 8088、SecondaryNameNode 9868 均可访问（func/10~14）
- [x] fsck：`Live_repl=3`，块位于 192.168.148.11/12/13 三台节点，HEALTHY（func/06）
- [x] 宕机恢复：停 node2 DataNode 后 Live datanodes=2、Live_repl=2、under replicated；重启后回到 3 副本 HEALTHY（ops/01~04）
- [x] 检查点：`rollEdits` 新 segment 从 txid 227 开始，`saveNamespace` 生成 `fsimage_...228`；SecondaryNameNode 生成 `fsimage_0000000000000000130` 并打印 `Checkpoint done`（ops/05~06）
- [x] 最终状态：Live datanodes (3)、Under replicated blocks=0、Missing blocks=0（ops/07）

## 五、常见问题（本次实际遇到）

- 首次 `start-dfs.sh` 报 `HDFS_NAMENODE_USER` 未定义：在 `hadoop-env.sh` 补齐 5 个 `*_USER=root`，分发三节点后重启。
- 停 DataNode 后短时间查 fsck 仍是 3 副本：NameNode 默认约 10.5 分钟才判死，调小 `dfs.heartbeat.interval=3`、`dfs.namenode.heartbeat.recheck-interval=5000` 后 30~60 秒可观察到下线。
- SecondaryNameNode 迟迟没有检查点：默认 1 小时 / 100 万条事务才触发，演示时临时调小 `dfs.namenode.checkpoint.txns`、`dfs.namenode.checkpoint.check.period`，取证后恢复默认并重启 SNN。
- WordCount 采集不到作业日志：yarn 客户端日志在 stderr，需 `2>&1` 重定向后再过滤。
- `scripts/*.sh` 在 Windows 编辑后出现 `^M`：执行 `dos2unix scripts/*.sh` 或按 LF 保存。
- DataNode 不上线：检查 `/opt/bigdata/hadoop/dfs/data` 是否残留旧集群数据，清理后重启。
- 节点间通信失败：核对 `/etc/hosts` 与主机名一致，防火墙与 SELinux 已关闭。
- JAVA_HOME 不识别：以节点上 `java -version` 实际路径核对 `hadoop-env.sh`。

## 六、安全与规范

- 仓库中不提交私钥、密码等凭证；节点密码不在代码与报告中出现。
- `evidence/transcripts/*.json` 为原始回显，截图由真实回显渲染/浏览器真实页面截图得到，未修改任何输出内容。
- 参考资料来源在下方“来源”处注明。

## 七、Git 仓库与提交

- 本地仓库：`git init` 于本目录，提交信息见 `git log`。
- 远程仓库（GitHub 组织 `42surtr-lab` 下，Public）：https://github.com/42surtr-lab/hadoop-cluster ，`master` 分支已推送（旧地址 https://github.com/42surtr/hadoop-cluster 会自动跳转到新地址）。
- 教师账号 `nicezack` 已按**只读（Read）**权限邀请为仓库协作者，对方在 GitHub 接受邀请后生效；仓库同时为 Public，不接邀请也可直接浏览、克隆，且未授予任何写权限。

```bash
git remote add origin https://github.com/42surtr-lab/hadoop-cluster.git
git push -u origin master
```

## 八、来源

- Hadoop 官方文档：https://hadoop.apache.org/docs/r3.3.6/
- Hadoop 二进制包：https://mirrors.aliyun.com/apache/hadoop/common/hadoop-3.3.6/hadoop-3.3.6.tar.gz
- JDK 8u201 镜像：https://mirrors.huaweicloud.com/java/jdk/8u201-b09/jdk-8u201-linux-x64.tar.gz
- CentOS 7.9 镜像：CentOS-7-x86_64-DVD-2009.iso（本地已有）

## 九、交付物与作业要求对照

| 要求 | 本仓库对应内容 |
| --- | --- |
| 项目 Git 仓库（可公开或闭源；闭源须把 `nicezack` 加为只读观察者） | 本仓库为 Public（公开），位于 GitHub 组织 `42surtr-lab` 下，并已邀请 `nicezack` 为只读（Read）协作者（待对方接受），未授予写权限 |
| 根目录 README.md：技术栈、环境、部署命令与验证清单 | `README.md` 第一~四节；不含密钥与真实凭据 |
| 技术报告（md/pdf/docx 任一）：概述与角色规划、配置说明、功能与运维验证、拓展任务、问题与解决、总结；按“目的 → 命令/配置原文 → 原理与影响 → 验证证据”书写，截图编号 | `report/技术报告.md` 与 `report/Hadoop集群搭建与运维实践_技术报告.docx`（同一内容两种格式，30 张截图编号为图 2-1 ~ 图 5-7） |
| 过程证据包：按任务分目录、命名含步骤号与节点名、含完整命令/主机名/关键回显 | `evidence/env` `config` `func` `ops`（`步骤号-节点名-内容.png`），`evidence/transcripts/*.json` 为原始回显，清单见 `evidence/README.md` |
| 脚本与 README：部署、启动、验证脚本；hosts 参数化且幂等；README 写明执行顺序与常见问题 | `scripts/00-env.sh` + `01~06`；执行顺序见 README 第三节，常见问题见第五节 |
| 停止 DataNode / kill NameNode / 清理数据目录前须说明影响与恢复步骤 | 报告 5.2、5.3 节“影响与恢复步骤（操作前说明）”；本次未执行 kill NameNode 与清理数据目录 |
| 学术诚信：参考资料须注明来源 | README 第八节“来源”；全部输出为本次集群真实执行结果 |