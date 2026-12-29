# Signloom Hands · 双手跟练试用版

**[打开双手跟练 · Try it online](https://raw.githack.com/Neutralizer-0618/Signloom-Offline/630244519da015b8594a00d493fc2a5435a6d12b/hands/Signloom-Hands.html)**　·　[离线下载 ZIP · Offline ZIP](https://github.com/Neutralizer-0618/Signloom-Offline/archive/refs/heads/chrisnocaps/hands-preview.zip)　·　[试用反馈 · Feedback](https://github.com/Neutralizer-0618/Signloom-Offline/pull/1)

在线入口通过第三方 Raw.githack 预览本仓库的固定版本 [`6302445`](https://github.com/Neutralizer-0618/Signloom-Offline/commit/630244519da015b8594a00d493fc2a5435a6d12b)。首次如见 **One more step**，点 **Open the page**。进入后会看到「放松双手」，默认使用美国手语、整句演示和第一视角。输入「我想喝水」，点「开始学习」即可试用。

**切换句子**　点「换一句」回到空白输入框，或直接改写原句并回车。也可在「词库」输入「我想学手语」，按回车或点「学习这句」。缺少动作时会标出未收录的词。

Open the online preview and select **Open the page** if prompted. Choose **English** for the English interface. Type **I want to drink water**, then compare the two views. Select **New phrase** to start over, or type in **Library** and press Enter. This preview is served by Raw.githack from a fixed GitHub commit.

[![双手跟练首页，放松双手，第一视角。Signloom Hands opening view.](preview.png)](https://raw.githack.com/Neutralizer-0618/Signloom-Offline/630244519da015b8594a00d493fc2a5435a6d12b/hands/Signloom-Hands.html)

**离线使用**　解压 ZIP，进入 `hands` 文件夹，用 Chrome 或 Safari 打开 `Signloom-Hands.html`。根目录里的 `index.html` 和 `Signloom.html` 仍是原版工作室。浏览器需支持 WebGL 2。GitHub 的 Raw 页面会显示源码，请用上方试用入口。

**Offline**　Unzip the download and open `hands/Signloom-Hands.html` in Chrome or Safari with WebGL 2 enabled. The files in the repository root open the original studio.

## 两分钟试用 · Quick review

| 试用内容 | 操作 | 想了解的问题 |
| --- | --- | --- |
| 我想喝水 · I want to drink water | 选美国手语，播放整句，在「水」暂停并打开「同步对照」。 | 看得清拇指和小指如何接触吗？从「喝」到「水」有没有突然变形？ |
| 我想学手语 · I want to learn sign language | 先逐词，再整句，试试半速和「专练衔接」。 | 哪个词最难跟做？切换手形时有没有互相遮挡？ |
| 请慢一点 · Please slow down | 切到中国手语，从面对面视角观看，再切回第一视角。 | 看完后能跟做吗？还缺哪些日常表达？ |

Try a sentence, pause on a sign, and compare the first-person and face-to-face views. Try a transition at half speed. Switch to CSL and repeat with a phrase you use every day.

请在这次试用的 PR 下留言。可按「手语种类 · 输入原句 · 视角 · 词或秒数 · 看到了什么 · 希望怎样改」描述。画面问题请附设备、浏览器及裁到练习区的截图。评论是公开的，请勿包含个人信息。

Leave feedback on the preview PR. Include the language, phrase, view, sign or timestamp, what happened and what you expected. For visual issues, add your device and browser.

## 贡献与范围 · Credits and scope

- **[Chrisnocaps](https://github.com/Chrisnocaps)** 负责本次双手跟练原型的设计与实现，包括双视角联动、逐词与整句练习、日常对话、手形调整和动作显示修复。开发中使用了 Codex 辅助。
- 基于 [Signloom Offline](../README.md) 的词库与文本处理。保留原项目及素材作者的署名。手模基于 [WillItBlender 的 3D Human Hand Model](https://willitblender.dev/assets/1fda09d0-bcdd-4696-a555-aff3022443ea)（CC0 1.0），网页使用 Three.js。词库参考与许可可在练习页的说明中查看。
- 本页只演示 ASL 和 CSL 的手部动作。部分词会使用指拼。整句由词库动作串联，可能缺少自然手语的语法、表情和身体定位，仍需使用者与老师校核。
- This hands-only prototype links practice signs. It does not capture all grammar, facial expressions or body cues. The original studio and its support for BSL remain available separately.

## 版本隔离 · Isolation

本次试用的新增文件都在 `hands/` 下，原版入口和线上站点保持原样。未合并时可以关闭试用 PR 并删除试用分支。若之后合并，可回退引入该目录的提交。
