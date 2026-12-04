# 2026-12-04 纵横 VPN 加固与现网切换

- Hub 按 WireGuard 来源隔离手机的管理端口。登记的管理 peer 可访问 SSH，ADB 经 Hub 跳转。实际管理客户端验证了允许与拒绝路径，普通代理仍可用。
- 手机控制日志迁到私有目录。watchdog 每 30 秒检查 16 MiB 轮转阈值，保留一份最近归档。小文件 fixture 复核了阈值、文件权限和当时已打开的句柄。Copytruncate 可能遗漏同时写入的少量日志，旧大文件单独保留。
- 生产 Hub 和 Pixel 7a 切换到 `tcp-tls`，沿用两条 yamux 会话。手机在本机生成私钥，运行材料由 Magisk 启动脚本放入私有 tmpfs。Hub 已关闭旧明文反连端口。用户的 WireGuard CONNECT 入口保持原地址。
- 实测双会话、缺失客户端证书时拒绝连接、Wi-Fi 与蜂窝 TLS、真实 WireGuard 客户端的 IPv4/IPv6 及下载。Windows HTTPS 授权健康检查通过。
- HTTPS 授权迁移及独立备用 Hub/出口仍待完成。手机重启恢复、强制换 IP 和持续负载未在本轮实测。

[生产端口和路径](../../20-operations/runbooks/server-access.md#android-手机出口节点) · [反连 TLS 合同](../../../egress/reverse/SECURE_PROTOCOL.md)
