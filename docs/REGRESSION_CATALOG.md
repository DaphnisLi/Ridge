# Ridge 回归问题目录

本文档记录开发中出现的缺陷与易复发模式，供 Agent 维护，并作为后续**自动化测试**的优先清单。

## 约定

| 项 | 说明 |
|---|---|
| 收录时机 | 修完或用户明确指出后写入；同一根因再出现 → `occurrences` +1 |
| **重复出现** | `occurrences ≥ 2`，须标 `recurring: true`，并列入下方「重复出现问题」表 |
| 自动化（强制） | **仅** `recurring: true`：须有 `RidgeTests` 锚定用例；改完代码跑 `./scripts/test-recurring.sh` |
| 自动化（不强制） | `occurrences == 1`：**不必**写测、**不必**每次改代码后跑 |
| Manifest | `RidgeTests/RecurringRegressionManifest.swift` 与下表 id 同步；覆盖闸门见 `RecurringRegressionCoverageTests` |
| 权威规则 | `.cursor/rules/regression-catalog.mdc` |

---

## 重复出现问题（occurrences ≥ 2）

| id | 标题 | 次数 | 症状 | 防护 / 测试锚点 |
|---|---|---|---|---|
| `island-hover-retention` | 岛悬停热区退化 | ≥13 | 展开后热区缩成刘海/短 tip；下移/拖一半就收；**选时 447×73+stable0 不抬 floor**；**tip 压矮后悬停不恢复**；选时更宽右侧出热区；**音乐展开它页尺寸残留→感应区虚大**；**2026-12-15 待命 / tip 展开态判据吃保展开区（320×160），指针在岛下方 100pt 也被判「落在岛上」→ 按钮凭空出现** | `LockedInvariants` v2（Hover+组件分区；未授权禁改）；媒体展开去残留；**展开态判据贴可见壳 `IslandExpandedPanelPolicy.visibleShellHoverFrame`（只外扩 2pt）**；`test_lockedInvariants_*` / `test_islandHoverRetention_*` |
| `island-root-rehost-shell-desync` | 根视图原地重投后壳状态与内容脱节 | 2 | 会议 tip 收缩态只剩 179pt 空壳、内容被裁；**待命展开态判据读到旧根上报的过期壳宽（172），指针落在新露出的按钮上被判成离岛、按钮被收走** | 壳状态上报带代数（`IslandOverlaySession.shellGeneration`），旧根一律丢弃；通知排队未换页时跳过占位实测；20Hz 壳自检 + 重建 Hosting 兜底；`test_islandRootRehost_*` |
| `media-compact-not-resident` | 播放大面板不得常驻 / 右计时翼 morph 误收 | ≥9 | 有曲目即大面板；双翼右翼误开媒体；**未出岛 morph 已收**；**点时长无效**；**离岛 morph 不恢复数字** | 右翼禁开媒体；Controller 钉 morph；离岛清 hover；整翼热区；`test_mediaCompactNotResident_*` |
| `island-chrome-double-padding` | 岛边距叠两层 / 壳宽与内容不同源 | ≥9 | 内容根再加 padding / tip 误用大底距；外设翼叠距；**媒体展开黑底死盯 overlay 快照留下大块下边空**；**2026-12-15 翼 tip 写死翼宽 + 居中 + 抬回预备宽 → 宽度过大/过小/被刘海遮挡；胶囊态待命宽把 2pt 缝加两次多 8pt；左右不等宽时行未对准刘海 → 宽侧伸进刘海被挡；重投写回预备宽 → 壳比内容宽 14pt；半岛双翼内容贴外缘离刘海 24pt** | `IslandChrome.insets`；展开 hugs live VM；**壳宽 = `NotchGeometry.standbyPanelWidth` 与 `IslandNotchWingTipRow` 同源；`wingTipInteractivePanelSize` 恒等；行上报左右实测宽、壳按 `(右 − 左) / 2` 偏移让中空对准刘海；重投后重放实测尺寸；半岛双翼内容贴刘海侧**；`test_islandChromeDoublePadding_*` / `test_compactIsland_*` / `test_islandWingTipRow_reportsSideWidthsForNotchAlignment` |
| `settings-preview-live-data` | 设置预览用真数据 | ≥2 | 库卡/详情拉实时源；空数据/网络抖时预览难看 | `test_settingsPreviewLiveData_*`：媒体/会议/电量假样张非空 + 股票固定两卡 |
| `shelf-copied-notice-miss` | 复制成功提示看不见 / 闪一下就没 / 触控板连震 / 音乐时整岛黑 / 半岛左右透 | ≥11 | 取色/框选后看不见；关货架不上岛；hoverEnd 秒收；设置页连震；**播放中复制 DualNotchWingRow+GeoReader 空黑**；**库 sticky 误跳过投递**；**壳弹簧滞后黑底绑 shell→左右透壁纸** | 显式双翼宽高；`Surface.dualFlush` 零 inset；**黑底按 dual body 铺开**；sticky 仍投递 copy；同指纹去抖；`test_shelfCopiedNoticeMiss_*` / dualSlots |
| `tip-outline-panel` | tip 上角圆/直角反复改 | ≥2 | 会议等 tip 上角与贴顶直角期望不一致 | **真岛**一律 `.panel`；**设置预览**统一 `.capsule`（「已复制」除外）；`test_islandOutline_*` / `test_settingsPreview_usesCapsuleOutline` |
| `island-focus-steal` | 岛抢焦点 / 矫枉按钮失灵 | ≥9 | 粘键盘；SwiftUI 首击无响应；**选时「正计时」只图标可点 / 写死宽右侧空白 / 播放抢页** | 自适应布局单测 + DirectHit + 挡媒体；`test_islandFocusSteal_picking*` |
| `library-island-stage-stretch` | 库卡/详情预览黑岛被拉高留空 | 5 | 黑岛过高；电量空黑；番茄垫高；**四 tip 库卡高低不齐** | 环 22；`meetingMatchedCompactChrome`；`test_libraryIslandStageStretch_*` |
| `library-preview-copy-truncated` | 库卡预览文案被截断成半字/省略号 | 1 | 下载卡 `Do…`；外设卡 `AirPods f` | 预览显式 `previewNotchWidth`；样张短词；`test_widgetLibraryPreview_copyFitsWings` |
| `library-preview-content-inset` | 库卡岛内左右留白深浅不一 | 1 | 同排卡图标 7/10/17pt 混排；下载卡内缩一格、专注计时两侧过宽 | 左右留白只由 `meetingMatchedCompactChrome`（`libraryInset` 10）给；卡内预览传 0；`test_widgetLibraryCard_livePanelShareTipChrome` |
| `island-bottom-corner-preview-dead` | 下圆角曲率调了没反应 | 2 | 迷你预览钳死；**库卡/详情写死半径不跟设置** | 壳 `nil`→设置；`test_islandBottomCornerPreviewDead_*` |
| `settings-preview-island-appearance` | 设置预览比真岛暗淡 | 2 | 文字/外设卡发闷；曾误画分页角点 | 禁预览 `.disabled`；深色+sRGB；`test_settingsPreviewIslandAppearance_*` |
| `shelf-magnetic-staging-double` | 磁吸隔空舱用完又冒一次 | ≥2 | 投放后再闪；**未松手后岛回头再开** | `fileDragCanceled` 强收 + 悬停冷却；投放面须 `fileDrag`；`test_shelfFileDragCancel_*` |
| `meeting-tip-stays-after-join` | 点入会后 tip 仍不消失 | ≥3 | 已入会仍贴着会前提示；tick/改选把同一场贴回 | 会话级 `dismissedAfterJoinID` + publish 拒投；`test_meetingTipAfterJoin_*` |
| `meeting-join-wrong-calendar-url` | 入会打开日程页而非会议室 | ≥2 | 点入会进 Google/Outlook 日程；钉钉丢会议号 | 跳过日程页；先扫平台；钉钉原 https；`test_meetingJoinLink_*` |
| `settings-session-swallows-transient-notice` | 设置开着 / 不悬停就看不见 tip | 3 | 改 RAM 阈值仅入槽；测试台创建会议悬停才见 | 仅设计 sticky 挡；`settingsBlocksProgrammaticNoticeExpand`；`test_shelfCopiedNoticeMiss_settingsBlocksStickyForceExpand` |
| `island-notice-layout-matrix` | 岛展示权重 / 左右组合漏测 | 4 | 半岛五员并排、音乐×计时左右序、D 满岛盖常驻、复制不挤更高翼等易漏改 | 真值表 64 格 + 全 D 满岛盖 + 半岛五员取前二 + 权重阶梯；`test_islandNoticeLayoutMatrix_*` |
| `island-notice-behavior` | 免打扰 / 自动收 / 收岛策略漏测 | 2 | 点免打扰 tip 仍挂；改阈值 mute 不失效；悬停空岛 | `shouldDismissNow` 时钟注入 + Center FIFO + 专注待命；`test_islandNoticeBehavior_*` |
| `ui-style-drift` | 修行为时顺手改样式 | ≥3 | 间距/字号/圆角/写死宽被「微调」；律动-时长距、胶囊宽、圆钮视觉径反复漂 | 令牌进 `*Metrics`/`UIStyleLock`；`test_uiStyleLock_*` 钉死数值 |
| `capsule-idle-empty-black` | 空闲仍露出空黑岛 / 外接悬停不显 | ≥11 | 外接空黑；**有刘海空闲叠假刘海**；**会前提示无快照仍占槽→空黑刘海壳**；跨屏漏收；它屏压坏媒体；勾选乱套 | `LockedInvariants.Capsule` 空闲藏条含非胶囊；无快照撤 meeting tip；MultiDisplay；`test_lockedInvariants_*` / `test_meetingLabSample_*` |
| `media-capsule-expanded-clipped` | 媒体展开裁切底栏 / 角钮缺失 | 5 | 底栏裁切；底空黑；开路由晃；顶距/虚高下限 | 禁无 chrome report；顶上探公式；`bottomInset` 2；进度↔钮 0；`idealContentHeight`；禁动 Locked `contentBottom`；`test_uiStyleLock_mediaExpandedPanel` |
| `launch-quiet-tip-flood` | 冷启动刷环境 tip / 晚到接入 tip | 2 | 启动或十余秒内外设接入连弹 | 12s present 静默 + 30s 接入宽限并入已知；`test_islandNoticeBehavior_launchQuiet*` |
| `download-peninsula-progress-too-tall` | 下载半岛进度不像边缘线 / 未铺满翼宽 | 2 | 底边粗条偏高；进度跟上行 padding 内缩 | 1.5pt 叠翼壳底 overlay 再 clip；`test_downloadPeninsulaProgress_*` |
| `bottom-sheet-instant-dismiss-on-open` | 点磁贴召唤屏底弹层秒关 / 闪退 | 3 | 底栏闪一下就没；或一点剪贴板整 App SIGSEGV | 禁 `.transient`；松手后再装点外；武装勿 weak 捕获 panel 参数；`test_controlCenter_bottomSheetClearsDock` |
| `screenshot-settings-window-steals-front` | 截屏时设置窗抢前台 / 自己关掉 / 点击不截屏 | 4 | 设置窗冒到最前；截完设置页自己消失；选区层点了没反应。**切 App 并点击就不抢，只切换不点击就抢**；**2026-12-15 OCR 框选层同根因再现** | 选区层 `nonactivatingPanel` + 禁 `NSApp.activate`；`acceptsFirstMouse`；设置窗全程不 orderOut / 不 orderBack；`test_screenshotSettingsWindowStealsFront_*` / `test_captureClosesPopups_*` |
| `island-expanded-form-glass-leak` | 收缩态提示被画成展开态玻璃 | 2 | 鼠标不在岛上时弹出的提示（RAM / 会议 / 久坐 / 已复制等）岛底变玻璃；用户明确「只有鼠标移上去展开才是展开态」 | 展开态 = 指针驱动 ∧ 面板高度高于刘海；`IslandOverlaySession.expandedByPointer`；`test_islandExpandedForm_*` |
| `focus-timer-standby-side-margins` | 计时待命左右边距不对称 / 不统一 | 2 | 左内边距明显大于右；结束圆钮贴下圆角弦；**2026-12-15 待命壳宽与翼 tip 各写一套 padding，与统一口径不一致** | 待命宽统一走 `NotchGeometry.standbyPanelWidth`（外缘 `contentHorizontal`、贴刘海侧 2pt）；`test_focusTimerStandbySideMargins_trailingClearsCorner` |

---

## 已记录问题（全量）

### island-root-frame-lost — 岛整体掉到浮层窗竖向中心

- **recurring:** false  
- **occurrences:** 1（2026-12-15 实机量测发现：全部状态岛都不在屏顶，而在屏顶下 176pt）  
- **症状:** 任何提示 / 待命都不贴刘海，整条岛悬在屏幕顶部下方约 176pt（浮层窗竖向中心）；区域截图量测报「no island found」  
- **根因倾向:** 把 `body` 里的壳层抽成 `shellStack` 时丢了外层 `ZStack(alignment: .top) { … }.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)`：根视图变成固定尺寸（壳宽 × 壳高），`NSHostingView` 只会把根内容**居中**放进 1438×384 的浮层窗，于是岛落在窗中心  
- **防护:** `IslandContentView.body` 根必须保留 `.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)` 再 `.ignoresSafeArea()`；**禁止**把根直接返回固定尺寸的壳层；离屏挂载测试钉死「根内容撑满宿主 bounds」  
- **自动化:** `RegressionCatalogTests.test_islandRoot_fillsOverlayWindowTopAligned`  
- **日志锚点:** `Island`「窗口占位已更新」（w/h）；`IslandGeometry`「岛尺寸已更新」

### capsule-idle-empty-black — 空闲仍露出空黑岛 / 外接悬停不显

- **recurring:** true  
- **occurrences:** 11+（…；**同日：显示器勾选连环 `displaySelection` 建拆；Combine `$selectedDisplayIDs` 回调落后一拍**；**2026-12-04：有刘海空闲仍画刘海宽黑岛，+1pt 后露出假刘海**；**2026-12-06：测试台会议被日历 tick 清后 tip 槽空壳→假刘海**）  
- **症状:** …；**勾选显示器乱套 / 岛闪没**；**无 tip/音乐时刘海下多一块 Ridge 黑岛**  
- **根因倾向:** …；**勾选走 Combine sink 异步/排队**；**`shouldHideIdleVisual` 曾 `guard isCapsule`，有刘海空闲永不藏**  
- **防护:** …；**勾选同步 `applySelectedDisplays()`**；**空闲藏条胶囊与有刘海一律**（`Capsule.shouldHideIdleVisual` / `shouldInitiallyHideCapsuleIdle`）；Policy / Presentation 只转发  
- **自动化:** `test_lockedInvariants_multiDisplay*` / `test_lockedInvariants_capsule*`；`test_capsuleIdleEmptyBlack_*`；`test_multiDisplay_*`
- **日志锚点:** `胶囊展开揭显`；`本屏展开` / `本屏收起`；`胶囊空闲可视结算`；`浮层可见性更新`

### island-hover-retention — 岛悬停热区退化

- **recurring:** true  
- **occurrences:** 12+（历史反复；…；**2026-11-24 选时 447 宽但 lastStable 334**；**2026-11-27 选时 447×73 + stable=0 只认 73 高、1s 内离开保展开；tip dualFlush 压成 32 高后悬停不抬回媒体**；**2026-12-01 音乐展开移出后感应区残留控制台级大框：`applyMedia` 只 max 不缩 + 收起未清 panelSize**）
- **症状:** 大岛仍在，保展开/可点区退成刘海或 tip 小框；下移一半就收岛；短通知像「小岛盖住大岛」；控制台列表滚一半误收；**普通移入在刘海外很远就被「识别」展开**；**收起双翼/计时待命往右移未出岛，操作钮已收**；**选时右侧「正计时」只能点图标、往右移岛就收**；**音乐展开态移出后感应区远大于可见岛**
- **根因倾向:** Preference 误报矮框；热区只用 `notchFrame`；瞬时短条写入 `lastStable`；纵滑无左键；收起 interactive 过紧；**`resolvedRetentionPanelSize` 只返回更高更窄的 stable，未并入当前更宽面板**；**宽矮选时不是 `isCollapsedSizedWhileExpanded` 故跳过 floor**；**tip 结束 keepExpanded 未恢复可见大面板**；**Locked 防的是热区过小；接线把控制台 `panelSize`/`lastStable` 带进媒体页且收起不重置 → 热区过大（锁本身不会挡）**
- **防护:** 契约收拢 `LockedInvariants.HoverRetention`（未授权禁改）；收起悬停展开 **仅刘海**；展开态 `max(stable, panel, floor)` 且 **几何外扩 pad/底边=0**（防抖仅时间延迟）；`scrollHold`；tip 结束 `restoreExpandedContentAfterNoticeEnd`；**媒体展开 `resolvedExpandPanelSize` 去掉它页残留；收起 `syncCollapsedPanelSizesAfterCollapse`**
- **自动化:** `test_lockedInvariants_*` + `test_islandHoverRetention_*`（含 `shortWidePickingFloorsWhenStableZero` / `mediaExpandStripsOtherPagePanelResidue`）+ `test_islandHoverExpand_*`
- **曾缺口（已补 2026-11-13 / 2026-11-24 / 2026-11-27 / 2026-12-01）:** Preference 未到 / 误报矮框；非拖文件误用大接近区；收起右翼贴边穿透；**选时宽于 lastStable**；**宽矮选时 stable=0 不抬 floor**；**tip 压矮后悬停不恢复**；**媒体展开它页大尺寸残留**；**取消保展开几何外扩（Locked v5）**
- **日志锚点:** `指针离开保展开区，安排收起`（含 retentionW/H）；`通知结束已恢复展开内容尺寸`；`保展开改用稳定面板尺寸`；`媒体展开已去掉它页残留大面板`；`收起后已同步待命面板尺寸`；`选时：点正计时起钟`

### island-chrome-double-padding — 岛边距叠两层 / 壳宽与内容不同源

- **recurring:** true  
- **occurrences:** 9+（通知卡 / 多 widget 反复翻车；2026-11-10 会前提示 tip 根上再叠 nudge；**2026-11-23 外设满岛 tip 卡内再叠 bareContentLeading**；**同日右翼 fixedSize 欠宽，HStack+.frame 居中，左右外缘空一大截**；**同日网络 tip 翼宽硬编码 104 ≠ 壳层预备 98**；**2026-12-01 多屏后媒体展开黑底死盯 overlay 快照，Preference 已缩高仍留下大块下边空**；**2026-12-15 用户实机发现多数灵动岛左右宽度 / 与刘海间距不对（过大、过小、被遮挡）**；**2026-12-15 实测：翼 tip 行左右不等宽时仍把行居中在壳里 → 宽侧伸进刘海被挡（17 个状态）、窄侧离刘海 11–24pt；外设 tip 重投时面板被强制写回预备宽 → 壳比内容宽 14pt；半岛双翼内容贴外缘 → 离刘海 24pt**）  
- **症状:** 下边距过大，左右离岛边过宽，或 tip 误用展开页大底距；**媒体展开控件下大块空黑**；**翼 tip / 待命小岛 / 半岛双翼：两侧内容离刘海 0.5–106pt 不等、外缘 7–48pt 不等、终局 / 正计时内容被刘海遮挡或掉出下沿、上下不居中**  
- **根因倾向:** 根视图 `.padding(.vertical/.horizontal)` / HTML `px/py` / 翼 tip `nudgeInward` / **满岛翼卡再叠 `bareContentLeading`** 叠 `IslandChrome`；**右翼不占满 `wingWidth` 导致整条居中**；**内容翼宽与 `preparedWingWidth` 不一致**；或未标 `usesNotchWingChrome` 退回 `contentBottom`；**展开 `bodySize` 优先 `overlayPanelSize` 快照而非 live `viewModel.panelSize`**；**2026-12-15：① 12 个翼 tip 调用点各写死翼宽 / 额外外垫 / `.frame(maxWidth: .infinity)` 居中；② `IslandController` 每 tick 把实测宽抬回预备双翼宽、终局被下限抬到 433；③ 待命壳宽公式（左右 padding 10/16 等）与内容排布不同源；④ 胶囊态 `standbyPanelWidth` 把刘海侧缝加两次，壳比内容宽 8pt；⑤ 行内中空没对准硬件刘海（壳居中于刘海，行却居中于壳）；⑥ 控制器重投通知时强制写回预备宽，而 Preference 不因内容未变重发，实测宽被覆盖；⑦ 半岛双翼 `islandBareFlushWingContent` 把内容贴外缘**  
- **防护:** 左右/底只走 `IslandChrome.insets(for:)`；媒体底=`contentBottom`；展开 hugs 跟 Preference/VM；widget/通知卡根视图只排内容；**内容按固有宽贴刘海排布，刘海两侧各 2pt（`IslandChrome.wingTipNotchSideGap`）、外缘 `contentHorizontal`；壳宽统一走 `NotchGeometry.standbyPanelWidth`（与 `IslandNotchWingTipRow` 同源，胶囊态只留一道 `capsuleWingTipCenterGap`）；`IslandExpandedPanelPolicy.wingTipInteractivePanelSize` 恒等（不再抬预备宽）；`bareContentPadding(side:)` 按侧别给外缘 / 贴刘海侧；行须上报左右实测宽（`IslandWingLeftWidthKey` / `IslandWingRightWidthKey`），壳按 `(右 − 左) / 2` 偏移并由 `showsWingTipRowContent` 判据防过期值；可点区同步偏移（`IslandWingAlignment`）；翼 tip 通知重投后重放实测尺寸；半岛双翼内容贴刘海侧**  
- **自动化:** `RegressionCatalogTests.test_islandChromeDoublePadding_*`（令牌 + surface inset + `peripheralWingTipOuterInsetIsChromeOnly` + `wingTipCardsMatchPreparedWingWidth` + `expandedBodySizePrefersLiveViewModel`）、`test_compactIsland_sharedHeightAndMediaWidth`（待命宽同源 + 胶囊态单缝）、`test_focusTimerStandbySideMargins_trailingClearsCorner`、`test_uiStyleLock_flushWingGeometry` / `test_uiStyleLock_islandChromeContent`  
- **日志锚点:** `IslandGeometry`「岛尺寸已更新 / 内容实测尺寸」（bodyW/bodyH）；`双槽贴刘海内容已布局`

### settings-preview-live-data — 设置预览用真数据

- **recurring:** true  
- **occurrences:** 2（股票库卡多卡真价感；此前其它 widget 同类）  
- **症状:** 无数据/网络失败时预览空或「更新中」；库卡裁切多卡  
- **根因倾向:** 预览直连 Session / 实时源；样张塞满多枚  
- **防护:** `WidgetSamplePreview.island` / `SettingsIslandPreviewCard`；假数据固定形态（股票两卡样张）  
- **自动化:** `test_settingsPreviewLiveData_stockSampleUsesFixedFakePair`、`test_settingsPreviewLiveData_widgetSamplePreviewUsesFakeSamples`（媒体/会议标题非空、电量 hugs + opaque）

### library-island-stage-stretch — 库卡/详情预览黑岛被拉高留空

- **recurring:** true  
- **occurrences:** 6（2026-11-09 股票；2026-11-11 电量；2026-11-12 minStageHeight；同日专注环垫高；**2026-11-24 外设/本机电池/网络/专注 tip 库卡窄内容同比放大后黑岛虚高不一致**；**2026-12-12 AI 额度库卡未走统一 chrome，原生翼宽 166 缩放到 290 后高度 52≠30**）  
- **症状:** 库卡/详情预览黑岛呈过高矩形；股票卡被撑高；电量样张卡片贴顶、下半截空黑；番茄待命黑岛比内容高一截；四 tip 库卡灰舞台内黑岛高低不齐；AI 额度库卡黑岛比同排卡高一截  
- **根因倾向:** 对岛施 `maxHeight: .infinity` / 写死双行高；样张行数与占位高度不一致；**`hugsContent: false` 时把 `minStageHeight` 写在岛 frame 上**；进度环大于媒体封面、预览垫高不一致；**tip 未走 `meetingMatchedCompactChrome`，固有宽 <290 时库卡 scale>1 把高度放大**  
- **防护:** 库卡岛 `.fixedSize(vertical: true)`；窄 widget `hugsContent`；`batterySample` 按单行样张高度；固定预览宽时高度仍 hugs；**`FocusTimerCompactMetrics` 环 22、预览上下 6 / minHeight 36 对齐媒体**；**外设/本机电池/网络/专注/AI 额度库卡与会议同款 `meetingMatchedCompactChrome`（290×30），compact 翼宽 90×2+110**；**AI 额度库卡另把 `previewNotchWidth` 调到 `library-翼宽×2`（234），让图标贴左翼、圆环贴右翼而不是缩在中间**  
- **相关代码:** `FocusTimerCompactMetrics`、`WidgetSamplePreview.*TipSample`、`SettingsIslandStage.stageCanvas`、`meetingMatchedCompactChrome`  
- **自动化:** `RegressionCatalogTests.test_libraryIslandStageStretch_*`、`test_settingsPreviewTipForcedStretch_*`、`test_compactIsland_sharedHeightAndMediaWidth`

### settings-preview-tip-forced-stretch — tip 预览被强制拉宽撑开左右间距

- **recurring:** false（首次；与 chrome 定死约定相关，易再发）  
- **occurrences:** 1（2026-11-12：统一 tip/媒体/番茄预览宽时把 tip `hugsContent` 关成 false 并强制库卡 360）  
- **症状:** 设置里会议/额度/久坐/取色/框选/外设 tip 预览左右黑边变大，翼内容被拉散；本应贴合固有宽  
- **根因倾向:** tip 翼宽与 `IslandChrome.contentHorizontal` 是定值，却套 `maxIslandWidth` + `hugsContent: false` / `libraryIslandWidth` 把黑岛拉满  
- **防护:** `tipPreviewHugsContent == true`；tip id 不得进 `libraryIslandWidth`；详情 `hugsContent` 走 `tipPreviewHugsContent`；`maxIslandWidth: tip` 仅作上限  
- **相关代码:** `WidgetSamplePreview.libraryIslandWidth` / `tipPreviewHugsContent`、各 tip SettingsPane  
- **自动化:** `RegressionCatalogTests.test_settingsPreviewTipForcedStretch_*`

### library-preview-copy-truncated — 库卡预览文案被截断/缩写

- **recurring:** false（首次；与库卡翼宽 90 定值强相关，改样张文案时易再发）  
- **occurrences:** 1（2026-12-12：下载卡显示 `Do…`、外设卡显示 `AirPods f`）  
- **症状:** 库卡黑岛里样张文案只剩半截字或 `…`；同一排卡片字号/留白看着不齐  
- **根因倾向:** ① 下载卡 `previewNotchWidth` 让位给环境默认 160，290 库里左右翼只剩 65 → 放不下「下载中」；② 外设样张设备名 `AirPods Pro` 超过左翼 69pt 预算，轮播被裁；③ `download_complete.label.download` 的 zh-Hans 值仍是英文 `Download`  
- **防护:** 预览样张一律显式给 `previewNotchWidth`（非 nil 即不再读环境值）；样张文案取短词（外设设备名 ≤7 字符）；`download_complete.label.download` 中文「下载中」；`test_widgetLibraryPreview_copyFitsWings`  
- **相关代码:** `DownloadCompactStandbyView.notchWidth`、`PeripheralBatteryNoticeCard.leftCluster`、`L10n.DownloadComplete.downloadingLabel`  
- **自动化:** `RegressionCatalogTests.test_widgetLibraryPreview_copyFitsWings`

### library-preview-content-inset — 库卡岛内左右留白深浅不一

- **recurring:** false（首次；只要有人给预览再叠内边距就会复发）  
- **occurrences:** 1（2026-12-12：同排卡图标距左缘 7/10/17pt 混排，下载卡内缩、专注计时两侧过宽、截屏卡「长截屏」被截成「长…」）  
- **症状:** 一排卡片黑岛等宽等高，但岛内图标/文字的左右留白肉眼可见不一致，看着像没对齐  
- **根因倾向:** ① 左右留白有两处来源——`meetingMatchedCompactChrome` 与卡内自己的 10/16pt 叠加；② 预览翼宽不足 90 时 `IslandNotchWingTipRow` 整行 <290 被居中，两侧凭空多出十几 pt；③ 卡内 `.center` 对齐在 89pt 翼里把内容推到中间  
- **防护:** 库卡左右留白只由 `meetingMatchedCompactChrome` 给（`SettingsIslandPreviewWidth.libraryInset = 10`）；chrome 上下留白对称（`compactTipBottom / 2`），禁只加下边距；显示宽 `libraryPreviewWidth = 203`（native 290×70%，高同比），禁只压宽导致文案截断；预览翼宽一律 90（90×2+110=290）、对齐用 `.leading/.trailing`；卡内预览传 `contentHorizontalInset: 0` / `previewHorizontalInset: 0`；截屏双 pill 的 compact 内边距 6+0，保证「长截屏」不被省略  
- **相关代码:** `WidgetSamplePreview.meetingMatchedCompactChrome`、`MeetingIslandCardView.wingWidth`、`MoveReminderNoticeCard.wingWidth`、`ScreenCaptureTipIslandView.modePill`、`DownloadCompactStandbyView.contentHorizontalInset`、`FocusTimerStandbyView.previewHorizontalInset`  
- **自动化:** `RegressionCatalogTests.test_widgetLibraryCard_livePanelShareTipChrome`

### settings-preview-island-appearance — 设置预览文字/卡片色与真岛不一致

- **recurring:** true  
- **occurrences:** 2（2026-11-12：角点/浅色窗发灰；**同日再发：样张仍比真岛暗一截——预览路径 `.disabled(true)` 整卡降透明度**）  
- **症状:** 库卡/详情黑岛内文字与设备卡片明显比真岛暗淡；样张左右上角曾出现分页角点  
- **根因倾向:** ① 预览 `Button.disabled` 系统降透明度；② 浅色设置窗 + `calibratedWhite` 抬灰；③ 误画 `pageDot`  
- **防护:** 预览用 `allowsHitTesting(false)`，**禁止** `.disabled`；`.preferredColorScheme(.dark)`；卡片色 sRGB；**禁止**样张分页角点  
- **相关代码:** `BatteryDeckView.deviceCard`、`BatteryDeckIslandPreview`、`WidgetIslandPreviewShell`  
- **自动化:** `RegressionCatalogTests.test_settingsPreviewIslandAppearance_*`

### shelf-magnetic-staging-double — 磁吸隔空舱 / 拖文件松手后又开

- **recurring:** true  
- **occurrences:** 2+（2026-11-13：投放后双舱再闪；**同日未入舱松手后岛回头再开**）  
- **症状:** 拖文件出磁吸暂存面后入舱完成再闪一次；或拖近展开后**未放暂存区就松手**，岛收起后又自动打开（历史含右舱隔空完成再闪；隔空舱已移除）  
- **根因倾向:** ① `isTargeted` 滞后再 `setActive(true)`；② 拖文件 `shelfDropApproach` 展开后松手仍 `retention=true`（大面板）不收；③ 松手后普通悬停立刻再 expand  
- **防护:** `endAfterDrop` 冷却；磁吸暂存须 `fileDrag`；**未入舱松手 `fileDragCanceled` 强收 + `postFileDragHoverSuppress`**；收起悬停仅刘海，接近区仅拖文件  
- **自动化:** `test_shelfMagneticStagingDouble_*`、`test_shelfFileDragCancel_*`、`test_islandHoverExpand_*`

### shelf-copied-notice-miss — 复制成功有时不上岛提示

- **recurring:** true  
- **occurrences:** 11（…；设置页连震；dual 会议翼宽黑条；**2026-11-16 DualNotchWingRow+GeometryReader 在 fixedSize 下理想宽≈0 → 只剩黑底**；**2026-11-27：引导结束打开小组件库 sticky 时剪贴板层误 `blocksProgrammaticNoticeExpand` 直接跳过投递**；**2026-12-04：播放中 dual tip 壳弹簧滞后，黑底绑 shellWidth→中间黑块、左右图标透壁纸**）  
- **症状:** 复制文字/链接/颜色/截图后不出现「已复制」；取色/框选后尤甚；tip 开着但货架关时 Cmd+C 也不上岛；**或刚展开就收起、几乎看不清**；**或一点复制触控板一直震**；**或正在播放时复制灵动岛全黑**；**或设置小组件库开着复制无圆岛**；**或半岛左右透明、刘海下只剩一块黑岛**  
- **根因倾向:** ① dismiss 后再 present 会先收岛；② 翼→短/圆岛 Preference 缩宽被误缩守卫拒绝；③ `showCopiedNotice` 关；④ 剪贴板轮询只跟货架模块走；⑤ **`copy.*` 未 `keepsExpandedWithoutHover`，指针不在岛上时 0.1s 后 hoverEnd 收岛**；⑥ **设置设计页 sticky↔pointerOverSettings 互殴连震**；⑦ **同指纹短时内 changeCount 抖动反复 present + haptic**；⑧ **expand(notice) 误走控制台画布盖掉 Ø32**；⑨ **media+copy dual 误用会议双翼宽**；⑩ **`IslandDualNotchWingRow` 用 GeometryReader + IslandBody `.fixedSize` → 内容塌宽，OpaqueFill 仍铺满 → 全黑**；⑪ **剪贴板层用设计 sticky 提前 return，与 `expandsDuringSettingsSession` 矛盾**；⑫ **双翼 OpaqueFill 坐标系绑滞后 `shellWidth`（音乐全岛≈247），内容已按 dual body≈419 居中溢出且禁外层 clip → 左右透**  
- **防护:** `ClipboardCopiedNoticeGate.syncClipboardMonitoring`；**`prepareNotchRightOrbLayout`（Ø32 圆岛）**；翼→圆岛放行；**`copy.*` 保持展开至入场+定格（`notchRightOrbAutoDismissNanoseconds` ≈1.4s）再收，不悬停续命**；clamp 不得把 Ø32 抬到刘海宽；**`copy.*` 有自动收起 → 设置 sticky 也投递并程序展开（勿在 `ClipboardHistoryStore` 用 `blocksProgrammaticNoticeExpand` 跳过）**；**同指纹 2s 去抖**；**notice expand 套 `applyNoticeTipPanelSizeIfNeeded`**；展开触感 0.4s 节流；**`usesDualFlushChrome`：左右各自 flush OpaqueFill + underlap；右圆岛时仅左填、Ø32 自绘**；**双槽 tip 一律 `bareWingContent`（对齐音乐三区，禁再套黑胶囊）**；**双槽禁 GeometryReader**；**`Surface.dualFlush` 零 inset**；**双翼黑底铺开宽=`dualFlushFillSpanWidth(dualBody)`，禁止跟 shellWidth**  

- **相关代码:** `ClipboardCopiedNoticeGate`、`IslandNoticePayload.usesNotchRightOrbChrome`、`IslandExpandedPanelPolicy`、`ClipboardCopiedIslandView`、`IslandDualNotchWingRow`、`IslandController.blocksProgrammaticNoticeExpand`、`IslandNoticeSlots.usesDualFlushChrome`、`IslandChrome.Surface.dualFlush`、`IslandChrome.dualFlushFillSpanWidth`  
- **自动化:** `RegressionCatalogTests.test_shelfCopiedNoticeMiss_*`、`test_islandNoticeDualSlots_*`（含 media+copy dualFlush 零 inset / fillSpan）、`IslandExpandedPanelPolicyTests`

### meeting-join-wrong-calendar-url — 入会打开日程页而非会议室

- **recurring:** true  
- **occurrences:** 2+（2026-11-16：Google 日程页盖住 Zoom；要求进 recurring 套件）  
- **症状:** 点「入会」打开 Google/Outlook 日程详情，或钉钉进无会议号的空页  
- **根因倾向:** EventKit `url` 常是日历事件页；`detect` 先吃任意 https 当 generic，盖住 notes 里的 Zoom/腾讯等；钉钉深链写成通用 conference 丢号  
- **防护:** 识别并跳过日历事件页；先扫已知平台；泛型 https 仅从 location/notes；钉钉用原 https；会话 `joinOpenURL` 用 detector 结果  
- **自动化:** `test_meetingJoinLink_*`（日程页跳过 / location·notes 优先 / 泛型仅文本 / Session 打开深链而非日历页）

### meeting-tip-stays-after-join — 点入会后 tip 仍不消失

- **recurring:** true  
- **occurrences:** 3+（2026-11-16 多次：仅靠 widget weak `onJoined` 打标会丢；tick 再 present）  
- **症状:** 已点「入会」并拉起客户端，灵动岛会前提示仍在  
- **根因倾向:** `dismissedAfterJoinID` 只活在 widget；`onJoined` weak self 未命中；1s tick / `joinedAdvance` 在打标前把同一场再 present；`open` 失败曾直接 return 不撤 tip  
- **防护:** `MeetingLeadSession` 会话级先打 `dismissedAfterJoinID` → `publish(nil)` → `onTipExpired(joinedAdvance)`；`publish` 拒投已入会 id；打开失败也撤 tip；widget 只读会话标  
- **自动化:** `test_meetingTipAfterJoin_*`（含 Session `joinFromNotice` 撤 tip + 拒再 present + selector latch）

### settings-session-swallows-transient-notice — 开着设置改阈值时 tip 入槽但看不见

- **recurring:** true  
- **occurrences:** 3（2026-11-17：仅入槽不展开；同日悬停才见；2026-11-22：岛测试台创建会议同样「入槽不展开、悬停才见」）  
- **症状:** 设置「RAM 监控」开着时改阈值 / 告警已触发，岛上没有任何 tip；或必须把鼠标移入灵动岛才出现；测试台创建会议同款  
- **根因倾向:** 曾把任意「收起设置会话」当成 `blocksProgrammaticNoticeExpand`，挡住会议等无自动收 tip 的程序 expand；`expand(hover)` 不走该挡 → 「靠悬停才展示」  
- **防护:** `blocksProgrammaticNoticeExpand` **仅**小组件库 / 控制台设计 sticky（`designSticky`）；岛测试台 / 普通设置不挡；瞬时 tip 仍靠 `expandsDuringSettingsSession`；`pointerOverSettings` / `hoverEnd` 不收 `keepsExpandedWithoutHover`  
- **相关代码:** `IslandExpandedPanelPolicy.settingsBlocksProgrammaticNoticeExpand`、`IslandController.beginSettingsSessionCollapsed(designSticky:)`、`IslandNoticeWidget.showThenExpand`  
- **自动化:** `test_shelfCopiedNoticeMiss_settingsBlocksStickyForceExpand`（含 designSticky 门闩 + 瞬时 tip force expand）  

### island-notice-layout-matrix — 岛展示权重 / 左右组合漏测

- **recurring:** true
- **occurrences:** 4（2026-11-17：音乐×专注并存规则；同日固化取色/会议>播放>专注>C 与 C 盖右翼专注；**2026-12-04：D 改满岛覆盖常驻，半岛仅会议/下载/计时/音乐**；**2026-12-06：半岛五员按序取前两翼，会议+音乐并排，复制不挤更高右翼；LayoutMatrix → v10**）
- **症状:** 改布局只测几条组合，其它格（会议+播放+专注+D 等）易漏改、行为漂移；D 误与常驻并排半岛；**会议满岛盖播放导致无法左右共享**
- **根因倾向:** 布局是多维真值表，零散 assert 盖不全；新增 tip case 不进契约表；Locked 矩阵滞后于 PRODUCT §3
- **防护:** `IslandNoticeLayoutMatrixTests`：A×会议×播放×下载×专注×已复制 共 64 格；全部 tip 契约穷尽 switch；投递/FIFO/独占；**半岛五员取前二（高左次右）**；**已复制不挤更高右翼**；**其它 D 满岛盖常驻再恢复**；**权重阶梯**（A > 满岛非复制 D > 半岛会议>下载>计时>音乐>已复制）；RAM 窄翼 tip；`LockedInvariants.LayoutMatrix` v10
- **相关代码:** `IslandNoticeSlotPolicy.resolvedLayout`、`LockedInvariants.LayoutMatrix`、`IslandNoticePayload`、`IslandContentView` 常驻双翼跟 layout
- **自动化:** `test_islandNoticeLayoutMatrix_*`（进 recurring 套件）

### island-notice-behavior — 免打扰 / 自动收 / 收岛策略漏测

- **recurring:** true  
- **occurrences:** 2（2026-11-17：免打扰 tip 不立刻消失；改阈值须清 mute）  
- **症状:** 点免打扰后 tip 仍挂；改阈值后仍被旧 mute 挡住；悬停留下空双翼  
- **根因倾向:** 行为散落在 Session/Widget，无纯策略可测；共享单例易漏断言  
- **防护:** `IslandNoticeAutoDismissPolicy` / `IslandNoticeEndCollapsePolicy`；`muteAlerts30m` 撤 RAM；`rearm` 清 mute；**`shouldDismissNow` 可注入时钟**（不必真 sleep 3s）；Center FIFO + 独占清队；专注待命仅计时/加时  
- **相关代码:** `IslandNoticeDismissPolicy`、`ResourceMonitorSession.muteAlerts30m` / `rearmAlertAndEvaluate`  
- **自动化:** `test_islandNoticeBehavior_*`  

### ui-style-drift — 修行为时顺手改样式

- **recurring:** true  
- **occurrences:** 3+（2026-11-24：律动↔时长间距反复拧；选时绿胶囊写死宽留白；待命圆钮/字号在修命中时被顺手改）  
- **症状:** 用户确认过的岛上长相被 Agent「修点不了 / 悬停」时一起改掉；间距、字号、圆角、固定宽高漂移  
- **根因倾向:** 行为修复与可见样式未分离；魔法数散落 View 内，无单测钉死  
- **防护:** 易漂令牌进 `MediaCompactStandbyMetrics` / `IslandFlushWingStyle` / `FocusTimerCountUpButtonLayout` / `IslandStandbyControlChrome` / `IslandChrome`；登记 `UIStyleLock.pinnedModuleIDs`；规则 `ui-style-lock.mdc`  
- **相关代码:** `UIStyleLock.swift`、各 `*Metrics` / 翼样式枚举  
- **自动化:** `test_uiStyleLock_*`（含 `everyPinnedModuleHasAnchoredTest`）；改数值必须同步期望值，否则 recurring 套件红  

### stocks-refresh-stuck-querying — 行情失败仍显示「正在查询」

- **recurring:** false（同类状态机问题可能再现）  
- **occurrences:** 1（会话内集中修过）  
- **症状:** `isRefreshing` 卡住或失败无缓存时假死在「正在查询」  
- **防护:** 取消时清状态；失败保留缓存；多源兜底  
- **自动化建议:** 取消/失败路径后 `isRefreshing == false`；有缓存时展示 stale 而非 updating

### custom-dnd-reorder-quality — 手写拖拽排序质量差

- **recurring:** false  
- **occurrences:** 1  
- **症状:** 只拖手柄图标、交换而非插入  
- **防护:** 设置列表优先 `List` + `onMove`  
- **自动化建议:** `move(fromOffsets:toOffset:)` 顺序断言

### ai-usage-account-scope-tips — AI 额度提示须账号+周期额度双判

- **recurring:** false  
- **occurrences:** 1（2026-11-08：用户反馈从未提示；实际为剩余常高于充裕线，且换回旧号被同档去重挡住）  
- **症状:** 频繁换 Cursor 账号时看不到岛上额度提示  
- **根因倾向:** 仅剩余 ≤ 充裕阈值才弹；换号依赖用量轮询偏慢；同作用域同档记忆挡住「换回再提示」  
- **防护:** 提示作用域 = 账号 + 计费周期；15s 嗅探本机邮箱加速换号；换作用域且已在触发带则必弹  
- **自动化建议:** 模拟换 `accountID` 且 remaining 落在警戒带 → 必 present；同账号未跌破线 → 不重复弹

### shelf-color-pick-external-tool-stuck — 取色后岛永久穿透假死

- **recurring:** false（历史 ColorSampler 残留卡鼠标同类；2026-11-09 整 App「卡死」）  
- **occurrences:** 1  
- **症状:** 点货架吸管后岛/菜单栏看似卡死；日志停在 `colorPickTip` 已上岛，无取色完成/取消；后台 `projects-last` / AIUsage 仍可能写  
- **根因倾向:** `beginExternalPointerTool` 后 tip `expand` 调 `ensureIslandInteractionReady` 抢前台，掐死 `NSColorSampler` 会话 → 完成回调永不来 → `isExternalPointerToolActive` 永久 true → 整窗点击穿透  
- **防护:** 外部指针工具中 expand / ensure 跳过抢前台；先 `sampler.show` 再 present tip；Esc 监听 + 30s 超时强制 `finishColorPick(nil)`；关键路径 warn 落盘  
- **相关代码:** `ShelfCaptureTools`、`IslandController.beginExternalPointerTool` / `expand` / `ensureIslandInteractionReady`  
- **自动化建议:** 外部工具态下 expand 不得调用 `IslandInteractionFocus.prepare`；模拟 sampler 无回调超时后 `isExternalPointerToolActive == false`

### color-pick-guide-lingers-after-done — 取色完成后引导 tip 不消失

- **recurring:** false  
- **occurrences:** 1（2026-12-10：取色成功写入剪贴板后翼引导仍挂；「已复制」被 A 独占挡住）  
- **症状:** 取色点完色后岛上仍是「左键取色 / Esc」引导；圆岛「已复制」出不来或引导残留  
- **根因倾向:** 成功路径只 `presentCopiedSuccess`，未先 `dismiss` `colorPickTip`；`IslandNoticeSlotPolicy` 下 A 独占挡 D，「已复制」投不进；OCR 成功路径曾故意 `shouldDismissTip=false` 同病  
- **防护:** `forceDismissCaptureGuide`（对齐截屏）；`finishColorPick` / `finishOCR` / `presentCopiedSuccess` 投 D 前必撤引导；PRODUCT §5.5 结束必撤  
- **相关代码:** `ShelfCaptureTools.forceDismissCaptureGuide`、`finishColorPick`、`finishOCR`、`presentCopiedSuccess`  
- **自动化:** `test_islandNoticeBehavior_exclusiveBlocksCopyUntilGuideDismissed`（occurrences=1，随 behavior 套件）

### battery-continuity-iphone-missing — Continuity 手机不上电量列表

- **recurring:** false  
- **occurrences:** 1（2026-11-10：附近 iPhone 广播可见但加密超时后整卡消失）  
- **症状:** 控制中心能看手机电量，Ridge 电量页没有 iPhone  
- **根因倾向:** ① 只在读到 Battery Service 后才建卡，连接/加密失败则无条目；② 广播刷新 `lastSeen` 误当重试冷却，加密失败后不再重连；③ Continuity 路径 info 日志不落盘，难排查  
- **防护:** 发现即 upsert（percent 可 nil）；`continuityLastAttemptAt` 与 lastSeen 解耦；关键路径 `AppLog.warn`；蓝牙 denied 时明确 warn  
- **相关代码:** `BatteryCoreBluetoothMonitor`  
- **自动化建议:** 模拟 didDiscover + didFailToConnect 后 `continuityDevices` 仍含该 UUID；冷却后应再次 connect

### settings-close-blocked-by-island — 设置窗关不掉 / 假死

- **recurring:** false  
- **occurrences:** 1（2026-11-10）  
- **症状:** 设置有时点红灯关不了，整窗像卡死；岛盖在标题栏上  
- **根因倾向:** 岛窗 level 高于设置；穿透依赖 `isSettingsSessionActive`，开窗异步开会话 / 关窗先清会话再 orderOut → 红灯点击被岛吞；OCR/货架抬到 screenSaver/popUpMenu 时更重  
- **防护:** `isSettingsPresented` 先于 orderFront、关窗先清标记并 orderOut；命中设置用 presented 而非 session；开/关设置强制 resting + click-through；设置展示中禁止抬层  
- **相关代码:** `MenuBarController`、`IslandController.pollPointer`、`IslandWindow.sendEvent`  
- **自动化建议:** 设置 presented 且鼠标在设置 frame 内时 `ignoresMouseEvents == true`；windowShouldClose 后 `isSettingsPresented == false`

### screenshot-settings-window-steals-front — 截屏时设置窗抢前台 / 自己关掉 / 点击不截屏

- **recurring:** true  
- **occurrences:** 4（2026-12-13：① 选区层 `NSApp.activate` 把设置窗带到最前；② `hideSettingsBeforeTeardown` 的 `orderOut` + resume 跳过 `orderBack` → 设置页永久消失；③ `makeKey` 早于 `activate` → 选区层拿不到 key、点击无响应；**2026-12-15：OCR 框选层仍是普通 panel + `NSApp.activate`，同一根因在框选文字路径再现，见 `capture-closes-popups`**）  
- **症状:** 设置窗开着、人在别的 App 时按截屏：设置窗冒到最前抢前台 / 截完设置页自己关掉 / 选区层点了没反应不截屏。**关键规律：切到别的 App 并点击其窗口就不抢，只切换不点击就抢**  
- **根因:** ① 选区层用普通 `NSPanel`，必须 `NSApp.activate(ignoringOtherApps: true)` 才能收事件 —— activate 让 Ridge 变 frontmost，macOS 随之把 regular 级设置窗提到别的 App 窗口之上（`orderBack` 只在本 App 窗口栈内排序、跨 App 无效，压不回去）；② 撤层前 `hideSettingsBeforeTeardown()` 先 `orderOut`，resume 读到 `visibleBefore=false` 跳过 `orderBack` → 窗口永久隐藏（表现为「设置页自己关掉」）；③ `makeKeyAndOrderFront` 在 `NSApp.activate` **之前**执行，App 非 active 时 makeKey 无效 → `keyWindow=nil`，非 key 窗口首击只激活不响应（表现为「点了不截屏」）。规律解释：点击别的 App 会让其窗口真正持 key 且 z-order 在前，只 Cmd+Tab 切换则窗口仍压在 Ridge 设置窗之下  
- **防护:** 选区层改 `[.borderless, .nonactivatingPanel]` + **禁止** `NSApp.activate`（拿 key、收鼠标都不需要 App active）；`ScreenshotSelectionView.acceptsFirstMouse` 返回 true（App 非 active 也首击直达）；设置窗**全程不动**——不 `orderOut`、不 `orderBack`；`resumeSettingsAfterOverlay` 只在 Ridge 意外仍 active 时 `deactivate` + 点名激活原 App；删掉 `onWillTeardown` / `hideSettingsBeforeTeardown` 两阶段钩子  
- **相关代码:** `ScreenshotSelectionController.begin` / `teardownUI` / `ScreenshotSelectionWindow`、`MenuBarController.suspendSettingsForOverlay` / `resumeSettingsAfterOverlay`  
- **自动化:** `test_screenshotSelectionWindow_neverActivatesApp` 钉死选区层 styleMask 含 `nonactivatingPanel` 且 `begin` 源码不含 `NSApp.activate`；设置窗采集前后 `isVisible` 恒 true；`test_captureClosesPopups_captureNeverDismissesOrActivates` 钉死 OCR / 取色路径同样不 activate

### capture-closes-popups — 采集（截屏 / 录屏 / 框选 / 取色）作用于弹窗时弹窗被关闭

- **recurring:** false（同一根因 `NSApp.activate` 已由 `screenshot-settings-window-steals-front` 锚定）  
- **occurrences:** 1（2026-12-15 用户报告：想给控制台截图，控制台就关了；弹窗、下拉框这类东西也会关）  
- **症状:** 从控制中心点「框选 / 取色 / 截屏 / 录屏」磁贴，控制中心面板立刻消失；框选文字时其它 App 的弹窗 / 下拉菜单随宿主失活被系统关闭，采集不到想采的内容  
- **根因:** ① `ControlCenterActions` 四个采集动作显式 `dismiss` 控制中心；② `OCRSelectionWindow` 是普通 panel，`start()` 里 `NSApp.activate(ignoringOtherApps: true)` 让 Ridge 变 frontmost，其它 App 失活 → 弹窗 / 下拉菜单自动关闭  
- **防护:** 四类采集动作**不 dismiss** 面板，采集期间 `beginRetainVisibleForCapture` 钉住并挡掉点外关闭；OCR 选区层改 `[.borderless, .nonactivatingPanel]` + `acceptsFirstMouse`，只 `orderFrontRegardless`，key 只交给鼠标所在屏窗口，**禁止** `NSApp.activate`；取色路径同样钉住面板且不 activate  
- **相关代码:** `ControlCenterActions`、`ScreenRegionOCRController`（`OCRSelectionWindow` / `OCRSelectionView`）、`ShelfCaptureTools`、`ControlCenterPanelController.beginRetainVisibleForCapture` / `endRetainVisibleForCapture`  
- **自动化:** `ControlCenterPanelTests.test_captureClosesPopups_captureNeverDismissesOrActivates`（源码钉死：四个采集动作无 `dismiss`；OCR / 取色路径无 `NSApp.activate`、含 `nonactivatingPanel` + `acceptsFirstMouse` + retain）
- **日志锚点:** `ControlCenter`「启动取色 / 启动框选 OCR / 启动截屏 / 启动录屏」；`ShelfCapture`「OCR 框选层已显示」；`Overlay`「全屏覆盖层开始 / 结束」
- **待实机确认:** 颜色取样器（系统 `NSColorSampler`）本身是否让宿主 App 失活；非 Ridge 前台时选区层 `makeKey` 是否仍会让其它 App 的 popover 因失 key 而关

### island-expanded-form-glass-leak — 收缩态提示被画成展开态玻璃

- **recurring:** true  
- **occurrences:** 2（2026-12-14 上一轮「展开态统一玻璃」把程序展开的提示也画成玻璃；同日用户再次指出展开/收缩定义仍有问题，要求「只有鼠标移上去展开才是展开态」）  
- **症状:** 鼠标不在岛上时弹出的提示（RAM / 会议 / 久坐 / 已复制等）岛底变玻璃；收缩态本该是纯色  
- **根因:** `IslandContentView.mediaExpandedLiquidGlassActive` 只看 `contentShowsExpanded`（任何展开都算展开态），未区分「指针驱动的展开」与「程序展开」；`shouldHoldKeyForMediaGlass` / `forceExpandedOverlayToKey` 也按「有展开就占 key / 禁穿透」处理  
- **防护:** `IslandOverlaySession.expandedByPointer`（`IslandController.syncPointerDrivenExpansion` 按指针命中结算，`collapse` 清零）；`IslandContentView.wantsExpandedGlass` = 指针驱动 ∧ `IslandExpandedPanelPolicy.isExpandedSizedPanelHeight`（面板高度 > 刘海高 + 8）；玻璃态 `glassShowsExpanded` 与内容态同进同退（收起保活期不提前灭）；`shouldHoldKeyForMediaGlass` / `stabilizeMediaGlassKeyIfNeeded` / `forceExpandedOverlayToKey` 同步收紧到指针驱动的屏  
- **相关代码:** `IslandController.syncPointerDrivenExpansion` / `expand` / `collapse`、`IslandOverlaySession`、`IslandContentView.wantsExpandedGlass` / `syncContentShowsExpanded`、`IslandExpandedPanelPolicy.isExpandedSizedPanelHeight`  
- **自动化:** `test_islandExpandedForm_heightPolicy` / `test_islandExpandedForm_glassRequiresPointerDrivenExpansion`  
- **日志锚点:** `本屏展开态：指针驱动` / `本屏回落收缩态`；`展开态玻璃切换`；`展开瞬间玻璃诊断`（含 `pointer=`）

### island-collapsed-buttons — 收缩态露出操作按钮 / 展开态原地换按钮不加宽

- **recurring:** false  
- **occurrences:** 1（2026-12-15 用户明确：「任何操作按钮都应该在展开态里边，收缩态不应该有任何按钮」「展开态的表现是宽度增加、高度增加或两者同时增加」）  
- **症状:** 收缩态就能看到 / 点到操作钮（计时结束钮、`+Nm`、暂停、下载「打开」、会议「入会」、RAM 免打扰 / 进程树、久坐免打扰、截屏模式胶囊、录屏「结束」）；部分状态靠原地 morph 换按钮冒充展开，壳宽高不变  
- **根因:** ① 各卡片自带 `localHover` / 点按揭示逻辑，按钮可见性不跟统一的岛级悬停信号；② 壳宽公式按「恒定含按钮」预留（倒计时右簇恒为芯片+结束钮、正计时展开丢掉时长），按钮出现 / 消失时壳宽不动；③ 控制器可点区镜像与悬停侧翼宽不同源  
- **防护:** 统一悬停信号 `\.islandPointerInside` / `\.islandHoverWingSide`（`IslandController.syncPointerInside` 按屏结算 → `IslandContentView` 环境键 → 各卡片只读环境）；按钮全部移到展开态，壳宽公式按 `showsActions` 分流（收缩 = 左环 | 右时长；展开 = 信息簇 + 按钮，壳加宽）；双翼悬停只加宽指针所在侧（`IslandHoverExpandedMetrics.dualWingWidths`），可点区镜像同源  
- **相关代码:** `IslandController.syncPointerInside` / `pointerOnVisibleShell` / `collapsedStandbyPanelSize`、`IslandContentView`（`IslandHoverStandbyModifier`）、`IslandHoverExpandedMetrics`、`NotchGeometry.focusTimerStandbyWidth` / `focusTimerCountUpStandbyWidth` / `downloadStandbyWidth`、`FocusTimerIslandViews` / `DownloadCompactStandbyView` / `MeetingIslandCardView` / `RAMPressureNoticeCard` / `MoveReminderNoticeCard` / `ScreenCaptureTipIslandView`  
- **自动化:** `test_compactIsland_sharedHeightAndMediaWidth`（收缩 / 展开待命宽分流）、`test_focusTimerStandbySideMargins_trailingClearsCorner`（收缩态不含 `+Nm` 芯片、展开态必须更宽）、`test_islandHoverRetention_visibleShellHoverFrameStaysTight`  
- **日志锚点:** `待命展开态：指针落在岛上` / `待命回落收缩态`（含 `shellW` / `shellH` / `mouseX` / `mouseY`）

### island-root-rehost-shell-desync — 根视图原地重投后壳状态与内容脱节

- **recurring:** true  
- **occurrences:** 2（2026-12-15 会议 tip 收缩态偶发只剩 179pt 空壳、内容被裁；同日待命展开态判据读到旧根上报的过期壳宽 172，指针落在新露出的按钮上被判离岛、按钮被收走）  
- **症状:** 壳停在旧尺寸 / 内容被裁；或指针明明在可见壳上却判成离岛，展开态来回闪  
- **根因:** `hostingView.rootView` 原地重投发生在 SwiftUI 更新飞行中：新根的 `body` 可能不再重算（壳停在旧尺寸），旧根的壳驱动又仍在跑并继续把自己那份 `bodySize` 写回共享的 `reportedShellTarget`，覆盖当前值  
- **防护:** ① 壳状态上报带代数（`IslandOverlaySession.shellGeneration`，每次 `makeRoot` / `rebuildHosting` 自增），代数不符一律丢弃；② 通知在排队但通知页未换入、实测宽 ≤ 刘海宽时跳过占位实测；③ 控制器 20Hz `syncShellRenderHealth`：渲染尺寸 ≠ 目标或上报的 VM 尺寸 ≠ 当前 VM 尺寸且未在动效，连续 8 次（≈0.4s）即 `rebuildHosting` 自愈  
- **相关代码:** `IslandOverlaySession.makeRoot` / `noteShellState` / `rebuildHosting`、`IslandContentView.reportShellState` / `animateShell` / `handleMeasuredPanelSize`、`IslandController.syncShellRenderHealth` / `syncPointerInside`  
- **自动化:** `test_islandRootRehost_staleGenerationShellReportIsDropped`（旧代数上报必须丢弃）；壳自检兜底为实机验证（同一序列连跑 3 次未触发重建）  
- **日志锚点:** `待命展开态：指针落在岛上`（`shellW` / `shellH`）；`内容实测尺寸`（`transient` / `dualFlush`）

### focus-insights-stats-lost-on-restart — 「专注与击键」数据重启即丢

- **recurring:** false  
- **occurrences:** 1（2026-12-15 用户明确：「APP 重新关闭再打开的话，那这个数据就直接就没了，这个是不应该的」）  
- **症状:** 重启后「专注与击键」页的应用聚焦驻留排行、每 App 击键 / 切换清零；进行中的专注计时（倒计时 / 正计时 / 加时）直接消失  
- **根因:** ① `ResourceActivityStore.todayAppStats` 只在内存里累加，落盘 `DiskPayload` 未带这份明细；② `FocusTimerSession` 的运行中会话（`startedAt` / 计划 / 暂停）不落盘，退出即丢  
- **防护:** ① `DiskPayload` 增 `todayAppStatsDayKey` + `todayAppStats`（同日恢复 + `syncLegacyFocusSeconds()`），退出时 `flushAndPersistNow()`（结算当前焦点段 + 取消延迟写 + 同步落盘），击键监听 `flushToStoreNow()` 同步入库；② 运行中会话落 `focusTimer.runningSession.v1`（状态变更即写、滴答每 5s、退出 `persistNow()`），启动 `restorePersistedSessionIfNeeded()` 按墙钟推进；关闭期间已到点则静默结算入库（结束时刻按计划结束点回填），不补弹终局  
- **相关代码:** `ResourceActivityStore`（`DiskPayload` / `load` / `persist` / `flushAndPersistNow`）、`ResourceKeystrokeMonitor.flushToStoreNow`、`FocusTimerSession`（`PersistedRunningSession` / `persistRunningSession` / `restorePersistedSessionIfNeeded`）、`AppDelegate.applicationWillTerminate`  
- **自动化:** 落盘 / 恢复为实机验证（倒计时 24:11 重启后仍在、正计时 01:38 → 02:00、关闭期间到点静默入库、`todayApps=3` 恢复）；occurrences=1 不强制单测  
- **日志锚点:** `FocusTimer`「恢复倒计时会话 / 恢复正计时会话 / 恢复会话已到点：静默结算入库」（含 `wallDelta`）；`ResourceMonitor`「活动数据已加载」（`todayApps`）

### island-family-presence — 提示/实况/面板上岛与悬停展开

- **recurring:** false  
- **occurrences:** 1（2026-11-10 产品规则落地）  
- **症状:** 提示类常驻分页；实况开启即占岛；无面板时悬停仍展开空岛  
- **根因倾向:** `WidgetLibraryFamily` 仅用于设置分段，Runtime 未按 family 闸门；`enabledPanes` 含电量即进分页；hover 无条件 expand  
- **防护:** tip 禁 `requestDisplay`；live 须 `LiveIslandGate.open`；panel 直接上岛；`allowsHoverExpand` 无面板/未点进实况时拒绝 hover；库页 UI 按**被动提示 / 主动工具**分段（主动无主开关），上岛闸门仍用 family；默认序见 `WidgetLibraryLayout`  
- **相关代码:** `LiveIslandGate`、`WidgetRuntime.buildVisiblePages` / `allowsHoverExpand`、`IslandController.pollPointer`、`WidgetLibraryLayout`  
- **自动化:** `RegressionCatalogTests.test_widgetLibraryFamily_*` + `test_widgetLibraryLayout_flatDefaultOrder`

### controldeck-init-battery-reentrancy — 控制台 init 重入启动崩

- **recurring:** false  
- **occurrences:** 1（2026-11-10：打开 App 立即退出，菜单栏无图标）  
- **症状:** `open Ridge` 后无进程；崩溃 `BUG IN CLIENT OF LIBDISPATCH: trying to lock recursively`  
- **根因倾向:** `WidgetSettings` → `ControlDeckSettings.init` 同步 `BatterySession.start` → `refreshLiveInvite` 再取 `ControlDeckSettings.shared`，`dispatch_once` 重入  
- **防护:** ControlDeck init 内模块 `start()` 改为 `Task { @MainActor in … }` 延后到 shared 完成后再跑  
- **相关代码:** `ControlDeckSettings.init`、`BatterySession.refreshLiveInvite`  
- **自动化建议:** 单测/冒烟：构造 `ControlDeckSettings.shared` 且 battery 模块已开时不得同步回访 shared

### island-focus-steal — 岛抢鼠标/键盘焦点

- **recurring:** true  
- **occurrences:** 9（抢焦点；矫枉后按钮失灵；翼 tip 可点区过窄点穿；2026-11-12 媒体；2026-11-13 混音台；2026-11-16 久坐 +10m；2026-11-24 正计时暂停/结束点空；同日选时「正计时」只图标可点；**同日播放时三字仍无反应 + 写死宽右侧空白，补布局/挡媒体/Hosting 优先级单测**）  
- **症状:** 悬停或点过岛后其它 App 点不进；或会议「进入」/媒体/混音台/久坐「+10m」/计时待命钮/选时「正计时」点了没反应；选时绿胶囊右侧虚空  
- **根因倾向:** 一律 `activate`；`hosting` 吞掉 SwiftUI 首击；可编辑字段外溢抢点；播放 `compactHover` 抢选时页；**选时绿胶囊写死宽 / 热区缩成图标**  
- **防护:** 普通点击只 `makeKey`；选时正计时 `FocusTimerCountUpButtonLayout` 自适应宽 + HitView/`IslandDirectHitTarget`；Hosting 控件优先于可编辑；`MediaFocusPickingGate` 挡媒体抢页  
- **相关代码:** `FocusTimerCountUpButtonLayout`、`MediaFocusPickingGate`、`IslandHostingHitPolicy`、`FocusTimerCountUpHitView`  
- **自动化:** `test_islandFocusSteal_pickingCountUpButtonFitsTitleHitArea`、`test_islandFocusSteal_pickingBlocksMediaCompactExpand`、`test_islandFocusSteal_hostingPrefersDirectControlOverEditable` + 既有 `test_islandFocusSteal_*` / `test_islandFocusPolicy_*`

### tip-outline-panel — 瞬时提示上直角下圆角

- **recurring:** true
- **occurrences:** 3（2026-11-10：先改四角等弧，后改回上直角；**2026-12-10：设置预览统一改回胶囊，真岛仍 `.panel`**）
- **症状:** tip 上角圆/直角与产品期望反复不一致
- **根因倾向:** tip / 预览外形在 `.capsule` / `.panel` 间摇摆；未区分真岛与设置样张
- **防护:** **真岛**（有刘海）一律 `IslandOutlineStyle.panel`；**设置库卡/详情**一律 `.capsule`（「已复制」`.circle`）；禁止再把设置预览改回上直角
- **相关代码:** `IslandContentView.outlineStyle`、`WidgetSamplePreview.outlineStyle(for:)`、`WidgetIslandPreviewShell`、各 tip 配置页
- **自动化:** `test_islandOutline_panelKeepsSquareTopCorners`（真岛 panel）；`test_settingsPreview_usesCapsuleOutline`（设置预览 capsule）

### island-bottom-corner-preview-dead — 下圆角曲率调了没反应

- **recurring:** true  
- **occurrences:** 2（2026-11-23：几何迷你预览矮条钳死；**2026-11-24：库卡/详情 tip 预览写死 16/18/26，不跟设置左下/右下**）  
- **症状:** 调下圆角曲率像没生效；库卡/小组件详情预览下圆角与「灵动岛」设置不一致  
- **根因倾向:** 迷你预览高仅 24pt，半高钳制把 ≥12 的半径压成同形；开设置时真岛收起，收起态半高亦钳大半径；**`WidgetIslandPreviewShell` compact 写死 16、各 tip `bottomRadius: 18`**  
- **防护:** 迷你预览高 = 主题色块 `settingsIslandSwatchHeight`（40）；须区分 8/18；24/32 可同钳半高；禁止再矮到旧 24pt 死区；预览用 `clamped`；真岛走 `applied`；预设档 8/18/24（默认 18），滑条仍到 32；**库卡/详情壳 `bottomRadius == nil` → `IslandSettings.bottomCornerRadius`**  
- **相关代码:** `IslandBottomRadiusPolicy`、`IslandSettingsPane.geometryMiniPreview`、`IslandContentView.appliedBottomRadius`、`WidgetIslandPreviewShell`、`SettingsIslandStageOption`  
- **自动化:** `RegressionCatalogTests.test_islandBottomCornerPreviewDead_*`

### meeting-tip-advance-next — 第一场关掉后不提示第二场

- **recurring:** false  
- **occurrences:** 1（2026-11-10：背靠背会议，第一场开始后保留结束无第二场 tip）  
- **症状:** 关闭/过期第一场会前提示后，即使第二场已在 lead 窗口内也不上岛  
- **根因倾向:** 日历只暴露 `nextMeeting`（仍进行中的第一场）；widget 在 grace 过期后提前 return，从不改选下一场  
- **防护:** `upcomingMeetings` 列表 + `MeetingLeadTipSelector`；grace/入会后 `onTipExpired` / `joinedAdvance` 立刻 reevaluate  
- **相关代码:** `MeetingCalendarService`、`MeetingLeadTipSelector`、`MeetingCountdownWidget`、`MeetingLeadSession`  
- **自动化:** `RegressionCatalogTests.test_meetingTipAdvanceNext_*`

### meeting-tip-preemption — 其它瞬时提示盖住会前提示

- **recurring:** false  
- **occurrences:** 1（2026-11-10：产品要求会议 tip 优先级最高）  
- **症状:** 复制成功 / 取色 / 电量等后到的瞬时条把会前提示顶掉  
- **根因倾向:** `IslandNoticeCenter.present` 一律后到覆盖，无抢占优先级  
- **防护:** `IslandNoticePayload.preemptionRank`；会议=100，其它=0；`IslandNoticePreemption.shouldAccept` 挡住低优先级  
- **相关代码:** `IslandNoticeCenter`、`IslandNoticePreemption`  
- **自动化:** `RegressionCatalogTests.test_meetingTipPreemption_*`

### live-invite-removed — 去掉电量/媒体「打开」邀请 tip

- **recurring:** false  
- **occurrences:** 1（2026-11-10：产品要求去掉实况邀请条）  
- **症状:** 外设电量 / 正在播放先冒「打开」tip，盖住或打断会前提示  
- **根因倾向:** `LiveIslandGate` 先 tip 再点进；Battery/Media 持续 `present(.liveInvite)`  
- **防护:** 电量有设备时 `admit` 准入；媒体改为播放小岛常驻、点按才 `open` 大面板（见 `media-compact-not-resident`）；`liveInvite` 已删；低电/满电/接入走 `builtin.peripheralTip`  
- **相关代码:** `LiveIslandGate.admit`、`BatterySession.refreshLivePresence`、`MediaNowPlayingWidget`、`PeripheralTipWidget`  
- **自动化:** `RegressionCatalogTests.test_liveInviteRemoved_admitAllowsContentPage`

### media-compact-not-resident — 播放大面板不得常驻分页

- **recurring:** true  
- **occurrences:** 9（2026-11-11：有曲目即常驻大面板；2026-11-23：左音乐右专注时悬停右翼不展开；同日产品改右翼 morph 专注钮；同日：右翼操作钮未及左右缘就收；2026-11-24 计时往右移未出岛 morph 已收；同日正计时每秒 allowPanelShrink 抖 hover/点空；同日 OpaqueFill 抢击 + trailing 分界过严；同日往右移未出岛 morph 已收，且只有图标可点、点时长无反应；**同日：离岛后 morph 不恢复数字；播放+正计时点时长无反应、往右滑未出岛就收**）  
- **症状:** 有曲目即 admit/自动 expand；或双翼时移入右计时翼误开媒体；或悬停出 `+Nm`/暂停后移向边缘即收回；正计时钮点了没反应；播放中右翼按钮点空；**点时长文字无效**；**指针离开后操作钮不收回、数字不恢复**  
- **根因倾向:** 有曲目即 admit；右翼整块曾进 `compactHover`；收起 interactive 过紧；正计时每秒缩扩；OpaqueFill 抢击；trailing 分界过严；仅 SwiftUI onHover 钉 morph；**onHover 离开时因 trailingPinned 跳过清 `isWingHovering`，离岛后 morph 粘住**；media 旗标用 `isVisiblyShowingCompact` 与双翼 UI 不同步  
- **防护:** 右计时翼禁开媒体；`collapsedInteractivePadX≥28`；OpaqueFill 不抢击；trailing 含 underlap；**`FocusTrailingWingHover` 钉住+解除去抖**；本地 hover 离开必清 `isWingHovering`；闲态整翼 Button；时长区可点；media 用 `isActive`  
- **相关代码:** `FocusTrailingWingHover`、`FocusTimerStandbyView`、`IslandOpaqueFillView`、`IslandExpandedPanelPolicy`  
- **自动化:** `test_mediaCompactNotResident_*`；`test_islandHoverRetention_collapsedInteractivePadsFocusTrailingWing`

### media-click-opens-empty — 播放中点刘海落到空态 / 空态引导闪屏

- **recurring:** false  
- **occurrences:** 1（2026-11-14 点刘海落到空态；2026-12-02 同根因：展开/收起过渡 `system.empty` 仍画「去添加」文案，已拆除引导 UI）  
- **症状:** 播放中点刘海落到空态页；或展开↔收起瞬间闪出「尚未添加 / 去添加小组件」  
- **根因倾向:** 裸 `expand` 早于开媒体；过渡时 `activeID=system.empty` 且空态 widget 曾渲染引导 CTA  
- **防护:** `dragHold`/`scrollHold`/`hover` 先开媒体；禁纯空态指针展开；**`EmptyIslandWidget` 仅 1×1 空白占位，不再画引导文案/按钮**  
- **相关代码:** `IslandController`、`MediaCompactPresence.openExpandedPanel`、`EmptyIslandWidget`  
- **自动化:** 不强制（occurrences=1）

### ocr-empty-notice-noise — OCR 无文字不应上岛报错

- **recurring:** false  
- **occurrences:** 1（2026-11-14：框选无字冒「选区内未识别到文字」打扰）  
- **症状:** OCR 空结果投递 `ocr.empty` 瞬时条，误点/空选区也会占岛  
- **根因倾向:** `finishOCR` 空串分支 `present(.clipboardCaptureHint)`  
- **防护:** 无文字时静默 dismiss tip + 非悬停则 collapse；仅日志 `OCR 无文字，已静默收起`  
- **相关代码:** `ShelfCaptureTools.finishOCR`  
- **自动化:** 不强制（occurrences=1）

### screen-capture-double-prompt — 屏幕录制小窗与设置页叠开 / 列表无 App

- **recurring:** false  
- **occurrences:** 2（2026-11-16：① 小窗未点设置页已开；② 只开设置页则列表无 Ridge）  
- **症状:** request+open 双开；或只 open 时「录屏与系统录音」列表里没有本 App  
- **根因倾向:** 须 `CGRequestScreenCaptureAccess` 才登记进 TCC 列表；新系统上 request 几乎立刻返回，若紧接着 `SystemPrivacyOpener` 会与小窗叠开  
- **防护:** 本进程首次只 `CGRequest`（由小窗「打开系统设置」进页）；再次点击才 `open(Privacy_ScreenCapture)`；通用设置走同一 `ensureOne`  
- **相关代码:** `WidgetPermissionGate.ensureScreenCapture`、`GeneralSettingsPane`  
- **自动化:** 不强制（occurrences=1 档，尚未 recurring 闸）

### onboarding-perms-skip-ahead — 引导权限未齐就进自启页

- **recurring:** false  
- **occurrences:** 2（2026-11-16：第三项未同意已到开机自启；**2026-11-27：全部授权后仍显示「授权」、未进自启**）  
- **症状:** 权限步在队列空 / 蓝牙异步未决时跳到下一步；**或**用户已全部授权、重开后主按钮仍是「授权」不进下一步  
- **根因倾向:** 以 `permissionQueue.isEmpty` 为跳步条件；蓝牙 `start()` 后立即 `stillNeeded`；**重开瞬间 TCC 探针滞后 → `allSelectedPermissionsSatisfied` 假阴性又 rebuild 队列**  
- **防护:** 以 `allSelectedPermissionsSatisfied()` 为准；齐了主按钮改「继续」并自动进自启；`refreshSatisfactionProbes` + 短延迟重试；未齐才留页  
- **相关代码:** `OnboardingProgress`、`OnboardingController.syncPermissionsStep`、`WidgetPermissionGate.refreshSatisfactionProbes`  
- **自动化:** 不强制（occurrences=2，尚未 recurring 闸）

### onboarding-window-buried — 引导窗被其它 App 盖住

- **recurring:** false  
- **occurrences:** 1（2026-11-27：授权后重开 / 出窗后不在最前；同日修浮动层时 `canJoinAllSpaces`+`moveToActiveSpace` 断言崩；浮动层又盖住系统权限窗）  
- **症状:** 欢迎引导不在屏幕最前，被 Cursor / 系统设置等盖住，要找才看得到；或一出引导即 SIGABRT；或引导压住系统授权框  
- **根因倾向:** LSUIElement accessory 冷启动 activate 不稳；岛收起/穿透后 `demoteIslandInteractionIfNeeded` 降回 accessory；**`collectionBehavior` 不可同时含 `canJoinAllSpaces` 与 `moveToActiveSpace`**；**.floating 会盖住系统设置/TCC 框**  
- **防护:** 普通窗层级；授权前 / `willResignActive` `yieldFrontForSystemUI`；仅 `moveToActiveSpace`+`fullScreenAuxiliary`；`isPresenting` 时禁降 accessory；`didBecomeActive` 再前置  
- **相关代码:** `OnboardingController`、`IslandController.demoteIslandInteractionIfNeeded`、`AppDelegate`  
- **自动化:** 不强制（occurrences=1）

### focus-timer-standby-side-margins — 计时待命左右边距不对称 / 不统一

- **recurring:** true  
- **occurrences:** 2（2026-11-24：正计时满岛左环离边过远、右结束钮贴圆角；**2026-12-15：待命壳宽与翼 tip 各写一套 padding（左 10 / 右 16 等），与统一口径不一致，改为同源公式**）  
- **症状:** 左内边距明显大于右；结束圆钮贴下圆角弦；待命壳宽与内容排布不同源（岛比内容宽或内容被裁）  
- **根因倾向:** 对称 `horizontal=14`；环/勾有字形内白、圆钮实心外缘 + 下圆角裁切，视觉右更贴；**壳宽公式与 `IslandNotchWingTipRow` 各自维护**  
- **防护:** **待命宽统一走 `NotchGeometry.standbyPanelWidth`（外缘 `contentHorizontal`、贴刘海侧 2pt；胶囊态一道 8pt 中缝）**；`focusTimerStandbyWidth` / `focusTimerCountUpStandbyWidth` 按文案固有宽（`IslandTextMetrics`）算左右簇；悬停换内容时岛宽跟内容变  
- **相关代码:** `NotchGeometry.standbyPanelWidth` / `focusTimer*StandbyWidth`、`FocusTimerStandbyView.fullStandbyBody`、`IslandFlushWingStyle.IslandNotchWingTipRow`  
- **自动化:** `test_focusTimerStandbySideMargins_trailingClearsCorner`、`test_compactIsland_sharedHeightAndMediaWidth`

### focus-completed-countup-duration-wrong — 正计时终局时长进位成 1h 12m

- **recurring:** false  
- **occurrences:** 1（2026-11-24：正计时约 1h11m 结束，左翼显示 `1h····12m`）  
- **症状:** 终局绿勾旁时长与进行中墙钟不一致；整分进位；等宽 `1h 12m` 字缝过大  
- **根因倾向:** 终局一律 `compactDuration((elapsed+59)/60)`；snapshot 终局丢失 kind；等宽字体撑开空格  
- **防护:** `completedDurationLabel`：正计时走 `countUpClock`；倒计时整分不进位；snapshot 带 `kind`；结算写回 `elapsedSeconds`  
- **相关代码:** `FocusTimerFormatting.completedDurationLabel`、`FocusTimerCompletedView`、`FocusTimerSession.finalizeRecord`  
- **自动化:** 不强制（occurrences=1）；`RegressionCatalogTests.test_focusCompletedCountUpDuration_matchesRunningClock`

### focus-completed-clipped-by-notch — 终局顶空过大 / 高度掉出刘海

- **recurring:** false  
- **occurrences:** 4（2026-11-23：① 顶距 6 被挡；② 行内右缘空；③ 仅把间隙 +6→+2 用户无感；**2026-11-24：④ 终局高=刘海+compactTipBottom，底边掉出刘海**）  
- **症状:** 终局上半截大块空黑；或底边明显低于刘海下沿  
- **根因倾向:** 终局曾走展开页大顶距；改翼 tip 后仍叠 `compactTipBottom`（预备高 = 刘海+4）  
- **防护:** `preparedFocusCompletedPanelSize` 高=刘海；壳层终局底距 0；`forcePanelSize` 写入该矮高  
- **相关代码:** `IslandChrome.preparedFocusCompletedPanelSize`、`FocusTimerCompletedView`、`IslandContentView.contentBottomInset`  
- **自动化:** `RegressionCatalogTests.test_focusCompletedClippedByNotch_topInsetClearsNotch`

### focus-completed-half-island-miss — 半岛待命结束未见全岛完成态

- **recurring:** false  
- **occurrences:** 1（2026-11-23：左音乐右专注半岛结束，完成态未占满全岛 / 秒收）  
- **症状:** 双翼待命点结束或倒计时归零后，看不到全岛终局（绿勾 + 时长），或闪一下被 hoverEnd 收掉  
- **根因倾向:** 终局 `expand` 后指针不在保展开区 → `scheduleCollapse` → `dismissCompletion`；媒体闸未关可能抢页  
- **防护:** `keepsIslandExpandedWithoutHover`（`phase==completed`）；`hoverEnd` / 收起前复查与会议 tip 同挡；完成时 `close` 媒体闸；未展开则 sticky 强制全岛终局；停留上限由「灵动岛提示时间」到期收起（`scheduleCompletionDismiss`）  
- **相关代码:** `FocusTimerSession.complete`、`keepsIslandExpandedWithoutHover`、`IslandController.keepsExpandedWithoutHoverNow`  
- **自动化:** `IslandNoticeBehaviorTests.test_islandNoticeBehavior_focusCompactStandbyOnlyWhileTiming`（含终局 keep）

### focus-completed-note-removed — 终局岛内备注输入与「提示时长」重复设置

- **recurring:** false  
- **occurrences:** 1（2026-12-12：终局右侧备注框 + 回车钮点不着 / 岛内不该再填备注；多处 tip 时长各写 3s）  
- **症状:** 终局把刘海右侧塞满输入框，操作难命中；备注之后想改只能重开一轮；各功能页 / 测试台各自定义提示停留时长，用户无统一入口  
- **根因倾向:** 终局把「落库」和「命名」耦在岛上；瞬时 tip 时长硬编码 `LockedInvariants.Notice.standardDisplayNanoseconds`（3s），另加 DEBUG 覆盖  
- **防护:** 终局固定「左完成图标 / 右时长」，记录 seal 时已入库，备注统一到「专注计时」设置页历史看板补填（`FocusTimerTitleBackfillCard`）；停留时长唯一来源 `IslandTipDuration`（设置页「灵动岛提示时间」，默认 2s，非隔离读 UserDefaults），`IslandNoticeAutoDismissPolicy.standardNanoseconds` 与终局 `scheduleCompletionDismiss` 共读；测试台覆盖已删除  
- **相关代码:** `FocusTimerCompletedView`、`FocusTimerSession.scheduleCompletionDismiss`、`IslandTipDuration`、`IslandNoticeAutoDismissPolicy`、`IslandSettingsPane.tipDurationCard`  
- **自动化:** `LockedInvariantsTests.test_lockedInvariants_noticeChannelAndTiming`、`IslandNoticeBehaviorTests` 时长断言（默认 2s）

### peripheral-wing-floor-meeting-width — 外设收窄后左右间距仍不对

- **recurring:** false（外缘叠距并入 `island-chrome-double-padding`）  
- **occurrences:** 3（2026-11-23：① 地板抬成会议翼；② 卡内再叠 bareContentLeading；③ 右翼 fixedSize 欠宽居中，左右空档过大）  
- **症状:** 外设满岛 tip 视觉上仍偏宽或右/左缘空一大截；设备名与电量% 离岛边不对齐  
- **根因倾向:** ① `wingTipInteractivePanelSize` 默认抬会议 98 翼；② 满岛卡再叠 `bareContentLeading`；③ 右翼未占满 `wingWidth`  
- **防护:** `wingTipPreparedWingWidth`；卡根零外缘 padding；左右翼各占满 `wingWidth`（右 trailing）；外缘只靠 `notchWingTip` chrome  
- **相关代码:** `IslandExpandedPanelPolicy.wingTipInteractivePanelSize`、`IslandNoticeSlots`、`IslandController`、`PeripheralBatteryNoticeCard`  
- **自动化:** `test_peripheralWingFloorMeetingWidth_*` + `test_islandChromeDoublePadding_peripheralWingTipOuterInsetIsChromeOnly`

### bluetooth-hid-input-monitoring — 开蓝牙外设电量却弹出输入监控

- **recurring:** false  
- **occurrences:** 1（2026-11-16：引导第三项「蓝牙与外设」授权时顺带弹出键盘/输入监控）  
- **症状:** 只申请蓝牙时，系统还弹出「输入监控」或隐私列表里多了击键相关项  
- **根因倾向:** `BatterySession.start` → `BatteryHIDProbe` 用 `IOHIDManagerSetDeviceMatching(nil)` 打开全部 HID（含键盘）；新系统把「打开键盘类 HID」当成输入监控场景；且蓝牙对话框未决时仍立刻扫 HID，两弹叠出  
- **防护:** HID 仅匹配 Battery System（0x85），禁止 nil matching；`CBManager.authorization == .notDetermined` 时跳过 HID；蓝牙申请路径打 warn 说明  
- **相关代码:** `BatteryHIDProbe`、`BatterySession.refresh`、`WidgetPermissionGate.ensureBluetooth`  
- **自动化:** 不强制（occurrences=1）

### sound-app-volume-host-key — 按 App 音量对不上宿主进程

- **recurring:** false  
- **occurrences:** 1（2026-11-13：汽水音乐 / iPhone 镜像滑条无实际音量变化）  
- **症状:** 混音台能列出正在播放的 App，拖滑条 / 静音听感不变  
- **根因倾向:** UI 行按宿主 bundle 聚合，`applyRoute` 却用进程自身 `bundleID == key` 过滤；Helper 空匹配后静默 return；滚动区 `compositingGroup` 亦可能吞 AppKit 滑条命中  
- **防护:** `SoundProcessMonitor.processObjectIDs(forHostKey:)` 与聚合同 key；混音台滚动关 compositing；关键路径 warn 落盘  
- **相关代码:** `SoundSession.applyRoute`、`SoundProcessMonitor.hostKey`、`AlwaysVisibleScrollView.usesCompositingGroup`  
- **自动化:** `RegressionCatalogTests.test_soundAppVolumeHostKey_helperBundleDoesNotEqualHostKey`

### keystroke-peak-hour-not-max — 击键峰值不是当天最多时段

- **recurring:** false  
- **occurrences:** 1（2026-11-14：专注洞察「峰值时段」与直觉不符 / 重启后丢）  
- **症状:** 峰值不是当日小时桶击键最多的整点；或重启后峰值空白/错位  
- **根因倾向:** ① 误用非「当日各小时计数取 max」的语义；② `todayHourlyKeystrokes` 未持久化，进程重启桶清空  
- **防护:** `ResourceActivityStore.peakHour(from:)` 取 count>0 的 max（并列较早小时）；桶随日聚合 `persist`/`load`；峰值变化打 `击键峰值时段已更新`  
- **相关代码:** `ResourceActivityStore.addKeystrokes` / `peakKeystrokeHourRange` / `persist`  
- **自动化（可选）:** `KeystrokePeakHourTests`（max / 首击即峰 / 后时段反超 / 并列取早 / 空或 0 为 nil）

### move-reminder-hard-to-trigger — 久坐提示长期看不到

- **recurring:** false  
- **occurrences:** 1（2026-11-14：用户反馈从未见久坐 tip；当日日志无 MoveReminder 行）  
- **症状:** 久坐起身从不 / 极少上岛；落盘日志也查不到累计过程  
- **根因倾向:** ① 须连续在场满 `activeTrigger`（默认 30m），且 HID 空闲一超过 `leaveReset`（默认 5m）就清零——读文档停手也会重置；② App 重启累计归零（开发日频繁 relaunch 尤其明显）；③ 会话关键路径用 `info`，而 `AppLog` 仅 warn/error 落盘，排障看不见  
- **防护:** 启动 / 离开清零 / 每 5 分钟进度 / 触阈投递 / 关闭组件 一律 `warn` 落盘；设置文案已说明「键鼠持续交互」  
- **相关代码:** `MoveReminderSession.tick` / `MoveReminderIdleProbe`  
- **自动化建议:** 可选：模拟 idle≥leave 须清零、accum≥trigger 须 present

### move-reminder-hug-under-notch — 久坐 tip 上岛但看不见内容

- **recurring:** false  
- **occurrences:** 1（2026-12-06：成簇 hugs 后用户反馈「根本看不见内容」）  
- **症状:** 久坐 tip 已投递/展开，岛上却像空的或只有黑条，环规/分钟/免打扰都看不见  
- **根因倾向:** 有刘海仍 `wingTipHugsContentWidth` 把预备宽缩成无中空胶囊，内容成簇居中 → 压进摄像头盲区；随后「可点区过窄」再抬回双翼宽，簇仍居中继续挡在刘海下  
- **防护:** PRODUCT：有刘海左右分翼，**仅胶囊**成簇；`wingTipHugsContentWidth` 恒 false；预备宽只认 `geometry.isCapsulePresentation`；久坐/额度满岛 body 按胶囊/刘海分支  
- **相关代码:** `MoveReminderNoticeCard.fullWingBody`、`AIUsageIslandCardView.fullWingBody`、`IslandNoticeDisplayLane.wingTipHugsContentWidth`、`IslandController.prepareWingTipNoticeLayout`  
- **自动化建议:** 可选：有刘海时 `preparedWingTipPanelSize(..., isCapsulePresentation: false)` 宽 ≥ notch+2×wing；hug 强制不得抬高 `isCapsulePresentation`

### ram-mute-tip-stays — 点免打扰后 RAM tip 不立刻消失

- **recurring:** false  
- **occurrences:** 1（2026-11-17：悬停点免打扰后 tip / 空双翼仍挂着）  
- **症状:** 点免打扰后提示不马上收；仍悬停时可能留下空翼岛  
- **根因倾向:** ① 浮层上 SwiftUI `Button` 易点不中；② `hide()` 用 `allowsHoverExpand` 保展开时，瞬时通知页 / `current` 未清也会被当成可保展开  
- **防护:** 免打扰走 `onTapGesture`；`muteAlerts30m` 同步撤 RAM tip；`hide()` 仅在通知真正撤干净且仍有面板/实况时保展开；点击后再 `collapse(ramMute)`  
- **相关代码:** `RAMPressureNoticeCard`、`ResourceMonitorSession.muteAlerts30m`、`IslandNoticeWidget.hide`  
- **自动化建议:** 可选：mute 后 slots 无 ramPressure，且 hide 在 transient 残留时仍 collapse

### process-ended-tip-stale-dismiss — 进程结束 tip 不自动消失（功能已移除）

- **recurring:** false  
- **occurrences:** 1（2026-11-22）  
- **状态:** 2026-12-12 已随「项目释放 / 进程监视 tip」整功能下线；条目保留作历史，不再维护自动化。  

### mac-battery-tip-miss-on-ac — 本机插电看不到 tip

- **recurring:** false  
- **occurrences:** 1（2026-11-22：优化充电 AC attached / not charging；仅认 `isCharging` 边沿；会话未在启动拉起）  
- **症状:** 已开「本机电池」、笔记本已接电，岛上无充电 tip；日志无 `MacBattery` 投递  
- **根因倾向:** 把「正在充电」当「插入电源」；优化充电暂停时 `isCharging=false`；未订阅 IOPS 电源变化、启动未 `start` 会话  
- **防护:** 以 AC 接电边沿触发充电 tip；`IOPSNotification` + AppDelegate 启用时启动会话；设置页可试投样张  
- **自动化:** 不强制（occurrences=1）

### control-center-mac-battery-fog-eaten — 控制中心本机电量看不见

- **recurring:** false  
- **occurrences:** 1（2026-12-10：笔记本有内置电池、tip 可投递，控制中心底部「本机」钮像没了）  
- **症状:** 菜单栏控制中心看不到本机电量%；外设「暂无」时整行像空  
- **根因倾向:** 雾底遮罩用 `padding(bleed + maskInset)`，椭圆再缩进内容区，底部本机/外设钮与世界时钟落在羽化带被抹掉；测高/会话本身正常  
- **防护:** 控制中心**不展示本机电量**（仅外设）；本机电池走 tip。雾底 soft 椭圆（`shapePadding = bleed + inset`）；bleed 收紧后仍须保证内容列不被羽化抹掉。
- **相关代码:** `ControlCenterPanelWashBackground`、`ControlCenterChrome.panelFogShapePadding`、`ControlCenterRootView.batteryDevicesRow`
- **自动化:** occurrences=1 不强制；洗底断言已进 `ControlCenterPanelTests`（随 recurring 套件跑）

### control-center-fog-wider-than-tiles — 控制中心雾底远宽于磁贴 / 误成椭圆 / 多余底色

- **recurring:** false  
- **occurrences:** 1（2026-12-11：① 雾洗外延/椭圆/着色；② 最终改为去掉整板雾底）  
- **症状:** 朦胧底远宽于按钮 / 椭圆 / 灰黑罩；用户要无整板背景  
- **根因倾向:** 整板 `NSVisualEffectView` wash 本身就会铺一层底  
- **防护:** `panelFogDrawsWash=false`；不画 `ControlCenterPanelWashBackground`；只留磁贴玻璃；`bleed=0`；测试钉死  
- **相关代码:** `ControlCenterChrome.panelFogDrawsWash`、`ControlCenterRootView`  
- **自动化:** occurrences=1；令牌断言随 `ControlCenterPanelTests` 跑

### screen-record-tip-taller-than-music — 录屏 tip 高于音乐收起 / 超出刘海

- **recurring:** false  
- **occurrences:** 1（2026-12-11：录屏进行中岛底明显低于音乐收起、超出刘海下沿）  
- **症状:** A 档录屏（及同路径翼 tip）壳高大于 `compactPanelHeight`  
- **根因倾向:** `notchWingTip` 底距叠 `compactTipBottom`（4），Preference 把预备刘海高再抬一截  
- **防护:** `IslandChrome.insets(.notchWingTip).bottom = 0`；`contentBottomInset` 翼 tip 为 0；Preference 高度钳制；`ScreenCaptureTipIslandView.barHeight` = `compactPanelHeight`  
- **相关代码:** `IslandChrome`、`IslandContentView`、`ScreenCaptureTipIslandView`  
- **自动化:** occurrences=1；`test_islandChromeDoublePadding_surfaceInsetsLockHorizontalAndBottom` + `test_compactIsland_heightMatchesNotchBottomAlignment`

### screen-record-system-app-instead-of-region — 录屏误开系统 Screenshot.app

- **recurring:** false  
- **occurrences:** 1（2026-12-10：产品要求对齐自研截屏选区，旧实现仍 `openApplication(Screenshot.app)`）  
- **症状:** 点控制中心「录屏」弹出系统截屏工具，无法悬停吸窗/拖选范围后直接开录  
- **根因倾向:** `beginRecording` 只拉起系统 App，无自研选区与 SCStream  
- **防护:** 复用 `ScreenshotSelectionController`（`Options.screenRecord` 关 Tab）；`ScreenRegionRecorder` 区域录屏；成片直接进「下载」根目录；岛上呼吸红点+时长 / 结束 / Esc 停录  
- **相关代码:** `ScreenCaptureSession.beginRecording`、`ScreenRegionRecorder`  
- **自动化:** `test_screenRecord_selectionOptionsDisableTab`（occurrences=1，随截屏套件）

### airdrop-receive-miss — 隔空收视频/文件岛上无提示

- **recurring:** false  
- **occurrences:** 1（2026-11-27）  
- **症状:** 手机隔空投送后岛上无进行中/完成常驻  
- **根因倾向:** 落点由系统决定（常进「照片」）；与系统 tip 重复；监视 Downloads 覆盖不全  
- **处置:** **已撤回接收上岛**（2026-11-27）；仅保留货架隔空发送；见 PRODUCT §5.17 / §5.18  
- **自动化:** 不强制

### network-link-tip-miss — 切 Wi‑Fi / VPN 无 tip

- **recurring:** false  
- **occurrences:** 1（2026-11-23：默认关 + 仅 `NWPathMonitor`；Clash 系统代理不改 path；空闲 `utun` 误判）  
- **症状:** 切换 Wi‑Fi 或 Clash/VPN 后岛上无网络 tip；日志无 `NetworkLink`  
- **根因倾向:** tip 默认关且启动未拉会话；系统代理通断不走 path；`availableInterfaces` 含常驻 `utun`  
- **防护:** **默认关**；用户打开开关时 `WidgetPermissionGate` 申请定位；启用时 `start`；`SCDynamicStore` 订主接口+Proxies；VPN=主接口隧道 **或** 系统代理  
- **相关代码:** `NetworkLinkSession` / `NetworkLinkMonitor` / `WidgetPermissionGate.location`  
- **自动化:** `NetworkLinkTipPolicyTests`（occurrences=1，不强制每次跑）

### network-link-name-miss — Wi‑Fi / VPN 名称读不到

- **recurring:** false  
- **occurrences:** 2（2026-11-23：日志 `ssid=` 空；同日设置页「允许读取」按钮无弹窗）  
- **症状:** 真机 tip 左翼只有「Wi‑Fi」「VPN」，没有 SSID / 节点名；点授权钮无反应  
- **根因倾向:** Sonoma+ CoreWLAN `ssid` 需定位；仅 `requestWhenInUse` 在 macOS/LSUIElement 常不弹窗；缺 location entitlement；Clash 系统代理不暴露节点名  
- **防护:** location entitlement；`requestWhenInUse` + `requestLocation`；activate App；约 1.2s 仍 notDetermined 则开系统定位页；VPN 记名 + 代理客户端启发式  
- **相关代码:** `NetworkLinkLocationAccess` / `NetworkLinkMetrics` / `NetworkLinkTipWidgetConfigSection`  
- **自动化:** 不强制（occurrences=2 但难自动化系统弹窗，暂不标 recurring）

### system-focus-tip-miss — Focus 开/关无 tip 或无名无图标

- **recurring:** false  
- **occurrences:** 2（2026-11-23：落地时确认公开 API 仅布尔；DoNotDisturb DB 需完全磁盘访问。同日：自定义「你好模式」等 tip 无图标，日志 `symbol=emoji.face.grinning` / `rocket.fill`）  
- **症状:** 切换系统 Focus 后岛上无 tip，或只有笼统文案、无模式名/图标/结束时间；部分模式有名无图标  
- **根因倾向:** 未授完全磁盘访问读不了 `~/Library/DoNotDisturb/DB`；未启动会话；与专注计时混淆；`symbolImageName` 常为**私有** SF Symbol（`emoji.*`、部分内置如 `rocket.fill`），公开 `Image(systemName:)` 空白  
- **防护:** **默认关**；打开开关 / 引导批量开时申请完全磁盘访问；启用时 `start`；未授权不投 tip；与 `FocusTimerSession` 隔离；图标经 `SystemFocusSymbol` 公开→私有 CoreGlyphs→回退  
- **相关代码:** `SystemFocusSession` / `SystemFocusStoreReader` / `SystemFocusSymbol` / `WidgetPermissionGate.fullDiskAccess`  
- **自动化:** `test_systemFocusTip_detailAndOffSymbol`（含私有符号解析；occurrences=2 但未标 recurring——私有 API 依赖系统 glyph 包）

### dock-apps-launcher-blocked — Dock「App」启动台点不开

- **recurring:** false  
- **occurrences:** 1（2026-11-24）  
- **症状:** Dock 上 tooltip「App」的启动台（`Apps.app` / 旧 Launchpad）点击无反应或闪一下被盖住  
- **根因倾向:** Ridge 岛窗 level 高于系统启动台遮罩；`FullscreenMonitor` 虽能侦到 `systemOverlay`，但 `applyFullscreen` 误用 `hideInFullscreen` 开关（默认关）→ 岛不让路  
- **防护:** `IslandFullscreenHidePolicy`：`systemOverlay` **一律**隐藏并 `orderOut`；普通绿钮全屏仍跟设置；启动台 activate 立即重算；窗主 PID 须落在 Apps/Siri/Launchpad bundle  
- **相关代码:** `FullscreenMonitor` / `IslandFullscreenHidePolicy` / `IslandController.applyFullscreen`  
- **自动化:** 不强制（occurrences=1）；`test_islandFullscreenHide_systemOverlayAlwaysHides`

### multi-display-fullscreen-hides-all — 一屏全屏两屏岛全没

- **recurring:** false  
- **occurrences:** 1（2026-12-01：外接 iPhone 镜像 + 笔记本 Cursor；指针移到外接后两屏岛都没）  
- **症状:** 鼠标焦点到外接屏后，外接与内置灵动岛一起消失；外接岛无法使用  
- **根因倾向:** `detectFrontmostFullscreen` 只比窗宽高与各屏尺寸，大窗误匹配多屏；`isHiddenForFullscreen` 全局 `orderOut` 所有浮层；悬停命中按主屏优先  
- **防护:** 按 `CGDisplayBounds` 相交判定每屏是否被盖满；`hidesForFullscreen` 按浮层独立；系统遮罩仍全局藏；命中优先指针所在屏  
- **相关代码:** `FullscreenMonitor` / `IslandFullscreenHidePolicy.windowCoversDisplay` / `IslandOverlaySession.hidesForFullscreen`  
- **自动化:** `test_islandFullscreenHide_perDisplayOnlyCoveredScreen`（occurrences=1 不强制 recurring）

### hide-fullscreen-misses-menubar-gap — 全屏时禁用灵动岛对影视全屏无效

- **recurring:** false  
- **occurrences:** 1（2026-12-12：设置已开；夸克网盘播放器等沉浸全屏 1470×923@Y33，屏 1470×956；短暂判中又立刻恢复）  
- **症状:** 「全屏时禁用灵动岛」打开后，绿钮/影视全屏时岛仍在；日志里 `fullscreen` 闪 true 再 false  
- **根因倾向:** `windowCoversDisplay` 仅 `sizeSlop=4`，菜单栏下沉浸窗高度差约 33pt 判不成盖屏  
- **防护:** `menuBarCoverAllowance=48` + 贴顶判定；原生整屏仍走原 slop；单测钉沉浸窗 vs 可见区最大化  
- **相关代码:** `IslandFullscreenHidePolicy.windowCoversDisplay` / `FullscreenMonitor`  
- **自动化:** `test_islandFullscreenHide_perDisplayOnlyCoveredScreen` 内沉浸全屏断言（occurrences=1 不强制 recurring）

### long-capture-stops-early — 长截屏只滚一小段就停

- **recurring:** false  
- **occurrences:** 1（2026-12-12：长截屏自动滚动几百 px 就收尾，远未到底）  
- **症状:** 选区确定后自动向下滚一小段就停，拼接图只有一两屏；短页面正常  
- **根因倾向:** ① 每步仅 `-4` 行滚轮（约一百多 px），36 帧封顶；② 高度上限用「帧高 − 固定 40px」估算，实际重合远大于 40，估算高度虚高，约 9 帧就撞 16000px 上限提前 break；③ 到底判定只看底部 48px，阈值 0.992 易把固定底栏/空白误判为到底  
- **防护:** `scrollStepRatio=0.55` 像素滚轮大步长 + `maxFrames=60`；高度按每帧真实重合累加；到底须连续 `noProgressLimit=2` 次「无新内容且整帧轮廓差 < `stationaryFrameDiff`」；重合搜索改逐行 4 带轮廓全范围粗搜 + 密采样细搜，放开旧 180px 窗口  
- **相关代码:** `ScreenshotScrollStitcher.captureScrollingRegion` / `analyzeOverlap` / `rowProfile`  
- **自动化:** `test_longCapture_scrollToBottomPolicy` / `test_longCapture_overlapFindsLargeOverlap`（occurrences=1 不强制 recurring）

### long-capture-overlay-and-stop — 长截屏滚动期观感与停止键

- **recurring:** false  
- **occurrences:** 1（2026-12-12：滚动中无遮罩、速度太快、只能 Esc 停）  
- **约束:** 滚动拼接全程保留选区遮罩（外部 0.42 黑、洞口外扩 2pt 并带白描边，压暗与描边都落在截取矩形之外）；遮罩窗 `sharingType = .none` 且 `ignoresMouseEvents`，级别低于灵动岛（statusWindow），保证岛可读可点；**回车**停止（Esc 保留），岛上键帽显示 `⏎`；一步滚动拆 10 段、段间隔 20ms，落定 500ms  
- **相关代码:** `ScreenshotDimOverlayController` / `ScreenCaptureSession.handleSessionKey` / `ScreenshotScrollStitcher.scrollDown`  
- **自动化:** `test_longCapture_scrollToBottomPolicy`（settle ≥ 250ms）、`test_screenshotModeLockedAfterCaptureStarts`

### long-capture-seam-line — 长截屏每条接缝留一条横线

- **recurring:** false  
- **occurrences:** 1（2026-12-12：拼接图每隔约 566px 出现一条淡灰横线，背景由 255 跳到 247 再渐回白）  
- **症状:** 内容本身连续无重复，但每处接缝顶部有一段约 100px 的浅灰渐变带，观感像一条横线  
- **根因倾向:** 选区顶部有贴在视口上的固定带（工具栏 / 粘性头 + 其投影）。它每帧都在同一屏位出现，重合搜索会把「空白固定带」当内容重合，裁切量（464）小于固定带末端（564），把投影尾巴留在新帧顶部  
- **防护:** `analyzeOverlap` 额外汇总 `fixedTopBand`（两帧同屏位逐行一致、容差 `fixedBandRowTolerance=1.5`、上限 `maxFixedTopBandPx=480`）；`trimRows(overlap:fixedTopBand:frameHeight:)` 取两者更大者（固定带 +2），保证投影整段裁掉且始终留 `minNewContentPx`  
- **相关代码:** `ScreenshotScrollStitcher.trimRows` / `analyzeOverlap` / `captureScrollingRegion`  
- **自动化:** `test_longCapture_fixedTopBandIgnoredAsContent`

### media-standby-preview-collapse — 媒体待命预览缩成小黑团

- **recurring:** false  
- **occurrences:** 1（2026-12-04：测试台 / 设置「待命」只剩封面+律动挤在窄黑团，灰舞台大片留白）  
- **症状:** 待命样张远窄于真岛刘海档；下圆角相对宽高过大，看起来像小胶囊团  
- **根因倾向:** 测试台 `panelCell` 默认 hugs，内容固有宽≈封面+律动；设置页 `maxIslandWidth = mediaCompactWidth`（88）+ hugs  
- **防护:** 测试台待命走 `tipCell` + `meetingMatchedCompactChrome`；设置待命定宽 `mediaCompactPanelWidth(110)` 且 `hugsContent: false`  
- **相关代码:** `IslandStyleGallerySection.liveMediaRows`、`MediaSettingsPane.stageOption`  
- **自动化:** 不强制（occurrences=1）

### download-peninsula-progress-too-tall — 下载半岛进度不像边缘线 / 未铺满翼宽

- **recurring:** true  
- **occurrences:** 2（2026-12-06：① 半岛进度仍显成悬浮条偏高；② 进度未铺满整翼、跟上行 padding 内缩）  
- **症状:** 下载+计时等半岛进行中，底边进度像粗条浮在翼内；或左右缩进、不像整条半岛边缘  
- **根因倾向:** ① 曾用与全岛同款胶囊高 / GeoReader 撑高；底轨灰底像「条」。② 进度 `overlay` 叠在带 `islandBareFlushWingContent` / 水平 padding 的上行上 → 宽被吃掉  
- **防护:** `DownloadPeninsulaEdgeProgress`：约 **1.5pt**；**底轨铺满整翼宽** + 白填充按进度；叠在翼壳 `overlay(alignment: .bottom)`；双槽内容占满 `wingWidth`（禁再裁 `wing-1` 导致底缘短一截）；再 `clipShape`  
- **相关代码:** `DownloadCompactStandbyView.peninsulaBody` / `DownloadPeninsulaEdgeProgress` / `IslandDualNotchWingRow`  
- **自动化:** `test_downloadPeninsulaProgress_edgeLineHeightIsHairline`

### download-full-island-progress-under-notch — 下载全岛进度条穿刘海被盖住

- **recurring:** false  
- **occurrences:** 1（2026-12-06：进行中全岛进度条横穿摄像头中空，内容顶对齐底下留空）  
- **症状:** 浏览器下载仅全岛时，中段白色进度条被硬件刘海挡住；整行偏上、壳下半空黑  
- **根因倾向:** 全岛 HStack 把进度槽铺满左簇与百分比之间（含刘海中空）；内容框短于壳高且壳 `alignment: .top`  
- **防护:** 有刘海时左翼 \| `wingTipCenterClearWidth` \| 右翼进度+百分比（左右均分剩余宽、贴刘海 1pt；禁条穿中空）；壳宽 `max(刘海×scale, 380)`；高等于 `compactPanelHeight` 垂直居中  
- **相关代码:** `DownloadCompactStandbyView.fullIslandDownloadingRow` / `IslandContentView.downloadCompactBody`  
- **自动化:** 不强制（occurrences=1）

### download-complete-preview-collapse — 测试台下载「整岛」样张塌成竖条

- **recurring:** false  
- **occurrences:** 1（2026-12-04：岛测试台「下载中/完成 · 整岛」只剩图标竖胶囊）  
- **症状:** 上岛状态里整岛样张呈窄竖黑条，看不到文件名 / 估速 /「打开」；半岛半翼样张仍正常  
- **根因倾向:** `fullStandbyBody` 用 `GeometryReader`，在 tipCell `hugsContent` + `fixedSize` 下理想宽≈0（与媒体收起同坑）  
- **防护:** **禁止**全岛 `GeometryReader`；改 HStack + `minWidth = library`；`previewSample` 走 `meetingMatchedCompactChrome`  
- **相关代码:** `DownloadCompactStandbyView.fullStandbyBody` / `previewSample`、`IslandTestLabGallerySamples.tipDownloadCompleteRows`  
- **自动化:** 不强制（occurrences=1）

### download-complete-phase-stuck — 下载完成后仍停在「下载中」

- **recurring:** false  
- **occurrences:** 1（2026-11-24）  
- **症状:** 浏览器文件已落盘，岛面仍显示进行中（估速/下载图标），不切「下载完成」  
- **根因倾向:** 临时件 rename 瞬间成品尚未可见就放弃；Chrome `Unconfirmed *.crdownload` 无成品路径提示；失败后 `pending` 仍为 `.downloading`  
- **防护:** 成品解析重试；Unconfirmed/无名靠短窗最新非临时文件；孤儿进行中约 1.2s 兜底切完成或撤；完成路径 warn 落盘  
- **相关代码:** `DownloadCompleteSession.resolveFinalURL` / `scheduleStabilityCheck` / `reconcileOrphanDownloading`  
- **自动化:** 不强制（occurrences=1）；`test_downloadComplete_resolveFinalAfterTempRename`

### widget-library-card-hit-area — 库卡只有内容可点、留白点不中

- **recurring:** false  
- **occurrences:** 1（2026-11-24）  
- **症状:** 小组件库卡片灰舞台外留白 / 卡边点按无反应，须点到预览或标题才进配置  
- **根因倾向:** 舞台、标题、箭头拆成多个小 `Button`，卡根无整卡 `contentShape`  
- **防护:** 整卡一个 `Button` + 圆角 `contentShape`；开关叠在 Button 外，避免连带进详情  
- **相关代码:** `WidgetLibraryCard`（`WidgetsSettingsPane`）  
- **自动化:** 不强制（occurrences=1）

### download-complete-open-wrong-file — 完成后「打开」不是刚下的文件

- **recurring:** false
- **occurrences:** 7（2026-11-24：错文件；进度环；打开失灵；dmg+悬停；整卡 onTap+本地 ⌘O；右翼空 onTap；**同日番茄终局/展开页盖住下载常驻 →「打开」不在树上、整段 `hoverPaused=false` 点穿**）
- **症状:** 点完成岛打开旧同名；SwiftUI 点「打开」无响应；完成态秒收点不到；进度环上下被裁；速度文案变长短导致翼宽抖；点打开出怪异带「取消/打开」的窗；伸手点外部钮岛自己展开；**「打开」钮点不中；焦点在他 App 时快捷键打开系统「打开」面板**
- **根因倾向:** preferred 旧同名；中文未确认；nonactivatingPanel 上 SwiftUI 首击失灵；右翼 `.clipped` 吃描边；速度列 hug 内容；`selectFile` 对 dmg 易误开镜像面板；下载待命未禁悬停展开；整卡/右翼/半岛 `onTapGesture` 盖住 AppKit；本地 ⌘O；**`isExpanded` 时 IslandBody 只画 WidgetHost，下载「打开」未进树；番茄终局 sticky 反复抢展开；点击全程穿透（无 mouseDown）**
- **防护:** 访达 `activateFileViewerSelecting`；完成态右翼禁 SwiftUI tap；全局瞬态热键；**下载常驻抢占：`ensureDownloadCompactClickable` 收起展开页 + 对齐 380 可点区；禁番茄终局 sticky / 悬停展开盖住下载；IslandBody 优先画下载常驻**
- **相关代码:** `DownloadCompactStandbyView` / `DownloadCompleteSession` / `IslandController.ensureDownloadCompactClickable` / `IslandExpandedPanelPolicy.shouldBlockFocusCompletedSticky`
- **自动化:** 不强制；`test_downloadComplete_resolveFinalAfterTempRename` / `test_downloadComplete_openSuppressesHoverExpand`

### media-capsule-expanded-clipped — 媒体展开裁切底栏 / 角钮缺失 / 开路由晃动

- **recurring:** true  
- **occurrences:** 5（2026-12-01：① 裁切底栏；② report 无 chrome 高压矮；③ 收起列表后空白区不收回 / 未点开底空黑；④ 点右侧路由 slide+面板抢帧底栏晃；2026-12-02：⑤ 歌名顶距退回 notchHeight+6 + 虚高内容下限再造底空黑）  
- **症状:** 底栏裁切/角钮缺失；点开列表后再点收起，增高区域不缩回；未点开时底边距像被撑大；点路由/列表岛身晃一下；歌名离刘海一大截  
- **根因倾向:** ①② 面板 floor / 无 chrome Preference；③ 展开态拒大缩高，收起 sheet 未 `forcePanelSize` 回下限；④ `.move(edge: .bottom)` + Preference 晚抬高与按压白底闪叠加；⑤ `contentTopInset` 未走 `topInset`；内容下限写成偏高字面量  
- **防护:** 禁内容卡 report；Preference 下限；开 `expandMediaExpandedSheetPanel` 预抬、收 `collapseMediaExpandedSheetPanel`；淡入+纵向渐隐；`usesTightTopInset`；`minContentHeight` 转发 `idealContentHeight`（钉 136）；`bottomInset` 2；进度↔钮 0；禁动 `IslandChrome.contentBottom`；`test_uiStyleLock_mediaExpandedPanel`  
- **相关代码:** `MediaExpandedContentSize`、`MediaIslandCardView`、`IslandContentView.contentTopInset`、`IslandController.expand/collapseMediaExpandedSheetPanel`  
- **自动化:** `test_uiStyleLock_mediaExpandedPanel`

### launch-quiet-tip-flood — 冷启动刷一串环境 tip

- **recurring:** true  
- **occurrences:** 2（2026-12-01：① 刚打开外设/低电连弹；② 静默 12s 后蓝牙晚到仍弹接入）  
- **症状:** 启动瞬间或启动后十余秒大量瞬时通知排队，用户未操作也刷屏  
- **根因倾向:** ① 首轮扫描把「已存在」当新事件；② 空列表过早 `connectSeeded`，晚到 Continuity/BT 被当成 newcomers；仅靠 `present` 静默挡不住静默窗之后的接入  
- **防护:** `IslandNoticeLaunchQuiet`（约 12s present 门闩）+ 外设接入 **30s 宽限**内反复 `formUnion` 已知、不定稿播种；低电/满电宽限内只武装；`shouldAbsorbPeripheralConnect`；`test_islandNoticeBehavior_launchQuiet*`  
- **相关代码:** `IslandNoticeCenter`、`AppDelegate.beginLaunchQuietPeriod`、`BatterySession.evaluateConnectAlerts`  
- **自动化:** `test_islandNoticeBehavior_launchQuietSuppressesEnvironmentalTips`

### launch-shell-morph-slide — 冷启动岛从左滑到中间

- **recurring:** false  
- **occurrences:** 1（2026-12-02）  
- **症状:** App 刚打开时灵动岛先窄刘海再横向生长成播放岛，像从左边滑到中间  
- **根因倾向:** 启动先 `panelW≈刘海`，约 1s 后 Now Playing 到位；`morphSpring` 绑 `panelSize` / `shellMorphSignature` 把窄→宽插值成横向滑入  
- **防护:** `IslandLaunchShellMorphGate` 冷启动约 1.5s 禁壳 morph（进程级，防 `refreshRoot` 重置）；展开弹簧仍可用；`test_uiStyleLock_islandMotion` 钉抑制时长  
- **相关代码:** `IslandMotion`、`IslandLaunchShellMorphGate`、`IslandContentView.shellMorphAnimation`  
- **自动化:** 不强制（occurrences=1）；令牌钉在 `test_uiStyleLock_islandMotion`

### clipboard-bottom-sheet-search-dead — 剪贴板屏底搜索无法输入

- **recurring:** true  
- **occurrences:** 9（2026-12-11×9：…；makeKey/demote；**`popUpMenu` 窗级挡击键/IME；误查 field.inputContext（应以 field editor 为准）**）  
- **症状:** 搜索点不进 / 打不出字 / 无 I 型光标；中文组不出；上屏后再按键失焦；列表滚不动  
- **根因倾向:** 无边框不能 key；accessory；回写掐组字；清钮/id；becomesKeyOnlyIfNeeded；同帧 makeKey；replace demote；**默认 `popUpMenu` 过高导致键盘/输入法进不了搜索**  
- **防护:** 日常入口已改**倒计时同款二级面板**（`presentSecondaryPanel` + `ControlCenterGlassPanel` + `makeKeyOnly`）；搜索仍走 **NSTextField** prepare；组字禁回写；清钮常占位；**`ShelfClipboardSearchContainer` 铺满行高整块可点**（禁 `maxHeight:20` 中线热区）。屏底路径保留兼容调试，仍钉 `canBecomeKey` / `becomesKeyOnlyIfNeeded=false`  
- **相关代码:** `ControlCenterShelfPanelView`、`ShelfClipboardSearchContainer`、`ShelfClipboardSearchTextField`、`ControlCenterPanelController.presentSecondaryPanel`、`ControlCenterBottomSheetPanel`  
- **自动化:** `test_controlCenter_bottomSheetClearsDock`；`test_controlCenter_deckTiles_openSecondaryPanelNotBottomSheet`

### bottom-sheet-content-click-through — 屏底弹层内容区点穿下层

- **recurring:** false  
- **occurrences:** 1（2026-12-11）  
- **症状:** 点在弹层白罩 / 内容空隙上仍点到被盖住的浏览器等窗口  
- **根因倾向:** 白罩 `allowsHitTesting(false)` + 透明窗空白区 `hitTest` 落到 nil  
- **防护:** 白罩可命中；`ControlCenterBottomSheetPassthroughView` 内容区 `hitTest` 回退到 self 吞点击；**仅坞带**返回 nil  
- **相关代码:** `ControlCenterBottomSheetPassthroughView`、`ControlCenterBottomSheetRoot`  
- **自动化:** `test_controlCenter_bottomSheetClearsDock` 内钉坞带点穿 / 内容区吞点击

### clipboard-bounce-clip-and-ephemeral — 条目回弹被裁 / 搜索失灵 / 重启丢历史

- **recurring:** false  
- **occurrences:** 1（2026-12-11）  
- **症状:** 点条目回弹被左边硬裁；搜索仍无法输入；退出 App 再开历史清空  
- **根因倾向:** 滚动视口 `.clipped()` 贴边；屏底 `nonactivatingPanel` 丢焦；`ClipboardHistoryStore` 仅内存  
- **防护:** 列表左右 `bottomSheetClipboardBounceInset`；弹层 `becomesKeyOnlyIfNeeded` + SwiftUI `TextField`；落盘 `Application Support/Ridge/ClipboardHistory`  
- **相关代码:** `ShelfClipboardDeckView`、`ControlCenterPanelController.presentBottomSheet`、`ClipboardHistoryStore`  
- **自动化:** 令牌钉在 `test_controlCenter_bottomSheetClearsDock`；落盘不强制单测（occurrences=1）

### bottom-sheet-instant-dismiss-on-open — 点磁贴召唤屏底弹层秒关

- **recurring:** true  
- **occurrences:** 3（2026-12-11：① 滑入未完即装点外；② 可 key + `.transient` 失焦秒收；③ 松手武装闭包对 panel 参数 `[weak panel]` → `EXC_BAD_ACCESS` 整 App 崩）  
- **症状:** 控制中心点剪贴板等磁贴后弹层召唤不出来 / 闪一下就没；或一点就闪退  
- **根因倾向:** ① 滑入未完窗框在屏底外却已装点外监视；② 为搜索去掉 nonactivating 后仍用 `.transient`，`makeKey` 后岛/其它窗夺焦 → 系统自动收起；③ `armSheetClickOutsideWhenIdle` 嵌套闭包 weak 捕获 `NSPanel` 参数非法 retain  
- **防护:** 禁 `.transient` + `hidesOnDeactivate=false`（`bottomSheetCollectionBehavior`）；滑入落定且**鼠标松开**后再装点外；武装逻辑只读 `self.sheetPanel`，**禁止**对 panel 参数做 weak 嵌套闭包；打开/落定/关闭打 warn 日志  
- **相关代码:** `ControlCenterPanelController.presentBottomSheet`、`ControlCenterChrome.bottomSheetCollectionBehavior`  
- **自动化:** `test_controlCenter_bottomSheetClearsDock` 钉死 collectionBehavior 不含 transient

### hover-poll-retention-log-spam — 空闲时悬停轮询每秒刷 warn

- **recurring:** false  
- **occurrences:** 1（2026-12-15 实机读日志发现：岛空闲时每 0.5–1s 刷一条 `Island`「保展开改用稳定面板尺寸」，一天约 8.8 万行）  
- **症状:** 岛未展开时日志仍持续刷 warn（`deltaH=128 deltaW=148 panelH=32 panelW=171 stableH=160 stableW=320`），真实 warn / error 被淹没，读日志排查失效  
- **根因倾向:** `startHoverPolling` 每 tick 用 `pointerIslandHit(expanded: true, …)` 探测「若展开」的保展开区，`retentionSize`（稳定展开尺寸）与当前面板不等即记 warn，与岛是否真的展开无关  
- **防护:** 该 warn 只在 `anyOverlayExpanded` 为真时记录；岛未展开时的尺寸差属正常，不记日志  
- **自动化:** 无（纯日志降噪；occurrences=1 不强制写测）  
- **日志锚点:** `Island`「保展开改用稳定面板尺寸」

### network-tip-unequal-wings — 网络 / VPN tip 左右翼不等宽

- **recurring:** false  
- **occurrences:** 1（2026-12-15 实机量测：Wi‑Fi 已连 tip 左翼 73pt、右翼 57.5pt）  
- **症状:** 延迟文案短（如「18ms」）时，左翼明显比右翼宽，岛不对称；名称在左翼里不滚动  
- **根因倾向:** 最小宽兜底 `leftClusterMinWidth` 只加在左簇上，右簇仍贴内容宽，右簇窄于最小宽时两翼不等  
- **防护:** 左右簇共用 `sharedClusterWidth = max(右簇实测宽, 簇最小宽)`，右簇内容在簇内居中；最小宽两侧同抬，不得只抬一侧（`PRODUCT.md` §5.14 已写口径）  
- **自动化:** 无（occurrences=1 不强制写测）；实机量测左右翼像素宽  
- **日志锚点:** `NetworkLink`「网络 tip 左右簇按右簇实测宽等宽」（rightW / leftW / titleBudget）

### site-demo-icon-direction — 宣传站岛演示上一首 / 下一首图标方向反了

- **recurring:** false  
- **occurrences:** 1（2026-12-15 宣传站改造时发现）  
- **症状:** `marketing/` 岛演示的播放控制里，上一首 / 下一首图标指向相反  
- **根因倾向:** 用 `rotate(180deg)` 之类直接翻转图标，方向与语义相反  
- **防护:** 改用语义明确的图标；改完用无头 Chrome 截图核对方向  
- **自动化:** 无（宣传站无单测；靠截图核对）

### site-install-drag-hit — 宣传站安装引导页拖拽命中判定失败

- **recurring:** false  
- **occurrences:** 1（2026-12-15 宣传站改造时发现）  
- **症状:** 安装引导页把 App 图标拖到「应用程序」上不触发放入  
- **根因倾向:** 命中判定取的是拖拽起点元素而非指针落点（`elementFromPoint` / `pointer-events` 取错节点）  
- **防护:** 以指针落点 + 目标区 `getBoundingClientRect` 判定；鼠标拖入与键盘 Enter / Space 走同一路径；无头 Chrome 发真实指针事件回归  
- **自动化:** 无（宣传站无单测；靠真实事件回归）

---

## 变更日志

| 日期 | 变更 |
|---|---|
| 2026-12-15 | 录入 `hover-poll-retention-log-spam`：空闲时悬停轮询每秒刷 warn（一天约 8.8 万行）；warn 只在 `anyOverlayExpanded` 时记录。录入 `network-tip-unequal-wings`：最小宽兜底只加在左簇导致两翼不等，改为左右簇共用宽、右簇内容居中。录入 `site-demo-icon-direction`、`site-install-drag-hit`（宣传站两处既有 bug） |
| 2026-12-14 | 收缩态提示被画成展开态玻璃（occurrences 2，recurring）：根因是 `mediaExpandedLiquidGlassActive` 只看 `contentShowsExpanded`，任何展开（含程序弹出的 tip）都画玻璃。现展开态判据改为「指针驱动的展开 ∧ 面板高度明显高于刘海高」：`IslandOverlaySession.expandedByPointer` 由 `IslandController.syncPointerDrivenExpansion` 按指针命中结算，程序展开 / 指针离开常驻展开一律回落实心黑；`shouldHoldKeyForMediaGlass` 与钉 key 同步收紧。catalog `island-expanded-form-glass-leak` |
| 2026-12-14 | 截屏时设置窗抢前台 / 自己关掉 / 点击不截屏（occurrences 3，recurring）：根因是选区层普通 `NSPanel` 必须 `NSApp.activate` 才能收事件，activate 把 Ridge 提为 frontmost、regular 级设置窗随之被系统顶到别的 App 之上；叠加撤层前 `orderOut` 让设置页永久消失、`makeKey` 早于 `activate` 让选区层拿不到 key 点击无响应。现选区层改 `nonactivatingPanel` + 禁 `NSApp.activate` + `acceptsFirstMouse`，设置窗全程不动（不 orderOut / 不 orderBack），resume 只归还前台。catalog `screenshot-settings-window-steals-front` |
| 2026-12-12 | 库卡黑岛只收宽不收高：显示宽 `libraryPreviewWidth = 203`（290 收 30%）、高仍 34；`meetingMatchedCompactChrome` 注入 `islandLibraryRowWidth`（183 = 翼 90×2 + 中空 3），翼行只重算中空、字号与高不变（绕开 `wingTipCenterClearWidth` 的非胶囊 110 下限）；`test_libraryIslandStageStretch_tipLibraryChromeMatchesMeeting` 钉住 203/183/3/34 与缩放下限 1 |
| 2026-12-13 | 长截屏回车会丢图：旧版 `handleSessionKey` 的 keyCode 36 走 `cancelScreenshot`，`isBusy` 变 false → 拼接器 `throw .cancelled` → 图弃。现改为 `requestLongCaptureStop`（只置 `longCaptureStopRequested`），拼接器新增 `isCancelled` 闭包区分「Esc 丢弃」与「回车/点岛结束」：`shouldContinue=false` 时 `break` 并拼接已拍帧。岛上进度 tip 文案改「⏎ 结束」，点该钮同走 stop |
| 2026-12-13 | 截屏 / 录屏时岛上引导 tip 被自己的全屏遮罩压住看不见：`IslandController.setOCRCaptureWindowElevation` 泛化（截图 / 录屏 / 框选都抬到 screenSaver+1，取色不抬），且跳过抬层的条件从 `isSettingsPresented` 改为设置窗**可见**——采集期间设置窗已 orderOut，不能因此挡住 tip |
| 2026-12-13 | 设置窗打开时按截屏 / 框选 / 录屏 / 取色：选区层 `NSApp.activate(ignoringOtherApps:)` 把设置窗一起带到最前（还会被截进图）。现 `MenuBarController.suspendSettingsForOverlay()` 开始前 `orderOut`、`resumeSettingsAfterOverlay()` 收尾时按「采集前本 App 是否前台」二选一：曾前台 → 原样恢复；否则 `orderBack` 留在后台 + `NSApp.deactivate()` 后 50ms 再点名激活原 App（两步都要：只 deactivate 偶尔激活回自己，只 activate 在 helper 类前台常调不动）。前台判定用 `NSWorkspace.frontmostApplication` 而非 `NSApp.isActive`（后者实测会滞后）。`isPointerOverPresentedSettings` 增加 `isVisible` 判断，避免岛对看不见的窗口区域点击穿透 |
| 2026-12-12 | 库卡岛内左右留白统一 10pt：`meetingMatchedCompactChrome` 用 `libraryInset`；预览翼宽统一 90（会议/久坐/截屏/录屏）并改 `.leading/.trailing`；下载卡/专注待命预览传 0；截屏双 pill compact 内边距收紧；catalog `library-preview-content-inset` |
| 2026-12-12 | 库卡预览文案不再截断：下载卡预览固定中空 110（不吃环境 160）+ `download_complete.label.download` 中文；外设样张名改「AirPods」；catalog `library-preview-copy-truncated` |
| 2026-12-12 | 全屏隐藏岛放宽菜单栏带：`menuBarCoverAllowance=48`，修影视全屏漏判 |
| 2026-12-12 | 长截屏改滚到底：半屏步长 + 真实重合计高 + 连续两次无新内容才停；重合搜索放开 180px 上限 |
| 2026-12-12 | 录屏中 tip 翼宽 112→78；完成后不再上岛提示，撤引导直接收岛 |
| 2026-12-12 | 剪贴板 `looksLikeCode` 去掉「长且无空格」规则，修中文误标代码图标 |
| 2026-12-12 | 剪贴板搜索整行可点：`ShelfClipboardSearchContainer` 铺满行高，禁中线窄热区 |
| 2026-12-12 | 二级面板：测高禁 `maxHeight:.infinity`；展示用 `TopPinnedHost` + `lockedFrame`，修上移看不见搜索 / 筛矮顶距暴增 |
| 2026-12-12 | 控制中心玻璃面板 `sizingOptions=[]`，修剪贴板搜索筛矮后顶距暴增 |
| 2026-12-12 | 控制中心玻璃 `.interactive(false)` + 禁 transient；搜索结束恢复原窗级，修二级面板指针移出跳色 |
| 2026-12-12 | 剪贴板/股票/音量改倒计时同款二级面板；单列；音量去设备；剪贴板仅搜索；`opensBottomSheet` 恒 false |
| 2026-12-11 | 剪贴板搜索编辑期降 statusBar；NSTextField 对齐岛上；catalog →9 |
| 2026-12-11 | 剪贴板搜索 makeKeyAndOrderFront + 异步重试；replace 不 demote；catalog →8 |
| 2026-12-11 | 剪贴板搜索改 NSTextView + becomesKeyOnlyIfNeeded=false；catalog →7 |
| 2026-12-11 | 剪贴板搜索中文上屏失焦：清钮常占位 + ScrollView id 不含 query；catalog →6 |
| 2026-12-11 | 剪贴板搜索中文 IME：prepare 升 regular + 组字禁回写；`clipboard-bottom-sheet-search-dead` →5 |
| 2026-12-11 | 屏底 `ControlCenterBottomSheetPanel.canBecomeKey` + 搜索 I 型光标；`clipboard-bottom-sheet-search-dead` →4 |
| 2026-12-11 | 屏底松手武装改读 `sheetPanel`，修 weak panel 闭包闪退；catalog occurrences→3 |
| 2026-12-11 | 屏底弹层禁 `.transient` + 松手后再装点外；`bottom-sheet-instant-dismiss-on-open` → recurring |
| 2026-12-11 | 屏底弹层滑入后再装点外关闭，修秒关；catalog `bottom-sheet-instant-dismiss-on-open` |
| 2026-12-11 | 剪贴板回弹裁切 / 搜索 / 持久化；catalog `clipboard-bounce-clip-and-ephemeral` |
| 2026-12-11 | 屏底弹层内容区吞点击（仅坞带点穿）；catalog `bottom-sheet-content-click-through` |
| 2026-12-11 | 剪贴板屏底搜索无法输入：`becomesKeyOnlyIfNeeded` + 玻璃不抢击；catalog `clipboard-bottom-sheet-search-dead` |
| 2026-12-06 | 下载半岛进度铺满整翼 + 1.5pt 边缘线；recurring `download-peninsula-progress-too-tall` |
| 2026-12-06 | 下载全岛进度条避开刘海中空并垂直居中；catalog `download-full-island-progress-under-notch` |
| 2026-12-06 | 测试台会议样张抗日历 tick 清除；空快照撤 tip 槽防假刘海；恢复测试台工具钮 |
| 2026-12-06 | 测试台会议样张抗日历 tick 清除；空快照撤 tip 槽防假刘海；恢复测试台工具钮 |
| 2026-12-06 | 收起后宽轴弹簧收尾禁 snap/morph，去掉收缩态先跳一下；水平扩缩保留 |
| 2026-12-04 | 切换动画强制锁定 `LockedInvariants.ShellMotion` v9；`test_lockedInvariants_shellMotionLockedTokens` |
| 2026-12-04 | 竖向零跳动：高轴夹紧 + 禁内容/胶囊竖向 scale；仅水平宽轴抖；`test_uiStyleLock_islandMotion` |
| 2026-12-04 | 收起后宽轴抖动再放缓：k 160→100、c 14→11；`test_uiStyleLock_islandMotion` |
| 2026-12-04 | 媒体待命预览：测试台 tipCell+meetingMatchedCompactChrome；设置定宽刘海档，禁 88 hugs 小黑团 |
| 2026-12-04 | 下载整岛预览：去掉 GeometryReader + meetingMatchedCompactChrome；catalog `download-complete-preview-collapse` |
| 2026-12-04 | LayoutMatrix v8：「已复制」半岛右翼（最低）；其它 D 满岛覆盖；`island-notice-layout-matrix` |
| 2026-12-04 | 岛测试台：样张与调试操作同卡（取消页底独立图鉴） |
| 2026-12-04 | 音乐展开：熏黑曲线锁回上 1/3→底 0.8；折射≠发白 |
| 2026-12-04 | 音乐展开玻璃：熏黑改叠玻璃之上，避免只剩底边折射 |
| 2026-12-04 | 音乐展开 smoked glass：纯黑段 2/3→1/3，自 1/3 过渡到底 0.8；`test_uiStyleLock_mediaExpandedPanel` |
| 2026-12-04 | 音乐展开 26+ smoked clear glass（上 1/3 纯黑→底 0.8）；15.2 实心黑；`test_uiStyleLock_mediaExpandedPanel` |
| 2026-12-04 | LayoutMatrix v7：D tip 满岛覆盖常驻；半岛仅会议/下载/计时/音乐；`island-notice-layout-matrix` +1 |
| 2026-12-04 | 双翼黑底高禁 max(shellH)：壳 33→dual 32 时翼不再探出刘海 |
| 2026-12-04 | 半岛收起高减 0.5pt，回刘海齐平（`compactPeninsulaHeightExtra`=0） |
| 2026-12-04 | capsule-idle +1：有刘海空闲也藏空黑岛；Locked Capsule v6 |
| 2026-12-04 | 半岛曾试 +0.5pt，已撤回 |
| 2026-12-04 | shelf-copied +1：双翼黑底按 dual body 铺开，禁绑滞后 shellWidth（左右透壁纸） |
| 2026-12-04 | 收起态仅全岛 +1pt；半岛曾回齐平，现 +0.5；翼样张高 35→34 |
| 2026-12-02 | 媒体弃 Liquid Glass→实心黑；部署目标 26→15.2；玻璃 makeKey 门闩关闭 |
| 2026-12-02 | 刘海顶发丝缝：2pt 实色封口；关 OpaqueFill 顶边 AA |
| 2026-12-03 | 展开分轴改双 `.frame`（先高后宽）+ 宽 spring(0.62,0.80)；同 frame 并轨会掐横弹 |
| 2026-12-03 | 展开宽轴改 spring(bounce:0.18) 恢复横向跳动；高轴仍零回弹贝塞尔；禁 isExpanded animation(nil) 掐过冲 |
| 2026-12-03 | 展开/收起恢复 Apple Fluid Spring 分轴贝塞尔（宽 1.08 / 高零回弹 @620ms）；禁外层 transaction 清动画 |
| 2026-12-02 | 展开/收起动效重做：统一 expandSpring；收起内容滞后裁切；`test_uiStyleLock_islandMotion` |
| 2026-12-02 | 空态去掉「去添加小组件」；`EmptyIslandWidget` 空白占位 |
| 2026-12-02 | 冷启动约 1.5s 禁壳 morph（窄刘海→播放岛勿横向滑入） |
| 2026-12-02 | 媒体路由/列表改 AlwaysVisibleScrollView；滚轮监视不限控制台页 |
| 2026-12-01 | 媒体设备列表按台数收高（最多 3、无滚动条）；禁固定 sheet 空白 |
| 2026-12-02 | 媒体顶距禁退回 notchHeight+6；内容下限改 idealContentHeight；钉 usesTightTopInset |
| 2026-12-02 | 媒体展开底空：收 minContentHeight/间距，禁动 IslandChrome.contentBottom |
| 2026-12-02 | 媒体律动：7 柱包络+音量幅度；暂停齐平；封面占比 Top3 色 |
| 2026-12-02 | 媒体玻璃：展开期禁整窗穿透+禁 resignKey（移出变灰）；收起后恢复 |
| 2026-12-02 | 媒体玻璃：展开期禁穿透 resignKey（移出变灰）；interactive(false)+makeKey |
| 2026-12-02 | 媒体玻璃：interactive(false)+展开 makeKey；去掉厚纱（盖死透视） |
| 2026-12-02 | 媒体加深 tint/idleVeil；拆掉底栏 GlassEffectContainer（钮粘合）；压非 key 发灰 |
| 2026-12-02 | 媒体内容 `GlassEffectContainer` + glass 钮/行（掘金 Liquid Glass 写法） |
| 2026-12-02 | 媒体观感对齐 Droppy：改 `SwiftUI.glassEffect`（二进制同链 API） |
| 2026-12-02 | 媒体观感对齐 Droppy：改 `NSGlassEffectView`（hudWindow 再亮也差一截） |
| 2026-12-02 | 媒体磨砂禁外层 clipShape（会拍扁 behindWindow）；须画在岛底而非 Hosting 下兄弟层 |
| 2026-12-02 | 媒体磨砂须画在 SwiftUI 岛底；Hosting 下兄弟层会被挡住看起来仍实心黑 |
| 2026-12-02 | 媒体磨砂改 Droppy 公开路径：`NSGlassEffectView` + tint + 渐变（弃错用的 hudWindow） |
| 2026-12-02 | 媒体 HUD：禁 CAShapeLayer mask（拍透明）；窗层 Hosting 下 + cornerRadius；独立渐变层 |
| 2026-12-02 | 媒体展开改 NSVisualEffectView hud 黑磨砂（behindWindow）；弃 `.glassEffect` |
| 2026-12-02 | 媒体玻璃展开直判（禁只靠 Preference）；regular 黑 tint；封面贴刘海、律动右翼居中 |
| 2026-12-02 | 媒体展开玻璃去掉实心罩/veil，恢复系统 `.glassEffect` 透视 |
| 2026-12-01 | 音乐展开态整岛 Liquid Glass（替换黑底；列表不再局部切带） |
| 2026-12-01 | 最低 macOS 26；媒体列表 Liquid Glass（`.glassEffect`）+ 黑底软切空 |
| 2026-12-01 | 媒体列表磨砂：切 OpaqueFill + NSVisualEffect；`test_uiStyleLock_mediaExpandedPanel` |
| 2026-12-01 | 媒体底栏 42；路由预抬+淡入防晃；sheet 纵向渐隐；`test_uiStyleLock_mediaExpandedPanel` |
| 2026-12-01 | 封面主色提亮：preferredLum 0.62、brightnessFloor 0.78；`test_mediaArtworkAccent_*` |
| 2026-12-01 | 封面主色偏鲜：avg 混 0.12、软端混白 0.12、sat 权重 2.4；`test_mediaArtworkAccent_*` |
| 2026-12-01 | 封面主色 64 采样 + 中心加权；`test_mediaArtworkAccent_*` |
| 2026-12-01 | 媒体收起宽微调：地板 88、侧翼 34 |
| 2026-12-01 | 媒体收起再收窄：地板 76、侧翼 28 |
| 2026-12-01 | 切歌主色粘性：封面未到沿用上一首；到手瞬间切、不插值 |
| 2026-12-01 | 切歌封面主色瞬间切换：禁 morph 插值（token+transaction） |
| 2026-12-01 | 媒体展开/收起律动与进度统一封面主色；刘海不再用固定珊瑚 |
| 2026-12-01 | 媒体收起：禁 GR/maxWidth 零宽裁没封面律动；给 panel 实宽 |
| 2026-12-01 | 媒体收起窄岛 104 + 刘海侧翼；下载宽与音乐拆分；`test_uiStyleLock_mediaCompactStandby` |
| 2026-12-01 | 媒体收起仅封面+律动；PRODUCT §5.2 |
| 2026-12-01 | 媒体底栏：运输/切歌/角钮同径 36；播放去白底改白图标；次级灰 0.55 |
| 2026-12-01 | 外设接入 30s 宽限 + 不定稿播种；catalog `launch-quiet-tip-flood` recurring |
| 2026-12-01 | 冷启动 12s 静默环境 tip + 外设低电/满电首轮播种；`test_islandNoticeBehavior_launchQuiet*` |
| 2026-12-01 | 媒体展开：运输键比例 + 路由圆角方半透；设备半透胶囊行；底出/收回动画 |
| 2026-12-01 | 媒体展开：右钮改 airplayaudio；内嵌区固定预留高 + 延后缩高，减轻点开跳动 |
| 2026-12-01 | 媒体展开：收起列表强制缩回下限；内容高下限贴真布局防底空黑；catalog clipped +1 |
| 2026-12-01 | 媒体展开：禁内容卡 report 无 chrome 高 + Preference 下限；catalog `media-capsule-expanded-clipped` recurring |
| 2026-12-01 | 胶囊媒体展开面板下限对齐对称 inset；刘海态也加列表/设备角钮；catalog `media-capsule-expanded-clipped` |
| 2026-11-24 | 录入 `ui-style-drift` recurring：视觉令牌 + `test_uiStyleLock_*` 钉死，防修行为顺手改样 |
| 2026-11-24 | 选时「正计时」补单测：自适应宽/文案热区/挡媒体/Hosting 优先级；catalog focus-steal +1 |
| 2026-11-24 | 选时「正计时」：HitView+DirectHit；hosting 按钮优先于可编辑外溢；选时中禁媒体抢页；focus-steal |
| 2026-11-24 | 选时「正计时」改 AppKit 整 bounds 可点（SwiftUI 只吃图标）；catalog focus-steal +1 |
| 2026-11-24 | 选时「正计时」：保展开 max(stable,panel) 盖住更宽选时岛；整颗胶囊可点；catalog hover-retention +1 |
| 2026-11-24 | 音乐+正计时：离岛清 hover 恢复数字；时长 Button 热区；trailing 解除去抖；padX≥28；media 用 isActive；catalog media-compact +1 |
| 2026-11-24 | 播放+正计时：Controller 钉右翼 morph、整翼热区、padX≥22；规则 island-hit-targets；catalog media-compact +1 |
| 2026-11-24 | 播放+正计时右翼点空：OpaqueFill 禁命中 + trailing underlap；catalog media-compact +1 |
| 2026-11-24 | 专注终局高=刘海（去掉 tip 底距），catalog `focus-completed-clipped-by-notch` +1 |
| 2026-11-24 | 计时待命左右边距：左 10 / 右 16，躲开下圆角贴边；catalog `focus-timer-standby-side-margins` |
| 2026-11-24 | 正计时左右被裁：收起勿用 Preference 缩窄窗框；文案始终分:秒；岛宽/内边距加大 |
| 2026-11-24 | 正计时待命：禁每秒缩扩 + 按下钉 morph；待命钮恢复 SwiftUI 原貌（勿 AppKit 改长相）；catalog focus-steal / media-compact +1 |
| 2026-11-24 | 计时右翼贴边误收：收起 interactive 外扩 + dualFlush/待命地板；catalog hover-retention / media-compact recurring |
| 2026-11-24 | 四档定稿：A 取色框选；B 会议/播放；C 下载/计时；D tip（PRODUCT + island-priority-grades） |
| 2026-11-24 | 下载：计时并排左下右计；音乐并排左音右下（下完再露计时）；布局矩阵同步 |
| 2026-11-24 | 下载与音乐并排右翼（不再被盖）；布局矩阵/PRODUCT 同步 |
| 2026-11-24 | 下载并排半翼改半岛（底边渐变+悬停打开）；单独仍全岛 |
| 2026-11-24 | 下载打开：常驻抢占收起番茄展开页，打开钮进树可点；catalog `download-complete-open-wrong-file` +1 |
| 2026-11-24 | 下载打开：完成态右翼/半岛去掉空 onTap（仍会抢 AppKit）；catalog `download-complete-open-wrong-file` +1 |
| 2026-11-24 | 下载打开钮：去整卡 tap；完成态全局热键；catalog `download-complete-open-wrong-file` +1 |
| 2026-11-24 | 下载打开：dmg→访达、禁待命悬停掀面板、打开后冷却；catalog `download-complete-open-wrong-file` +1 |
| 2026-11-24 | 库卡/详情预览下圆角跟 `IslandSettings`；catalog `island-bottom-corner-preview-dead` recurring |
| 2026-11-24 | 外设/本机电池/网络/专注库卡 tip 统一 meetingMatchedCompactChrome；catalog `library-island-stage-stretch` +1 |
| 2026-11-24 | 下载快捷键可录制（HotKeyChord + SettingsHotKeyRecorder） |
| 2026-11-24 | 下载设置：点按动作 + 快捷键直达；库卡预览 meetingMatchedCompactChrome |
| 2026-11-24 | 下载完成：AppKit 打开/⌘O、3s 悬停、速度定宽、环不裁；catalog `download-complete-open-wrong-file` +1 |
| 2026-11-24 | 下载：中文未确认 + 拒旧同名 + 访达选中 + 估长进度环；catalog `download-complete-open-wrong-file` +1 |
| 2026-11-24 | 下载完成默认访达选中 + 进度环读浏览器总长；catalog `download-complete-open-wrong-file` |
| 2026-11-24 | 小组件库卡整卡可点进配置（开关除外）；catalog `widget-library-card-hit-area` |
| 2026-11-24 | 浏览器下载岛面方案 04（微圆环+打开徽章） |
| 2026-11-24 | Dock「App」启动台被岛窗盖住：systemOverlay 一律让路，不再绑「全屏时禁用」 |
| 2026-11-24 | 浏览器下载：完成后未切「下载完成」态（rename 竞态/Unconfirmed）；重试解析成品 + 孤儿兜底 |
| 2026-11-23 | 浏览器下载：进行中估速 / 无进度退化图标；`downloadResident` 仍夹在音乐与专注之间 |
| 2026-11-23 | 下载完成常驻：`downloadResident` 权重夹在音乐与专注之间；布局矩阵 64 格 |
| 2026-11-23 | Focus tip 半岛方案 03（模式色光点 / 关态空心环）；C 类 secondary |
| 2026-11-23 | Focus 自定义/私有图标走私有 CoreGlyphs；catalog `system-focus-tip-miss` occurrences=2 |
| 2026-11-23 | 撤回 tip「上线默认开」；网络/Focus 默认关，打开再申请定位/完全磁盘访问 |
| 2026-11-23 | 系统 Focus tip 落地；catalog `system-focus-tip-miss` |
| 2026-11-23 | 网络 tip：定位读 SSID + 代理客户端名回退；catalog `network-link-name-miss` |
| 2026-11-23 | 网络 tip 翼宽锁定 `preparedWingWidth`；补 `wingTipCardsMatchPreparedWingWidth`；catalog double-padding +1 |
| 2026-11-23 | 网络 tip：默认开 + 系统代理/主接口侦测；catalog `network-link-tip-miss` |
| 2026-11-22 | 本机电池 tip：AC 边沿（含优化充电）+ IOPS 监听 + 启动拉起 + 设置试投；catalog `mac-battery-tip-miss-on-ac` |
| 2026-11-22 | 进程结束 tip 自动收按 tip id 撤槽，勿绑旧 `lastWatchEnded`；catalog `process-ended-tip-stale-dismiss` |
| 2026-11-19 | 加厚岛逻辑自动化：全 C 盖专注、权重阶梯、翼宽、`shouldDismissNow`、Center FIFO、专注待命；测试台仍归手动 |
| 2026-11-17 | 免打扰/自动收/收岛策略自动化：`IslandNoticeBehaviorTests` + `IslandNoticeDismissPolicy` |
| 2026-11-17 | 岛展示布局真值表 + tip 契约穷尽：`IslandNoticeLayoutMatrixTests`；catalog `island-notice-layout-matrix` |
| 2026-11-17 | 岛展示权重：取色/框选/会议 > 播放 > 专注 > C；C 暂盖右翼专注，约 3s 后专注回右 |
| 2026-11-17 | 改 RAM 阈值 / 开告警时清免打扰并 rearm，新规则立刻可再提示 |
| 2026-11-17 | 点免打扰立刻撤 RAM tip 并收岛；catalog `ram-mute-tip-stays` |
| 2026-11-17 | RAM tip 对齐原稿：单独紧凑双翼（左 `● % RAM`，右 App 名+`4.1G`、无图标）；悬停右翼免打扰+管理；并排才半块 |
| 2026-11-17 | 瞬时 tip（`expandsDuringSettingsSession`）设置开着也程序 expand，不靠悬停；`pointerOverSettings` 不收 sticky；catalog recurring |
| 2026-11-17 | 设置会话挡住 tip 展开时延后 3s 计时，关闭后补 expand；catalog `settings-session-swallows-transient-notice` |
| 2026-11-14 | 久坐关键路径改 warn 落盘（启动/离开/进度/投递）；catalog `move-reminder-hard-to-trigger` |
| 2026-11-14 | 击键峰值按当日小时桶 max；桶持久化；`KeystrokePeakHourTests`；catalog `keystroke-peak-hour-not-max` |
| 2026-11-13 | recurring 全量闸门：`RecurringRegressionManifest` + `scripts/test-recurring.sh`；occurrences=1 不强制测 |
| 2026-11-13 | 按 App 音量：宿主 key 匹配 Process Tap；混音台滚动关 compositing；catalog `sound-app-volume-host-key` |
| 2026-11-12 | 库卡灰舞台三族统一 106；详情 tip/待命 `tipStageMinHeight` 88 |
| 2026-11-12 | 媒体/专注待命预览与会议 tip 同 290×30 + chrome（`meetingMatchedCompactChrome`） |
| 2026-11-12 | 媒体/番茄预览直接按 290 排（禁 scale），上下垫 8 / minH 42，避免字与岛高被压 |
| 2026-11-12 | 预览黑岛目标宽改 290（「已复制」除外）；库卡+详情统一缩放 |
| 2026-11-12 | 库卡+详情舞台黑岛一律同比缩到 360；媒体/番茄先 380、控制台先满宽再缩 |
| 2026-11-12 | 库卡黑岛一律同比缩到 360（`LibraryIslandPreviewScaleModifier`），灰舞台不缩 |
| 2026-11-12 | 电量库卡黑岛同比缩到 library 宽（`BatteryDeckIslandPreview.libraryPreviewScale`），灰舞台不缩 |
| 2026-11-12 | 实况/面板库卡改提示同款灰舞台+底栏（`WidgetLibraryCardLayout`） |
| 2026-11-12 | 专注待命环 22 + 预览边距对齐媒体小岛；`FocusTimerCompactMetrics`；stretch +1 |
| 2026-11-12 | 媒体展开：立刻套用 `MediaExpandedContentSize` 抬高可点区；播放钮 AppKit 锁正圆（曾椭圆+底栏点空） |
| 2026-11-13 | 未入舱松手强收改为「离开大岛保展开区」才收，大岛内松手不收；补 expanded≠approach 测试 |
| 2026-11-13 | 磁吸开关不改拖文件接近区（宽=刘海、高≥3×刘海）；只关双舱/隔空；文案同步 |
| 2026-11-13 | 拖文件接近区：宽=刘海、高≥3×刘海高（向下）；普通移入仍仅刘海 |
| 2026-11-13 | 未入舱松手强收 + 悬停冷却，防拖文件后回头再开；严格 `test_shelfFileDragCancel_*` |
| 2026-11-13 | 拖文件接近区改为刘海外扩，不再用控制台 660×300 当地基 |
| 2026-11-13 | 收起态悬停展开仅刘海；控制台大接近区只在拖文件时生效；`test_islandHoverExpand_*` |
| 2026-11-13 | 磁吸双舱「用完又冒一次」：`endAfterDrop` 冷却 + 双舱须 fileDrag；关键路径改 warn 落盘 |
| 2026-11-13 | 悬停热区：`resolvedRetentionPanelSize` + 展开地板；控制台 expand 先抬高；严格 ViewModel/中下点测试 |
| 2026-11-13 | 收起岛高改等于刘海高（`compactPanelHeight`），底边与刘海齐平；禁再 max(…, 38) 掉底 |
| 2026-11-13 | 展开动画默认改为「标准」档（`IslandAnimationSpeedPreset.standard` + `standardMotionDefault.v1`） |
| 2026-11-13 | 「全屏时禁用灵动岛」默认改回关（`hideFullscreenDefaultOff.v3`；曾短暂默认开） |
| 2026-11-13 | 「全屏时禁用灵动岛」默认改为开（`hideFullscreenDefaultOn.v2` 一次性迁移） |
| 2026-11-13 | 货架「磁吸拖放」设置开关：关则无接近区双舱 / 隔空传送，须拖入岛内感知区入舱 |
| 2026-12-11 | 取消瞬时货架；磁吸仅隔空一舱 + 音乐同款玻璃；底栏仅剪贴板 |
| 2026-11-13 | 媒体设置预览：收起定高贴真岛；展开顶用 `previewExpandedVisibleTopInset`（勿 0、勿照搬盲区顶距） |
| 2026-11-12 | 媒体展开翼行贴刘海：壳层顶距 0，禁负 padding（曾缩命中区致播放/切歌点不中） |
| 2026-11-12 | 详情预览恢复 tip360 / 媒体番茄380，仅库卡缩到 290；配置页不再套 library 缩放 |
| 2026-11-12 | 小组件库取消提示/实况/面板分段；扁平默认序：已复制第一、货架紧接专注计时后，音量倒数第二、项目最后；`WidgetLibraryLayout` + 迁移 v4 |
| 2026-11-12 | tip 预览恢复 hugs（禁强制 360）；番茄固定宽时高度仍 hugs，`minStageHeight` 只抬灰舞台；catalog `settings-preview-tip-forced-stretch` + stretch +1 |
| 2026-11-12 | 「已复制」改刘海右侧 Ø32 圆岛（方案 02 流光向心）；`usesNotchRightOrbChrome` + 预备布局 |
| 2026-11-12 | 电量预览暗淡：根因是样张 `Button.disabled` 降透明度 → 改 `allowsHitTesting`；catalog recurring |
| 2026-11-12 | 电量预览：锁深色 + sRGB 卡片色；去掉样张分页角点；顶距用可见 inset；catalog `settings-preview-island-appearance` |
| 2026-11-11 | 电量岛宽高随台数自适应（最多 3×2，超出纵滑）；两台不再留右侧黑空 |
| 2026-11-16 | 引导权限未齐不进自启：`allSelectedPermissionsSatisfied`；catalog `onboarding-perms-skip-ahead` |
| 2026-11-16 | 开蓝牙勿叠弹输入监控：HID 仅 Battery System + 蓝牙未决跳过 HID；catalog `bluetooth-hid-input-monitoring` |
| 2026-11-16 | 屏幕录制：首次 CGRequest 登记列表（不叠开设置）；再点才直开隐私页；catalog `screen-capture-double-prompt` |
| 2026-11-16 | island-focus-steal +1：久坐 +10m 点穿；翼 tip 可点区抬双翼 + 强制保展开；久坐 preemption=50 |
| 2026-11-16 | 提示双槽：A 满岛；B+C 左右；专注待命 C 常驻；短 C 暂占后归还；`test_islandNoticeDualSlots_*` |
| 2026-11-17 | 非专注 C 改 FIFO 队列 + 统一 3s；专注左/短 C 右；`test_islandNoticeDualSlots_secondaryTipsQueueFIFO` |
| 2026-11-27 | shelf-copied-notice-miss +1：去掉剪贴板层 sticky 跳过投递；`copy.*` 与其它瞬时 tip 一样设置库开着仍上岛 |
| 2026-11-16 | shelf-copied-notice-miss +1：设置设计页 sticky↔收起互殴连震；同指纹去抖；notice expand 套圆岛；`test_shelfCopiedNoticeMiss_settingsBlocksStickyForceExpand` |
| 2026-11-16 | shelf-copied-notice-miss +1：播放中复制 dual 误抬会议翼宽整岛黑；`usesDualFlushChrome` + flush 已复制 |
| 2026-11-16 | shelf-copied-notice-miss +1：DualNotchWingRow 禁 GeometryReader（fixedSize 塌宽）；`Surface.dualFlush` 零 inset；右翼仍 Ø32 |
| 2026-11-16 | shelf-copied-notice-miss：双槽右圆岛只填左翼 flush；左宽 148、右 Ø32，勿整条黑框包「已复制」 |
| 2026-11-16 | shelf-copied-notice-miss：双槽非对称 `dualFlushHorizontalOffsetX` 为负，左翼往左伸、刘海空隙对准硬件 |
| 2026-11-16 | tip/双槽与刘海竖缝：Hosting `safeAreaInsets` 顶出内容；`ignoresSafeArea` + 宿主 `safeAreaInsets` 清零 |
| 2026-11-16 | 双槽左右黑底各伸进刘海 `dualFlushNotchUnderlap`（空宽无内容），盖住刘海圆角缺口 |
| 2026-11-16 | 双槽左右小岛统一音乐标准：`bareWingContent` 三区 + 左右同宽 flush；非圆岛双槽左右分填，禁整板黑底/嵌套黑胶囊 |
| 2026-11-16 | 两 B（会议+音乐）只展示会议满岛；再出 C → 左会议右 C + dualFlush；`.dual` 不再抬会议双翼宽 |
| 2026-11-16 | 半块 flush 不得改满岛 tip：会议常显入会钮/原色；AI/外设/专注/音乐满岛色与半块 `flush*` 隔离 |
| 2026-11-16 | 入会链：跳过 Google/Outlook 日程页；先匹配 Zoom 等；钉钉保留原 https；catalog `meeting-join-wrong-calendar-url` |
| 2026-11-16 | 入会后 tip 不消失：先打 dismissed 再撤 tip，避免 tick 竞态；catalog `meeting-tip-stays-after-join` |
| 2026-11-16 | meeting-tip-stays-after-join → recurring：会话级 `dismissedAfterJoinID` + publish 拒投；`test_meetingTipAfterJoin_*` |
| 2026-11-16 | meeting-join-wrong-calendar-url → recurring：扩写 `test_meetingJoinLink_*`（Outlook/腾讯/泛型/Session） |
| 2026-11-14 | OCR 无文字静默收起，不上岛「选区内未识别到文字」；catalog `ocr-empty-notice-noise` |
| 2026-11-14 | 播放中点刘海勿落空态：`dragHold` 先开媒体；catalog `media-click-opens-empty` |
| 2026-11-11 | 媒体：播放小岛常驻、点按展开大面板；预览去掉「收起待命」；catalog `media-compact-not-resident` |
| 2026-11-11 | 外设低电/满电/接入合并为 `builtin.peripheralTip`；「已复制」独立 `builtin.copiedNotice`；删除 liveInvite 残留 |
| 2026-12-10 | 控制中心底部去掉本机电量，仅保留外设钮 |
| 2026-12-10 | 控制中心底部不展示本机电量，仅外设 |
| 2026-12-10 | 控制中心雾底恢复 bleed+inset，撤回实心长方感 |
| 2026-12-10 | 快捷键截屏保留控制中心（去 transient + 禁点外关） |
| 2026-12-10 | 截屏/录屏进小组件库 tip 卡；快捷键迁出通用；库开关闸门 |
| 2026-12-10 | 截屏 tip 改左右双 pill（当前高亮；对侧 Tab 键帽） |
| 2026-12-10 | 控制中心本机/外设钮跳系统设置；可跳转钮悬停右箭头 |
| 2026-12-10 | 截屏/长截屏/录屏全局快捷键（⌥⌘S/L/R）；HotKeyOwner 互斥 |
| 2026-12-11 | 录屏 tip 呼吸红点+时长、成片改下载/Ridge；全岛收起高 −1pt |
| 2026-12-11 | 全岛收起高改回刘海齐平（`compactHeightExtra`=0） |
| 2026-12-11 | 录屏 A tip 叠 compactTipBottom 超出刘海；notchWingTip 底距改 0 |
| 2026-12-11 | 录屏成片改下载根目录；翼 tip 预备高统一 `compactPanelHeight`（跟音乐） |
| 2026-12-10 | 录屏改自研选区+SCStream，禁 Screenshot.app；成片原影片/Ridge |
| 2026-12-10 | 录入 color-pick-guide-lingers-after-done；取色/OCR 结束先撤 A 再投已复制 |
| 2026-12-10 | 录入 control-center-mac-battery-fog-eaten；雾遮罩禁 bleed+inset 叠吃内容 |
| 2026-12-11 | 录入 control-center-fog-wider-than-tiles；雾 bleed/blur 收紧贴齐磁贴 |
| 2026-12-11 | 雾底遮罩改软圆角矩形（禁 Ellipse 蛋形） |
| 2026-12-11 | 控制中心关掉整板雾底（panelFogDrawsWash=false） |
| 2026-11-08 | 初版：收录悬停热区、边距叠层、预览真数据为重复出现；录入复制提示缺失等 |
| 2026-11-08 | 录入 AI 额度账号作用域提示问题，并修换号嗅探 / 换回再弹 |
| 2026-11-09 | 录入取色后岛永久穿透假死；修 tip expand 抢前台 + Esc/超时退出 |
| 2026-11-10 | 录入 Continuity iPhone 不上列表；发现即上屏 + 重试冷却解耦 |
| 2026-11-10 | 录入提示/实况/面板上岛闸门与无面板禁悬停展开 |
| 2026-11-10 | 录入设置窗关不掉；presented 标记 + 关窗先 orderOut + 禁抬层 |
| 2026-11-10 | hover-retention +1（列表纵滑误收）；`scrollHold` + `RegressionCatalogTests`；recurring 改完必跑测 |
| 2026-11-10 | 录入 controldeck-init-battery-reentrancy；ControlDeck init 延后 start 会话 |
| 2026-11-10 | chrome-double-padding +1（会议 tip）；`IslandChrome.insets` + 强化自动化 |
| 2026-11-10 | 录入 tip-outline-capsule；瞬时提示（含会议）一律全胶囊，禁翼 tip 特判 panel |
| 2026-11-10 | 录入 island-focus-steal；悬停/展开不 activate，穿透即 resignKey |
| 2026-11-10 | tip-outline 改回 panel 上直角（occurrences=2，recurring） |
| 2026-11-10 | island-focus-steal +1：普通点击恢复 makeKey；入会改会话自开链接 |
| 2026-11-10 | 录入 meeting-tip-advance-next；多场会议 tip 可接力 |
| 2026-11-10 | 录入 meeting-tip-preemption；会议 tip 不被其它瞬时条盖住 |
| 2026-11-10 | 录入 live-invite-removed；电量/媒体去掉「打开」邀请 tip |
| 2026-11-10 | AI 额度 tip 改会议同款翼布局；重置文案三档（d/h/m） |
| 2026-11-10 | 取色 / 框选引导改久坐同款翼 tip；`usesNotchWingChrome`；「已复制」仍 shortTip |
| 2026-11-10 | shelf-copied-notice-miss +1：翼→短放行缩宽 + `test_shelfCopiedNoticeMiss_*` |
