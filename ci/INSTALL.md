# 把 ci/build-ipa.yml 装上（二选一）

## 为什么需要这一步

GitHub 规定：推送 `.github/workflows/` 下的文件，token 必须带 `workflow` 权限。
当前接口的 token 没有这个权限，所以文件先放在 `ci/` 下。

## 做法 A：网页粘贴（30 秒，不要 token）

1. 打开 https://github.com/hykwk6gzbk-rgb/atwhe-ios/new/main/.github/workflows
2. 文件名填 `build-ipa.yml`
3. 把仓库里 `ci/build-ipa.yml` 的全部内容粘进去
4. Commit changes

完了去 Actions 页，左边就能看到 `build-ipa`。

## 做法 B：给一个带 workflow 权限的 PAT

在 https://github.com/settings/tokens?type=beta 建 fine-grained token：
- Repository access: 选 `atwhe-ios`
- Permissions: `Contents: Read and write`、`Workflows: Read and write`、`Actions: Read and write`

给我之后我直接推上去并触发构建。

## 之后的流程

Actions → build-ipa → Run workflow：
- `bundle_id`：`com.atwhe.ios`
- `signed`：没有证书选 `false`

约 15 分钟，Artifacts 里下 `atwhe-ipa`（约 20 MB）。
未签名包用 Sideloadly / 轻松签 自己签一下就能装。
