# 一句话，分三段练

在「练习」粘贴下面的句子，点输入框右边的箭头。输入框保留你写的原话。

> let's grab a coffee in the afternoon to talk about what happened recently.

| 点这段原文 | 练习意思 | 从第几个动作开始 |
| --- | --- | --- |
| in the afternoon | 下午 | 1 |
| grab a coffee | 一起喝咖啡 | 2 |
| talk about what happened recently | 聊聊最近发生的事 | 6 |

点短语可以直接定位。播放时高亮跟随动作。点「查看原分词」可对照旧的逐词查找，点「恢复匹配」回到短语。这里的分段是学习辅助，开始位置不代表播放会自动停在该段末尾。

[查看练习首页](Evidence/v52-coffeeLesson.png)　[跳到聊天话题](Evidence/v52-coffeeTopic.png)

## 两种手语分别能练到哪里

- **美国手语**有 8 个练习动作。顺序为 AFTERNOON · WE · TOGETHER · DRINK · COFFEE · CHAT · RECENT · HAPPEN。新增的 HAPPEN 用两只手平行伸食指，掌心向上再转向下。手形与方向参考 [HandSpeak 的 HAPPEN 词条](https://www.handspeak.com/word/984/)。为看清手指，这个动作单独调高了观察角度。
- **中国手语**用 7 个现有动作。最后一段以「聊天、最近」练习「聊近况」，会丢失「发生了什么事」的具体含义。尚未加入独立的中国手语「发生」动作。两种手语分别取本语种的动作。
- **表情**跟随外层句意。原句是建议，what 引出聊天内容。单独查 ASL 的 What happened recently? 时才给出对应的特殊疑问提示。参考 [HandSpeak 的嵌入式疑问句示例](https://www.handspeak.com/topic/174/)和 [ASL University 的 CHAT 教学](https://www.lifeprint.com/asl101/pages-signs/c/chat.htm)。
- **使用范围**是离线规则与近义词序练习。短语和动作组合还需要熟练的手语使用者审阅。不能以无指拼或能播放来推断译文正确。人名、陌生话题和未覆盖的词可能仍然指拼。与朋友确认具体事件、地点和时间时可以用「给朋友看」显示原话。

### HAPPEN 的三个时刻

下图取自本地离线 3D 播放器。每张图上方为自己跟做，下方为面对面观察。

| 掌心向上 | 双手一起转动 | 掌心向下 |
| --- | --- | --- |
| ![起势](Evidence/v52-happen-0.png) | ![中间](Evidence/v52-happen-1.png) | ![结束](Evidence/v52-happen-2.png) |

## 用不同的说法试一试

| 试着输入 | 观察什么 |
| --- | --- |
| Let's catch up over coffee this afternoon. | 先看今天下午，再看喝咖啡和聊近况。 |
| Let's get a coffee on Friday and talk about what happened on Monday. | 周五是见面时间，周一属于聊天话题。 |
| Wanna grab lunch and talk about work? | 午饭和工作，外层是一个是非问句。 |
| Let's not get coffee today. | 保留否定。 |
| Grab the coffee mug. | 取杯子不会触发一起喝咖啡。 |
| Let's catch up on work. | 保留查词或拼读，不要照着「叙旧」练。 |
| 下午一起喝杯咖啡，聊聊最近發生的事吧。 | 可用简体或繁体输入。 |
| ¿Quieres tomar un café y hablar de lo que pasó recientemente? | 西语邀约，也能切换手语语种。 |

## 这轮如何检查

1. **先复现**。旧版整句在 ASL 将 grab、to、about 和 happened 送去逐字母拼读，单独查短句却能识别。新版同时处理邀约、时间、活动、话题。缺少尾句时保留原文走查词与拼读，避免只教会前半句。
2. **改变条件**。把独立准备的 [52 句测试材料](Evidence/CoffeePrompts.json)作为调试集，包含 37 句约饭、喝咖啡或聊天，以及 15 句取物、婉拒等对照。调试后再用同一批句子复测。两种手语各检查一次，37 句都命中了规定的活动或话题关键词，15 句都没触发一起喝咖啡的误判。仍有部分语义只能靠指拼或原文保留，例如工作邮件和具体菜名。自动检查只验证选定关键词及误触发，不能衡量真实翻译准确率。

| 37 句正例 | 整句未用字母 | 含指拼 |
| --- | ---: | ---: |
| ASL | 31 | 6 |
| CSL | 20 | 17 |

3. **对照顺序与画面**。播放器另做 23 项动作顺序、提问和否定检查，以及 164 项词库例句、保留未知词和反例检查。[逐条结果](Evidence/CoffeeChecks.json)保存了标识、语气、是否含指拼及原句的分段。4,572 个程序生成的组合另测日期位置、邀约、话题、词组边界与手语语种，不能算作 4,572 个新增词条。
另用桌面离线播放器连续播完原句三次。ASL 的第一视角、面对面均为 15.8 秒，CSL 同步对照为 14.9 秒。三遍均逐一高亮了全部动作，未记录 WebGL 错误。详见[播放记录](Evidence/CoffeePlayback.json)。

4. **回看旧例句**。892 条历史输入中，有 7 条参考序列经过单独核对后更新。涉及午饭邀约、明早喝茶、改天吃饭各两种手语，以及冰咖啡在 CSL 里用「冰」表达。可对比[上版序列](Evidence/LessonChecks-51.json)与[本版序列](Evidence/LessonChecks.json)。旧版其他样本保持原动作顺序。
5. **可复测**。在工程根目录准备好 Node.js、本机 Chrome 及 Playwright 后运行下列命令。iPhone 上练习不需要这些工具。

```sh
mkdir -p .qa
node Tools/coffee-combinations.cjs
node Tools/coffee-test.cjs
node Tools/coffee-playback.cjs
node Tools/smart-test.cjs
node Tools/grammar-test.cjs
node Tools/outing-combinations.cjs
```

Xcode 可单独运行 `EngineTests.testInvitationAndEmbeddedTopic` 和 `FlowTests.testCoffeePhrasePractice`。两项分别检查实际播放器和原生界面，包括保留原文、查看原分词、点短语跳转和换句清除旧提示。
