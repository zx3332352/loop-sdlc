# Notes for coding agents（{{PROJECT}}）

本仓库由 loop-sdlc 的两个 `/loop` 持续开发，通用规则在下面导入的文件里：

@docs/loop-sdlc/rules.md
@LESSONS.md

本文件只写本项目自己的东西，和导入的规则冲突时以本文件为准。

## 命令

<!-- 把下面的占位符换成真实命令再启动 loop，loop-sdlc doctor 会检查有没有漏填。 -->
- 安装依赖：`TODO`
- 全量测试：`loop-sdlc test-lock TODO`（全量测试和 E2E 一律包在 test-lock 里，一次只跑一个）
- 单个测试：`TODO`
- lint / 格式 / 类型检查：`TODO`

## 本项目的规则

复盘把需要判断、做不成检查的规则写在这里，格式同 [standards](docs/loop-sdlc/standards.md) 的"交付必须证明的"。

（还没有）

## 规则与强制方式

复盘把能做成检查的规则做成检查，并记在这里。

| 规则 | 由什么强制 |
| --- | --- |
| 不发版、不打 tag、不 force push、不直接推 main | `.claude/settings.json` 的 deny，主分支保护 |
| 合并前检查全部通过 | 主分支保护的必需检查 |
| 同一任务不会被两个 loop 同时做 | `loop-sdlc claim` |
| 全量测试一次只跑一个 | `loop-sdlc test-lock` |
| 修复带一个不修就失败的测试 | 仅文档（[standards](docs/loop-sdlc/standards.md) 第 1 条） |
