# Brücke（桥词）— iOS 原生德英双语背单词应用

> **定位**：以**中文为母语基底**、**主攻德语、兼顾英语同步提升**；围绕**日常口语、德国留学与职场**核心场景，按 **CEFR A1 → A2 → B1 → B2 → C1** 考级路径设计，**v1.0 内置 100 个精编 A1–A2 实战词条**。

---

## 核心特性

1. **英德同源桥接 + 假朋友红牌警示**
   - 标注高地德语辅音推移规律（`p→pf`, `t→ss/z`, `d→t`, `k→ch`, `th→d`）与德语长复合词拆解。
   - 专门隔离并警示最容易被英语误导的 15 个高频假朋友（`bekommen`, `Gift`, `aktuell`, `eventuell`, `Chef`, `Handy`, `Rezept` 等）。
2. **全链路德语词性视觉编码**
   - `der`（海洋蓝）/ `die`（珊瑚红）/ `das`（森林绿）/ `die Pl.`（丁香紫）/ 动词（琥珀橙），复习态支持**防颜色作弊隐藏冠词**，翻转后高亮揭晓并附带构词后缀规律。
3. **主攻德语 + 同步提升英语**
   - 每张卡片包含中文核心释义、英语核心锚点（含音标与朗读）以及职场/口语英语拓展搭配；支持 `德→中英`、`中→德`、`英→德`、`中→英` 四种学习方向切换。
4. **FSRS-4.5 间隔重复引擎 + 原生双语朗读**
   - 纯 Swift 实现 FSRS-4.5 记忆调度算法，支持自定义目标保留率（85%–95%）。
   - 基于 iOS `AVSpeechSynthesizer` 提供德语（正常 / 0.7x 慢速）与英/美式英语离线朗读。
5. **四大输出强化测验**
   - **Der/Die/Das 闪电战**、**德语听写与变音特训**（内置 `ä ö ü ß Ä Ö Ü` 快捷按键与名词大写校验）、**假朋友排雷**、**中→德英双语桥接测**。

---

## 如何在只有 Windows + iPhone 的环境下自签安装？（推荐）

本工程已内置 GitHub Actions 云端打包工作流 [`.github/workflows/build-unsigned-ipa.yml`](.github/workflows/build-unsigned-ipa.yml)，**无需 Mac 电脑**即可自动编译出未签名 `.ipa` 安装包：

### 第 1 步：推送到 GitHub 仓库
在 `BrueckeApp` 目录中初始化 Git 并推送到你的 GitHub 仓库（公开或私有仓库均可，GitHub 每月免费提供 macOS Actions 构建额度）：

```powershell
git init
git add .
git commit -m "Initial Brücke iOS App"
git branch -M main
git remote add origin https://github.com/<你的用户名>/BrueckeApp.git
git push -u origin main
```

### 第 2 步：云端自动编译并下载 `Bruecke-unsigned.ipa`
1. 打开 GitHub 仓库顶部的 **Actions** 页面。
2. 等待 **Build Unsigned iOS IPA** 工作流运行完成（约 3~5 分钟，自动执行 `swift test` 单元测试 + `xcodegen` 生成工程 + `xcodebuild` 编译打包）。
3. 在运行结果页底部的 **Artifacts** 区域下载 `Bruecke-unsigned-ipa` 并解压得到 `Bruecke-unsigned.ipa`。

### 第 3 步：自签安装到 iPhone
使用你习惯的任意自签工具安装 `Bruecke-unsigned.ipa`：
- **Sideloadly（Windows 直接连数据线，最省心）**：拖入 `Bruecke-unsigned.ipa`，输入 Apple ID 即可一键签名安装到 iPhone（需在 iPhone `设置 → 通用 → VPN与设备管理` 中信任开发者证书，并开启 `设置 → 隐私与安全性 → 开发者模式`）。
- **AltStore / SideStore / 爱思助手 / TrollStore（巨魔）**：同样直接导入该 `.ipa` 即可。

> **小提示**：首次在 iPhone 上听到德语朗读时，推荐前往 iPhone `设置 → 辅助功能 → 朗读内容 → 声音 → 德语` 下载 **Anna（增强版）** 或 **Helena（增强版）** 离线语音包，本应用会自动优先调用高质量德语人声！

---

## 如果后续在 Mac 上使用 Xcode 开发

```bash
# 1. 运行核心算法与词库完整性单元测试
swift test

# 2. 生成标准 Xcode 工程（需先 brew install xcodegen）
xcodegen generate

# 3. 打开工程并在模拟器或真机运行
open Bruecke.xcodeproj
```

---

## 后续扩充词库至 B1 / B2 / C1

词库数据全部位于 `Sources/BrueckeCore/Resources/seed_vocabulary.json`：
1. 按相同 JSON 字段添加新词书或词条（`level` 字段已原生支持 `"A1"`, `"A2"`, `"B1"`, `"B2"`, `"C1"`）。
2. 将文件顶部的 `"version"` 数值加 `1`（例如改为 `2`），App 下次启动时 `SeedImporter` 会自动增量导入新词条，**不会覆盖你已有的 FSRS 复习进度与收藏记录**。
