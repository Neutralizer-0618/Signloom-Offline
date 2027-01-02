# Signloom 第 46 轮 · 如何试用与判断结果

**练习入口**　打开右上角设置，选「界面与讲解」和「示范形象」。主练习页、探索、复习和交流可切换简体中文、繁體中文、English、Español。老师形象可选男生、女生。两种头像共用眉眼、嘴部和头部的动作时机。切换形象不会改变要学的手势。打开「显示表情提示」后，可点头像放大或将手势与头像并排。

[西语设置](Evidence/v46-SpanishPreferences.png)　·　[女生与问句](Evidence/v46-Spanish.png)　·　[繁体中文](Evidence/v46-Traditional.png)　·　[手脸对照](Evidence/v46-handAndFace.png)

**课程语言**　ASL 和 CSL 各有一套手势。界面语言只负责文字、检索和讲解。提供繁体中文和拉美西班牙语界面，未增加台湾手语、香港手语、西班牙或拉丁美洲各国手语课程。繁体显示采用系统简繁转换，加入部分港澳台常用输入，如「捷運」「飲水」「返屋企」。地方口语和多义字仍可能有误。设置中的原版 2D、3D 网页工作室沿用网站的中英文及原有动作库，新增课程、头像和匹配功能请在 App 主练习页体验。

## 五分钟试用

1. 输入「我希望雨不停的下」，查看句意提示，再点“查看原分词”和“恢复匹配”。观察最后一个动作。换成「我希望雨停下来」作对照。[中文示例](Evidence/v46-smartRain.png)
2. 对照「我不希望明天下雨」与「我希望明天不下雨」。前者否定愿望，后者否定下雨。两者即使日常会用于相近场景，也不能简单删掉一个“不”。尝试「我想你明天来」，若实际想说“我觉得”，可以选择另外的理解。
3. 选西语界面，键入 “Espero que siga lloviendo” 和 “Ojalá deje de llover”。切换手语语种后再看一次。西语输入支持课程名称和一组常用句式，课程标题、动作步骤和表情提示有西语讲解。随意长句仍会出现未识别内容。[西语示例](Evidence/v46-SpanishRain.png)
4. 比较「你想喝水。」和「你想喝水吗？」。在表情对照里观察眉毛什么时候变化。打开面对面模式，试着先看懂问题，接着切换第一视角练回答。头像演示选定的语法表情，不能根据文字判断说话人的全部情绪。
5. 输入日常场景，例如「你最近在看什么剧？」「这趟车到机场吗？」。检查哪些词需要指拼。需要立即与人沟通时，可以用「给朋友看」展示原文。人名、否定、时间、数量和地点尤其值得核对。

## 检索与手势之间的处理

- 保留原文，另建检索形式。选择词库项时优先使用条目标识，避免同形词换成别的义项。西语常用句先对齐一个已支持的语义，再交给目标手语的动作规划器。
- 对可完整匹配的句型，识别人物、时间、意愿、动作、对象、疑问词和否定范围。两个语种分别查手势。例句中的「回家」在 CSL 可用一个动作，ASL 练习拆分为移动和目的地。其他句子可能有多种自然表达方式。代码见 [SentencePlan.js](../Signloom/Engine/SentencePlan.js)。
- 其余内容用整句、短语和同义表达检索。对明确名字和引号中的文字保留原始查询。遇到未知词显示缺口，部分内容用英语字母或汉语拼音指拼。指拼是一种练习辅助，无法验证整个句子的自然度。[SmartSearch.js](../Signloom/Engine/SmartSearch.js) 与 [原生界面和索引](../Signloom/Core/Content.swift)
- 本地规则全程离线。用户句子不需要交给外部翻译服务。收藏及最近练习留在设备上，交流页的临时对话不写入练习历史。

## 词库和外部对照

| 项目 | 数量 | 范围 |
|---|---:|---|
| 可检索条目 | 3,458 | 旧库 1,405 条，新增 30 个单词动作、61 条练习、1,962 条指拼词汇。包含不同场景和重复义项 |
| ASL 单词动作 | 374 | 旧版 347，新增 27 |
| CSL 单词动作 | 262 | 旧版 259，新增 3 |
| 字母与数字 | 78 | ASL 26 个字母，CSL 32 个指拼单元，各 10 个数字 |
| 英文到西语的步骤文案 | 3,493 | 714 组动作，每组三步的标题与说明共 4,284 处，去重后统计 |

对照 [ASL University 的 100 个初级词](https://www.lifeprint.com/asl101/pages-layout/testfirstonehundredsigns.htm)，为每个目标选定一个练习义项，100 个都能关联到 ASL 动作标识。这项检查没有验证所有义项、地域变体或动作质量。

用 [VOA Learning English Word Book](https://learningenglish.voanews.com/a/voa-word-book/6607229.html) 第 12 至 89 页提取、规范化后的 1,544 个单词形式检查索引，忽略大小写，按条目首选命中类型去重。ASL 254 个可对应单动作，CSL 189 个可对应单动作。其余主要依靠指拼词汇，另有少量动作组合和字母。两个索引各能命中 1,544 项。这个对照衡量检索入口，不能推出词汇量超过其他平台。场景设计还参考了[美国国务院日常英语会话](https://americanenglish.state.gov/resources/everyday-conversations-learning-american-english)。

对照动作和表情时使用了 [ASL University 的句法讲解](https://www.lifeprint.com/asl101/pages-layout/syntax.htm)、[是非问句](https://www.lifeprint.com/asl101/pages-layout/yesnofacial%20expression.htm)、[疑问词问句](https://www.lifeprint.com/asl101/topics/wh-questions-in-asl.htm)、[RAIN](https://www.lifeprint.com/asl101/pages-signs/r/rain.htm)、[Handspeak 的 HOPE](https://www.handspeak.com/word/1052/) 和 [CONTINUE](https://www.handspeak.com/word/472/)。中文参考[教育部国家通用手语资料](https://www.moe.gov.cn/jyb_xwfb/s271/201805/t20180521_336624.html)、[词典资料](https://github.com/tuzengji/chinese-sign-language-dictionary/tree/81973a0094480b41a7651c90e81047c30f874853)、[中国手语语序研究](https://www.lingref.com/bucld/49/BUCLD49-58.pdf)和[问句研究](https://www.benjamins.com/catalog/sll.19001.lin)。见[研究依据和不能外推的部分](CSL.md)。教学动作和例句均待熟练、使用相应地区手语的聋人教师复核。

## 自测结果如何读

从生活对话 128 组、易错句 15 组、补充练习 48 组、最后抽查 32 组组成 223 组中英文输入。两种文字各在两种手语中运行一次，共 892 次。发现漏词后补过规则，以下属于回归测试，不能作为陌生句子的准确率或高频排行。

| 输入与课程 | 无指拼 | 用到指拼 | 仍缺动作 |
|---|---:|---:|---:|
| 中文 → ASL | 163 | 60 | 0 |
| 英文 → ASL | 131 | 92 | 0 |
| 中文 → CSL | 140 | 83 | 0 |
| 英文 → CSL | 110 | 113 | 0 |

[完整输入、动作顺序及指拼标记](Evidence/LessonChecks46.json)记录逐例结果。共 544 次不依赖指拼，348 次仍用到指拼。另有 30 句短句专项，ASL 28 句和 CSL 26 句无需指拼。还有 2,158 个按规则组合的结构检查，不能算作额外的真实对话。

- Xcode 在 iPhone 17e 模拟器 iOS 26.5 完成 51 项单元和播放器集成测试。12 组句意 × 4 种输入文字 × 2 种手语共 96 次，分别核对同一目标手语里的动作序列。核心界面复测覆盖反复换句、语言与头像、表情同步、原句比对和三个视角的手部可见性。
- [iPhone 17 Pro Max 两轮诊断](Evidence/iPhone-46.json)使用相同应用标识和临时档案。两轮均验证西语、繁体中文和女性形象，32 个句式断言、48 次快速换句和 6 次形象切换全部通过。8 段整句在有 WebGL 绘制的帧上测得 59.9–60.0 帧每秒，最长绘制间隔 28 毫秒，未观察到图形上下文丢失。没有测试持续发热、旧设备或所有屏幕尺寸。测试结束后原位安装正常开发版，确认课程就绪并正常启动。
- [新增动作抽帧](Evidence/AddedHands.json)的 270 张画面都有手。触边包含手腕或小臂，不能据此断言所有手指、关节和相互遮挡都正确。便携工程通过 [arm64 Release 和 16 个离线资源校验](Evidence/Release-46.json)，签名另由本机 Xcode 管理。

### 如何复查

在模拟器中用 Xcode 运行 SignloomTests 与 SignloomUITests。工程无需另装依赖。额外的离线作者检查在工程根目录运行。语法测试只用 Node.js，其他脚本需要本地 Playwright 与 Chrome。脚本会创建或使用临时的 `.qa` 目录。

```sh
mkdir -p .qa
node Tools/grammar-test.cjs
node Tools/library-test.cjs
node Tools/smart-test.cjs
node Tools/spanish-test.cjs
node Tools/avatar-test.cjs
node Tools/hand-sweep.cjs --added
node Tools/everyday-test.cjs
```

