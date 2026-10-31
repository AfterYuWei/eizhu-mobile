# Eizhu 移动端账号与条目同步 API

- **文档用途：**供不含后端和服务端数据库的移动端客户端连接 Eizhu Admin。
- **协议版本：**账号主密码协议 `master-v1`，条目同步协议 `2`。
- **整理日期：**2026-10-31。
- **正式服务地址：**`https://eizhu.yuweinfo.com/`

本文按本机 `XControl/admin` 当前源码和已接入桌面客户端的协议整理。接口返回的是原始 JSON，不使用 `{code,message,data}` 统一成功包。本文没有验证当前线上部署/反向代理；联调时需确认认证后的 `GET /api/sync/v2/capabilities` 返回 HTTP 200。

## 1. 客户端必须实现的边界

Admin 后端保存账号资料、同步索引和加密条目，但**不会解密服务器、凭据、分组或命令片段**。没有提供可以直接返回这些业务对象明文的 CRUD API。

移动端需要自行完成：

1. 调用账号 API，获取并刷新 Bearer Token。
2. 使用主密码派生认证凭据，并从登录返回的密钥包解出 32 字节数据密钥（DEK）。主密码本身不发送给服务端。
3. 用同一条目模型、portable 序列化、AES-256-GCM 和 AAD 规则解密快照/增量，并加密本地改动后调用 `/push`。
4. 维护每条目的 `revision`、全局 `seq`、`epoch`、`generation` 和设备 UUID；提交结果未知时按原 `requestId` 恢复。

移动端不需要部署自己的后端或 PostgreSQL。不过，如果要求离线编辑、进程重启后恢复上传、或提交超时后无损恢复，客户端仍需本地持久保存游标、条目版本、加密 outbox 和设备 ID；Token 与 DEK 应保存到系统安全存储（iOS Keychain / Android Keystore 保护的存储），不要只放在内存或普通偏好设置中。若首版不做本地数据库，建议限制为在线读取/编辑，并明确不支持离线写入和未知结果恢复。

服务器要求受限模式也放行已认证的 `/api/sync/v2/**`。当前源码将 sync v2 的认证规则置于其他受限路径拒绝规则之前；如果线上经认证请求仍返回 `403 ACCESS_DENIED`，应检查部署版本和反向代理路径策略，客户端不要无限重试。

## 2. HTTP、认证和错误格式

| 项目 | 契约 |
| --- | --- |
| Base URL | 正式服务固定为 `https://eizhu.yuweinfo.com/`；所有路径相对该根地址 |
| REST | HTTPS；JSON UTF-8；JSON 请求设置 `Content-Type: application/json` |
| 认证 | 受保护 API 使用 `Authorization: Bearer <accessToken>`；不使用 Cookie |
| 成功 | Controller 返回原始 JSON 对象/数组；无返回内容的账号操作返回空响应体 |
| 错误 | `{ "code": "ITEM_CONFLICT", "message": "条目已被其他设备修改" }`，同时使用 HTTP 错误状态 |
| SSE | `GET /api/sync/v2/events`，`Accept: text/event-stream`，Bearer Token 放在请求头 |

access token 的有效期以登录/刷新响应中的 `expiresIn`（秒）为准。每个请求都固定到正式服务 HTTPS origin；不要把 Token 放进 URL/query、日志、崩溃报告或分析事件，不要跟随重定向到其他 origin。

常见错误处理：

| HTTP | 典型 `code` | 客户端动作 |
| --- | --- | --- |
| 400 | `INVALID_EMAIL_CODE`、`INVALID_BATCH`、`INVALID_CIPHERTEXT`、`INVALID_CURSOR` | 提示字段/协议错误；不要原样自动重放无效请求 |
| 401 | `UNAUTHENTICATED`、`INVALID_CREDENTIALS`、`INVALID_REFRESH_TOKEN` | 刷新或要求重新登录；错误的主密码不可无限尝试 |
| 403 | `ACCOUNT_DISABLED`、`EMAIL_NOT_VERIFIED`、`ACCESS_DENIED`、`MASTER_PASSWORD_CLIENT_REQUIRED`、`DEVICE_RECOVERY_REQUIRED` | 停止同步并展示相应恢复入口；不要重试永久权限错误 |
| 404 | `KEY_NOT_FOUND`、`REQUEST_NOT_FOUND`、`SNAPSHOT_EXPIRED` | 按各接口说明处理；404 请求记录表示尚未确认该请求已提交 |
| 409 | `KEY_CONFLICT`、`KEY_REQUIRED`、`ITEM_CONFLICT`、`WATERMARK_CHANGED`、`EPOCH_CHANGED`、`CURSOR_EXPIRED`、`REQUEST_REUSED`、`INVALID_REPLACEMENT`、`ITEM_LIMIT_EXCEEDED` | 拉取最新状态、重新核对或提示用户；不要直接覆盖云端 |
| 429 | 认证/邮件限流 | 遵循 `Retry-After` 或响应中的 `retryAfterSeconds` |
| 5xx | 服务暂不可用 | 保留本地数据；退避后重试只读操作。写请求先按 `requestId` 查询结果 |

错误 `message` 主要供人查看；客户端应以 `code` 和 HTTP 状态选择处理流程。不要把所有 409 当作同一种冲突。

## 3. 普通账号：邮箱注册、主密码登录

普通账号使用 `/api/auth/master/*`。`POST /api/auth/register` 是旧接口，目前明确拒绝注册（`REGISTRATION_VERIFICATION_REQUIRED`）；不要调用它。`POST /api/auth/login` 是旧 `admin-password` 账号登录，不适用于新 `master-v1` 账号。

普通账号注册要求管理后台已完成首次安装；否则发送验证码/提交注册会返回 `409 ACCOUNT_SETUP_REQUIRED`。首次管理员初始化属于管理流程，不应当作普通用户注册接口。

### 3.1 注册接口顺序

#### A. 发送邮箱验证码

`POST /api/auth/master/registration/send`

```json
{"email":"user@example.com"}
```

成功响应：

```json
{
  "challengeId":"7c72125b-632c-4a84-9337-58b624680158",
  "expiresAt":"2026-10-31T03:10:00Z",
  "retryAfterSeconds":60
}
```

验证码是 6 位数字。服务端会限制发送频率，界面应显示冷却时间并使用响应中的有效期。

#### B. 验证验证码，取得一次性 ticket

`POST /api/auth/master/registration/verify`

```json
{
  "email":"user@example.com",
  "challengeId":"7c72125b-632c-4a84-9337-58b624680158",
  "code":"123456"
}
```

成功响应：

```json
{"ticket":"<一次性随机证明字符串>"}
```

ticket 绑定已验证邮箱，注册请求必须使用同一邮箱。不要将验证码或 ticket 写入日志。

#### C. 客户端创建主密码凭据和密钥包

注册时客户端本地生成：

- `cryptoId`：新 UUID。
- `salt`：CSPRNG 随机 16 字节，标准 Base64 编码。
- `DEK`：CSPRNG 随机 32 字节。
- `credential`：主密码的 Argon2id/HKDF 派生结果，32 字节标准 Base64。
- `wrappedKey`：用主密码派生的包装密钥通过 AES-256-GCM 加密 DEK，标准 Base64。
- `recoveryHash`：恢复凭据字符串 UTF-8 字节的 SHA-256 小写十六进制摘要。

新主密码的客户端策略是 8–128 个字符，至少含大写字母、小写字母、数字和符号。服务端接收的是派生后的 `credential`，看不到明文主密码，因此客户端必须执行密码策略及 KDF。

#### D. 创建账号

`POST /api/auth/master/register`

```json
{
  "email":"user@example.com",
  "ticket":"<步骤 B 返回的 ticket>",
  "credential":"<32 字节派生认证材料的 Base64>",
  "keys":{
    "cryptoId":"133993e2-639b-4fe9-9716-7ae00285ce61",
    "salt":"<16 字节随机盐的 Base64>",
    "wrappedKey":"<AES-GCM 密文的 Base64>",
    "version":2,
    "revision":0
  },
  "recoveryHash":"<64 个小写十六进制字符>"
}
```

校验成功后返回登录会话及密钥包：

```json
{
  "tokens":{
    "accessToken":"<JWT>",
    "refreshToken":"<opaque token>",
    "expiresIn":900,
    "user":{
      "id":123,
      "email":"user@example.com",
      "storageUsed":0,
      "storageQuota":1073741824,
      "emailVerified":true,
      "verificationRequired":true
    }
  },
  "keys":{
    "cryptoId":"133993e2-639b-4fe9-9716-7ae00285ce61",
    "salt":"<Base64>",
    "wrappedKey":"<Base64>",
    "version":2,
    "revision":1
  }
}
```

以上用户 ID 和 Token 值仅为格式示例。真实 `expiresIn`、配额和 Token 由服务端返回。注册完成后应用可直接以返回的 DEK 启动同步。

### 3.2 已有账号主密码登录

#### A. 获取派生参数

`POST /api/auth/master/parameters`

```json
{"email":"user@example.com"}
```

响应：`{ "cryptoId": "...", "salt": "...", "revision": 1 }`。

#### B. 派生认证材料并登录

使用下文规定的主密码 KDF 和 HKDF 派生 `credential` 后：

`POST /api/auth/master/login`

```json
{"email":"user@example.com","credential":"<32 字节派生认证材料的 Base64>"}
```

响应结构与注册相同：`{ "tokens": TokenResponse, "keys": MasterKeyEnvelope }`。客户端须先确认 `keys.cryptoId/salt` 与刚取回的参数相同，再用主密码派生包装密钥并解开 `keys.wrappedKey` 得到 DEK。错误密码返回 `401 INVALID_CREDENTIALS`。

### 3.3 Token 刷新、当前用户和退出

| 方法 | 路径 | 认证 | 请求/结果 |
| --- | --- | --- | --- |
| GET | `/api/auth/me` | Bearer access | 用户资料、角色、邮箱验证、配额 |
| POST | `/api/auth/refresh` | 无 | `{ "refreshToken": "..." }`；返回新 TokenResponse |
| POST | `/api/auth/logout` | Bearer access | `{ "refreshToken": "..." }`；撤销该 refresh token，响应无业务体 |

刷新是一次性轮换：成功后旧 refresh token 失效。客户端应原子保存新 TokenResponse。若刷新响应丢失，不能盲目再次提交旧 refresh token；应重新登录。收到 sync API 的 `401 UNAUTHENTICATED` 时先刷新 access token，再按安全策略重发原只读请求。对有副作用的 `/push` 则须先按 `requestId` 查结果。

如果 `/api/auth/me` 或 sync API 表明 `EMAIL_NOT_VERIFIED`，可调用已登录邮箱接口：

- `POST /api/auth/email/send`，无 JSON 参数，发送验证邮件。
- `POST /api/auth/email/verify`，请求 `{"code":"123456"}`。

## 4. 主密码与密钥包密码学格式

移动客户端必须与既有客户端逐字节兼容，尤其是 UTF-8、Base64、AAD 和 nonce/tag 排列。不得把主密码或明文 DEK 发送给 Admin。

### 4.1 主密码派生

对主密码 UTF-8 字节执行 Argon2id：

| 参数 | 值 |
| --- | --- |
| 版本 | Argon2 v=19（0x13） |
| salt | `parameters.salt` 解码后的 16 字节 |
| 内存 | 65536 KiB |
| 时间成本 | 3 |
| 并行度 | 2 |
| 输出 | 32 原始字节 |

令 Argon2id 输出为 `root`，再按用途执行 HKDF-SHA256，输出长度均为 32 字节。`cryptoId` 的 UUID 字符串 UTF-8 字节作为 HKDF salt：

| IKM | HKDF info | 用法 |
| --- | --- | --- |
| `root` | `eizhu:master:1:authentication` | 32 字节结果标准 Base64，作为 `credential` |
| `root` | `eizhu:master:1:key-wrapping` | 解包 DEK 或注册时包装 DEK |
| DEK | `eizhu:master:1:device-recovery` | 32 字节结果标准 Base64，作为 `recoveryCredential` |

不得对 Base64 文本再次哈希后充当 `credential`；送给服务端的是上述 32 字节结果的标准 Base64 表示。

### 4.2 Master Key Envelope

```json
{
  "cryptoId":"UUID",
  "salt":"Base64(16 bytes)",
  "wrappedKey":"Base64(12-byte nonce || 32-byte ciphertext || 16-byte GCM tag)",
  "version":2,
  "revision":1
}
```

`wrappedKey` 的 AES-256-GCM AAD 是 UTF-8 字符串：

```text
eizhu:master:1:{cryptoId}:dek
```

AES-GCM 的输出字节顺序固定为 `nonce || ciphertext || tag`，不是 `ciphertext || tag || nonce`。32 字节明文 DEK 解包后留在客户端安全边界内。

### 4.3 更改与恢复主密码

| 方法 | 路径 | 请求字段 |
| --- | --- | --- |
| POST | `/api/auth/master/change` | 需 Bearer；`{ "credential": "旧派生值", "newCredential": "新派生值", "keys": 新的同一 DEK 包 }` |
| POST | `/api/auth/master/recovery/send` | `{ "email": "..." }` |
| POST | `/api/auth/master/recovery/reset` | `{ "email", "code", "recoveryCredential", "newCredential", "keys" }` |

更改密码时，保留原始 DEK，只用新密码参数重新派生包装密钥并重新包装同一个 DEK；`keys.cryptoId` 必须不变，`keys.revision` 使用当前服务端 revision，成功后服务端 revision 加一并撤销旧 refresh tokens。Recovery 需要邮箱验证码**加**已解锁设备派生出的 `recoveryCredential`，仅有邮箱不能恢复数据。恢复同样保留原 DEK，不能生成新 DEK 覆盖云端数据。

## 5. 同步 v2 接口目录

除 `/api/auth/*` 外，以下所有路径均要求有效 `Authorization: Bearer <accessToken>`，且 sync service 会校验账号存在、未禁用、邮箱验证状态。

| 方法 | 路径 | 用途 |
| --- | --- | --- |
| GET | `/api/sync/v2/capabilities` | 协议号、全局序号、epoch、是否已有密钥包 |
| GET | `/api/sync/v2/keys` | 读取服务端保存的加密密钥包；不返回 DEK |
| PUT | `/api/sync/v2/keys` | 当前实现拒绝，返回 `403 MASTER_PASSWORD_CLIENT_REQUIRED`；密钥包只能随主密码流程原子更新 |
| POST | `/api/sync/v2/devices` | 登记/刷新设备 UUID 的最近活动时间 |
| POST | `/api/sync/v2/snapshots` | 生成固定全量快照并返回快照 ID、水位和条目数 |
| GET | `/api/sync/v2/snapshots/{snapshotId}?offset=0` | 读取快照页，每页至多 200 条密文 |
| GET | `/api/sync/v2/changes?after={seq}&until={seq}` | 按全局序号读取增量，每次至多 100 批 |
| POST | `/api/sync/v2/push` | 原子提交一批密文条目 |
| GET | `/api/sync/v2/requests/{requestId}` | 恢复/查询某次 push 的已提交结果 |
| GET | `/api/sync/v2/events` | SSE 唤醒信号，不承载条目正文 |

`GET /keys` 在密钥包不存在时返回 `404 KEY_NOT_FOUND`。主密码账号的登录/注册响应已经包含当前 version 2 密钥包；不要再用已废弃的独立“同步密码”流程。`PUT /keys` 不可用于初始化或更新。

## 6. 同步端点请求和响应结构

### 6.1 协议状态

`GET /api/sync/v2/capabilities`

```json
{"protocol":2,"seq":31,"epoch":1,"keysReady":true}
```

- `protocol` 当前必须等于 `2`。
- `seq` 是账号级全局变更序号；每个成功 push 批次推进一次。
- `epoch` 标识当前云端数据代次；整体替换后递增。
- `keysReady=false` 表示尚未有可用密钥包；master-v1 新账号应在注册/登录会话中有 `keys`。

### 6.2 登记设备

`POST /api/sync/v2/devices`

```json
{"deviceId":"fbe1e6ee-d0ca-4fe8-b6c2-d35f36d1ffac"}
```

返回 `{"deviceId":"..."}`。`deviceId` 应为客户端首次安装生成并持久化的 UUID，不能每次请求都新建。该接口记录该设备最近使用时间，不是设备授权审批机制，也不会返回新凭据。

### 6.3 全量快照

先创建快照：`POST /api/sync/v2/snapshots`，请求体可为空对象 `{}`。

```json
{"snapshotId":"4a2ab691-a333-4c70-a8bf-b3b1b0a7803a","seq":31,"epoch":1,"count":260}
```

再按返回 offset 取页：`GET /api/sync/v2/snapshots/4a2ab691-a333-4c70-a8bf-b3b1b0a7803a?offset=0`

```json
{
  "items":[
    {
      "itemType":"profile",
      "itemId":"profile-1",
      "revision":3,
      "baseRevision":2,
      "generation":5,
      "keyVersion":1,
      "epoch":1,
      "deleted":false,
      "payload":"<Base64 AES-GCM ciphertext>"
    }
  ],
  "offset":200,
  "hasMore":true
}
```

每页最多 200 项；使用响应返回的 `offset` 请求下一页，直到 `hasMore=false`。快照按创建时的 `seq/epoch` 固定，约 15 分钟后过期；过期返回 `404 SNAPSHOT_EXPIRED`，重新创建快照。将完整快照解密、校验和本地业务变更/游标推进放在同一客户端数据库事务中；处理失败时不得只前移游标。

### 6.4 增量 changes

`GET /api/sync/v2/changes?after=30&until=0`

```json
{
  "batches":[
    {
      "requestId":"dbbb4111-ebbf-4b87-88b0-355f1c54d265",
      "deviceId":"fbe1e6ee-d0ca-4fe8-b6c2-d35f36d1ffac",
      "seq":31,
      "epoch":1,
      "items":[{"itemType":"group","itemId":"g1","baseRevision":1,"revision":2,"generation":2,"deleted":false,"payload":"<Base64>","keyVersion":1}]
    }
  ],
  "cursor":31,
  "until":31,
  "hasMore":false
}
```

`until=0` 表示本次读取时的云端水位。若 `hasMore=true`，后续分页应带 `after=上次 cursor` 和**首次响应的固定 `until`**，直到完成该水位范围。批次按 `seq` 连续递增；客户端应解密并原子应用每个批次后再持久推进 cursor。增量变更日志保留 30 天；旧游标返回 `409 CURSOR_EXPIRED`，此时获取全量快照，不要猜测缺失序号。

若任一批次 epoch 与本地云端 epoch 不同，重新获取快照并重新核对本地未上传改动。变化通知可能与普通读取并发到达，应以 changes/快照内容为准。

### 6.5 push 写入

`POST /api/sync/v2/push`

```json
{
  "requestId":"dbbb4111-ebbf-4b87-88b0-355f1c54d265",
  "deviceId":"fbe1e6ee-d0ca-4fe8-b6c2-d35f36d1ffac",
  "epoch":1,
  "expectedSeq":30,
  "replace":false,
  "items":[
    {
      "itemType":"profile",
      "itemId":"profile-1",
      "baseRevision":2,
      "revision":3,
      "generation":5,
      "deleted":false,
      "payload":"<Base64(nonce || ciphertext || tag)>",
      "keyVersion":1
    }
  ]
}
```

字段约束：

- `requestId`、`deviceId` 为 UUID；`epoch >= 1`。
- `expectedSeq` 是生成该冻结批次时已确认的云端水位。日常同步应总是设置它，防止期间其他设备写入；`replace=true` 时它必填。
- `replace=false` 用于常规同步。每个 `itemType + itemId` 在一批中只能出现一次；`revision` 必须等于 `baseRevision + 1`。新条目的 base revision 为 0、revision 为 1。
- `itemType` 仅限 `group`、`vault`、`profile`、`snippet`。
- `deleted=true` 是墓碑，不是物理删行；其加密明文必须为 JSON `null`。
- `keyVersion` 当前为 `1`，指条目密文格式版本；它与 Master Key Envelope 的 `version:2` 不同。
- 单个 payload 最多 2 MiB 字符，单批最多 10000 条。现有客户端的完整同步 HTTP 请求处理上限为 50 MiB。

成功返回已提交批次：

```json
{
  "requestId":"dbbb4111-ebbf-4b87-88b0-355f1c54d265",
  "deviceId":"fbe1e6ee-d0ca-4fe8-b6c2-d35f36d1ffac",
  "seq":31,
  "epoch":1,
  "items":[{"itemType":"profile","itemId":"profile-1","baseRevision":2,"revision":3,"generation":5,"deleted":false,"payload":"<同一密文>","keyVersion":1}]
}
```

服务端在一个 PostgreSQL 事务内校验并写入整个批次、更新账号序号、记录请求结果和变更日志；批次不是逐条部分成功。

### 6.6 幂等和未知提交结果恢复

同一个 `requestId` 与**完全相同请求正文**重复提交会返回已保存的原结果；同一个 `requestId` 搭配不同正文返回 `409 REQUEST_REUSED`。

客户端必须在发送前冻结并持久化 `requestId`、完整请求体（含密文）及其覆盖的本地修订。遇到超时/连接断开/响应解析失败：

1. `GET /api/sync/v2/requests/{requestId}` 查询结果。
2. 若返回批次，校验其 `requestId`、`deviceId`、条目身份和密文字段与冻结请求匹配，再确认本地 outbox。
3. 只有收到 `404 REQUEST_NOT_FOUND`，才可重发**逐字节相同的冻结请求**；不能重新生成 nonce、payload 或 requestId。
4. 查询服务也不可达时保留冻结请求，网络恢复后再查询。

已提交结果会包含 `seq`、`epoch` 和确认条目，可供恢复本地状态。

### 6.7 整体替换

`replace=true` 是全量替换，不是普通 merge，也不应作为常规保存方式。它必须绑定当前 `expectedSeq`；服务端校验替换集合不能遗漏任何现有云端条目（包括需要保留的身份/墓碑）。成功时服务端递增 epoch。

整体替换密文的 AAD 使用**新 epoch**（当前 epoch + 1），而 push 顶层 `epoch` 与 `expectedSeq` 仍声明当前云端 epoch/水位。只有在客户端有完整、已预览且经用户确认的替换集合时才允许提交；空本地数据不能自动覆盖云端。超过单批 10000 条必须拒绝替换，不可拆成多批模拟整体替换。

首次接入中的合并预览、`merge/use_local/use_cloud` 选择和确认流程是客户端功能，Admin 没有 `/preview` 或 `/bootstrap` 接口。客户端不可将“取到快照”理解为“可以覆盖现有本地数据”。

## 7. 密文 payload 与条目模型

### 7.1 条目密文

每个条目明文是 UTF-8 JSON portable row；以 32 字节 DEK 使用 AES-256-GCM 加密，随机 12 字节 nonce，输出为标准 Base64：

```text
Base64(nonce[12] || ciphertext || tag[16])
```

AAD 是下列数组的紧凑 JSON UTF-8 字节，字段顺序固定：

```json
["eizhu:item",2,userId,itemType,itemId,revision,epoch,1,deleted]
```

实际构造例：

```text
["eizhu:item",2,123,"profile","profile-1",3,1,1,false]
```

这里的 `userId` 是登录返回的数值 ID；`epoch` 常规 push 使用当前 epoch，解密 changes 使用所属 batch 的 epoch，快照解密使用快照/条目 epoch。整体替换 push 的条目 AAD 使用递增后的新 epoch。

服务端能看到 `userId`（由 Token 决定）、`itemType`、`itemId`、revision、generation、删除标志、epoch、请求/设备 ID、变更序号和密文大小；条目正文（名称、地址、凭据、命令等）与 DEK 不会传给服务端明文。

### 7.2 Portable row

云端密文解开后不是 API 业务对象包装，而是已有客户端定义的 portable row JSON。四类条目：

| `itemType` | Portable 内容 |
| --- | --- |
| `group` | 分组字段及可选 `parent_id` |
| `vault` | 凭据名称、类型、用户名、备注、指纹，以及 `data` 中编码的密码/私钥凭据 |
| `profile` | 服务器连接字段、分组/凭据引用、标签、options、inline/proxy credentials 等 |
| `snippet` | 片段名称、内容、说明、标签和 `is_global` |

当前 portable 转换的具体规则如下：

- `group`：按 `id,name,parent_id?,icon,sort_order,created_at` 形成对象；无 `parent_id` 时省略该字段。
- `vault`：对象字段为 `id,name,type,username,remark,fingerprint,data,created_at,updated_at`。原 credential 对象不会直接作为 `credential` 字段发送：`type=password` 时 `data` 是密码字符串；`type=private_key` 时 `data` 是 `\u0001` 加 credential JSON 字符串。兼容解码器还需识别旧格式 `private_key\0passphrase`。
- `profile`：字段顺序为 `id,name,host,port,username,auth_type,icon?,vault_id?,inline_credential,proxy_password?,group_id?,tags,options?,note?,sort_order,created_at,updated_at`。portable 形态将 `inline_credential` 转成 JSON 字符串（没有时为空字符串），`proxy_password` 政名为 `proxy_credential`（没有时为空字符串），`tags` 转成 JSON 字符串；`options` 若非空则先解析成 JSON，再移除 `host_key_fingerprint` 后序列化。恢复时执行反向转换。
- `snippet`：对象字段为 `id,name,content,description?,tags,is_global,created_at,updated_at`；`tags` 是 JSON 字符串，`is_global` 是整数 `0/1`，不是 JSON boolean。解密恢复时再转换为标签数组和 boolean。

一般 optional 空字段遵循旧客户端省略规则，不能统一序列化为 `null` 或空字符串。兼容要求还包括日期、标签、凭据以及 `parent_id/group_id/vault_id` 空值规范、删除墓碑和分组/凭据/跳板依赖关系。尤其 `vault`、`profile` 的密码、私钥和代理凭据都在 DEK 加密范围内。不要把 desktop SQLite 原始行直接序列化后发送；必须先转换到 portable format。若移动端暂时不能实现完整 portable codec，只能安全地原样保存并往返未知密文，不能只解密一部分后重新写回。

## 8. SSE 实时提示

`GET /api/sync/v2/events`，请求头至少含：

```http
Accept: text/event-stream
Authorization: Bearer <accessToken>
```

服务端发送命名 SSE 事件：

```text
event: ready
data: {"seq":31}

event: change
data: {"seq":32}

event: heartbeat
data: {"time":"2026-10-31T03:00:15Z"}
```

- `ready`：连接建立或数据库通知监听重连；含当前 `seq`。
- `change`：有新批次，只有序号提示，不包含条目密文；收到后用 `/changes` 拉取。
- `heartbeat`：约每 15 秒一次，含服务器时间；没有业务改动。
- Token 过期、账号禁用或 `auth_version` 变化时连接会结束。刷新 Token 后重新连。
- 没有可依赖的事件 ID/Last-Event-ID；断线恢复使用持久 `cursor` 调 `/changes`。SSE 不能替代轮询/游标核对，也不能作为 push 成功确认。

移动端原生 `EventSource` 常常不能自定义 Authorization header，应使用支持 Bearer header 的流式 HTTP 客户端；不要把 access token 塞进 query 参数。重连可用 1 秒起、上限 60 秒的指数退避，并在恢复连接后总是按游标补拉 changes。

## 9. 服务端检查和冲突处理

| 错误码 | 服务端含义 | 建议处理 |
| --- | --- | --- |
| `KEY_REQUIRED` | 尚未创建服务端密钥包 | 走 master 注册/登录密钥流程，不能直接 PUT `/keys` |
| `ITEM_CONFLICT` | 某条目 base revision 已不是云端 revision | 先拉该远端修改，再按产品规则合并或让用户选择；新请求用新 requestId |
| `WATERMARK_CHANGED` | `expectedSeq` 与账号当前 seq 不符 | 先完整拉取到固定水位，再重建冻结请求 |
| `EPOCH_CHANGED` | 云端被整体替换 | 读取新快照并保留、核对所有本地未提交改动 |
| `CURSOR_EXPIRED` | 旧增量已清理 | 获取全量快照；不要推进旧 cursor |
| `REQUEST_REUSED` | requestId 已被另一正文占用 | 停止自动提交，保留数据并报告客户端协议故障 |
| `INVALID_REPLACEMENT` | 整体替换缺少现有身份/墓碑 | 中止，不可自动删掉被遗漏的云端条目 |
| `ITEM_LIMIT_EXCEEDED` | 活跃服务器/凭据条目达到账号上限 | 本地修改保留，提示用户清理或联系管理员 |

普通 `push` 只做 revision/序号 CAS，不替客户端合并业务内容。游标推进、解密结果、依赖校验和远端应用应由客户端在一个本地事务内完成；失败不得丢弃本地 outbox。远端应用不应制造新的本地 push 回声。

## 10. 端到端推荐流程

### 新设备登录并读取云端

1. `POST /api/auth/master/parameters` → 使用用户输入主密码派生 `credential`。
2. `POST /api/auth/master/login` → 保存 access/refresh Token；从 `keys` 解开 DEK；核对 key 参数身份。
3. `GET /api/auth/me`（可选）→ 校验用户 ID、邮箱验证和配额信息。
4. `GET /api/sync/v2/capabilities` → 验证 `protocol=2` 并获取 `seq/epoch`。
5. `POST /api/sync/v2/devices` 登记持久 `deviceId`。
6. 尚无本地同步状态时：`POST /snapshots`，逐页读 `/snapshots/{id}?offset=...`，解密、校验后一次性提交到本地存储，将 cursor/epoch 设置为快照返回值。
7. 已有 cursor：`GET /changes?after=cursor&until=0`，固定第一响应的 `until`，逐批原子解密应用直到追上水位；遇到 `CURSOR_EXPIRED` 改走快照。
8. 可连接 `/events` 等待提示；收到 `change` 后仍用 `/changes` 补拉。

### 保存一个条目

1. 取该条目的 `baseRevision`、本地下一 `revision=baseRevision+1`、当前 `generation` 和已确认 `cursor/epoch`。
2. 将业务对象转换成兼容 portable JSON，以正确 AAD/DEK 加密；分配 UUID `requestId`。
3. 持久化完整冻结 push（包括 Base64 密文）后，调用 `/push`，设置 `expectedSeq=cursor`、`replace=false`。
4. 成功校验返回 batch，原子提交本地修订确认与新的 `seq/epoch`；随后拉取 changes 以接收并发设备的后续写入。
5. 遇到超时，按 `requestId` 查询；找不到才重发完全相同正文。
6. 遇到 `ITEM_CONFLICT/WATERMARK_CHANGED/EPOCH_CHANGED`，先拉远端内容，再重新生成密文和**新的** requestId；不能更改旧冻结请求后重复使用旧 ID。

## 11. 当前范围与联调检查

- 同步类型限于 `group`、`vault`、`profile`、`snippet`；UI 设置、历史、会话、任务、隧道、备份目标和第三方云 OAuth 不属于条目同步。
- 当前线上部署需要分别确认：API HTTPS 可达、登录可用、认证后的 `/capabilities` 返回 200、快照和增量请求经过代理、SSE 代理关闭缓冲并允许长连接。源码契约不等于生产代理已放行。
- 建议接口联调先覆盖注册/登录、错误主密码、Token 轮换、完整快照分页、增量分页、单设备 push、双设备 CAS 冲突、提交响应丢失恢复、SSE 断线补拉、邮箱未验证和账号禁用。
- 如果移动端不计划实现 Argon2id/HKDF/AES-GCM 与 portable model，则当前 `/api/sync/v2` 不适合作为明文移动 CRUD 后端；需要另行设计并评估新的服务端解密 API。不要将主密码、DEK 或凭据明文传给现有 Admin API。
