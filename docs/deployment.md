# 部署说明

线上地址：<https://origin.hassis.top>（腾讯 EdgeOne 加速，回源自有服务器）

## 架构

```
访客 ──HTTPS──> 腾讯 EdgeOne ──HTTP 回源──> 服务器 nginx
                                              ├─ 80/443 server_name origin.hassis.top → 转发 18093
                                              └─ 18093 静态服务 dist/
每日 03:17 systemd timer → deploy/refresh.sh → 抓取住建局数据 → npm run build → dist 更新
```

- 前端：React 19 + Vite 6 + TypeScript，`npm run build` 产出 `dist/`，纯静态站
- 数据：`backend/fetcher.py` 抓广州市住建局公示接口，落盘 `data/sales-control.json`
- 服务器：Node 20（`/opt/node20`），nginx 静态托管

## 服务器部署

```bash
# 1. 拉代码
git clone https://github.com/jeffreyrobeson/vanke-origin.git
cd vanke-origin

# 2. 安装依赖并构建（需 Node 20+）
npm install
npm run build        # 产出 dist/

# 3. nginx 静态站点（示例，端口按需改）
cat > /etc/nginx/conf.d/vanke-origin.conf <<'NGINX'
server {
    listen 18093;
    server_name origin.hassis.top;
    root /path/to/vanke-origin/dist;
    index index.html;
    add_header Cache-Control "no-cache, must-revalidate" always;
    location / { try_files $uri $uri/ /index.html; }
}
NGINX
nginx -t && systemctl reload nginx
```

## EdgeOne 回源配置

域名在腾讯云 EdgeOne（DNSPod 托管接入），加速域名 `origin.hassis.top`：

| 配置项 | 值 |
|---|---|
| 源站配置 | 服务器 IP |
| 回源协议 | **HTTP**（不要选「协议跟随」，见 troubleshooting） |
| 回源端口 | HTTP 18093 |
| 回源 HOST 头 | 使用加速域名 `origin.hassis.top` |

服务器 nginx 另加一个 80/443 的 `server_name origin.hassis.top` 站点转发到 18093
（`/etc/nginx/conf.d/vanke-origin-edgeone.conf`），作为回源落到默认端口时的兜底：

```nginx
server {
    listen 80;
    listen 443 ssl;
    server_name origin.hassis.top;
    ssl_certificate     /path/to/fullchain.pem;
    ssl_certificate_key /path/to/privkey.pem;
    location / {
        proxy_pass http://127.0.0.1:18093;
        proxy_set_header Host origin.hassis.top;
    }
}
```

访客侧 HTTPS 由 EdgeOne 边缘提供，回源走 HTTP 即可，源站证书仅作兜底。

## 每日数据刷新

systemd timer 每日 03:17 触发 `deploy/refresh.sh`：抓取 → 构建 → dist 更新。

```bash
cp deploy/vanke-origin-fetcher.{service,timer} /etc/systemd/system/
# 按实际路径修改 service 里的 ExecStart / WorkingDirectory
systemctl daemon-reload
systemctl enable --now vanke-origin-fetcher.timer
systemctl start vanke-origin-fetcher.service   # 手动跑一次验证
journalctl -u vanke-origin-fetcher.service -n 50
```

注意：systemd 环境 PATH 很干净，`refresh.sh` 里显式
`export PATH=/opt/node20/bin:/usr/local/bin:/usr/bin:/bin`，否则找不到 npm（见 troubleshooting）。

## 更新流程

```bash
cd /path/to/vanke-origin
git pull
npm install          # 依赖有变时
npm run build
# nginx 静态服务 dist，无需重启；EdgeOne 有缓存时在控制台刷新缓存
```

## 回滚

旧服务器保留了迁移前的源码与 webroot（定时任务已停，避免双跑）。
回滚只需把 EdgeOne 回源改回旧服务器地址。
