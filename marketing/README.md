# Ridge 宣传站

Apple / Droppy 节奏落地页：刘海近景 + 仅屏幕的 MacBook / 外接显示器展示（不含键盘与底座）。屏内按 1512 逻辑分辨率缩放，15 个演示场景按节拍循环；令牌从 App 源码同步。

## 下载与安装引导

- 安装包地址集中在 `src/config/downloads.ts`（`DOWNLOADS`）。当前为占位地址，上线前必须替换成真实 DMG 地址。
- 点击下载先用 `navigator.userAgentData.getHighEntropyValues(['architecture'])` 判断芯片（`src/lib/detectChip.ts`）：判断成功直接下载并跳到 `#/install`；判断失败（API 不存在、抛错、未知值、非 Mac）才弹芯片选择窗。
- 安装引导页路由为 `#/install`，可直接访问或刷新；页面文案走 i18n（11 种语言）。
- 「应用程序」「下载」这两个系统文件夹名不翻译：由 `src/lib/systemFolders.ts` 按**系统语言**（`navigator.languages`）取 Finder 里的真实名字，文案里用 `{folder}` / `{downloads}` 占位。
- 品牌标与安装页图标取自 App 真实图标：`public/app-icon-{64,180,512}.png` 由已安装的 `Ridge.app` 导出；`index.html` 的 favicon / apple-touch-icon / og:image 同源。

## 本地

```bash
cd marketing
npm install
npm run dev
```

## 令牌同步（与 App 同款）

```bash
npm run sync:tokens
```

从 `LockedInvariants` / `IslandMotion` / `NotchGeometry` / `MediaIslandCardView` 抽出数值，写入 `src/styles/tokens.generated.css`。改岛壳令牌后务必重跑；`predev` / `prebuild` 会自动跑。

## 部署 Cloudflare Workers

```bash
cd marketing
npm run deploy
```

`wrangler.toml` 使用 Workers Static Assets（`[assets] directory = "./dist"`）。首次需 `npx wrangler login`。
