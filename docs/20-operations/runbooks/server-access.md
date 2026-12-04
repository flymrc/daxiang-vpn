# 服务器访问文档

> 敏感信息：本文档包含服务器登录凭据。请保持私有，不要提交到公开仓库。

> 2026-10-06 09:40–09:45 JST 的只读基线：当时手机控制地址 `10.66.0.101` 观察到 Pixel 7a/Android 16，运行 `zhreverse/zhandroid-control`；Mac 是 macOS 26.6.2/arm64，运行旧 `/usr/local/etc/dxvpn` 路径的 WireGuard/sing-box 基础设施。Hub reverse hash 与 10-05 部署一致。客户配置、运行 peer 和 RDP 基础设施必须分开登记，未知 peer 不自动删除；完整事实和版本缺口见[该日资产记录](../../90-history/worklogs/2026-10-06-zhvpn-asset-baseline.md)。历史版本/路径不能自动当作当前事实。
>
> 2026-12-04 实机复核确认 Pixel 7a 正在提供乐天出口。旧记录保留为当日取证，现网反连和管理路径见本页 Android 小节。

## Hub 服务器

### 2026-10-07 第八波当前部署

16:14 JST 已部署 `3b5a2c5` 的兼容 Hub/reverse，16:20 JST 本机新版 Windows CLI 真实连通通过。备份与变更步骤见[部署 worklog](../../90-history/worklogs/2026-10-07-wave8-compat-deployment.md)。下文较早 hash 是历史记录，当前以本节为准。

| 当前对象 | SHA256 |
| --- | --- |
| `/opt/zongheng/zhhub/zhhub` | `66c2547881883ca53fcd9497a450173d4c999f226be2993a2a429dbd01947196` |
| `/opt/zongheng/zhreverse/zhreverse` | `edc832259698127d87f31d3eb50020bb0be1dbc91c9e734e3d2e0cb9fcd608d7` |
| 本机 `%LOCALAPPDATA%/ZonghengVPN/bin/zhvpn.exe` | `6892481f810aeeae276b024ccdea6ebb3f25102fa00654bf778d5a7acf30a7ba` |

2026-10-07 兼容部署保留当时的 HTTP 授权和明文反连配置。授权入口和 v2 设备管理的启用情况应按当前部署核实。2026-12-04 的反连切换见[验收记录](../../90-history/worklogs/2026-12-04-vpn-hardening.md)。

Hub备份目录 `/root/zongheng-backups/20261007-wave8-3b5a2c5` 为0700，含online SQLite备份；本机备份在 `%LOCALAPPDATA%/ZonghengVPN/backups/20261007-wave8-3b5a2c5`，仅当前用户/SYSTEM/Administrators访问。CLI旧凭据显式迁移为保护ACL，原WG key bytes保持。此次dev canary可连接，但迁移观测仍unknown、正式安全收口保持NO-GO。

- 角色：流量 Hub / WireGuard 中转服务器
- 公网 IP：`36.50.84.68`
- 公网域名：`jp-proxy.ruichao.dev`。2026-07-01 当前 DNS 仍为 Cloudflare 代理记录,源站由 Caddy 接管 `80/443` 并反代管理控制台与客户端授权 API `/api/client/*`。
- SSH 用户：`root`
- SSH 密码：已省略。优先使用免密 SSH。
- SSH 登录命令：

```bash
ssh -i ~/.ssh/zongheng_server root@36.50.84.68
```

- 免密登录：本机 SSH key 文件为 `~/.ssh/zongheng_server`（2026-07-01 从旧文件名 `daxiang_server` 重命名,公钥注释仍为历史 `daxiang-claude`）。
  - 指纹：`SHA256:j2TPLqcrM6MHy24eQBPOT9p8458mv9IpMSz8Zx7LJuo`。
  - 已为开发机 `xuotq@mizuki`（公钥 `ssh-ed25519 ...xuotq@mizuki`）配置免密。
  - 公钥已写入 Hub 的 `~/.ssh/authorized_keys`，可直接 `ssh root@36.50.84.68` 无需密码。
  - 配置日期：2026-06-05。
  - 主机键指纹（ssh-ed25519）：`SHA256:wtFvvxp8XoiLYFJaka/dY5Jg4ciLwBksha6W33b8sYI`。
  - 如需在新机器复制：把该机公钥追加到 Hub `~/.ssh/authorized_keys` 即可。
  - 2026-10-05：Windows `xuotq@xuotq` 的 `~/.ssh/id_ed25519` 已授权，公钥指纹 `SHA256:KMM+uwVd5tAucO4OBFdaSroYGgHq04o/jwwivoXFQWk`。本机已用 `BatchMode=yes`、`IdentitiesOnly=yes`、`StrictHostKeyChecking=yes` 实测直连成功。授权经 Windows 已有的 Mac 管理密钥、局域网 `192.168.68.123` 与 Mac 已有的 Hub 默认密钥完成；Mac 主机键与既有 `100.80.36.89` 记录一致。未复制私钥、未使用密码；本次 Mac 的 `~/.ssh/zongheng_server` 不存在，不能再把该文件视为所有管理机的实际登录方式。

## Hub 授权 API 服务（zhhub）

- 服务：`zhhub.service`（2026-06-11 从旧 `dxhub.service` 迁移完成，dx→zh 收尾）。
- 二进制 / tokens / admin DB：`/opt/zongheng/zhhub/zhhub`、`/opt/zongheng/zhhub/tokens.yaml`、`/opt/zongheng/zhhub/admin.db`。
- Caddy HTTPS 转发到专用 loopback listener `18079`。旧 HTTP 授权 listener `18080` 仍用于兼容迁移，需在客户端通过 HTTPS 验收后退役。
- WireGuard 客户端密钥迁移：2026-07-01 生产 `zhhub` 已支持客户端上报 `wireguard_public_key`,并用 `wg set wg0 peer <public_key> allowed-ips <client_ip>/32` 应用 peer;新协议响应不再下发 `wireguard.private_key`。老客户端未上报公钥时仍走 legacy 私钥响应,待新客户端分发后清理 tokens。
- P0-2 上线备份：`/root/zongheng-backups/20260701091751-p0-local-wg-key`；对应 `zhhub` SHA256 `33e6b88b281b04cd3e0430d16ae3be7becbd0452f3a087fce4e0f5cd355f9e7d`。
- admin SQLite 容量防护上线备份：`/root/zongheng-backups/20260701125316-admin-sqlite-retention`；对应 `zhhub` SHA256 `aff3855a6ae5bfd53fc62dc2342ba397d84c7444dde47d0da550735d92b6baf2`。
- admin 换 IP 锁 UI 上线备份：`/root/zongheng-backups/20260701131306-admin-rotate-lock-ui`；对应 `zhhub` SHA256 `6e33908ed10e54326e1f23cb958b524af3e8bee7e83e891ba661582fb61da1d3`。
- admin 敏感值 reveal 上线备份：`/root/zongheng-backups/20260701132111-admin-sensitive-reveal`；对应 `zhhub` SHA256 `aa9216e9e467ce8f39866dc96c732de332622ea922ca9b77f49a8ab2843ea286`。
- admin reveal UI 修复上线备份：`/root/zongheng-backups/20260701133234-admin-reveal-ui-fix`；对应 `zhhub` SHA256 `debfb1c17ddfab8b1fda8b1a2b470bf5507d007000e57f914ba1b3acb31d3168`。
- admin reveal 依赖追踪修复上线备份：`/root/zongheng-backups/20260701134256-admin-reveal-reactivity-fix`；对应 `zhhub` SHA256 `8cb90800e2c64f9731e51e95042ffc0af4324358a5782e449d1859b1245d7187`。
- admin 授权码分页上线备份：`/root/zongheng-backups/20260701135152-admin-token-pagination`；对应 `zhhub` SHA256 `482bc633fad2619793018b4e35939abe806dc52b11b46fecb801b544aa6b35d4`。
- admin 出口 IP 双栈显示上线备份：`/root/zongheng-backups/20260701140319-admin-exit-ip-dual-stack`；对应 `zhhub` SHA256 `757c52d6dc2b82b1d00276dec6e844b5ee0807829e23fc3724f809e6c15599d1`。
- admin 出口卡片布局修复上线备份：`/root/zongheng-backups/20260702003327-admin-egress-card-layout`；当时 `zhhub` SHA256 `53c1aba5fe06ed36c4860abf6bd7abac26c1ffb5774e8c892693cc2c8d8f3818`。
- 客户端迁移观测上线备份：`/root/zongheng-backups/20260827235455-client-observer`；源码提交 `fa4190a9dbee2d37be3c350eff0dd7d1eece12e0`，当时 `zhhub` SHA256 `0d36e906f9720b29e23e0de0c1909bf2253937b2ebf81de7caa04c8cd6796bec`。本次只部署 observation-only、双 listener 和 Caddy `18079` 上游，不含防火墙、token、WireGuard 或 Android 变更。
- 管理控制台监听：`127.0.0.1:18100`；Caddy 对公网提供 `https://jp-proxy.ruichao.dev/admin/` 并反代到本地 listener,根路径 `/` 和未知路径都返回 404。
- 关键 env：`ZHHUB_TOKENS`、`ZHHUB_LISTEN`、`ZHHUB_TRUSTED_PROXY_LISTEN=127.0.0.1:18079`、`ZHHUB_ADMIN_LISTEN=127.0.0.1:18100`、`ZHHUB_ADMIN_DB=/opt/zongheng/zhhub/admin.db`、`ZHHUB_ADMIN_PASSWORD_HASH`、`ZHHUB_ADMIN_AUDIT_RETENTION_DAYS=90`、`ZHHUB_ADMIN_AUDIT_MAX_ROWS=50000`、`ZHHUB_ADMIN_LOGIN_ATTEMPT_RETENTION_DAYS=7`、`ZHHUB_ADMIN_LOGIN_ATTEMPT_MAX_ROWS=10000`、`ZHHUB_ADMIN_DB_MAINTENANCE_MINUTES=60`、`ZHHUB_ADMIN_EXIT_IP_CHECK_URL=https://api64.ipify.org`、`ZHHUB_ADMIN_EXIT_IPV6_CHECK_URL=https://api6.ipify.org`、`ZHHUB_ADMIN_EXIT_IPV4_CHECK_URL=https://api.ipify.org`、`ZHHUB_ADMIN_EXIT_IP_CHECK_TIMEOUT_SECONDS=8`、`ZHHUB_ANDROID_CONTROL_KEY=/root/.ssh/zhandroid_control_hub`、`ZHHUB_ANDROID_CONTROL_KNOWN_HOSTS=/root/.ssh/zhandroid_control_known_hosts`、`ZHHUB_ANDROID_CARRIER_CACHE_SECONDS=300`、`ZHHUB_TOKEN_LEASE_SECONDS=30`。
- 一键换 IP 依赖 `ZHHUB_ANDROID_CONTROL_KEY` 指向的私钥能登手机控制面 `10.66.0.101:2022`。
- 管理控制台门禁由应用内 Argon2id 管理员密码登录负责。明文密码和 hash 不写入文档。
- 管理凭据存放在本机 `~/.zhhub/hub-admin-credentials-20260701.txt` 和 Hub `/root/hub-admin-credentials-20260701.txt`；两处都不进入仓库。
- 旧 dx 服务 / 目录 / key 已归档到 Hub `/root/dx-attic-20260611/`（可回滚，确认稳定后再彻底删）。

## 日本 Mac 出口节点（Deprecated）

- 角色：历史日本本地出口节点 / 管理内网对象
- 连接地址：`100.80.36.89`
- 说明：该地址是 Tailscale 地址，不是普通局域网地址。
- SSH 用户：`maruichao`
- SSH 密码：已省略。优先使用既有可信通道或密码管理器。
- SSH 登录命令：

```bash
ssh maruichao@100.80.36.89
```

当前状态：

> 2026-06-15 起,Mac `10.66.0.100:1080` 出口路线已弃用。它不再作为新客户端、自动调度、专项爬虫验证或长期出口池方案;只保留为历史配置、管理内网和必要时的只读诊断对象。新数据面默认使用 Android `zhreverse` Hub 入口 `10.66.0.1:18081`。

- 主机名：`maruichaodeMac-mini.local`
- 系统：macOS 26.5
- 本地网络接口：`en1`
- 本地 IP：`192.168.68.97`
- 当前公网出口 IP：`118.158.252.9`
- WireGuard 工具：已通过 Homebrew 安装
- WireGuard 配置：`/Users/maruichao/.zhvpn/wireguard/mac-mini.conf`
- WireGuard 固化配置：`/usr/local/etc/zhvpn/wireguard/mac-mini.conf`
- WireGuard 接口：`utun7`
- WireGuard IP：`10.66.0.100/24`
- 远端代理内核：`sing-box`
- 远端代理配置：`/Users/maruichao/.zhvpn/sing-box-mac-egress.json`
- 远端代理固化配置：`/usr/local/etc/zhvpn/sing-box/mac-egress.json`
- 远端代理监听：`10.66.0.100:1080`
- 远端代理类型：mixed，也就是同时支持 HTTP 和 SOCKS5
- WireGuard 开机启动：`/Library/LaunchDaemons/com.zongheng.zhvpn.wireguard.plist`
- 远端代理开机启动：`/Library/LaunchDaemons/com.zongheng.zhvpn.sing-box.plist`
- WireGuard 启动脚本：`/usr/local/sbin/zhvpn-wireguard-up.sh`
- 远端代理启动脚本：`/usr/local/sbin/zhvpn-sing-box-run.sh`
- 日志目录：`/usr/local/var/log/zhvpn`

当前验证结果：

- Hub 可以 ping 通 Mac 的 WireGuard IP：`10.66.0.100`
- Hub 可以访问 Mac 远端代理：`10.66.0.100:1080`
- Hub 直连公网 IP：`36.50.84.68`
- Hub 通过 Mac 代理访问公网 IP：`118.158.252.9`
- Hub 通过 Mac 代理访问 `https://www.yahoo.co.jp` 成功
- 以上验证结果仅作为历史路径诊断;新客户端和专项验证不应依赖该出口。

常用检查命令：

```bash
# Mac 上检查 WireGuard
sudo /opt/homebrew/bin/wg show

# Mac 上检查 LaunchDaemon
sudo launchctl print system/com.zongheng.zhvpn.wireguard
sudo launchctl print system/com.zongheng.zhvpn.sing-box

# Hub 上检查 Mac 远端代理出口
curl -x http://10.66.0.100:1080 https://api.ipify.org
curl --socks5-hostname 10.66.0.100:1080 https://api.ipify.org
```

## Android 手机出口节点

2026-12-04 核实生产乐天出口为 Pixel 7a（Android 16）。Hub 与手机运行同一版本族的 `zhreverse`，手机向 Hub 的 `39094/tcp` 保持两条双向 TLS 会话。客户端仍经 WireGuard 使用 `10.66.0.1:18081`，旧明文 `39093/tcp` 已退役。

- 手机反连首选 Wi-Fi，可回退至蜂窝，目标拨号和 DNS 走蜂窝。两种反连接口和真实客户端的 IPv4、IPv6 请求都已实测。
- WireGuard 管理 SSH 只供 Hub 和登记的管理 peer 使用。TCP ADB 经 Hub 跳转。防火墙规则只匹配手机管理端口，普通代理和远程桌面流量沿用现有路径。
- 开机通过 `96-zhreverse-tls-material.sh` 将手机认证材料放入私有运行目录。证书、签发材料和授权文件属于部署状态。
- 控制日志写入 `/data/adb/zhandroid/logs/control.log`，watchdog 每 30 秒检查 16 MiB 轮转阈值，并保留上一份轮转日志。
- 监控使用 `/debug/session-health` 的 `tcp-tls`、两条会话及无降级状态，再经代理实测 IPv4、IPv6 和下载。[切换与验收](../../90-history/worklogs/2026-12-04-vpn-hardening.md)

| 项目 | 运行入口 |
| --- | --- |
| Hub 服务和配置 | `zhreverse-hub.service` 与 `/etc/zongheng/zhreverse/server.yaml` |
| 手机反连 | `/data/adb/zhreverse/client.yaml` 与 `99-zhreverse-egress.sh` |
| 手机控制 | `/data/adb/zhandroid/watchdog.sh` 与 `98-zhandroid-control.sh` |
| 手机管理地址 | WireGuard `10.66.0.101`，SSH `2022`，TCP ADB `5555` |

Hub 运行 `resolve: client`，保留全局 96、每客户端 48 的并发限额，以及 2 分钟空闲回收和 10 秒空闲预抢占。出口请求由手机拨号，Hub 仅中转。

```bash
systemctl status zhreverse-hub.service
journalctl -u zhreverse-hub.service -n 50 --no-pager
scripts/check-android-reverse-egress.sh
```

## 当前服务器状态

检查日期：2026-08-28。

- 主机名：`jp-proxy.ruichao.dev`
- 系统：Ubuntu 24.04.4 LTS
- 内核：Linux 6.8
- WireGuard 接口：`wg0`
- Hub 的 WireGuard 内网 IP：`10.66.0.1/24`
- WireGuard 监听端口：`51820/udp`
- IPv4 转发：已开启
- WireGuard 服务：`wg-quick@wg0`，已启用并正在运行
- Hub 公网入口包括 SSH、WireGuard、HTTPS、迁移期兼容授权和 `39094/tcp`。`10.66.0.1:18081` 通过 WireGuard 内网访问。
- Caddy：`caddy.service` 已启用并运行,监听公网 `80/tcp` 和 `443/tcp`,配置 `/etc/caddy/Caddyfile`。当前承载 `/admin*` -> `127.0.0.1:18100`、`/api/client/*` 和 `/healthz` -> `127.0.0.1:18079`;`/` 与未知路径 404。2026-08-28 切换后 Caddyfile SHA256 为 `97507d0a3b9eb0579a42fac8641007f7e370f164a400274c068ce9440c6891fb`，切换前配置保存在本次 root-only 备份目录。
- Docker：`linuxserver/librespeed` 已停止,`restart=no`;容器保留用于回滚,不再占用 `80/tcp`。

## 当前 WireGuard Peer

配置源文件：

- `/opt/jp-gateway/wireguard/wg0.conf`

运行时配置：

- `/etc/wireguard/wg0.conf`

管理脚本：

- `/opt/jp-gateway/scripts/setup.sh`
- `/opt/jp-gateway/scripts/add-peer.sh`
- `/opt/jp-gateway/scripts/remove-peer.sh`
- `/opt/jp-gateway/scripts/reload-wg.sh`
- `/opt/jp-gateway/scripts/status.sh`
- `/opt/jp-gateway/scripts/diagnostics.sh`

当前已配置的 Peer：

| 名称 | WireGuard IP | 状态 |
| --- | --- | --- |
| `windows-client-1` | `10.66.0.10/32` | 之前有握手记录，当前无法 ping 通 |
| `mac-mini` | `10.66.0.100/32` | 已握手，Hub 可 ping 通；出口数据面已弃用 |
| `pixel-7a-android-control` | `10.66.0.101/32` | 已握手，Hub 可 ping 通，控制 SSH/TCP ADB 可达 |
| `admin-innernet` | `10.66.0.40/32` | 管理专用内网 peer,只路由 `10.66.0.0/24`,不承载公网出口流量 |

## 当前模式

服务器当前是 Android `zhreverse` 数据面 + WireGuard 管理内网：

- 允许 `wg0` 内部 Peer 之间互相转发。
- 客户端当前只把 `10.66.0.0/24` 路由进 WireGuard。
- 新出口数据面应使用 Hub 侧 `10.66.0.1:18081` Android reverse proxy。
- Mac `10.66.0.100:1080` 只保留历史诊断,不再作为默认出口。

目标产品的下一步：

- 中国客户端连接到 Hub。
- 中国客户端把代理流量转发到 Android `zhreverse`。
- Android 手机出口把目标访问从手机运营商网络发出。
