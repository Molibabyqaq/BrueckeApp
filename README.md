# Brücke（桥词）｜用中文和英语学德语

[**下载 v1.1.0 未签名 IPA**](https://github.com/Molibabyqaq/BrueckeApp/releases/download/v1.1.0/Bruecke-unsigned.ipa) · [版本说明](https://github.com/Molibabyqaq/BrueckeApp/releases/tag/v1.1.0) · [历史版本](https://github.com/Molibabyqaq/BrueckeApp/releases)

适用于 iOS / iPadOS 17.0 及以上。下载后可直接将 `Bruecke-unsigned.ipa` 导入自签工具，无需解压或自行编译。

桥词面向有英语基础的中文母语学习者。内置 100 个 A1–A2 词条，用英语同源词帮助记忆德语，再通过日常对话、校园和职场故事练习听说。

## v1.1.0 新增功能

- **分级读本**　从《柏林的新清晨》到《第一场德国公司面试》，6 篇故事支持蓝红音节标注、三档语速、逐句重听和重点词练习。
- **随身听与跟读**　按词书、收藏或错词循环播放。跟读例句后，可对照语音识别结果查看逐词匹配情况。首次使用跟读时需允许麦克风和语音识别权限。
- **复习与显示**　左滑闪卡再背，右滑标记认识。支持错词集中练习、自选字号和深浅色主题。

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
   - 基于 iOS `AVSpeechSynthesizer` 提供德语（三档语速）与英/美式英语离线朗读。
5. **四大输出强化测验**
   - **Der/Die/Das 闪电战**、**德语听写与变音特训**（内置 `ä ö ü ß Ä Ö Ü` 快捷按键与名词大写校验）、**假朋友排雷**、**中→德英双语桥接测**。

---

## 在 Windows 上给 iPhone 自签安装

1. [下载 IPA 安装包](https://github.com/Molibabyqaq/BrueckeApp/releases/download/v1.1.0/Bruecke-unsigned.ipa)，保存到电脑。
2. 用数据线连接 iPhone，在 Sideloadly 中选择设备，拖入 IPA，使用自己的 Apple 账户签名并安装。
3. 按手机提示在「设置 → 通用 → VPN 与设备管理」中信任对应的开发者证书。如提示需要开发者模式，在「设置 → 隐私与安全性」中开启并按提示重启。

> **小提示**：首次在 iPhone 上听到德语朗读时，推荐前往 iPhone `设置 → 辅助功能 → 朗读内容 → 声音 → 德语` 下载 **Anna（增强版）** 或 **Helena（增强版）** 离线语音包，本应用会自动优先调用高质量德语人声！

---

## 从源码自行构建（可选）

本工程已内置 GitHub Actions 云端打包工作流 [`.github/workflows/build-unsigned-ipa.yml`](.github/workflows/build-unsigned-ipa.yml)，**无需 Mac 电脑**即可自动编译出未签名 `.ipa` 安装包：

### 第 1 步：推送到 GitHub 仓库
在 `BrueckeApp` 目录中初始化 Git 并推送到你的 GitHub 仓库：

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
2. 等待 **Build Unsigned iOS IPA** 工作流运行完成（自动执行 `swift test` 单元测试 + `xcodegen` 生成工程 + `xcodebuild` 编译打包）。
3. 在运行结果页底部的 **Artifacts** 区域下载 `Bruecke-unsigned-ipa` 并解压得到 `Bruecke-unsigned.ipa`。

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
