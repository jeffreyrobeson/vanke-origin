# 万科傲璟 · 荷花苑 — 楼盘公示与房屋交易查询

> 完整收录 荷花苑住宅项目自编 3# / 4# / 5# / 6# 四栋楼销控图的可视化站点，
> 对接广州市住房和城乡建设局（`zfcj.gz.gov.cn`）真实公示数据，提供销控筛选、
> 官方验证码直通、网签行情分析、户型赏析与广州房贷税费测算。

线上地址：<https://origin.hassis.top>

![站点展示](./7731E08C31D026E08ECB4A3723CA81DE.png)

## 功能亮点

- **楼栋销控与房源实时公示**：3# / 4# / 5# / 6# 销控图，按楼层、户型、状态
  （预售可售 / 已认购 / 已签约 / 已备案 / 抵押 / 查封 / 非住宅）筛选，点击房号即查
  建面、套内面积、抵押状态、预售许可与估算一房一价。
- **广州市住建局一键直通**：预填关键字（项目名 荷花苑 / 开发商 溪桐 / 地址 喜鹊），
  图形验证码本地展示与"智能自动识别"演示，生成与 4 栋楼 sProjectId 挂钩的直达链接,
  跳转住建局原网项目详情与销控表页。
- **网签行情与销售分析大屏**：四大楼栋去化率对比、高低楼层价格梯度溢价、
  房源状态分布与网签进度可视化。
- **臻品户型赏析**：85㎡ 精致三房 / 115㎡ 舒适四房 / 129㎡ 尊享楼王 /
  143㎡ 奢阔大平层四档户型，含套内实用率与朝向说明。
- **广州房贷与税费测算器**：支持商业贷款 / 纯公积金 / 组合贷款，
  广州最新首付比例（低至 15%），自动核算契税、住宅专项维修资金及月供还款明细。

## 数据来源

全部销控数据采集自广州市住房和城乡建设局公示接口（每日定时采集）：

- 项目基本信息：`POST /ysqgk/Api/WebApi/fdcxmjbxx.ashx?sProjectId=<id>`
- 楼栋列表：`/ysqgk/Api/WebApi/xmldxx.ashx?sProjectId=<id>&sPreSellNo=<presell>`
- 逐套销控：`/ysqgk/Api/WebApi/xmxkbxx.ashx?sProjectId=<id>&sPreSellNo=<presell>&buildingId=<bid>`

采集与规范化脚本（一次性）保存于 `scripts/fetch_data.py` 的注释里。
最终数据落盘为 `data/sales-control.json`（1027 条房源记录：944 套住宅 + 83 套配套），
通过 `src/data/projectData.ts` 派生为应用的楼盘/单元/户型数据结构。

> 注意：广州住建局未公示逐套成交价格，"估算一房一价"基于楼栋均价 + 楼层修正
> （每高一档约 +350 元/㎡）做示例性推算，非官方成交数据。

## 技术栈

- 前端：React 19 + Vite 6 + TypeScript + Tailwind CSS v4 + lucide-react
- 构建：`npm run build` → 产出 `dist/`
- 纯前端静态站，无后端；所有交互在浏览器侧完成。

## 本地开发

```bash
npm install
npm run dev      # http://localhost:3000
npm run build    # 产出 dist/
npm run lint     # tsc --noEmit 类型检查
```

## 部署与排障文档

- [docs/deployment.md](docs/deployment.md) — 服务器部署、EdgeOne 回源、每日数据刷新
- [docs/troubleshooting.md](docs/troubleshooting.md) — 迁移中遇到的问题与解决方案
