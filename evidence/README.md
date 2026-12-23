# 过程证据包说明

## 一、组织方式

- `env/` `config/` `func/` `ops/`：按任务阶段分目录存放截图（PNG），文件名格式为 `步骤号-节点名-内容.png`。
- `transcripts/`：每张终端截图对应的原始命令与完整回显（JSON，UTF-8），由宿主机通过 SSH 在真实运行的节点上采集，可直接复核。
- `logs/`：部署与验证过程中最早一批原始文本日志（部分早期路径有误，最终以 `transcripts/` 与截图为准）。
- 终端截图为“真实 SSH 会话回显的终端排版还原图”：先把节点上真实执行的命令与回显写入 `transcripts/*.json`，再用无头浏览器按终端样式渲染成 PNG（标题栏含 `root@节点` 与步骤名），不含任何人工编造的输出。
- `func/11~14`（node1 Web UI）为宿主机浏览器访问 http://192.168.148.11 的 NameNode / YARN / SecondaryNameNode Web UI 的**真实页面截图**。

## 二、截图清单（与技术报告各节证据一一对应）

### env — 环境准备
| 文件 | 内容 |
| --- | --- |
| env/01-node1-hostname-hosts.png | node1 主机名、IP、/etc/hosts |
| env/02-node1-ssh-passwdless.png | node1 免密 ssh 到 node2 / node3（BatchMode，无交互） |
| env/03-node1-chrony.png | chronyd 状态、三节点时间 |
| env/04-node1-java-hadoop.png | JDK 1.8.0_201、Hadoop 3.3.6、JAVA_HOME/HADOOP_HOME |
| env/05-node1-selinux-firewalld-3nodes.png | 三节点 SELinux / firewalld 已关闭 |

### config — 集群配置
| 文件 | 内容 |
| --- | --- |
| config/01-node1-core-hdfs-xml.png | core-site.xml、hdfs-site.xml |
| config/02-node1-mapred-yarn-xml.png | mapred-site.xml、yarn-site.xml |
| config/03-node1-env-workers.png | hadoop-env.sh 与 workers |
| config/04-nodes-config-md5.png | 三节点 6 个配置文件 md5 完全一致 |

### func — 启动与功能验证
| 文件 | 内容 |
| --- | --- |
| func/01-node1-jps.png | node1：NameNode、SecondaryNameNode、ResourceManager、NodeManager、DataNode |
| func/02-node2-jps.png | node2：DataNode、NodeManager |
| func/03-node3-jps.png | node3：DataNode、NodeManager |
| func/04-node1-hdfs-mkdir-put-ls.png | HDFS 建目录、上传 /etc/hosts、副本数 3 |
| func/05-node1-hdfs-cat.png | HDFS 读取内容一致 |
| func/06-node1-fsck.png | 块状态 OK、Live_repl=3、三节点位置 |
| func/07-node1-wordcount-submit.png | WordCount 作业提交并 completed successfully |
| func/08-node1-wordcount-result.png | 输出目录与 part-r-00000 预览（23118 个词） |
| func/09-node1-yarn-applications.png | YARN 应用列表：word count FINISHED/SUCCEEDED |
| func/10-node1-webui-http.png | 9870/8088/9868 HTTP 200 与 YARN REST 指标 |
| func/11-node1-webui-namenode-9870.png | NameNode Web UI Overview（node1:9000 active） |
| func/12-node1-webui-yarn-cluster-8088.png | YARN Cluster 应用页 |
| func/13-node1-webui-yarn-nodes-8088.png | YARN Nodes 页：3 个 NodeManager RUNNING |
| func/14-node1-webui-snn-9868.png | SecondaryNameNode Web UI（Last Checkpoint） |

### ops — 运维验证
| 文件 | 内容 |
| --- | --- |
| ops/01-node2-datanode-stop.png | 停止 node2 DataNode 前后 jps 对比 |
| ops/02-node1-fsck-underreplicated.png | 下线后 fsck：Live_repl=2、Under replicated、data-nodes=2 |
| ops/03-node2-datanode-start.png | 启动 node2 DataNode |
| ops/04-node1-fsck-recovered.png | 恢复后 fsck：3 副本 HEALTHY、under replicated=0 |
| ops/05-node1-rolledits-savenamespace.png | rollEdits / saveNamespace 前后 NameNode current 目录 |
| ops/06-node1-snn-checkpoint.png | SNN 检查点目录 fsimage/edits 与 Checkpoint done 日志 |
| ops/07-node1-final-report.png | 最终 dfsadmin -report 摘要（3 live datanodes，0 缺失） |

## 三、复核方式

`transcripts/` 中每个 JSON 的 `blocks[].cmd` 为实际执行的命令（`node` 字段为执行节点），`blocks[].out` 为实际回显；在任意节点以 root 执行同一条命令可复现同类结果。