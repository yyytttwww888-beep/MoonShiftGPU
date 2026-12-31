# MoonShiftGPU

[![Planner checks](https://github.com/yyytttwww888-beep/MoonShiftGPU/actions/workflows/ci.yml/badge.svg)](https://github.com/yyytttwww888-beep/MoonShiftGPU/actions/workflows/ci.yml)

**多个模型共用一批 GPU，先升级谁，最少需要临时借多少张卡？**

MoonShiftGPU 是一个 MoonBit 离线规划库。它把每个模型副本的位置放进同一份资源账本，同时搜索升级顺序和落点。可行时返回逐步计划，无解时给出一条阻塞路径及各节点的缺卡数。运行不需要 GPU、模型权重或 Kubernetes 凭据。

**[下载离线演示 MoonShiftGPU.html](https://github.com/yyytttwww888-beep/MoonShiftGPU/raw/refs/heads/main/MoonShiftGPU.html)** · 保存后用浏览器打开即可。可编辑集群配置、重新规划并逐步回放，无需安装 MoonBit 或 Node.js。

## 一个会改变发布顺序的例子

两台机器各有 4 张卡。服务 A 从 4 卡缩到 2 卡，服务 B 从 2 卡扩到 4 卡。旧副本一直服务到新版就绪。此时先升级 B 会卡住，先升级 A 刚好可行。

| 阶段 | n1 已用 | n2 已用 | 发生了什么 |
| --- | ---: | ---: | --- |
| 初始 | 4 | 2 | A 在 n1，B 在 n2 |
| 启动 A 新版 | 4 | 4 | 用掉 n2 上的 2 张空卡 |
| 切换 A | 0 | 4 | 新版就绪，旧版排空后释放 n1 |
| 启动 B 新版 | 4 | 4 | 在 n1 申请完整的 4 张卡 |
| 切换 B | 4 | 2 | 释放旧 B，临时借卡数为 0 |

## 快速运行

安装 [MoonBit 稳定工具链](https://www.moonbitlang.com/download/)。以下为 Bash 命令，第一组只需要 MoonBit 和 Git。

```sh
git clone https://github.com/yyytttwww888-beep/MoonShiftGPU.git
cd MoonShiftGPU
moon version --all
moon check --deny-warn
moon test
moon run cmd/plan -- "$(cat examples/swap.json)"
```

输出应包含 `"status": "feasible"`、`"swing": 0`，先执行 A，再执行 B。命令行接受一个 JSON 字符串。对于较大的文件，可用 Node.js 24 直接读文件或标准输入。

```sh
moon build --target js --release
node tools/plan.mjs examples/bridge.json
node tools/plan.mjs < examples/fleet.json
node tools/demo.mjs
```

双击生成的 `_build/MoonShiftGPU.html`，选择负载、编辑快照并逐步回放。计算在浏览器本地完成。构建演示时需能通过 MOON_HOME 或默认安装路径找到标准库的 NOTICE。

## 五个可复现案例

| 文件 | 使用场景 | 预期 |
| --- | --- | --- |
| [swap](examples/swap.json) | 同一维护窗口内同时扩缩两个模型 | 即使 B 在输入中排第一，也先升级 A |
| [bridge](examples/bridge.json) | 4 卡机器预留 1 卡，旧模型用 3 卡，新模型用 2 卡 | 临时借 2 卡，新版再回迁，归还借卡 |
| [fragmented](examples/fragmented.json) | 两台机器各空 2 卡，单副本要 4 卡 | 无解，两台都差 2 卡，退出码 2 |
| [fleet](examples/fleet.json) | 嵌入、聊天、重排三个服务，带依赖和两个聊天副本 | 按依赖完成 4 次切换，借卡为 0 |
| [symmetry](examples/symmetry.json) | 10 个同配置副本，每个从 1 卡扩到 2 卡 | 最后一次缺少重叠容量，10 个搜索状态即可确认 |

## 作为库使用

在本仓库的子包中导入 `"yyytttwww888-beep/moonshiftgpu" @gpu` 即可调用。参见 [命令行示例](cmd/plan/main.mbt) 和 [公开接口](pkg.generated.mbti)。模块名为开发配置，尚未发布到 Mooncakes。

```mbt
fn inspect_rollout(input : String) -> String {
  let report = @gpu.solve(input)
  if report.status == "feasible" {
    "temporary GPU count = " + report.swing.to_string()
  } else {
    report.status + " / " + report.detail
  }
}
```

- `validate` 检查快照。已有类型化数据时用 `plan` 验证固定临时容量，用 `minimum` 求最少临时卡数。
- `verify` 独立回放步骤，检查新旧副本重叠、依赖和临时节点清空。可用于校验外部手写计划。
- `solve` 接收严格 JSON，返回与上述求解相同的报告。它会拒绝拼错的字段和重复的键。

## 如何解释结果

| 状态 | 退出码 | 含义 |
| --- | ---: | --- |
| feasible | 0 | 已逐步验证。JSON 入口给出最小临时容量 |
| blocked | 2 | 给定约束和借卡上限内无解。dead_end 是一条失败分支，不可执行 |
| unknown | 3 | 状态预算耗尽，无法判定可行性或最小值 |
| invalid | 4 | 输入格式、引用、依赖或容量错误 |
| internal_error | 5 | 独立校验没有通过，应停止使用结果 |

## 边界与验证

每次只换一个副本，每个副本需要同一节点上的整卡。假设新版能正常就绪、切流成功、旧版排空并释放资源。输出是静态计划，程序不会执行集群更新。应根据实时状态复核计划，不能据此承诺业务零中断。

用 `sh tools/check.sh` 运行三后端检查、构建、测试、独立 BFS 对照和演示构建。详见 [输入与算法](docs/design.md)、[实验与复现](docs/validation.md) 和 [来源说明](docs/sources.md)。

## 开源说明

项目采用 [Apache-2.0](LICENSE)。这是独立实现的规划库，代码、样本、测试、文档和演示由 Codex 辅助开发。样本均为合成数据。仓库不包含生产快照或模型权重。
