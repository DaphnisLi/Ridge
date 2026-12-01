# Ridge 宣传站

Apple / Droppy 节奏落地页：刘海近景 + 真机框 MacBook（Space Black）+ Studio/iMac 胶囊岛。屏内按 1512 逻辑分辨率缩放，循环 tip / 双翼 / 音乐展开收起；令牌从 App 源码同步。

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
