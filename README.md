# Eizhu Mobile

Eizhu 移动端 SSH 客户端（Flutter，iOS / Android 统一体验）。对接统一后端 Eizhu Admin（`https://eizhu.yuweinfo.com/`），账号与条目数据经端到端加密同步，SSH 连接由设备直连目标服务器（不经后端中转）。

协议文档见 [API.md](API.md)；服务端与桌面端权威实现在 `../XControl`（Electron/TS）。

首次打开直接进入离线空间。服务器、分组、凭据和命令片段保存在本机，可直接使用 SSH 和 SFTP。登录后进入该账号的独立本地空间，退出会回到离线空间，再次登录可继续使用该账号的本地数据。

新账号空间从「设置 → 云同步」预览首次接入，确认后开启同步。可在预览中选择合并离线空间的条目，离线原件保留。已完成首次同步的账号会继续使用原有同步进度。

## 架构

```
lib/
├── app/               # 组合根：providers、路由、会话状态
├── core/
│   ├── api/           # dio + Bearer 单飞刷新、master-v1 账号 API、认证编排
│   ├── crypto/        # Argon2id+HKDF 派生、AES-256-GCM AEAD、条目密文
│   ├── portable/      # portable row 编解码（与桌面端逐字节兼容）
│   ├── models/        # Group / Vault / Profile / Snippet 领域模型
│   ├── storage/       # drift（SQLite）业务表 + 同步表；Keychain/Keystore 会话
│   └── sync/          # 同步引擎（快照/增量/冻结 push/冲突）、SSE 唤醒
└── features/
    ├── auth/          # 登录、注册向导（邮箱验证码 → 主密码）
    ├── servers/       # 服务器列表与编辑
    ├── credentials/   # 凭据（密码/私钥）
    ├── snippets/      # 命令片段
    ├── terminal/      # dartssh2 会话 + xterm 终端
    ├── files/         # SFTP 目录浏览与单文件下载
    └── settings/      # 账号、同步状态、冲突处理
```

### 安全模型

- 主密码只在内存参与 Argon2id（v19, m=65536, t=3, p=2）派生，不上送、不落盘。
- access/refresh Token 与数据密钥 DEK 存于 iOS Keychain / Android Keystore（`flutter_secure_storage`）。
- 条目明文只存在于本地内存/本地库；云端只见 AES-256-GCM 密文，AAD 绑定 `userId/itemType/itemId/revision/epoch`。
- 所有 Base64 为标准字母表；portable 编解码与桌面端 `packages/core/src/sync/model.ts` 逐字节对拍（黄金向量测试）。

### 同步引擎不变量

- 串行 cycle：恢复冻结请求 → capabilities → pull → 起草 → push。
- 同一时刻至多一个冻结请求；未知提交结果先 `GET /requests/{id}`，404 后才允许**逐字节相同**重发。
- ack 校验 `seq=expectedSeq+1`、epoch 算术与每个条目字段。
- 游标推进、解密、业务行应用在单一 drift 事务内完成。
- `CURSOR_EXPIRED` → 全量快照；`EPOCH_CHANGED` → 重新快照并保留 outbox。
- 内容一致的并发修改自动 rebase；不一致产生冲突（保留本地 / 采用云端）。

## 开发

```bash
# 测试（黄金向量 + 同步状态机 + 认证闭环 + SSE 解析）
flutter test

# 静态检查
flutter analyze

# 运行（需 iOS 模拟器或 Android 仿真器）
flutter run

# 构建
flutter build apk --debug
flutter build ios --debug --no-codesign
```

iOS 使用 SwiftPM 管理插件。如果本机禁用了 Flutter 的 SwiftPM，运行 `FLUTTER_SWIFT_PACKAGE_MANAGER=true flutter pub get` 后，在同一环境变量下构建 iOS。

## GitHub CI

推送到 `main`、提交面向 `main` 的 Pull Request，或在 Actions 手动触发时，运行 [Mobile CI](.github/workflows/ci.yml)。Linux 执行 Flutter 静态分析、测试与 Android 构建。Pull Request 和手动触发的分支构建提供 `eizhu-mobile-debug-apk` 产物，保留 7 天。macOS 验证基于 SwiftPM 的 iOS 无签名构建。CI 使用锁文件解析依赖。

### GitHub Release

在仓库的 Settings → Secrets and variables → Actions 配置 Android 签名。各版本使用同一份签名密钥，以便用户覆盖升级。

| Secret | 内容 |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | Android 签名密钥库文件的 Base64 内容 |
| `ANDROID_KEYSTORE_PASSWORD` | 密钥库密码 |
| `ANDROID_KEY_ALIAS` | 签名密钥别名 |
| `ANDROID_KEY_PASSWORD` | 签名密钥密码 |

- 推送到 `main` 时，为此次推送的最新提交发布预发布 APK。版本名基于 `pubspec.yaml` 和提交 SHA 的前 8 位，例如 `0.1.0-pre.abcdef12`。
- 正式版从 `v0.1.0` 开始，由维护者手动创建并推送 `vMAJOR.MINOR.PATCH` 标签。已有正式标签可用 `gh workflow run ci.yml --ref v0.1.0` 重新触发上传。

两个通道的签名 APK 都发布到 [GitHub Release](https://github.com/AfterYuWei/eizhu-mobile/releases)。APK 的 Android `versionCode` 取自 Actions 运行编号，并写入 Release 附件标签，用于判断能否覆盖升级。iOS CI 独立验证无签名构建，真机 IPA 需要 Apple 分发签名。

在 Android 的「设置 → 关于 → 更新通道」可以选择正式版或预发布，默认选择正式版。启动或返回前台时按所选通道自动查询，成功检查后间隔至少 24 小时。「检查更新」会立即查询当前通道。发现可覆盖安装的更新时，应用提示下载，再由 Android 确认安装。

## 联调清单（对应 API.md §11）

上线前逐项确认：

1. **注册**：发送验证码（冷却显示）→ 验证 → 设置主密码 → 创建账号，直接进入主界面。
2. **登录**：正确主密码解锁；错误主密码提示 `INVALID_CREDENTIALS`；无无限重试。
3. **Token 轮换**：access token 过期后任意请求自动刷新重试；refresh token 单次轮换。
4. **首接快照**：新设备登录后在设置中预览并确认云同步（快照分页 200/页），核对云端条目和选中的离线条目出现于账号空间。
5. **增量分页**：桌面端改动后移动端经 SSE/轮询补拉 changes（固定 until 跨页）。
6. **单设备 push**：新建/编辑/删除服务器、凭据、分组、片段 → 云端确认 → 列表保持。
7. **双设备 CAS 冲突**：两端同改一条目 → 冲突卡片 → 保留本地/采用云端均可用。
8. **提交响应丢失**：push 超时后重启 App → 冻结请求按 requestId 恢复（或 404 后原样重发）。
9. **SSE 断线补拉**：断网后恢复 → 游标自动补拉到最新水位。
10. **邮箱未验证/账号禁用**：对应错误码提示恢复入口，不无限重试。
11. **SSH**：用密码、带口令私钥和凭据库连接测试机。核对首次指纹、指纹变更拦截、断开后的历史输出及手动重连。
12. **Pad**：在横屏、竖屏和系统分屏间切换。打开两个终端标签，核对连接和输出保留。
13. **SFTP**：在直连服务器上浏览目录、下载单个文件并通过系统选择保存位置。核对文件内容、权限拒绝及传输中断时的提示和临时文件清理。

## 已知范围与后续

- v1 已实现：账号闭环、四类条目同步、离线编辑与上传恢复、冲突处理、SSH 终端、Pad 多标签工作区、SFTP 目录浏览与单文件下载。
- 后续评估：代理与跳板连接、Pad 双终端同屏、SFTP 写入与批量传输、整体替换（`replace=true`）、生物识别锁屏、主密码修改与恢复界面。
