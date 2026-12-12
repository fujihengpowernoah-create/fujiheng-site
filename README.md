# FUJIHENG 新独立站生产工程（大疆纯白旗舰风 · 多语言 SEO · Cloudflare Pages）

本项目已自动同步老站 `fujihengpower.com` 的完整产品架构（**71 个真实型号 + 10 个分类页 + 7 篇选型指南 + 4 篇应用页**），并生成 **英语（EN）/ 西班牙语（ES）/ 葡萄牙语（PT）全量静态页面**，彻底解决老站数据统计失真、无全球 CDN、西/葡语残缺、社媒实体不规范等问题。

## 目录结构

- `build.ps1` — 一键静态站生成器（零外部依赖，Windows 原生 PowerShell 直接运行，2 秒编译全部 280+ 多语言 HTML 页面与 `sitemap.xml`）
- `src/data/site-config.json` — 全局品牌配置（GA4 ID、企业邮箱、WhatsApp、LinkedIn/YouTube/FB/IG 官号）
- `src/data/old-site-raw.json` — 从老站抓取的 92 个页面完整结构化数据（后续新增产品直接往此 JSON 追加即可）
- `src/assets/` — 大疆纯白视觉样式表、滚屏交互脚本与高清图片素材
- `functions/api/inquiry.js` — Cloudflare Pages 真实询盘后端接口（自动发送询盘邮件到商务邮箱 + 支持 Webhook 推送）
- `dist/` — 编译生成的 100% 纯静态上线产物（含 `_headers`、`_redirects`、`robots.txt`、`sitemap.xml`）

## 日常更新与构建命令

```powershell
cd D:\反重力\fujiheng-prod
.\build.ps1
```

## 上线部署到 Cloudflare Pages（全球 300+ 节点免费加速）

1. 将 `D:\反重力\fujiheng-prod` 推送到 GitHub 仓库（或直接将 `dist/` 上传到 Cloudflare Pages）。
2. 在 Cloudflare Pages 中绑定自定义域名 `fujihengpower.com` 与 `www.fujihengpower.com`（自动启用 HTTPS、HTTP/3、Brotli 与 301 规范跳转，彻底修复原 `www` DNS 异常）。
3. 在 Cloudflare Pages → **Settings → Environment Variables** 中配置真实询盘发信变量：
   - `RESEND_API_KEY`：Resend 免费 API Key（每月 3,000 封免费发信）
   - `INQUIRY_TO_EMAIL`：`sales@fujihengpower.com`
   - `INQUIRY_FROM`：`FUJIHENG RFQ <rfq@fujihengpower.com>`
   - `WEBHOOK_URL`（可选）：企业微信 / 飞书机器人地址，收到询盘手机秒提醒
4. 上线后在 **Google Search Console** 与 **Bing Webmaster Tools** 提交 `https://fujihengpower.com/sitemap.xml`。
