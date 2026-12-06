# 装 CI（30 秒，不用再给我 token）

GitHub 规定：推送 `.github/workflows/` 下的文件，token 必须带 `workflow` 权限。
当前接口的 token 没有这个权限，所以工作流先放在 `ci/build-ipa.yml`。

## 做法：网页粘贴

1. 开 https://github.com/hykwk6gzbk-rgb/atwhe-ios/new/main/.github/workflows
2. 文件名填 `build-ipa.yml`
3. 把仓库里 `ci/build-ipa.yml` 的全部内容粘进去
4. Commit changes（提交到 main 即可）

提交完，仓库顶部 Actions 标签里就会出现 `build-ipa`。

## 然后出包

Actions → 左侧 `build-ipa` → 右边 `Run workflow`：

| 输入 | 填什么 |
|---|---|
| `bundle_id` | `com.atwhe.ios`（随便，重签工具也会改） |
| `signed` | 没有证书就选 `false` |

约 15 分钟跑完，页面底部 Artifacts 里下 `atwhe-ipa`（约 20 MB，含 ipa 与 sha256）。

未签名包用 Sideloadly / 轻松签 / ESign 自己签一次就能装，免费 Apple ID 也行（7 天，重签存档不丢）。

## 想直接出已签名包

仓库 Settings → Secrets and variables → Actions → New repository secret，加四个：

```
TEAM_ID          10 位 Team ID
BUILD_CERT_P12   .p12 的 base64（base64 -i cert.p12 | pbcopy）
CERT_PASSWORD    .p12 密码
PROVISION_B64    .mobileprovision 的 base64
```

然后把 `signed` 选 `true`。

## 如果 CI 报错

| 报错关键词 | 原因 |
|---|---|
| `No export template found` | 模板没装到 `~/Library/Application Support/Godot/export_templates/4.7.2.stable/` |
| `Could not find preset "ios"` | `export_presets.cfg` 没在工程根目录（CI 里会从 `presets/` 拷过去） |
| `xcodebuild: error: No profiles` | `signed=true` 但 secrets 缺失或不匹配 |
| `The following build commands failed` | 打开日志里的 `godot --export-release` 段落看具体原因 |
