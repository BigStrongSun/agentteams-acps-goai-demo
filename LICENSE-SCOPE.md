# License Scope

Copyright 2026 ACPs Agent Adapter contributors.

本 Demo 采用分层许可，避免把公开评审材料与闭源 Adapter Runtime 混为同一作品。

## Apache-2.0 适用范围

根目录 `LICENSE` 中未经修改的 Apache License 2.0 适用于本 Demo 中由 ACPs Agent Adapter contributors 提供的以下公开材料：

- `agentteams/`：Worker/Team YAML、Agent Identity、`acps-collaboration` Skill 和版本锁；
- `contracts/`：MCP、sourceContext 和 evidence 关联 Schema；
- `config/`：无密钥配置模板；
- `scripts/`：启动、停止、验证、重置和 evidence 收集脚本；
- `examples/`：成功与失败样例输入输出；
- `evidence/`：包内已脱敏的 Demo 运行证据；
- `adapter/runtime-version.json`：仅包含构建与运行版本元数据；
- 根目录 README、架构、提交映射、录屏指南和安全边界等文档。

## Apache-2.0 不适用范围

Apache-2.0 **不适用**于 `adapter/acps-adapter-runtime.exe`。该文件是独立、专有的 ACPs Agent Adapter 评审二进制，仅按 `PROPRIETARY-NOTICE.md` 所述范围提供。本 Demo 的 Apache-2.0 授权不会改变 ACPs Agent Adapter 私有源码仓库或其他未包含代码的许可证。

第三方组件和材料不因进入本 Demo 而重新许可，继续受各自上游许可证约束，详见 `THIRD-PARTY-NOTICES.md`。
