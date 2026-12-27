# 遇到的问题与解决方案

记录 2026-12-27 项目迁移（旧 VPS → 新服务器）与域名切换过程中遇到的问题。

## 1. 定时抓取任务 failed，线上数据停在旧版

**现象**：`vanke-origin-fetcher.service` 每次运行 failed，线上数据多日未更新。

**根因**：抓取本身正常（住建局接口返回、JSON 已更新），失败在构建步：
systemd 服务环境 PATH 很干净，npm 装在 `~/.local/bin` 不在 PATH 里，
`refresh.sh` 执行 `npm run build` 报 exit 127（command not found），
构建从没跑成，dist 一直是旧版。

**解决**：
- 新服务器装 Node 20 到 `/opt/node20`
- `deploy/refresh.sh` 开头显式 `export PATH=/opt/node20/bin:/usr/local/bin:/usr/bin:/bin`
- 定时任务在新服务器重建（每日 03:17），手动跑通验证：抓取 1027 条房源、构建成功
- 旧服务器 timer 停用，避免双跑

**教训**：systemd 里跑脚本不要假设登录 shell 的 PATH，脚本内显式 export，
或 service 里写 `Environment=PATH=...`。

## 2. 线上 502

**现象**：https://origin.hassis.top 返回 502。

**根因**：腾讯 EdgeOne 回源失败；源站（旧 VPS）本地 curl 是 200，
问题在 EdgeOne → 旧源站这条回源链路，不是站点本身。

**解决**：项目整体迁移到新服务器，EdgeOne 回源改指新服务器，
源站 nginx 18093 静态服务 dist，公网验证恢复 200。

**教训**：CDN 502 先分段测：源站本地 → 源站公网直连 → CDN，
别只看域名状态码就改站点代码。

## 3. Cloudflare Tunnel 方案不通

**尝试**：想用现成的 Cloudflare Tunnel 暴露站点，把
`origin.hassis.top` 的 DNS CNAME 改到 `<tunnel-id>.cfargotunnel.com`，
tunnel ingress 指向新服务器。

**根因**：`hassis.top` 不在 Cloudflare 账号里。外部域名 CNAME 到
cfargotunnel，Cloudflare 边缘不认这个 hostname，隧道不接流量，仍然 502。
（同机另一个域名能走 Tunnel，是因为那个域名本身托管在 Cloudflare。）

**解决**：放弃 Tunnel，域名保持 EdgeOne 加速、回源新服务器。
临时加的 tunnel ingress 已撤掉。

**教训**：Cloudflare Tunnel 的 public hostname 必须属于账号内的 zone，
外部 DNS 指过来没用；除非把整个域名 NS 切到 Cloudflare。

## 4. EdgeOne 回源打到错误站点，返回 401

**现象**：EdgeOne 回源改到新服务器后，域名返回 401，内容是同机另一个
服务（Magpie）的登录页。

**根因**：EdgeOne 回源协议选了「协议跟随」：访客 HTTPS 进来，
EdgeOne 就用 HTTPS 443 回源，落到服务器 443 的默认站点（Magpie），
而不是 vanke-origin 的 18093。

**解决**（双保险）：
- EdgeOne 回源协议改 **HTTP**，回源端口 18093，回源 HOST 头用加速域名
- 服务器 nginx 加 `/etc/nginx/conf.d/vanke-origin-edgeone.conf`：
  80/443 按 `server_name origin.hassis.top` 转发到 18093，
  即使回源落到默认端口也能正确分发，不影响同机其他站点
- 公网验证 200，页面标题与数据日期正确

**教训**：多站点共用一台服务器时，CDN 回源的协议+端口+Host 三者要一起核对；
源站按 server_name 分发兜底，能挡住回源配置漂移。

## 附：迁移验收清单

- [x] 源站本地 200、公网域名 200、页面标题正确
- [x] 数据日期为最新抓取（2026-12-27，1027 条）
- [x] 定时任务新服务器重建并手动验证，旧 timer 停用
- [x] 配置备份、旧文件保留，可回滚
