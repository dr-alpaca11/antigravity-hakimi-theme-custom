# Antigravity 哈基米定制皮肤包使用说明

本压缩包导出自当前已调优完成的 **Antigravity Hakimi Theme (v10.91 深度定制版)**，包含全套主题脚本、7 色预渲染壁纸与晶莹星标/星环素材、macOS 原生悬浮桌宠配置，以及源码级素材生成器。

---

## 一、定制特性清单

1. **7 档高对比色相预渲染壁纸（零持续 GPU 滤镜开销）**
   - 包含 `红(115) / 青(310) / 橙(155) / 蓝(0) / 黄(190) / 紫(38) / 绿(250)` 7 张 `2560×1440` 静态壁纸。
   - 默认按高对比互补顺序（`红 → 青 → 橙 → 蓝 → 黄 → 紫 → 绿`）**每 10 秒自动切换一档**，也可在桌宠面板手动切换。
   - 全程保留人物肌肤白皙质感；黄色档位（`190`）已专门修正为标准金黄色，人物面容干净白皙无偏绿感。
2. **独立无压暗晶莹星标 + 双星环轨道图层（可点击交互）**
   - 7 张透明 PNG 图层（`star_hue_*.png`）跳过背景压暗滤镜与左侧深色遮罩，保留原版 Gemini 十字星折面晶莹质感与两条星环的柔和同色系光晕。
   - 随壁纸同步变色；**点击左侧边栏十字星**可在「原版暗度」与「晶莹高亮度」之间平滑交替切换（状态持久化至 `localStorage`）。
3. **布局与视觉统一优化**
   - **左侧边栏 & 分割线全透明**，并已移除 Antigravity 碎片动画图层。
   - **右侧边栏拉伸全程统一显示壁纸**（不会在拉宽后变黑），保留内嵌浏览器的原生穿透挖空。
   - **十字星精准对齐左侧边栏横向 70% 位置**，同时保证猫耳与构图协调。
4. **macOS 全桌面原生悬浮桌宠 + 永久禁用更新**
   - 恢复 `native` 原生全桌面悬浮桌宠模式（可自由拖满整个 Mac 桌面）。
   - 已在 `loop-companion.mjs` 中永久禁用自动检查更新与后台静默下载，不再弹出更新提示。

---

## 二、目录结构说明

> 注：为控制压缩包体积，本包未包含原版 89MB 的动态视频文件 `bg.mp4`（当前主题默认运行在零 GPU 开销的 `image` 静图模式下）。

```text
.
├── USAGE_GUIDE.md                  # 本使用说明
├── ORIGINAL_README.md              # 原版主题 README
├── themes/custom/
│   ├── bg.jpg                      # 基础参考壁纸（2560×1440）
│   ├── preview.jpg                 # 预览缩略图
│   ├── bg_hue_{0,38,115,155,190,250,310}.jpg   # 7 色定制壁纸（白皙肤色 + 标准金黄）
│   └── star_hue_{0,38,115,155,190,250,310}.png # 7 色透明晶莹十字星 + 双星环图层
├── gemini-loop/
│   ├── loop-companion.mjs          # 核心注入与本地资源服务（端口 19829）
│   ├── pet-window.html             # 桌宠控制面板（含 7 色芯片与自动切换开关）
│   ├── floating-pet.js             # macOS 原生全桌面悬浮桌宠脚本
│   ├── prefs.json                  # 当前偏好配置
│   ├── plates/ / sheets/ / sounds/ # 面板贴图、桌宠动作帧与音效
│   └── ...                         # 其余配套脚本（已清理日志/pid/备份残余）
├── launch-agents/
│   ├── com.hakimi.antigravity-loop.plist       # 主题服务自启动配置
│   └── com.hakimi.antigravity-pet.plist        # 原生桌宠自启动配置
└── tools/
    └── gen_wallpapers.swift        # Swift 素材生成器源码（生成 7 色壁纸与星标图层）
```

---

## 三、完整迁移 / 安装到 Antigravity（macOS）

### 1. 复制主题文件
将压缩包内的 `themes/` 与 `gemini-loop/` 复制到目标用户的 `~/.agent-theme/` 目录：

```bash
mkdir -p ~/.agent-theme
cp -R themes gemini-loop ~/.agent-theme/
```

### 2. 检查并安装 LaunchAgent
打开 `launch-agents/com.hakimi.antigravity-loop.plist` 与 `launch-agents/com.hakimi.antigravity-pet.plist`，确认其中的用户名路径（当前为 `/Users/Admin/...`）和 Node 22 可执行文件路径（当前为 `/Users/Admin/.workbuddy/binaries/node/platforms/darwin-arm64/versions/22.23.4-6/bin/node`）与目标电脑一致，然后复制到 `~/Library/LaunchAgents/`：

```bash
cp launch-agents/*.plist ~/Library/LaunchAgents/
```

### 3. 启动并验证服务
```bash
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.hakimi.antigravity-loop.plist
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.hakimi.antigravity-pet.plist

# 等待 2 秒后检查健康状态（确认 cdpConnected 为 true）
sleep 2
curl -s http://127.0.0.1:19829/health
```
若 Antigravity 已以调试端口启动（可使用 `gemini-loop/relaunch-antigravity-themed.sh` 启动），主题会自动热注入生效。

---

## 四、当作其它用途（桌面壁纸 / 设计素材）

1. **直接用作桌面壁纸**：
   - `themes/custom/bg_hue_*.jpg` 均为标准 **2560×1440 (2K)** 高清 JPEG，可直接设为 macOS / Windows 桌面壁纸或锁屏背景。
   - 色号对应：`115=红`、`155=橙`、`190=黄`、`310=青`、`250=绿`、`0=蓝`、`38=紫`。
2. **用于其它前端项目 / 视频剪辑 / 设计叠层**：
   - `themes/custom/star_hue_*.png` 是 **2560×1440 透明背景 PNG**，已精确抠出 Gemini 晶莹十字星与双星环轨道及柔光晕，可直接叠放在对应色相壁纸或任意深色背景之上。

---

## 五、二次自定义与卸载

- **修改自动轮换顺序或间隔**：编辑 `~/.agent-theme/gemini-loop/loop-companion.mjs` 中的 `HUE_CYCLE_ORDER` 与 `10 * 1000`（10 秒）定时器。
- **调整十字星在左侧边栏的位置**：编辑 `loop-companion.mjs` 中 `updateBgFraming()` 的 `const targetStarX = Math.round(sbLeft + sbW * 0.7);`。
- **重新生成 7 色壁纸与星标图层**（需 macOS Swift 编译器）：
  ```bash
  swiftc -O tools/gen_wallpapers.swift -o /tmp/gen_wallpapers && /tmp/gen_wallpapers
  touch ~/.agent-theme/themes/custom/bg.jpg
  ```
  *(注意：脚本默认读取 `~/.agent-theme/backup-original-design/bg.jpg`，如在新机器运行可先将 `themes/custom/bg.jpg` 复制过去或修改脚本顶部 `srcPath`)*。
- **停止 / 卸载服务**：
  ```bash
  launchctl bootout gui/$(id -u) ~/Library/LaunchAgents/com.hakimi.antigravity-loop.plist 2>/dev/null || true
  launchctl bootout gui/$(id -u) ~/Library/LaunchAgents/com.hakimi.antigravity-pet.plist 2>/dev/null || true
  ```
