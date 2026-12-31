# Signloom · Offline Signing Studio 2.0

**[Try ASL with face cues](https://neutralizer-0618.github.io/Signloom-Offline/try/)** · [2D studio](https://neutralizer-0618.github.io/Signloom-Offline/) · [Download Signloom.html](https://github.com/Neutralizer-0618/Signloom-Offline/raw/refs/heads/main/Signloom.html) · [简体中文](README.zh-CN.md) · [Send private feedback](https://docs.google.com/forms/d/e/1FAIpQLSdrw2TUuxfJl4pZ7hjx17J7G0UuLERHxyn4YRcWcM23tD3BMw/viewform?usp=pp_url&entry.116500054=Signloom&hl=en)

Open the [ASL demo](https://neutralizer-0618.github.io/Signloom-Offline/try/) and press **Play** to practice **Do you want water?** from the beginning. Compare **Statement** and **Yes / No** to see the eyebrow cue change while the signs stay the same. The demo opens in English with 3D hands and falls back to the 2D studio if WebGL 2 is unavailable. No account or installation is required.

The animated face and short instructions follow the current sign in both players. They cover selected ASL and CSL examples. The cues are rule-based and still need review by Deaf signers and teachers. If you sign ASL, please tell us which cue you would change and where it should start or stop.

[![ASL practice showing the raised-brow cue on Water](docs/face-cues.jpg)](https://neutralizer-0618.github.io/Signloom-Offline/try/)

## Practice your own sentence

Type a sentence in English or Chinese and follow an animated figure one sign at a time. Practice American Sign Language (ASL), British Sign Language (BSL), or Chinese Sign Language (CSL). Slow down a movement, mirror the figure, or jump back to a sign you want to repeat.

[Open 3D hand practice](https://neutralizer-0618.github.io/Signloom-Offline/hands/Signloom-Hands.html) · [Guide and offline download](hands/README.md). For ASL and CSL, follow the hands from your own perspective or compare both views.

[![Signloom showing the ASL practice sentence “I want to learn sign language.”](docs/preview.png)](https://neutralizer-0618.github.io/Signloom-Offline/)

1. [Open the 2D studio](https://neutralizer-0618.github.io/Signloom-Offline/). No download or account is required.
2. Choose a **Sign language**. The default is American Sign Language.
3. Enter **I want to learn sign language.** and select **Convert & play**.
4. Click any word in **Sequence** to replay from that point. Choose **0.5×** to study hand shapes or **Mirror** to flip the view.

## Display language and signing language

The interface opens in English on your first visit. Your browser remembers your choice when storage is available. Select **中文** at the top right to switch to Simplified Chinese, then **English** to switch back. Your text and signing language stay the same. Use the **Sign language** menu to switch between ASL, BSL, and CSL.

Open or share a preset below. For offline use, append the same query to the local file address.

| Option | Display | Signing language |
| --- | --- | --- |
| [`?ui=en&lang=csl`](https://neutralizer-0618.github.io/Signloom-Offline/?ui=en&lang=csl) | English | Chinese |
| [`?ui=zh&lang=csl`](https://neutralizer-0618.github.io/Signloom-Offline/?ui=zh&lang=csl) | Simplified Chinese | Chinese |
| [`?ui=en&lang=bsl`](https://neutralizer-0618.github.io/Signloom-Offline/?ui=en&lang=bsl) | English | British |

## Practice offline

[Download Signloom.html](https://github.com/Neutralizer-0618/Signloom-Offline/raw/refs/heads/main/Signloom.html) and open it in Chrome or Edge. If you downloaded a ZIP, extract it first. The file includes the animations, fingerspelling diagrams, and sample recordings. You can practice without a network connection. Your practice text stays in your browser in both versions.

External references and **Feedback** require an internet connection. The feedback link opens Google Forms in a new tab without sending your practice text. Other visitors cannot see your responses.

For unfamiliar words, Signloom tries to fingerspell a gloss, spelling, or transliteration. Some symbols may remain unchanged. The 2D figure approximates hand orientation and movement. The face guide cannot show all facial grammar, mouth movements or body positions. Generated sequences are practice aids and may contain errors. For accurate communication, consult a fluent signer or qualified interpreter.

## Updating the face guide

Edit the shared HTML, CSS and JavaScript in [face-cues](face-cues/). Run `python3 face-cues/sync.py` from the repository root to update the embedded copies in both studio files and the 3D player. Run `python3 face-cues/sync.py --check` to verify them. Each player works offline on its own.

## Credits

This edition uses the original offline package with an English-first interface and updated instructions. `Signloom.ico` is derived from the embedded application icon. See [QuickStart.txt](QuickStart.txt) for bilingual instructions and [LICENSE](LICENSE) for the original software license. Third-party recordings, diagrams, fonts, and other materials retain their own licenses. Open the credits and license links in the app footer for attribution.
