# 02 · AI 真人短剧与多集连载

[← 返回菜谱目录](./README.md)

---

## 3. AI 真人短剧与多集连续剧工坊

- **输入方式**：纯一句话 · 零素材（如有固定真人主角参考照，可先放 1–3 张正面/侧脸清晰特写到 `./inbox/`）
- **参考成本**：官方模型直连计费；局部修改台词或重拍单镜仅花那一镜费用，无需整集重抽
- **版本说明**：单集全流程在社区版（¥0）永久可用；多集共享圣经与 Auto-Pilot 连载工坊（`series_preprod`）为 Pro / 7 天试用功能
- **核心能力**：
  - 前置锁定角色正背面与特写定妆照（`:closeup`）、关键道具与空镜底图；
  - 渲染前走 0 费用空间防穿帮与物理常识预检，并提供多清晰度报价（支持先用 480P 试跑 1–2 镜再升清）；
  - 审片后发现某镜台词或表演需微调，点该镜「复制给 AI」只外科重渲那一镜；
  - 中文都市/喜剧短剧可开启标准普通话口音锁定（`speech_accent: "standard_putonghua"`），避免后半段漂移方言腔。

### 一句话指令（单集短剧 · 中文）

```text
按「[雨夜老茶档炭炉烘合同反差喜剧]」做一集 60 秒短剧，先锁主角定妆和关键道具、过空间防穿帮预检给我看报价再渲；审片后改第 4 镜台词只重渲那一镜。
```

### 一句话指令（多集连载 · 中文，Pro / 试用）

```text
用多集连续剧工坊（series_preprod）把「[粘贴 3 集故事梗概]」建成一个 3 集竖屏短剧系列，先统一生成共享角色圣经与关键道具设定给我审核，再按集推进并开启跨集连续性账本防穿帮。
```

### One-Sentence Prompt (English)

```text
Produce a 60-second live-action short drama based on "[your story premise]". Lock character and key prop plates first, run the zero-cost spatial preflight check, and show me the cost forecast before video rendering. After review, only rerender the specific shot I revise.
```

- **公开工具与选项**：`project_manage` · `shot_manage` · `media_generate` · `review_and_deliver(preflight)` · `billing_ledger` · `workflow_run(only_shots)` · `series_preprod`
