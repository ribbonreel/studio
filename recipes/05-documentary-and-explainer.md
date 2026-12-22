# 05 · 人文纪录片与知识科普快评

[← 返回菜谱目录](./README.md)

---

## 9. 人文美食、历史与一线实勘纪录片

- **输入方式**：纯一句话 · 零素材（如有现场空镜或实拍特写，也可放 `./inbox/` 混编）
- **参考成本**：官方模型直连零抽成；通过 `hunt_audio` 检索免版权纯器乐配乐为 ¥0
- **适用题材**：人文美食纪录片（`food_humanistic_documentary`）、匠人手艺（`craft_mastery`）、一线实勘（`field_inspection_expose`）
- **核心能力**：
  - 旁白语速门禁控制在 **2.0–3.6 字/秒**（5 秒镜头约 12–16 字），留足画面呼吸感，不把纪录片读成急促口播；
  - 自动从免版权曲库匹配大提琴/民乐等纯器乐并按电影级响度（`-18 LUFS`）混音避让人声；
  - 配合影视清朗粗体字幕与慢节奏镜头衔接。

### 一句话指令（中文）

```text
用人文美食纪录片题材卡（food_humanistic_documentary）做一个 45 秒 16:9 横屏短片，讲述「[凌晨五点老街热干面师傅的手艺]」，旁白控制在 2.5 字/秒留出呼吸感，自动用 hunt_audio 配温暖大提琴纯乐。
```

### One-Sentence Prompt (English)

```text
Create a 45-second 16:9 humanistic food documentary (`food_humanistic_documentary`) telling the story of "[an old-street noodle craftsman starting prep at 5 a.m.]". Keep narration paced and breathable, match a warm royalty-free cello track via `hunt_audio`, and mix with cinema loudness.
```

- **公开工具与选项**：`project_manage(configure)` · `voice_and_avatar(hunt_audio)` · `workflow_run` · `review_and_deliver`

---

## 10. 知识科普、爆文转视频与热点资讯快评

- **输入方式**：纯一句话 · 粘贴科普文、公众号长文或真实权威资讯摘要
- **参考成本**：官方模型直连计费（若搭配实拍屏幕录屏或纯图文静帧节奏，成本极低）
- **适用题材**：爆文视听转译（`article_visual_essay`）、误区反转科普（`explainer_misconception`）、观点快评（`thought_commentary`）
- **核心能力**：
  - 将长文或要点拆解为「提出误区 → 视觉拆解 → 结论反转」的短视频节奏；
  - 用容器内置 Typst 引擎自动生成左上角栏目标签（`corner_tag`）与底部要点名牌条（`lower_third`）；
  - 0 人出镜解说自动防幻觉人脸；AI 生成画面按国标 GB 45438-2025 自动写入合规标识，适合视频号、小红书、Bilibili 与抖音发布。

### 一句话指令（中文）

```text
把下面这段「[粘贴科普文或真实资讯摘要]」用爆文视听转译卡（article_visual_essay）做成 45 秒 9:16 视频：拆成误区反转节奏，左上角加「[科技早间快评]」标签、底部加要点名牌条，保留合规 AI 标识打包。
```

### One-Sentence Prompt (English)

```text
Adapt this article/summary "[paste explainer text or verified news brief]" into a 45-second 9:16 visual essay (`article_visual_essay`) structured around a misconception-to-insight arc, with a top-left corner tag "[Tech Morning Brief]", lower-third key takeaways, and compliant AI labeling.
```

- **公开工具与选项**：`project_manage` · `shot_manage` · `workflow_run` · `review_and_deliver(publish_kit)`
