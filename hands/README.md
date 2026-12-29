# Signloom Hands · 双手跟练试用版

**[下载离线练习页 · Download HTML (14 MB)](https://github.com/Neutralizer-0618/Signloom-Offline/raw/refs/heads/chrisnocaps/hands-preview/hands/Signloom-Hands.html)**

保存 `Signloom-Hands.html` 后，用支持 WebGL 2 的 Chrome 或 Safari 打开即可。若进入 GitHub 文件页，点 **Download raw file**。模型、词库和播放器都在这一个文件里，无需安装软件或启动服务器。

Save [Signloom-Hands.html](Signloom-Hands.html) and open it locally in Chrome or Safari with WebGL 2 enabled. Select **English** to change the interface. Select **ASL** or **CSL** separately to change the signing language.

![同一个「水」手形，左边是第一视角，右边是面对面视角。Two synchronized views of ASL WATER.](preview.png)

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
