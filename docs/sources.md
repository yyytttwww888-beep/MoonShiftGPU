# 来源、参考范围与许可

MoonShiftGPU 在本仓库独立实现静态约束模型、深度优先求解、最小临时容量搜索、回放器、命令行、可视化与验证程序。代码、文档和测试通过 Codex 辅助编写。五个快照均为自行构造的示例。没有移植或复制外部调度器实现。

| 来源 | 使用范围 |
| --- | --- |
| [Kubernetes Deployment](https://kubernetes.io/docs/concepts/workloads/controllers/deployment/) 与 [Schedule GPUs](https://kubernetes.io/docs/tasks/manage-gpus/scheduling-gpus/) | 理解资源请求、新旧副本重叠等术语。求解器采用自行定义的串行策略，没有重现 Kubernetes 控制器 |
| [BasedHardware/omi #7959](https://github.com/BasedHardware/omi/issues/7959) | 公开的 GPU 更新阻塞案例，仅作为选题背景，没有导入日志、图表或代码 |
| [kubectl-schedsim](https://github.com/johejo/kubectl-schedsim) | 比较产品范围。其 audit 在同一快照上分别检查各工作负载。本项目探索多个服务之间的资源释放顺序。无代码依赖 |
| [MoonBit core](https://github.com/moonbitlang/core) | 使用工具链标准库，Apache-2.0。离线演示构建时嵌入许可证和标准库 NOTICE |

项目源码采用 [Apache-2.0](../LICENSE)。使用 GitHub Actions 检查构建和测试，Node.js 用于运行验证脚本和封装浏览器展示。两者均未打包进求解器。生产数据应由使用者在本地处理。
