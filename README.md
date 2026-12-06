# ATWHE → iOS .ipa

《Alien Tenant Wants Horny Energy》转 iOS 装机包。引擎是 **Godot 4.7.2**（从 pck 头
`GDPC` v4 读出），纯 GDScript，没有 GDExtension 原生模块 —— 所以能转，而且不用反编译。

## 思路（一句话）

**ipa 里只放外壳，游戏数据 7.5 GB 不进包。** 装完用 Finder「文件共享」把 pck 拷进去，
启动时挂载。这样 ipa 只有 20 MB 左右：GitHub artifact 上限、手机空间、下载时间全不卡。

```
GitHub Actions(macOS) ──▶ 外壳 ipa(约 20 MB) ──▶ 手机装机
                                                 │
Finder 文件共享 ──▶ Documents/game.pck (7.5 GB) ──┘ 启动时挂载
```

全回想解锁档不靠外部替换：`scenes/boot.gd` 首次启动时把 `mod/gallery.json`
写进 `user://gallery.json`。iOS 上 `user://` = App 的 `Documents`，
跟原版 `.bat` 往 `%APPDATA%\AlienTenantWantsHornyEnergy\` 放的是同一个文件、同一个持久层。

## 仓库结构

```
project.godot                  外壳工程（Godot 4.7.2，GL Compatibility，boot.tscn 为主场景）
presets/export_presets.cfg      iOS 导出预设模板（__BUNDLE_ID__ / __TEAM_ID__ 由 CI 替换）
scenes/boot.gd                  启动器：写解锁档 → 挂 pck → 注册全局类 → 补 autoload → 切主场景
scenes/boot.tscn
mod/gallery.json                全回想解锁档（11,079 B，435 条）
ci/build-ipa.yml                macOS runner 出 ipa 的 workflow
ci/INSTALL.md                   怎么把上面这个文件装到 .github/workflows/
```

解锁档内容（已校验，JSON 合法）：

| 键 | 条数 | 含义 |
|---|---|---|
| `seen` | 68 | H 场景全部解锁（含盗摄/香味/浴室事件） |
| `cg` | 174 | CG 全部解锁（含 _b/_c 差分） |
| `bath` | 18 | 浴室偷窥 6 女 × 3 位置 |
| `wire` | 22 | 深夜盗听全部片段 |
| `tier` | 6 | 好感阶段全部置 4 |
| `gate` | 147 | 场景前置门槛全部放行 |

## 怎么用

### 0. 先装 workflow（一次，30 秒）

推送 `.github/workflows/` 需要 token 带 `workflow` 权限，当前接口没有，
所以 workflow 放在 `ci/`。按 `ci/INSTALL.md` 在网页上粘一次即可。

### 1. 出 ipa

仓库 → Actions → `build-ipa` → Run workflow：

| 输入 | 填什么 |
|---|---|
| `bundle_id` | 随便一个反向域名，如 `com.atwhe.ios` |
| `signed` | 没有证书填 `false` |

跑完在 Artifacts 里下 `atwhe-ipa`（约 20 MB）。

不填证书时是**未签名** ipa，iOS 拒装。签名靠侧载工具：
Sideloadly / 轻松签 / ESign，免费 Apple ID 也能签（7 天到期，重签一次存档不丢）。

要直接出已签名包，在 Settings → Secrets 里加 `TEAM_ID`、`BUILD_CERT_P12`、
`CERT_PASSWORD`、`PROVISION_B64`，然后把 `signed` 选 `true`。

### 2. 把游戏数据拷进手机

ipa 装好后 App 的 Documents 是空的（只有解锁档）。

- **macOS**：Finder → 设备 → 文件 → 找到本 App → 拖入
  `Alien Tenant Wants Horny Energy.pck`，改名 `game.pck`
- **Windows**：iTunes 文件共享 或 爱思助手 → 同上

从原包解出 pck（RAR 密码 `tg@ishaonv`）：

```bash
lz4 -d PC.rar.lz4 PC.rar
unrar x -p"tg@ishaonv" PC.rar ATWHE/
# ATWHE/Alien Tenant Wants Horny Energy/Alien Tenant Wants Horny Energy.pck
```

### 3. 开游戏

首次启动会打印：

```
boot: 全回想档 -> user://gallery.json ( 11079 bytes )
boot: 已挂载 user://game.pck
boot: 已注册 N 个全局类
boot: autoload X <- res://...
boot: 进入 res://...
```

主菜单「回想」三个页签应全部 100%。

**卡在错误页时**（原因会写在屏幕上）：

| 屏幕上的字 | 怎么办 |
|---|---|
| 没找到游戏数据 | pck 没拷进去，或文件名不是 `game.pck` |
| 挂载失败 | Godot 版本不对，需要 4.7.2 的模板 |
| 找不到主场景 | 在 Documents 建 `main_scene.txt`，写一行 `res://路径.tscn` |

## 三个坑（都已处理）

1. **版本必须 4.7.2**。差一个小版本 pck 的资源版本号就对不上，挂载直接失败。
2. **autoload 要手动补**。`load_resource_pack` 不重建 autoload 表，`boot.gd` 从
   `project.binary` 读到列表后自己实例化挂到 `/root`。
3. **`class_name` 全局类要手动注册**。挂载 pck 不会合并
   `global_script_class_cache`，脚本里引用 `class_name` 定义的类会报
   "Identifier not found"。`boot.gd` 把 pck 内
   `.godot/global_script_class_cache.cfg` 的 list 写回
   `ProjectSettings["_global_script_classes"]`。

## 有 Mac 的话

不用 GitHub，本仓库就是标准 Godot 工程：

```bash
godot --path . --import
godot --path . --export-release ios build/ATWHE.xcodeproj
xcodebuild -project build/ATWHE.xcodeproj -scheme ATWHE \
  -sdk iphoneos -destination 'generic/platform=iOS' \
  -archivePath build/ATWHE.xcarchive archive
# 取 xcarchive 里的 .app 放进 Payload/ 再 zip → .ipa
```
