# Eizhu Mobile

Eizhu 移动端 SSH 客户端（Flutter，iOS / Android 统一体验）。对接统一后端 Eizhu Admin（`https://eizhu.yuweinfo.com/`），账号与条目数据经端到端加密同步，SSH 连接由设备直连目标服务器（不经后端中转）。

协议文档见 [API.md](API.md)；服务端与桌面端权威实现在 `../XControl`（Electron/TS）。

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

## 联调清单（对应 API.md §11）

上线前逐项确认：

1. **注册**：发送验证码（冷却显示）→ 验证 → 设置主密码 → 创建账号，直接进入主界面。
2. **登录**：正确主密码解锁；错误主密码提示 `INVALID_CREDENTIALS`；无无限重试。
3. **Token 轮换**：access token 过期后任意请求自动刷新重试；refresh token 单次轮换。
4. **首接快照**：新设备登录后拉取全量快照（分页 200/页），条目出现于列表。
5. **增量分页**：桌面端改动后移动端经 SSE/轮询补拉 changes（固定 until 跨页）。
6. **单设备 push**：新建/编辑/删除服务器、凭据、分组、片段 → 云端确认 → 列表保持。
7. **双设备 CAS 冲突**：两端同改一条目 → 冲突卡片 → 保留本地/采用云端均可用。
8. **提交响应丢失**：push 超时后重启 App → 冻结请求按 requestId 恢复（或 404 后原样重发）。
9. **SSE 断线补拉**：断网后恢复 → 游标自动补拉到最新水位。
10. **邮箱未验证/账号禁用**：对应错误码提示恢复入口，不无限重试。
11. **SSH**：密码/私钥/vault 三种认证连接测试机；host key 指纹展示；断线重连。

## 已知范围与后续

- v1 已实现：账号闭环、四类条目同步、离线编辑与上传恢复、冲突处理、SSH 终端（密码/私钥/凭据库）。
- 未实现（二期）：代理/跳板连接（`proxy_credential`、jump 链）、SFTP 文件管理、整体替换（`replace=true`）、生物识别锁屏、主密码修改与恢复 UI（API 层已具备）。
