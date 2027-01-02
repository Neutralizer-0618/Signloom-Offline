# 试用前的验证说明

[图文手册](Review.html) · [每轮问题与复测](Iterations.md) · [30 句对话](Everyday.md) · [回到安装说明](../README.md)

## 第 52 轮 · 一起喝杯咖啡

[练习与限制](Coffee.md)　·　[模拟器记录](Evidence/Run52.json)　·　[口语查询](Evidence/CoffeeChecks.json)　·　[离线连续播放](Evidence/CoffeePlayback.json)　·　[Release 资源清单](Evidence/Release.json)

本地词库共 3,532 个可查条目，包含示例和指拼。ASL 有 376 个独立词级动作，CSL 有 263 个。新增 20 条约饭、小聚与聊天练习及 ASL 的 HAPPEN。两种手语的示例都使用自己词库里的动作。

- 在 iPhone 17 Pro 模拟器 iOS 26.5 通过 59 项单元与集成测试、14 项界面测试。另在 17 Pro Max 模拟器实测从输入原句、点短语、切回原分词到换句，截图取自该设备。
- 离线播放器跑了 291 次专项查询，另测 4,572 组句型和反例。补测历史 892 句、1,118 次动作和短语查找、3,578 次指拼选择、326 次邀约、872 次连续查询及 4 次播放。覆盖测试互有重复。
- 单个动作的西语步骤检查包含 717 个演示的 4,302 个标题与说明，去重后 3,511 条文本全部可查。原有 4,168 条语种与界面组合逐项复测通过。
- 真机 iPhone 17 Pro Max 返回同应用标识安装成功。锁屏阻止 Xcode 启动，因此没有本轮真机播放、流畅度或帧率结论。旧版真机结果只适用于相应旧版本。普通版已覆盖临时测试版，未卸载。
- ZIP 中的 iPhone arm64 Release 核对覆盖 20 项引擎资源。打包时去掉了个人签名设置，未附带诊断程序、个人记录、手机标识或个人照片。

## 第 51 轮 · 朋友邀约

[口语邀约和散步](Outings.md)　·　[真机复测](Evidence/iPhone-51.json)　·　[模拟器](Evidence/Run51.json)　·　[Release 构建](Evidence/Release-51.json)

现有 3,511 个可查条目。新增 24 条近义练习。两种手语的词级独立动作数量不变。新增 326 次播放器检查及 856 次组合检查。两项都不能代表真实对话的翻译准确率。

## 第 50 轮 · 历史记录

[新句检索与边界说明](Continuity.md)　·　[真机复测](Evidence/iPhone-50.json)　·　[模拟器](Evidence/Run50.json)　·　[Release 构建](Evidence/Release-50.json)

第 50 轮词库有 3,487 条，可独立练习的词级动作有 ASL 375 个、CSL 263 个。离线 3D 工作室沿用主练习页的解析和动作扩展。以下是旧版本的结果。

## 第 46 轮 · 历史记录

[四语检索和真机详情](SmartSearch.md)　·　[67 项模拟器复测](Evidence/Run46.json)　·　[8 段真机播放](Evidence/iPhone-46.json)　·　[Release 构建](Evidence/Release-46.json)

本轮的 Xcode 工程保留两份原版网页，在原生练习页应用扩展数据。下方此前测试的数字按历史版本保留。

## 版本与范围

这份工程面向 iPhone。首屏采用「你想喝水吗？」的关键时刻，让学习者同时看到手形和眉眼。按整句按钮从开头播放。界面与讲解可切换简体中文、繁體中文、英语和西班牙语，手语单独选择 ASL 或 CSL。默认关注第一视角、面对面与同步对照。

提供的 [hands-preview 分支](https://github.com/Neutralizer-0618/Signloom-Offline/tree/72fb4a296d21fee67e4ab15a51f932aa8358e697)仍是较早的预览。实际采用的是[线上试用页](https://neutralizer-0618.github.io/Signloom-Offline/try/)指向的[含表情版本](https://github.com/Neutralizer-0618/Signloom-Offline/tree/e808a20729c8c11ccc65f81ab92e38f9cad4ad52)。两份原网页按原文件收录。动画和表情由包内 WebKit 播放，SwiftUI 负责原生控件、搜索、课程、学习记录、辨认与面对面文字交流。首屏预览、取景、语气匹配和跟练时长的手机调整只应用于原生练习页，原版工作室可从设置单独打开。

| 独立动作 | ASL | 中国手语 |
|---|---:|---:|
| 词条 | 374 | 262 |
| 指拼单元 | 26 | 32 |
| 数字 | 10 | 10 |
| 陈述 / 是非问对照组 | 31 | 10 |
| 一问一答两句都无需指拼的组数 | 83 / 100 | 74 / 100 |

搜索索引共 3,458 条，包含共享的例句、对话问答、生活用词、餐桌词汇、手势及语气对照。同一词可能出现在多个栏目。可播放的条目包括已有动作的组合和指拼。词库总数不能作为独立手势数量。

## 第 37 轮 · 真机修复

[真机验证](DeviceCheck.md)记录了启动拦截的原因、修复前后的判断、[八段绘制数据](Evidence/iPhone-37.json)及测试范围。使用现有开发签名在 iPhone 17 Pro Max 上更新了同一个 App，测试结束后换回普通开发版。打包用的 Xcode 工程不含个人签名配置。

## 第 38 轮 · 屏幕可见性和模拟器复测

iOS 27.3 的 iPhone 18 Pro 模拟器初跑 72 项，通过 71 项。自动化长时间等待界面快照时，系统网页进程卡在无障碍组件的锁上，手动结束这次模拟器进程后，咖喱猪排饭指拼用例失败。单独执行同一用例通过，新增的三个角度画面检查也通过。合计 73 个不同用例均取得通过结果。没有把第一次失败当作通过。[分次结果](Evidence/Sessions-37.json)和[用例表](Evidence/Cases.csv)保留了两次运行各自的状态。复测没有更改应用代码。

iOS 26.5 的 iPhone 17e 模拟器另跑 6 项。首课、连续换句、指拼、前后台恢复、手脸并排和实际画面检查均通过。该设备仅做了上述定向验证。

## 历史基线 · 第 35 轮应用回归与第 36 轮验证工具

Xcode 27.3（27C47）。两台 iPhone 模拟器分别执行同一套 70 项测试，用时取 Xcode 结果包的各次耗时之和，包含应用启动。测试采用独立的学习档案。

| 机型 | 系统 | 执行批次 | 通过 | 失败 | 跳过 | 用时 |
|---|---|---:|---:|---:|---:|---:|
| iPhone 18 Pro | iOS 27.3 | 7 | 70 | 0 | 0 | 594.67 秒 |
| iPhone 17e | iOS 26.5 | 1 | 70 | 0 | 0 | 583.36 秒 |

每套含 24 项播放器测试、11 项进度测试、4 项词库测试、3 项打包测试、1 项原版工作室测试、27 项界面流程。每套按测试名称与源文件逐个核对。同一项目在两台机器上各做一次，不计为两个不同功能。两份结果中 Xcode 记录的运行警告均为零。

iPhone 17e 还单独切换至深色模式及最大辅助字号（accessibility-extra-extra-extra-large）。testLargeType、testExploreAdaptation、testReadQuizControls 再次运行，3 项通过。它们已包含在上述 70 项中，不重复累计。可查看[练习](Evidence/final-largeType.png)、[设置](Evidence/final-largeSettings.png)、[探索](Evidence/final-largeExplore.png)、[竖屏对话](Evidence/final-dialoguePortrait.png)、[横屏对话](Evidence/final-dialogueWide.png)、[横屏滚动后](Evidence/final-dialogueWideScrolled.png)、[辨认入口](Evidence/final-readButtons.png)与[表情对照](Evidence/final-readComparison.png)。最大字号横屏需要滑动列表，选项卡可以左右滑动。完成后已恢复原字号及浅色模式。

## 如何解读证据

- **Xcode**　[设备汇总](Evidence/Runs-35.json)和[按用例列出的结果](Evidence/Cases-35.csv)保留实际执行时间。共 43 个数据、引擎和包内容用例，27 个界面流程。iOS 27.3 和 iOS 26.5 各跑一遍，覆盖逻辑与 UI 操作。两个系统运行同一批用例。
- **模拟器限制**　iOS 27.3 长时间自动化期间出现过无障碍窗口查询超时。应用主线程采样当时在等事件，单独执行同一测试通过。测试改为逐例退出，并支持分组运行，汇总时核对源文件中的方法名，防止漏跑或重复计数。原始问题与指拼选词问题见第 28、29 轮。
- **真机编译**　用新的构建缓存从解压目录编译 Release。核对 arm64、iPhone 目标、双语声明、最低系统、图标、隐私清单，以及 9 个离线资源的内容。[构建与资源校验](Evidence/Release-38.json)只保留可移交的字段。这里只验证了无签名 Release。第 37 轮在实机上单独用开发签名安装了 Debug，未发布到 App Store 或 GitHub。
- **界面适配**　手机练习页覆盖竖屏、横屏、全屏、深色和大字号。校验可点按的主要操作。未对每个系统版本、每种辅助功能、每个机型作穷举。
- **离线引擎**　独立的浏览器测试切断网络后使用本地文件。通过与 iOS 相同的消息接口驱动播放器。浏览器结果与原生模拟器结果分开记录。

| 检查 | 证据 | 具体判据 |
|---|---|---|
| 双语加载 | [4,168 次](Evidence/catalogue.json) | ASL 1,104 条、中国手语 980 条各用中英文加载。核对动作序列、所属手语、是否指拼、步骤、例句表情类别和范围 |
| 搜索去重 | [最初的差异](Evidence/r32-differences.json) · [现用映射](../Signloom/Engine/SearchMap.json) | 两种界面下逐组核对动作和表情后，合并 217 组重复结果。3 组同名词的表情或完整度提示不同，保留各自入口。对话角色与各分类列表仍完整 |
| 情景练习 | [30 句及自由输入](Everyday.md) | 每句中英文 × 两种手语，切词、定位第三步、换视角，检查整句与逐词切换。另加 5 条自由输入 × 两种手语 |
| 问答覆盖 | [100 组中英文对话](Evidence/Conversations.csv) | 逐对核查问答均有对方的编号。ASL 83 组、中国手语 74 组不含指拼，两种手语同时满足的有 65 组。聊天近况 15 / 17 组同时满足，点餐口味仅 4 / 15 组。每组保留手形、表情、语义的人工复核栏，尚未由教师填写 |
| 表情对照 | [164 个样本](Evidence/contrasts.json) | 41 组 × 陈述 / 问句 × 中英文。同组同语种的手势编号和对照时刻一致。按语种检查表情起止 |
| 手部渲染 | [关键帧明细](Evidence/Sweep.csv) · [汇总](Evidence/sweep.json) | 684 个动作 × 两个视角 × 三个步骤。校验可见像素、当前动作、手语、步骤与图形上下文 |
| 手部取景 | [7 词前后](Evidence/framing.csv) · [动画采样](Evidence/motion.json) | 两侧手臂可能从画面边缘进入。边缘有像素不等同手形缺失。对 7 个词和 4 个句子做三种视角下的 1,257 次连续取样 |
| 表情与手不重叠 | [48 个布局](Evidence/r24-layout.json) | 核对头像和画布包围框，确认头像在屏内、手有可见像素、双视角都显示手势 |
| 三轮跟练 | [三档计时](Evidence/timers.json) | 首屏例句约 7.8 秒。1×、0.5×、0.25× 每次跟练分别留出 8、16、32 秒。可提前点勾继续 |

[第 36 轮的原始报告](Evidence/Release-36.json)核对了工程解压和复建。第 37 轮为更新后的便携工程单独保存了构建基线。报告中 totalFileBytes 是第一次本地构建的观测值。不同工作目录下链接信息包含的路径长短不同，可能改变总字节数。对相同 Xcode、相同设置的未签名 arm64 Release，Tools/verify-release.py 对比这些[可复核的字段](Evidence/Release-46.json)，包括程序实际加载的各段内容和离线资源。换编译器、修改代码或设置个人签名后，需要建立新的基线。

系统构建日志可能有 App Intents 元数据跳过提示，项目未接入该框架。Xcode 的运行警告计数以结果包为准，控制台系统诊断和自动化断言分开看。

## 教学和沟通边界

把手机交给朋友前，先问对方偏好的交流方式。可以用文字、示范、纸笔或双方熟悉的手语。交流页支持换人、放大和旋转文字。未知词、地名、姓名或精确时间优先保留原文。

参考 [Lingvano 的对话练习](https://www.lingvano.com/asl/)组织问题与回答两种角色，参考 [Duolingo 的复习入口](https://blog.duolingo.com/guide-to-duolingo-practice-hub/)让错题和自评进入复习。收藏只是保留内容。自评「记住了」后按 1、3、7、14、30 天安排复习，提前复习不跳级。

表情素材是网站的示意头像。表情与动作在同一时间轴上，可以暂停、拖动或放大。练习规则参考 [ASL University 的是非问](https://www.lifeprint.com/asl101/pages-layout/yesnofacial%20expression.htm)、[疑问词及问候语](https://www.lifeprint.com/asl101/topics/wh-questions-in-asl.htm)、[Lin 关于中国手语疑问句的研究](https://www.benjamins.com/catalog/sll.19001.lin)与 [Yang 和 Fischer 关于否定的研究](https://benjamins.com/catalog/sll.5.2.05yan)。复杂句、缺词或需要指拼时会给出保守提示。上述参考资料无法为每条演示背书。

这些检查不能判断手形、位置、运动轨迹、面部和身体语法是否符合自然表达。日常样本也不代表全部常用语。发布前建议请分别熟练使用 ASL 和中国手语的聋人教师，按具体情境核对手势与语义，特别是地域变体和非手部信号。没有使用摄像头识别或真人动作评分。

## 复现

使用 Xcode 选择一台 iPhone 模拟器，按 ⌘U。测试使用临时学习档案与示例消息。开发辅助命令只用于复测，不影响直接在 Xcode 运行。

- 需要分开执行时，先启动一个 iPhone 模拟器。用 `xcrun simctl list devices booted` 找到它的标识，然后在工程目录运行 `python3 Tools/run-suite.py <模拟器标识> <新报告名>`。程序只选择已启动的 iPhone 模拟器。用新报告名保留之前的结果。
- 用 `python3 Tools/report-tests.py <第一组结果> <第二组结果>` 生成不含设备标识的结果。分组运行时，脚本最后会给出以加号连接的标识。默认执行的测试只写入 .qa 隐藏目录。手动重新生成结果表会覆盖 Docs/Evidence 中的对应文件。
- 浏览器复测另需 Node、Playwright 和 Chrome。先运行 `node Tools/library-test.cjs`，其余脚本为 everyday-test、contrast-test、layout-test、hand-sweep、motion-test、timer-test 和 player-test，扩展名均为 .cjs。Xcode 目标没有这些依赖。
- 用 `python3 Tools/review.py` 从已有记录、课程索引和测试结果生成图文手册及空白问答核对表。浏览器断网测试可用 `node Tools/review-test.cjs` 执行，覆盖四个尺寸、切换场景、勾选、试用笔记文本导出、含指拼筛选和记录搜索。先另存填写过的表格，重新生成时会覆盖核对表。
- 词库数据已内置。Tools/export-index.mjs 仅在维护者有网站原始制作目录时用于更新数据。Tools/project.py 用于重新生成工程，会重写项目和共享方案。普通试用不需要运行它，尤其是已设置个人签名时。
- 两个原始 HTML 文件及许可来自上述指定版本。后续更新网页资源时需重新核对指纹、每处替换和全量用例，避免错误版本和界面控制混用。
