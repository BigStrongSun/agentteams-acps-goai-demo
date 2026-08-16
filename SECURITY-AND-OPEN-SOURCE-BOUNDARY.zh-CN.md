# 安全与开放/闭源边界

## 开放、可见部分

- AgentTeams v1.2.2 Worker/Team YAML、Agent Identity 和版本锁。
- `acps-collaboration` Skill、MCP Schema、sourceContext/evidence Schema。
- 配置模板、运行/停止/验证/重置/证据脚本、样例输入输出和脱敏 evidence。
- 上述公开材料按根目录原版 Apache License 2.0 提供，精确适用路径见 `LICENSE-SCOPE.md`。

## 闭源部分

`adapter/acps-adapter-runtime.exe` 是 Nuitka 编译的 Adapter 核心，仅供本次赛事评审运行。包内不提供 `.py/.pyc`、`src/`、tests、`.git`、构建缓存或调试源。编译只能提高逆向成本，不宣称二进制绝对不可逆向。

根目录 Apache-2.0 不适用于该 EXE，也不改变 ACPs Agent Adapter 私有源码仓库的许可状态；EXE 只受 `PROPRIETARY-NOTICE.md` 约束。

## 密钥和权限

- MCP Token 由 `start.ps1` 首次生成在 `.demo-secrets/`，不进入归档、YAML、Skill、Prompt、Matrix、日志或 evidence。
- 模型凭据、ACPs profile、Cookie、证书和私钥全部带外配置。
- 只有 Team Leader 拥有 ACPs MCP 权限；Domain/Verifier 无此权限。
- `sourceContext` 不能授权、选 profile 或绕过策略。
- 容器访问需要监听专用 Demo 端口 `0.0.0.0:18766`；必须使用强 Bearer，并用主机防火墙把端口限制到本机/容器网络。默认 Adapter Runtime 的 `8766` 不属于本包，本包不会停止或复用它。

## 审批、回滚和审计

高风险操作必须经过既有 AgentTeams/本机人工审批；缺少批准时返回 `BLOCKED`。任务级回滚使用精确 task 的 cancel/失败状态；环境级回滚使用受 ownership marker 和绝对路径边界保护的 reset 脚本。SQLite、Matrix/TeamHarness、sourceContext、task/session 和 Verifier 提供审计关联。

完整性校验使用 `package-manifest.json`、`SHA256SUMS` 和归档 SHA-256；它们用于检出篡改，不是代码签名或许可证服务器。
