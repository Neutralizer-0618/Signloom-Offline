# Signloom Hands · 3D 双手跟练

**[Try ASL with face cues](https://neutralizer-0618.github.io/Signloom-Offline/try/)** · [Open 3D hand practice](https://neutralizer-0618.github.io/Signloom-Offline/hands/Signloom-Hands.html) · [中文界面与中国手语](https://neutralizer-0618.github.io/Signloom-Offline/hands/Signloom-Hands.html?ui=zh#csl) · [Download HTML / 离线下载](https://github.com/Neutralizer-0618/Signloom-Offline/raw/refs/heads/main/hands/Signloom-Hands.html) · [Studio / 原版工作室](https://neutralizer-0618.github.io/Signloom-Offline/)

The first visit opens in English with ASL, Sentence and First person selected. Press **Play** to start **Do you want water?** from the first sign. Compare **Statement** with **Yes / No**, or try **Where?** and **Negative**. Enter your own phrase and select **Start**. Choose **Compare** to see both views. Choose **New phrase** to start over, or type in **Library** and press Enter.

Select **中文** or **English** to change the interface without changing the selected sign language, text or practice progress. Your browser remembers this preference when storage is available. A link with `?ui=en` or `?ui=zh` overrides the display preference for that visit. Choose **ASL** or **CSL** separately. For BSL, use the original studio.

首次打开默认使用英文界面、美国手语、整句演示和第一视角。点 **▶** 从头播放例句，留意动作旁的表情提示。点右上角的 **中文** 可切换界面，再选 **中国手语** 即可练习 CSL。输入「我想喝水」，点「开始学习」。切换界面语言不会改变所选手语、输入文字或练习进度。浏览器允许存储时会记住语言偏好。

**切换句子**　点「换一句」回到空白输入框，或直接改写原句并回车。也可在「词库」输入「我想学手语」，按回车或点「学习这句」。缺少动作时会标出未收录的词。

[![Signloom Hands showing the face cue for an ASL question.](../docs/face-cues.jpg)](https://neutralizer-0618.github.io/Signloom-Offline/try/)

**Offline**　Open the downloaded `Signloom-Hands.html` in a WebGL 2 browser such as Chrome or Safari. The file contains the model and practice materials. If you downloaded the repository ZIP, extract it and look in the `hands` folder.

**离线使用**　在支持 WebGL 2 的 Chrome 或 Safari 中打开下载的 `Signloom-Hands.html`。如下载的是整个项目的 ZIP，请先解压，再打开 `hands` 文件夹里的网页。根目录的 `index.html` 和 `Signloom.html` 仍是原版工作室。

## 两分钟试用 · Quick review

| 试用内容 | 操作 | 想了解的问题 |
| --- | --- | --- |
| 你想喝水吗？ · Do you want water? | 比较陈述和是非问，拖动进度条。 | 扬眉的时机自然吗？你会在哪个动作开始或结束？ |
| 我想喝水 · I want to drink water | 选美国手语，播放整句，在「水」暂停并打开「同步对照」。 | 看得清拇指和小指如何接触吗？从「喝」到「水」有没有突然变形？ |
| 我想学手语 · I want to learn sign language | 先逐词，再整句，试试半速和「专练衔接」。 | 哪个词最难跟做？切换手形时有没有互相遮挡？ |
| 请慢一点 · Please slow down | 切到中国手语，从面对面视角观看，再切回第一视角。 | 看完后能跟做吗？还缺哪些日常表达？ |

Try a sentence, pause on a sign, and compare the first-person and face-to-face views. Try a transition at half speed. Switch to CSL and repeat with a phrase you use every day.

可在 [PR #1](https://github.com/Neutralizer-0618/Signloom-Offline/pull/1) 下反馈。可按「手语种类 · 输入原句 · 视角 · 词或秒数 · 看到了什么 · 希望怎样改」描述。画面问题请附设备、浏览器及裁到练习区的截图。评论是公开的，请勿包含个人信息。

Use **Give feedback** in the player to respond privately, or leave a public comment on [PR #1](https://github.com/Neutralizer-0618/Signloom-Offline/pull/1). Include the language, phrase, view, sign or timestamp, what happened and what you expected. For visual issues, add your device and browser.

## 贡献与范围 · Credits and scope

- **[Chrisnocaps](https://github.com/Chrisnocaps)** 负责本次双手跟练原型的设计与实现，包括双视角联动、逐词与整句练习、日常对话、手形调整和动作显示修复。开发中使用了 Codex 辅助。
- 基于 [Signloom Offline](../README.md) 的词库与文本处理。保留原项目及素材作者的署名。手模基于 [WillItBlender 的 3D Human Hand Model](https://willitblender.dev/assets/1fda09d0-bcdd-4696-a555-aff3022443ea)（CC0 1.0），网页使用 Three.js。词库参考与许可可在练习页的说明中查看。
- 本页演示 ASL 和 CSL 的手部动作，并为部分短句提供表情提示。部分词会使用指拼。整句由词库动作串联，可能缺少自然手语的语法、表情和身体定位，仍需使用者与老师校核。
- The player links practice signs with rule-based face cues for selected examples. These cues await review by Deaf teachers. It does not capture all grammar, facial expressions or body cues. The original studio and its support for BSL remain available separately.

## Rebuilding the web player

The standalone 3D page includes the lesson planner and additional hand movements from [the iOS project at f7e8adf](https://github.com/Neutralizer-0618/Signloom-Offline/tree/f7e8adfcef54144cf26629ef978c076e5aeaf5c0/Signloom-iOS). It keeps the web controls and marks unmatched terms for review. The native app separately supports pronunciation lookup. A phrase may use multiple signs or English fingerspelling when an exact movement is unavailable.

From the repository root, run `python3 tools/build-hands.py /path/to/Signloom-iOS` with that checkout. Run `python3 face-cues/sync.py --check`, `node tests/studio-asl.cjs` and `node tests/hands-asl.cjs`. The last test needs Playwright and local Chrome. The generated page works offline without any of these tools.
