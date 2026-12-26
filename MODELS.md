# Z-Studio 可用大模型（ModelScope PassByYou888）

> 仓库：https://github.com/PassByYou888/Z-Studio ｜ 更新：2026-12-26 ｜ 适用模型：40 个
>
> 本文件由 Z 系通用大模型库存档同一数据源（zmodels.json）生成。网站存档：https://zpascal.net/models.html ｜ ModelScope 总档案：https://www.modelscope.cn/datasets/PassByYou888/z-model-library-archive

## 怎么用这份清单

- 本项目需要的大模型全部由 PassByYou888 托管在 ModelScope；下面逐个写明「在本项目中的作用」「原始发源地（上游）」「许可」与「下载命令」。
- 每个模型仓根目录的 ARCHIVE.md 是同一份单模型存档；总档案数据集为 PassByYou888/z-model-library-archive。
- 模型是可选后端 / 候选能力，本项目代码不强制绑定某一个模型；默认与候选口径见各条作用说明。

## 模型快速索引

- `qwen3.5-9b-gguf` — 视觉语言大模型（6.15 GiB）
- `qwen3-vl-4b-instruct-gguf` — 视觉语言大模型（7.09 GiB）
- `qwen3-vl-8b-instruct-gguf` — 视觉语言大模型（5.76 GiB）
- `nomic-embed-text-v1.5-gguf` — 文本向量（401.0 MiB）
- `bge-m3-gguf` — 文本向量（1022.7 MiB）
- `bge-reranker-v2-m3-gguf` — 文本重排序（1.00 GiB）
- `bge-large-zh-v1.5-gguf` — 文本向量（952.5 MiB）
- `qwen3-embedding-0.6b-gguf` — 文本向量（1.71 GiB）
- `chinese-clip-vit-base-patch16` — 图文匹配（1.40 GiB）
- `qwen3-0.6b-gguf` — 语言大模型（609.8 MiB）
- `qwen2.5-vl-3b-instruct-gguf` — 视觉语言大模型（3.04 GiB）
- `pp-ocrv5-mobile-onnx` — 图像文字识别（20.5 MiB）
- `qwen2.5-coder-7b-instruct-gguf` — 代码大模型（4.36 GiB）
- `qwen3-reranker-0.6b-gguf` — 文本重排序（609.5 MiB）
- `moss-tts-nano-100m` — 文字转语音（224.4 MiB）
- `vibevoice-1.5b` — 文字转语音（5.04 GiB）
- `moss-ttsd-v0.5` — 文字转语音（5.82 GiB）
- `dolphin-cn-dialect-base` — 语音转文字（426.7 MiB）
- `dolphin-small` — 语音转文字（1.39 GiB）
- `tele-speech-asr1.0-base` — 语音转文字（1.34 GiB）
- `seaco-paraformer-large` — 语音转文字（951.9 MiB）
- `belle-whisper-large-v3-turbo-zh-ct2` — 语音转文字（779.9 MiB）
- `m2m100-418m-ct2-int8` — 机器翻译（471.4 MiB）
- `m2m100-1.2b-ct2-int8` — 机器翻译（1.17 GiB）
- `opus-mt-ja-zh-ct2-int8` — 机器翻译（79.7 MiB）
- `opus-mt-zh-ja-ct2` — 机器翻译（404.0 MiB）
- `opus-mt-zh-de-ct2` — 机器翻译（152.4 MiB）
- `opus-mt-de-zh-ct2` — 机器翻译（149.1 MiB）
- `glm-asr-nano-2512` — 语音转文字（4.21 GiB）
- `step-audio-tts-3b` — 文字转语音（8.63 GiB）
- `dolphin-cn-dialect-small` — 语音转文字（1.65 GiB）
- `chinese-wav2vec2-base` — 语音表征（1.77 GiB）
- `speech-eres2netv2-sv-zh-cn-16k` — 声纹识别（68.4 MiB）
- `speech-campplus-speaker-diarization-common` — 说话人日志（310.5 MiB）
- `tele-speech-asr1.0-large-kespeech` — 语音转文字（3.55 GiB）
- `opus-mt-zh-vi-ct2-int8` — 机器翻译（80.0 MiB）
- `opus-mt-zh-it-ct2-int8` — 机器翻译（80.1 MiB）
- `opus-mt-zh-nl-ct2-int8` — 机器翻译（80.0 MiB）
- `opus-mt-zh-uk-ct2-int8` — 机器翻译（64.8 MiB）
- `opus-mt-tc-bible-big-zhx-multi5-ct2-int8` — 机器翻译（235.4 MiB）

## 模型清单与在本项目中的作用

### 1. Qwen3.5-9B GGUF（Z 系视觉语言大模型）

- ModelScope 仓库：[PassByYou888/qwen3.5-9b-gguf](https://www.modelscope.cn/models/PassByYou888/qwen3.5-9b-gguf)
- 在本项目的作用：截图 / 文档理解可选后端
- 模型作用（通用）：Qwen3.5 代 9B 统一视觉语言模型，单模型同时承担中文对话、图像理解与文档问答；与 F16 mmproj 配套做多模态推理。
- 任务类型 / 批次：视觉语言大模型（Vision-Language Model） · 第 1 批 · 2 个文件 · 6.15 GiB
- 原始发源地（上游）：Qwen3.5-9B — https://www.modelscope.cn/models/unsloth/Qwen3.5-9B-GGUF
- 许可：Apache-2.0（可商用）
- 下载：`modelscope download --model PassByYou888/qwen3.5-9b-gguf --local_dir ./models/qwen3.5-9b-gguf`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/qwen3.5-9b-gguf ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/qwen3.5-9b-gguf.md

### 2. Qwen3-VL-4B-Instruct GGUF（Z 系视觉语言大模型）

- ModelScope 仓库：[PassByYou888/qwen3-vl-4b-instruct-gguf](https://www.modelscope.cn/models/PassByYou888/qwen3-vl-4b-instruct-gguf)
- 在本项目的作用：界面截图描述 / Demo 图片说明
- 模型作用（通用）：官方 Qwen3-VL 4B 指令版的 GGUF 量化仓库（Qwen 官方发布），轻量视觉语言模型，中文与 OCR 场景友好，适合 8-16 GiB 内存环境。
- 任务类型 / 批次：视觉语言大模型（Vision-Language Model） · 第 1 批 · 3 个文件 · 7.09 GiB
- 原始发源地（上游）：Qwen3-VL-4B-Instruct — https://www.modelscope.cn/models/Qwen/Qwen3-VL-4B-Instruct-GGUF
- 许可：Apache-2.0（可商用）
- 下载：`modelscope download --model PassByYou888/qwen3-vl-4b-instruct-gguf --local_dir ./models/qwen3-vl-4b-instruct-gguf`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/qwen3-vl-4b-instruct-gguf ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/qwen3-vl-4b-instruct-gguf.md

### 3. Qwen3-VL-8B-Instruct GGUF（Z 系视觉语言大模型）

- ModelScope 仓库：[PassByYou888/qwen3-vl-8b-instruct-gguf](https://www.modelscope.cn/models/PassByYou888/qwen3-vl-8b-instruct-gguf)
- 在本项目的作用：截图理解可选后端
- 模型作用（通用）：Qwen3-VL 8B 指令版 Q4_K_M 量化与 F16 视觉投影，8B 级视觉语言质量档，适合 12-16 GiB 内存或 GPU 环境。
- 任务类型 / 批次：视觉语言大模型（Vision-Language Model） · 第 1 批 · 2 个文件 · 5.76 GiB
- 原始发源地（上游）：Qwen3-VL-8B-Instruct — https://www.modelscope.cn/models/unsloth/Qwen3-VL-8B-Instruct-GGUF
- 许可：Apache-2.0（可商用）
- 下载：`modelscope download --model PassByYou888/qwen3-vl-8b-instruct-gguf --local_dir ./models/qwen3-vl-8b-instruct-gguf`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/qwen3-vl-8b-instruct-gguf ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/qwen3-vl-8b-instruct-gguf.md

### 4. nomic-embed-text-v1.5 GGUF（Z 系文本向量模型）

- ModelScope 仓库：[PassByYou888/nomic-embed-text-v1.5-gguf](https://www.modelscope.cn/models/PassByYou888/nomic-embed-text-v1.5-gguf)
- 在本项目的作用：英文条目语义检索
- 模型作用（通用）：LM Studio 默认嵌入模型的 GGUF 版本（Q8_0 146 MB / f16 274 MB），768 维文本向量，用于本地 RAG、语义检索与 Z-AgentHub 记忆检索。
- 任务类型 / 批次：文本向量（Text Embedding） · 第 1 批 · 2 个文件 · 401.0 MiB
- 原始发源地（上游）：nomic-embed-text-v1.5 — https://www.modelscope.cn/models/nomic-ai/nomic-embed-text-v1.5-GGUF
- 许可：Apache-2.0（可商用）
- 下载：`modelscope download --model PassByYou888/nomic-embed-text-v1.5-gguf --local_dir ./models/nomic-embed-text-v1.5-gguf`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/nomic-embed-text-v1.5-gguf ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/nomic-embed-text-v1.5-gguf.md

### 5. bge-m3 GGUF（Z 系中文文本向量模型）

- ModelScope 仓库：[PassByYou888/bge-m3-gguf](https://www.modelscope.cn/models/PassByYou888/bge-m3-gguf)
- 在本项目的作用：中文知识库 / 条目语义检索
- 模型作用（通用）：中文优先的多语言向量模型 bge-m3 的 GGUF 版，1024 维向量，支持稠密/稀疏/多向量检索，是中文 RAG 的首选本地嵌入模型。
- 任务类型 / 批次：文本向量（Text Embedding） · 第 1 批 · 2 个文件 · 1022.7 MiB
- 原始发源地（上游）：bge-m3 — https://www.modelscope.cn/models/gpustack/bge-m3-GGUF
- 许可：MIT（可商用）
- 下载：`modelscope download --model PassByYou888/bge-m3-gguf --local_dir ./models/bge-m3-gguf`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/bge-m3-gguf ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/bge-m3-gguf.md

### 6. BGE Reranker v2 M3 GGUF（中文优先多语种重排序）

- ModelScope 仓库：[PassByYou888/bge-reranker-v2-m3-gguf](https://www.modelscope.cn/models/PassByYou888/bge-reranker-v2-m3-gguf)
- 在本项目的作用：模型目录 / 知识条目 / Demo 检索结果精排（中文查询命中更准）
- 模型作用（通用）：中文优先的多语种 Cross-Encoder 重排序模型：输入一条查询与若干候选文档，输出每篇文档的相关性分数；Q8_0 质量档（606 MiB）+ Q4_K_M 轻量档（418 MiB）。
- 任务类型 / 批次：文本重排序（Text Reranking） · 第 2 批 · 2 个文件 · 1.00 GiB
- 原始发源地（上游）：BAAI/bge-reranker-v2-m3（GGUF 量化：gpustack/bge-reranker-v2-m3-GGUF） — https://www.modelscope.cn/models/gpustack/bge-reranker-v2-m3-GGUF
- 许可：Apache-2.0（可商用）
- 下载：`modelscope download --model PassByYou888/bge-reranker-v2-m3-gguf --local_dir ./models/bge-reranker-v2-m3-gguf`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/bge-reranker-v2-m3-gguf ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/bge-reranker-v2-m3-gguf.md

### 7. BGE Large ZH v1.5 GGUF（中文专用文本向量）

- ModelScope 仓库：[PassByYou888/bge-large-zh-v1.5-gguf](https://www.modelscope.cn/models/PassByYou888/bge-large-zh-v1.5-gguf)
- 在本项目的作用：知识库 / 模型目录 / Demo 条目的中文语义检索向量（1024 维，CPU 可跑）
- 模型作用（通用）：中文专用 1024 维文本向量模型（约 0.33B 参数，512 token 上下文）：f16（621 MiB）+ q8_0（332 MiB）；中文短查询、标题、知识条目语义匹配效果稳定，CPU 可跑。
- 任务类型 / 批次：文本向量（Text Embedding） · 第 2 批 · 2 个文件 · 952.5 MiB
- 原始发源地（上游）：BAAI/bge-large-zh-v1.5（GGUF 转换：Embedding-GGUF/bge-large-zh-v1.5） — https://www.modelscope.cn/models/Embedding-GGUF/bge-large-zh-v1.5
- 许可：MIT（可商用）
- 下载：`modelscope download --model PassByYou888/bge-large-zh-v1.5-gguf --local_dir ./models/bge-large-zh-v1.5-gguf`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/bge-large-zh-v1.5-gguf ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/bge-large-zh-v1.5-gguf.md

### 8. Qwen3-Embedding-0.6B GGUF（多语种文本向量）

- ModelScope 仓库：[PassByYou888/qwen3-embedding-0.6b-gguf](https://www.modelscope.cn/models/PassByYou888/qwen3-embedding-0.6b-gguf)
- 在本项目的作用：中英混合知识条目检索的向量后端（与 bge-large-zh 并列）
- 模型作用（通用）：0.6B 多语种文本向量模型：Q8_0（610 MiB）+ f16（1142 MiB）；支持中文、英文、代码等 100+ 语种，输出 1024 维向量（可按需截断到 32~1024 维），最长 32k token。
- 任务类型 / 批次：文本向量（Text Embedding） · 第 2 批 · 2 个文件 · 1.71 GiB
- 原始发源地（上游）：Qwen/Qwen3-Embedding-0.6B（官方 GGUF：Qwen/Qwen3-Embedding-0.6B-GGUF） — https://www.modelscope.cn/models/Qwen/Qwen3-Embedding-0.6B-GGUF
- 许可：Apache-2.0（可商用）
- 下载：`modelscope download --model PassByYou888/qwen3-embedding-0.6b-gguf --local_dir ./models/qwen3-embedding-0.6b-gguf`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/qwen3-embedding-0.6b-gguf ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/qwen3-embedding-0.6b-gguf.md

### 9. Chinese-CLIP ViT-B/16（中文图文语义匹配）

- ModelScope 仓库：[PassByYou888/chinese-clip-vit-base-patch16](https://www.modelscope.cn/models/PassByYou888/chinese-clip-vit-base-patch16)
- 在本项目的作用：图库 / 截图 / Demo 图片的中文以文搜图、以图搜图、自动打标
- 模型作用（通用）：中文 CLIP 双塔模型（ViT-B/16 + RoBERTa-wwm-base，约 188M 参数）：2 亿中文图文对训练，图文各输出 512 维向量，余弦相似度即可做以文搜图、以图搜图、零样本图片分类。
- 任务类型 / 批次：图文匹配（Image-Text Matching） · 第 2 批 · 5 个文件 · 1.40 GiB
- 原始发源地（上游）：OFA-Sys/chinese-clip-vit-base-patch16 — https://www.modelscope.cn/models/AI-ModelScope/chinese-clip-vit-base-patch16
- 许可：MIT（可商用）
- 下载：`modelscope download --model PassByYou888/chinese-clip-vit-base-patch16 --local_dir ./models/chinese-clip-vit-base-patch16`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/chinese-clip-vit-base-patch16 ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/chinese-clip-vit-base-patch16.md

### 10. Qwen3-0.6B GGUF（Z 系超轻量语言大模型）

- ModelScope 仓库：[PassByYou888/qwen3-0.6b-gguf](https://www.modelscope.cn/models/PassByYou888/qwen3-0.6b-gguf)
- 在本项目的作用：本地轻量问答、条目摘要、搜索词改写（CPU 可跑）
- 模型作用（通用）：0.6B 参数超轻量语言大模型（32k 上下文）：Q8_0 约 610 MiB，CPU 毫秒级响应；适合意图分类、路由、槽位提取、文本改写等轻任务，不适合复杂推理。
- 任务类型 / 批次：语言大模型（Language Model (LLM)） · 第 2 批 · 1 个文件 · 609.8 MiB
- 原始发源地（上游）：Qwen/Qwen3-0.6B（GGUF 量化：unsloth/Qwen3-0.6B-GGUF） — https://www.modelscope.cn/models/unsloth/Qwen3-0.6B-GGUF
- 许可：Apache-2.0（可商用）
- 下载：`modelscope download --model PassByYou888/qwen3-0.6b-gguf --local_dir ./models/qwen3-0.6b-gguf`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/qwen3-0.6b-gguf ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/qwen3-0.6b-gguf.md

### 11. Qwen2.5-VL-3B-Instruct GGUF（轻量中文视觉语言模型）

- ModelScope 仓库：[PassByYou888/qwen2.5-vl-3b-instruct-gguf](https://www.modelscope.cn/models/PassByYou888/qwen2.5-vl-3b-instruct-gguf)
- 在本项目的作用：界面截图描述、Demo 图片自动说明（本地离线）
- 模型作用（通用）：3B 级轻量视觉语言模型（Q4_K_M 权重 1840 MiB + mmproj F16 1276 MiB）：中文图文问答、界面截图理解、图表读取；比 Qwen3-VL-4B 更省资源（约 3 GiB vs 7 GiB），是低配 CPU 机的视觉语言选项。
- 任务类型 / 批次：视觉语言大模型（Vision-Language Model） · 第 2 批 · 2 个文件 · 3.04 GiB
- 原始发源地（上游）：Qwen/Qwen2.5-VL-3B-Instruct（GGUF 量化：unsloth/Qwen2.5-VL-3B-Instruct-GGUF） — https://www.modelscope.cn/models/unsloth/Qwen2.5-VL-3B-Instruct-GGUF
- 许可：Qwen Research License（仅研究/非商用；商用请改用 Apache-2.0 的 Qwen2.5-VL-7B / Qwen3-VL 系列）（仅限非商业/研究用途）
- 下载：`modelscope download --model PassByYou888/qwen2.5-vl-3b-instruct-gguf --local_dir ./models/qwen2.5-vl-3b-instruct-gguf`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/qwen2.5-vl-3b-instruct-gguf ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/qwen2.5-vl-3b-instruct-gguf.md

### 12. PP-OCRv5 mobile ONNX（轻量中文 OCR：检测 + 识别）

- ModelScope 仓库：[PassByYou888/pp-ocrv5-mobile-onnx](https://www.modelscope.cn/models/PassByYou888/pp-ocrv5-mobile-onnx)
- 在本项目的作用：截图文字抽取、图片说明辅助提取（可选轻量通道）
- 模型作用（通用）：PP-OCRv5 移动端中文 OCR 套件（ONNX，约 20 MiB）：det 文本检测（4.6 MiB）+ rec 文本识别（15.8 MiB）；官方综合精度约 0.770（印刷中文 0.905，手写中文 0.744），CPU 毫秒级，适合端侧与批量预处理。
- 任务类型 / 批次：图像文字识别（Image OCR） · 第 3 批 · 4 个文件 · 20.5 MiB
- 原始发源地（上游）：PaddlePaddle/PP-OCRv5_mobile_det_onnx + PaddlePaddle/PP-OCRv5_mobile_rec_onnx — https://www.modelscope.cn/models/PaddlePaddle/PP-OCRv5_mobile_det_onnx
- 许可：Apache-2.0（可商用）
- 下载：`modelscope download --model PassByYou888/pp-ocrv5-mobile-onnx --local_dir ./models/pp-ocrv5-mobile-onnx`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/pp-ocrv5-mobile-onnx ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/pp-ocrv5-mobile-onnx.md

### 13. Qwen2.5-Coder-7B-Instruct GGUF（Z 系代码大模型）

- ModelScope 仓库：[PassByYou888/qwen2.5-coder-7b-instruct-gguf](https://www.modelscope.cn/models/PassByYou888/qwen2.5-coder-7b-instruct-gguf)
- 在本项目的作用：代码类 Demo 与示例片段生成（可选本地后端）
- 模型作用（通用）：代码专用 7B 指令大模型（Qwen2.5-Coder-7B-Instruct，Q4_K_M 量化约 4.36 GiB，32K 上下文）：支持 92+ 编程语言（含 Pascal / C / C++ / Python / Rust / C# 等），Code 能力显著强于同尺寸通用模型；llama.cpp / LM Studio 直接加载。
- 任务类型 / 批次：代码大模型（Code LLM） · 第 3 批 · 1 个文件 · 4.36 GiB
- 原始发源地（上游）：Qwen/Qwen2.5-Coder-7B-Instruct-GGUF（qwen2.5-coder-7b-instruct-q4_k_m.gguf） — https://www.modelscope.cn/models/Qwen/Qwen2.5-Coder-7B-Instruct-GGUF
- 许可：Apache-2.0（可商用）
- 下载：`modelscope download --model PassByYou888/qwen2.5-coder-7b-instruct-gguf --local_dir ./models/qwen2.5-coder-7b-instruct-gguf`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/qwen2.5-coder-7b-instruct-gguf ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/qwen2.5-coder-7b-instruct-gguf.md

### 14. Qwen3-Reranker-0.6B GGUF（指令跟随式生成重排序）

- ModelScope 仓库：[PassByYou888/qwen3-reranker-0.6b-gguf](https://www.modelscope.cn/models/PassByYou888/qwen3-reranker-0.6b-gguf)
- 在本项目的作用：知识条目 / 模型目录检索的指令化重排备选
- 模型作用（通用）：0.6B 生成式重排序模型（Qwen3-Reranker-0.6B，Q8_0 量化约 610 MiB）：对“查询 + 候选文档”按指令输出相关性打分，可自定义排序指令，支持 100+ 语言、32K 上下文。
- 任务类型 / 批次：文本重排序（Text Reranking） · 第 3 批 · 1 个文件 · 609.5 MiB
- 原始发源地（上游）：Qwen/Qwen3-Reranker-0.6B（GGUF Q8_0 转换：ggml-org/Qwen3-Reranker-0.6B-Q8_0-GGUF） — https://www.modelscope.cn/models/ggml-org/Qwen3-Reranker-0.6B-Q8_0-GGUF
- 许可：Apache-2.0（可商用）
- 下载：`modelscope download --model PassByYou888/qwen3-reranker-0.6b-gguf --local_dir ./models/qwen3-reranker-0.6b-gguf`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/qwen3-reranker-0.6b-gguf ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/qwen3-reranker-0.6b-gguf.md

### 15. MOSS-TTS-Nano-100M 轻量多语语音合成

- ModelScope 仓库：[PassByYou888/moss-tts-nano-100m](https://www.modelscope.cn/models/PassByYou888/moss-tts-nano-100m)
- 在本项目的作用：演示环境的配音与语音播报
- 模型作用（通用）：OpenMOSS 开源的 100M 级轻量 TTS，支持中英等 20 种语言，约 224 MiB，可在 CPU / 低配机做端侧语音合成；补 Z 系“百 MB 级中文 TTS”轻量档缺口。
- 任务类型 / 批次：文字转语音（Text-to-Speech） · 第 4 批 · 12 个文件 · 224.4 MiB
- 原始发源地（上游）：OpenMOSS/MOSS-TTS-Nano-100M — https://www.modelscope.cn/models/OpenMOSS/MOSS-TTS-Nano-100M
- 许可：Apache-2.0（可商用）
- 下载：`modelscope download --model PassByYou888/moss-tts-nano-100m --local_dir ./models/moss-tts-nano-100m`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/moss-tts-nano-100m ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/moss-tts-nano-100m.md

### 16. VibeVoice-1.5B 长音频多说话人语音合成

- ModelScope 仓库：[PassByYou888/vibevoice-1.5b](https://www.modelscope.cn/models/PassByYou888/vibevoice-1.5b)
- 在本项目的作用：长文本配音演示
- 模型作用（通用）：微软开源的 1.5B 长音频多说话人 TTS，支持中英文，可生成播客式长对话与多角色音频，约 5.16 GiB（3 个 safetensors 分片）。
- 任务类型 / 批次：文字转语音（Text-to-Speech） · 第 4 批 · 7 个文件 · 5.04 GiB
- 原始发源地（上游）：microsoft/VibeVoice-1.5B — https://www.modelscope.cn/models/microsoft/VibeVoice-1.5B
- 许可：MIT（可商用）
- 下载：`modelscope download --model PassByYou888/vibevoice-1.5b --local_dir ./models/vibevoice-1.5b`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/vibevoice-1.5b ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/vibevoice-1.5b.md

### 17. MOSS-TTSD-v0.5 中文双人对话语音合成

- ModelScope 仓库：[PassByYou888/moss-ttsd-v0.5](https://www.modelscope.cn/models/PassByYou888/moss-ttsd-v0.5)
- 在本项目的作用：对话式音频演示生成
- 模型作用（通用）：OpenMOSS 基于 Qwen3-1.7B-Base 的中文双人对话 TTS（播客/对谈风格），约 5.9 GiB；同仓附带官方推理所需的 XY_Tokenizer_TTSD_V0_hf 语音分词器（约 2 GiB，置于子目录），一仓即可跑。
- 任务类型 / 批次：文字转语音（Text-to-Speech） · 第 4 批 · 22 个文件 · 5.82 GiB
- 原始发源地（上游）：OpenMOSS/MOSS-TTSD-v0.5 — https://www.modelscope.cn/models/OpenMOSS/MOSS-TTSD-v0.5
- 许可：Apache-2.0（可商用）
- 下载：`modelscope download --model PassByYou888/moss-ttsd-v0.5 --local_dir ./models/moss-ttsd-v0.5`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/moss-ttsd-v0.5 ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/moss-ttsd-v0.5.md

### 18. Dolphin-CN-Dialect-base 中文方言语音识别

- ModelScope 仓库：[PassByYou888/dolphin-cn-dialect-base](https://www.modelscope.cn/models/PassByYou888/dolphin-cn-dialect-base)
- 在本项目的作用：方言转写演示
- 模型作用（通用）：Dataocean AI 与清华 2026 年发布（arXiv:2605.08961）的 Dolphin-CN-Dialect 轻量档 base（约 427 MiB）：面向中文 21 种方言与口音，支持热词定制，补 Z 系方言中文 ASR 的空白。
- 任务类型 / 批次：语音转文字（Speech-to-Text (ASR)） · 第 4 批 · 5 个文件 · 426.7 MiB
- 原始发源地（上游）：DataoceanAI/Dolphin-CN-Dialect-base — https://www.modelscope.cn/models/DataoceanAI/Dolphin-CN-Dialect-base
- 许可：Apache-2.0（可商用）
- 下载：`modelscope download --model PassByYou888/dolphin-cn-dialect-base --local_dir ./models/dolphin-cn-dialect-base`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/dolphin-cn-dialect-base ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/dolphin-cn-dialect-base.md

### 19. Dolphin-small 东方多语 + 中文方言语音识别

- ModelScope 仓库：[PassByYou888/dolphin-small](https://www.modelscope.cn/models/PassByYou888/dolphin-small)
- 在本项目的作用：多语种转写演示
- 模型作用（通用）：Dolphin 多语多任务 ASR 的 small 档（arXiv:2503.20212，约 1.42 GiB）：支持东亚 / 南亚 / 东南亚 / 中东 40 种东方语言与 22 种中文方言，带标点与语种 / 地区提示。
- 任务类型 / 批次：语音转文字（Speech-to-Text (ASR)） · 第 4 批 · 7 个文件 · 1.39 GiB
- 原始发源地（上游）：DataoceanAI/Dolphin-small — https://www.modelscope.cn/models/DataoceanAI/Dolphin-small
- 许可：Apache-2.0（上游 HF 仓 DataoceanAI/Dolphin-small 标注 apache-2.0；ModelScope 许可字段为空，按上游口径填写）（可商用）
- 许可注意：本仓许可按上游 HF 仓 DataoceanAI/Dolphin-small 的 apache-2.0 填写（ModelScope 元数据 License 字段为空）。商用前请再核对 Dataocean AI 官方仓库。
- 下载：`modelscope download --model PassByYou888/dolphin-small --local_dir ./models/dolphin-small`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/dolphin-small ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/dolphin-small.md

### 20. TeleSpeech-ASR1.0-base 方言语音识别

- ModelScope 仓库：[PassByYou888/tele-speech-asr1.0-base](https://www.modelscope.cn/models/PassByYou888/tele-speech-asr1.0-base)
- 在本项目的作用：方言识别演示
- 模型作用（通用）：中国电信 TeleAI 星辰语音大模型 1.0 的 base 档（约 1.34 GiB）：30 万小时无标注多方言预训练，支持粤语、上海话、四川话、温州话等 30 种方言；本仓只取 base.pt 轻量档，未收 large 与 kespeech 档。
- 任务类型 / 批次：语音转文字（Speech-to-Text (ASR)） · 第 4 批 · 3 个文件 · 1.34 GiB
- 原始发源地（上游）：TeleAI/TeleSpeech-ASR1.0 — https://www.modelscope.cn/models/TeleAI/TeleSpeech-ASR1.0
- 许可：Apache-2.0（可商用）
- 下载：`modelscope download --model PassByYou888/tele-speech-asr1.0-base --local_dir ./models/tele-speech-asr1.0-base`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/tele-speech-asr1.0-base ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/tele-speech-asr1.0-base.md

### 21. Seaco-Paraformer-large 中文热词语音识别

- ModelScope 仓库：[PassByYou888/seaco-paraformer-large](https://www.modelscope.cn/models/PassByYou888/seaco-paraformer-large)
- 在本项目的作用：热词 ASR 演示
- 模型作用（通用）：FunASR Seaco-Paraformer-large（约 944 MiB）：5 万小时工业级普通话数据训练，支持热词定制（人名、术语、专有名词）与上下文偏置；补 zASR 已有 Paraformer-GGUF 之外的官方 PyTorch 大档热词 ASR。
- 任务类型 / 批次：语音转文字（Speech-to-Text (ASR)） · 第 4 批 · 6 个文件 · 951.9 MiB
- 原始发源地（上游）：iic/speech_seaco_paraformer_large_asr_nat-zh-cn-16k-common-vocab8404-pytorch — https://www.modelscope.cn/models/iic/speech_seaco_paraformer_large_asr_nat-zh-cn-16k-common-vocab8404-pytorch
- 许可：Apache-2.0（可商用）
- 下载：`modelscope download --model PassByYou888/seaco-paraformer-large --local_dir ./models/seaco-paraformer-large`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/seaco-paraformer-large ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/seaco-paraformer-large.md

### 22. Belle-Whisper-large-v3-turbo-zh CT2 int8 中文语音识别

- ModelScope 仓库：[PassByYou888/belle-whisper-large-v3-turbo-zh-ct2](https://www.modelscope.cn/models/PassByYou888/belle-whisper-large-v3-turbo-zh-ct2)
- 在本项目的作用：中文语音转写演示
- 模型作用（通用）：BELLE-2 中文增强 Whisper-large-v3-turbo（公开评测中文 CER 显著优于原始 turbo）的 faster-whisper CTranslate2 int8 版本（约 780 MiB）：CPU 即可跑，补 Z 系“专攻中文识别的 Whisper 权重”。
- 任务类型 / 批次：语音转文字（Speech-to-Text (ASR)） · 第 4 批 · 5 个文件 · 779.9 MiB
- 原始发源地（上游）：wolfofbackstreet/faster-whisper-belle-whisper-large-v3-turbo-zh-ct2-int8（基座 BELLE-2/Belle-whisper-large-v3-turbo-zh） — https://huggingface.co/wolfofbackstreet/faster-whisper-belle-whisper-large-v3-turbo-zh-ct2-int8
- 许可：Apache-2.0（基座 BELLE-whisper-large-v3-turbo-zh 为 Apache-2.0，转换仓同标注）（可商用）
- 下载：`modelscope download --model PassByYou888/belle-whisper-large-v3-turbo-zh-ct2 --local_dir ./models/belle-whisper-large-v3-turbo-zh-ct2`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/belle-whisper-large-v3-turbo-zh-ct2 ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/belle-whisper-large-v3-turbo-zh-ct2.md

### 23. M2M100-418M CT2 int8 多语翻译

- ModelScope 仓库：[PassByYou888/m2m100-418m-ct2-int8](https://www.modelscope.cn/models/PassByYou888/m2m100-418m-ct2-int8)
- 在本项目的作用：多语翻译演示
- 模型作用（通用）：Meta M2M100-418M 的 CTranslate2 int8 版本（约 471 MiB，速度优先档）：支持 100 种语言间直接翻译，补 CTranslate2-LF 现有 OPUS-MT 只有英↔中方向的空白（中↔日 / 韩 / 法 / 德 / 俄 / 西 / 阿等）。
- 任务类型 / 批次：机器翻译（Machine Translation） · 第 4 批 · 4 个文件 · 471.4 MiB
- 原始发源地（上游）：JustFrederik/m2m_100_418m_ct2_int8（基座 facebook/m2m100_418M） — https://huggingface.co/JustFrederik/m2m_100_418m_ct2_int8
- 许可：MIT（可商用）
- 下载：`modelscope download --model PassByYou888/m2m100-418m-ct2-int8 --local_dir ./models/m2m100-418m-ct2-int8`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/m2m100-418m-ct2-int8 ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/m2m100-418m-ct2-int8.md

### 24. M2M100-1.2B CT2 int8 多语翻译

- ModelScope 仓库：[PassByYou888/m2m100-1.2b-ct2-int8](https://www.modelscope.cn/models/PassByYou888/m2m100-1.2b-ct2-int8)
- 在本项目的作用：多语翻译演示
- 模型作用（通用）：Meta M2M100-1.2B 的 CTranslate2 int8 版本（约 1.17 GiB，质量优先档）：100 语种互译，与 418M 档互补。上游取 ModelScope 社区镜像 xuzhiguo/m2m100-1.2B-ct2-int8（自述与 jncraton 转换仓文件一致、未改动）。
- 任务类型 / 批次：机器翻译（Machine Translation） · 第 4 批 · 5 个文件 · 1.17 GiB
- 原始发源地（上游）：xuzhiguo/m2m100-1.2B-ct2-int8（ModelScope 社区镜像，文件同 jncraton/m2m100_1.2B-ct2-int8@e50078d；基座 facebook/m2m100_1.2B） — https://www.modelscope.cn/models/xuzhiguo/m2m100-1.2B-ct2-int8
- 许可：MIT（ModelScope 镜像 xuzhiguo 仓声明 MIT License）（可商用）
- 许可注意：上游说明：原定上游 JustFrederik/m2m_100_1.2b_ct2_int8 的 model.bin 直传 ModelScope LFS 两次在约 43 分钟被服务端断开（单连接超时），故改用 ModelScope 已有同格式镜像 xuzhiguo/m2m100-1.2B-ct2-int8（声明 MIT License；其自述文件与 HF jncraton/m2m100_1.2B-ct2-int8@e50078d 逐字节一致）。与 418M 档的差异：词表文件为 shared_vocabulary.json（非 .txt）、分词模型命名为 sentencepiece.bpe.model（内容与 418M 的 spm.128k.model 相同）。
- 下载：`modelscope download --model PassByYou888/m2m100-1.2b-ct2-int8 --local_dir ./models/m2m100-1.2b-ct2-int8`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/m2m100-1.2b-ct2-int8 ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/m2m100-1.2b-ct2-int8.md

### 25. OPUS-MT ja→zh CT2 int8 日译中

- ModelScope 仓库：[PassByYou888/opus-mt-ja-zh-ct2-int8](https://www.modelscope.cn/models/PassByYou888/opus-mt-ja-zh-ct2-int8)
- 在本项目的作用：日译中演示
- 模型作用（通用）：OPUS-MT 日→中方向（约 80 MiB）的 CTranslate2 int8 转换，补 CTranslate2-LF 现有 en↔zh 之外的日译中方向。⚠ 转换仓声明 MIT 但上游源仓在镜像站 404，来源与许可待人工复核后再用于商用。
- 任务类型 / 批次：机器翻译（Machine Translation） · 第 4 批 · 5 个文件 · 79.7 MiB
- 原始发源地（上游）：guxiangzhuier/opus-mt-ja-zh-ct2-int8（社区转换；上游原仓 Helsinki-NLP/opus-mt-ja-zh 在镜像站已不可达） — https://huggingface.co/guxiangzhuier/opus-mt-ja-zh-ct2-int8
- 许可：MIT（转换仓声明；上游源仓不可达，许可待复核）（可商用）
- 许可注意：⚠ 来源与许可待复核：转换仓 guxiangzhuier/opus-mt-ja-zh-ct2-int8 声明 MIT，但其上游 Helsinki-NLP/opus-mt-ja-zh 在镜像站返回 404，无法独立核对基座许可。建议仅先用于非商用验证；商用请改用 M2M100（MIT）覆盖 ja→zh，或自行核对上游许可。
- 下载：`modelscope download --model PassByYou888/opus-mt-ja-zh-ct2-int8 --local_dir ./models/opus-mt-ja-zh-ct2-int8`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/opus-mt-ja-zh-ct2-int8 ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/opus-mt-ja-zh-ct2-int8.md

### 26. OPUS-MT tc-big zh→ja CT2 fp16 中译日

- ModelScope 仓库：[PassByYou888/opus-mt-zh-ja-ct2](https://www.modelscope.cn/models/PassByYou888/opus-mt-zh-ja-ct2)
- 在本项目的作用：中日互译演示
- 模型作用（通用）：Helsinki-NLP OPUS-MT tc-big 中→日翻译模型的 CTranslate2 float16 版本（约 404 MiB）：多语种扩展大版，中文段落译文明显优于 tacl 小模型；CC-BY-4.0 可商用需署名。
- 任务类型 / 批次：机器翻译（Machine Translation） · 第 4 批 · 7 个文件 · 404.0 MiB
- 原始发源地（上游）：ooeoeo/opus-mt-tc-big-zh-ja-ct2-float16（基座 Helsinki-NLP/opus-mt-tc-big-zh-ja） — https://huggingface.co/ooeoeo/opus-mt-tc-big-zh-ja-ct2-float16
- 许可：CC-BY-4.0（基座 Helsinki-NLP/opus-mt-tc-big-zh-ja 为 CC-BY-4.0；转换仓标 apache-2.0，本仓以基座许可为准）（可商用）
- 许可注意：本仓按基座 Helsinki-NLP/opus-mt-tc-big-zh-ja 的 CC-BY-4.0 授权标注（转换仓 ooeoeo 自标 apache-2.0，以基座为准）。可商用，但再分发 / 对外服务须署名 Helsinki-NLP / OPUS-MT 并附许可链接。
- 下载：`modelscope download --model PassByYou888/opus-mt-zh-ja-ct2 --local_dir ./models/opus-mt-zh-ja-ct2`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/opus-mt-zh-ja-ct2 ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/opus-mt-zh-ja-ct2.md

### 27. OPUS-MT zh→de CT2 fp16 中译德

- ModelScope 仓库：[PassByYou888/opus-mt-zh-de-ct2](https://www.modelscope.cn/models/PassByYou888/opus-mt-zh-de-ct2)
- 在本项目的作用：中德翻译演示
- 模型作用（通用）：Helsinki-NLP OPUS-MT 中→德翻译模型的 CTranslate2 float16 版本（约 152 MiB），补 CTranslate2-LF 中→德方向。
- 任务类型 / 批次：机器翻译（Machine Translation） · 第 4 批 · 7 个文件 · 152.4 MiB
- 原始发源地（上游）：ooeoeo/opus-mt-zh-de-ct2-float16（基座 Helsinki-NLP/opus-mt-zh-de） — https://huggingface.co/ooeoeo/opus-mt-zh-de-ct2-float16
- 许可：Apache-2.0（基座 Helsinki-NLP/opus-mt-zh-de 为 Apache-2.0）（可商用）
- 下载：`modelscope download --model PassByYou888/opus-mt-zh-de-ct2 --local_dir ./models/opus-mt-zh-de-ct2`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/opus-mt-zh-de-ct2 ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/opus-mt-zh-de-ct2.md

### 28. OPUS-MT de→zh CT2 fp16 德译中

- ModelScope 仓库：[PassByYou888/opus-mt-de-zh-ct2](https://www.modelscope.cn/models/PassByYou888/opus-mt-de-zh-ct2)
- 在本项目的作用：德中翻译演示
- 模型作用（通用）：Helsinki-NLP OPUS-MT 德→中翻译模型的 CTranslate2 float16 版本（约 149 MiB），补 CTranslate2-LF 德译中方向。
- 任务类型 / 批次：机器翻译（Machine Translation） · 第 4 批 · 7 个文件 · 149.1 MiB
- 原始发源地（上游）：ooeoeo/opus-mt-de-ZH-ct2-float16（基座 Helsinki-NLP/opus-mt-de-ZH） — https://huggingface.co/ooeoeo/opus-mt-de-ZH-ct2-float16
- 许可：Apache-2.0（基座 Helsinki-NLP/opus-mt-de-ZH 为 Apache-2.0）（可商用）
- 下载：`modelscope download --model PassByYou888/opus-mt-de-zh-ct2 --local_dir ./models/opus-mt-de-zh-ct2`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/opus-mt-de-zh-ct2 ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/opus-mt-de-zh-ct2.md

### 29. GLM-ASR-Nano-2512 中英粤方言语音识别

- ModelScope 仓库：[PassByYou888/glm-asr-nano-2512](https://www.modelscope.cn/models/PassByYou888/glm-asr-nano-2512)
- 在本项目的作用：语音识别演示
- 模型作用（通用）：智谱开源的 1.5B 语音识别模型（约 4.21 GiB）：中英双语，重点优化粤语等方言与低音量/耳语场景；中文基准表现强，补 zASR 高精度中文 ASR 大档。
- 任务类型 / 批次：语音转文字（Speech-to-Text (ASR)） · 第 5 批 · 7 个文件 · 4.21 GiB
- 原始发源地（上游）：ZhipuAI/GLM-ASR-Nano-2512（ModelScope 上游官方 / 镜像仓） — https://www.modelscope.cn/models/ZhipuAI/GLM-ASR-Nano-2512
- 许可：MIT（可商用）
- 下载：`modelscope download --model PassByYou888/glm-asr-nano-2512 --local_dir ./models/glm-asr-nano-2512`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/glm-asr-nano-2512 ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/glm-asr-nano-2512.md

### 30. Step-Audio-TTS-3B 多语情感 TTS（含 RAP/哼唱）

- ModelScope 仓库：[PassByYou888/step-audio-tts-3b](https://www.modelscope.cn/models/PassByYou888/step-audio-tts-3b)
- 在本项目的作用：语音合成与情感音色演示
- 模型作用（通用）：阶跃星辰 3B 专用语音合成模型（约 8.63 GiB）：双码本 LLM-Chat 范式，支持多语言、情感与风格控制、RAP 与哼唱，内含 CosyVoice-300M 声码器等组件；属于 TTS 专用模型而非通用对话大模型。
- 任务类型 / 批次：文字转语音（Text-to-Speech） · 第 5 批 · 22 个文件 · 8.63 GiB
- 原始发源地（上游）：stepfun-ai/Step-Audio-TTS-3B（ModelScope 上游官方 / 镜像仓） — https://www.modelscope.cn/models/stepfun-ai/Step-Audio-TTS-3B
- 许可：Apache-2.0（可商用）
- 下载：`modelscope download --model PassByYou888/step-audio-tts-3b --local_dir ./models/step-audio-tts-3b`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/step-audio-tts-3b ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/step-audio-tts-3b.md

### 31. Dolphin-CN-Dialect-small 中文 22 方言轻量识别

- ModelScope 仓库：[PassByYou888/dolphin-cn-dialect-small](https://www.modelscope.cn/models/PassByYou888/dolphin-cn-dialect-small)
- 在本项目的作用：方言转写演示
- 模型作用（通用）：Dataocean AI 与清华 Dolphin-CN-Dialect 轻量档（约 1.65 GiB）：普通话 + 22 种中文方言，支持流式/非流式、热词偏置与多语继承，补方言 ASR 端侧轻量档（base 档已在库）。
- 任务类型 / 批次：语音转文字（Speech-to-Text (ASR)） · 第 5 批 · 4 个文件 · 1.65 GiB
- 原始发源地（上游）：DataoceanAI/Dolphin-CN-Dialect-small（ModelScope 上游官方 / 镜像仓） — https://www.modelscope.cn/models/DataoceanAI/Dolphin-CN-Dialect-small
- 许可：Apache-2.0（可商用）
- 下载：`modelscope download --model PassByYou888/dolphin-cn-dialect-small --local_dir ./models/dolphin-cn-dialect-small`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/dolphin-cn-dialect-small ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/dolphin-cn-dialect-small.md

### 32. Chinese-Wav2Vec2-Base 中文语音表征

- ModelScope 仓库：[PassByYou888/chinese-wav2vec2-base](https://www.modelscope.cn/models/PassByYou888/chinese-wav2vec2-base)
- 在本项目的作用：语音表征与特征提取演示
- 模型作用（通用）：腾讯游戏多媒体开源的中文自监督语音表征模型（约 1.77 GiB）：在 10k 小时 WenetSpeech L 上预训练，含 HuggingFace 与 Fairseq 两种权重；需微调后用于 ASR/说话人任务，补中文语音基础底座空白。
- 任务类型 / 批次：语音表征（Speech Representation） · 第 5 批 · 5 个文件 · 1.77 GiB
- 原始发源地（上游）：TencentGameMate/chinese-wav2vec2-base（ModelScope 上游官方 / 镜像仓） — https://www.modelscope.cn/models/TencentGameMate/chinese-wav2vec2-base
- 许可：MIT（可商用）
- 下载：`modelscope download --model PassByYou888/chinese-wav2vec2-base --local_dir ./models/chinese-wav2vec2-base`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/chinese-wav2vec2-base ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/chinese-wav2vec2-base.md

### 33. ERes2NetV2 中文说话人确认 16k

- ModelScope 仓库：[PassByYou888/speech-eres2netv2-sv-zh-cn-16k](https://www.modelscope.cn/models/PassByYou888/speech-eres2netv2-sv-zh-cn-16k)
- 在本项目的作用：声纹核验演示
- 模型作用（通用）：阿里达摩院 3D-Speaker ERes2NetV2 中文通用说话人确认模型（约 68.4 MiB）：增强短时说话人识别，输入 16k 音频输出说话人嵌入；与 CAM++ 3D-Speaker 互补，用于声纹核验与聚类。
- 任务类型 / 批次：声纹识别（Speaker Verification） · 第 5 批 · 1 个文件 · 68.4 MiB
- 原始发源地（上游）：iic/speech_eres2netv2_sv_zh-cn_16k-common（ModelScope 上游官方 / 镜像仓） — https://www.modelscope.cn/models/iic/speech_eres2netv2_sv_zh-cn_16k-common
- 许可：Apache-2.0（可商用）
- 下载：`modelscope download --model PassByYou888/speech-eres2netv2-sv-zh-cn-16k --local_dir ./models/speech-eres2netv2-sv-zh-cn-16k`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/speech-eres2netv2-sv-zh-cn-16k ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/speech-eres2netv2-sv-zh-cn-16k.md

### 34. CAM++ 说话人日志（多人对话角色区分）

- ModelScope 仓库：[PassByYou888/speech-campplus-speaker-diarization-common](https://www.modelscope.cn/models/PassByYou888/speech-campplus-speaker-diarization-common)
- 在本项目的作用：多人对话分离演示
- 模型作用（通用）：阿里达摩院 CAM++ 说话人日志系统（约 325 MiB）：VAD + 分段 + CAM++ 声纹 + 聚类，自动识别对话人数并输出说话人时间段；附 ONNX 人脸/主动说话人检测组件，适合会议、客服、采访等多说话人场景。
- 任务类型 / 批次：说话人日志（Speaker Diarization） · 第 5 批 · 5 个文件 · 310.5 MiB
- 原始发源地（上游）：iic/speech_campplus_speaker-diarization_common（ModelScope 上游官方 / 镜像仓） — https://www.modelscope.cn/models/iic/speech_campplus_speaker-diarization_common
- 许可：Apache-2.0（可商用）
- 下载：`modelscope download --model PassByYou888/speech-campplus-speaker-diarization-common --local_dir ./models/speech-campplus-speaker-diarization-common`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/speech-campplus-speaker-diarization-common ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/speech-campplus-speaker-diarization-common.md

### 35. TeleSpeech-ASR1.0-Large-KeSpeech 中文方言微调

- ModelScope 仓库：[PassByYou888/tele-speech-asr1.0-large-kespeech](https://www.modelscope.cn/models/PassByYou888/tele-speech-asr1.0-large-kespeech)
- 在本项目的作用：方言识别演示
- 模型作用（通用）：中国电信 TeleAI 星辰语音 1.0 的 large 档 KeSpeech 微调模型（约 3.55 GiB）：在 0.3B 预训练底座上用 KeSpeech 8 种中文方言有监督微调，可直接做方言 ASR；base 档已在库，本仓补 large 微调档。
- 任务类型 / 批次：语音转文字（Speech-to-Text (ASR)） · 第 5 批 · 2 个文件 · 3.55 GiB
- 原始发源地（上游）：TeleAI/TeleSpeech-ASR1.0（ModelScope 上游官方 / 镜像仓） — https://www.modelscope.cn/models/TeleAI/TeleSpeech-ASR1.0
- 许可：Apache-2.0（可商用）
- 下载：`modelscope download --model PassByYou888/tele-speech-asr1.0-large-kespeech --local_dir ./models/tele-speech-asr1.0-large-kespeech`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/tele-speech-asr1.0-large-kespeech ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/tele-speech-asr1.0-large-kespeech.md

### 36. OPUS-MT 中→越 CT2 int8（越南语）

- ModelScope 仓库：[PassByYou888/opus-mt-zh-vi-ct2-int8](https://www.modelscope.cn/models/PassByYou888/opus-mt-zh-vi-ct2-int8)
- 在本项目的作用：中→越翻译演示
- 模型作用（通用）：Helsinki-NLP OPUS-MT 中→越翻译模型的 CTranslate2 int8 版本（基座 Helsinki-NLP/opus-mt-zh-vi），补 CTranslate2-LF 中文到越南语的离线翻译方向。
- 任务类型 / 批次：机器翻译（Machine Translation） · 第 5 批 · 7 个文件 · 80.0 MiB
- 原始发源地（上游）：Helsinki-NLP/opus-mt-zh-vi（Helsinki-NLP 原版；由本流程用 CTranslate2 4.9.5 本地转换为 int8） — https://huggingface.co/Helsinki-NLP/opus-mt-zh-vi
- 许可：Apache-2.0（本仓为上游原版权重的本地 CTranslate2 int8 转换版；上游模型卡标注 Apache-2.0。）（可商用）
- 许可注意：本仓为上游原版权重的本地 CTranslate2 int8 转换版；上游模型卡标注 Apache-2.0。
- 下载：`modelscope download --model PassByYou888/opus-mt-zh-vi-ct2-int8 --local_dir ./models/opus-mt-zh-vi-ct2-int8`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/opus-mt-zh-vi-ct2-int8 ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/opus-mt-zh-vi-ct2-int8.md

### 37. OPUS-MT 中→意 CT2 int8（意大利语）

- ModelScope 仓库：[PassByYou888/opus-mt-zh-it-ct2-int8](https://www.modelscope.cn/models/PassByYou888/opus-mt-zh-it-ct2-int8)
- 在本项目的作用：中→意翻译演示
- 模型作用（通用）：Helsinki-NLP OPUS-MT 中→意翻译模型的 CTranslate2 int8 版本（基座 Helsinki-NLP/opus-mt-zh-it），补 CTranslate2-LF 中文到意大利语的离线翻译方向。
- 任务类型 / 批次：机器翻译（Machine Translation） · 第 5 批 · 7 个文件 · 80.1 MiB
- 原始发源地（上游）：Helsinki-NLP/opus-mt-zh-it（Helsinki-NLP 原版；由本流程用 CTranslate2 4.9.5 本地转换为 int8） — https://huggingface.co/Helsinki-NLP/opus-mt-zh-it
- 许可：Apache-2.0（本仓为上游原版权重的本地 CTranslate2 int8 转换版；上游模型卡标注 Apache-2.0。）（可商用）
- 许可注意：本仓为上游原版权重的本地 CTranslate2 int8 转换版；上游模型卡标注 Apache-2.0。
- 下载：`modelscope download --model PassByYou888/opus-mt-zh-it-ct2-int8 --local_dir ./models/opus-mt-zh-it-ct2-int8`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/opus-mt-zh-it-ct2-int8 ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/opus-mt-zh-it-ct2-int8.md

### 38. OPUS-MT 中→荷 CT2 int8（荷兰语）

- ModelScope 仓库：[PassByYou888/opus-mt-zh-nl-ct2-int8](https://www.modelscope.cn/models/PassByYou888/opus-mt-zh-nl-ct2-int8)
- 在本项目的作用：中→荷翻译演示
- 模型作用（通用）：Helsinki-NLP OPUS-MT 中→荷翻译模型的 CTranslate2 int8 版本（基座 Helsinki-NLP/opus-mt-zh-nl），补 CTranslate2-LF 中文到荷兰语的离线翻译方向。
- 任务类型 / 批次：机器翻译（Machine Translation） · 第 5 批 · 7 个文件 · 80.0 MiB
- 原始发源地（上游）：Helsinki-NLP/opus-mt-zh-nl（Helsinki-NLP 原版；由本流程用 CTranslate2 4.9.5 本地转换为 int8） — https://huggingface.co/Helsinki-NLP/opus-mt-zh-nl
- 许可：Apache-2.0（本仓为上游原版权重的本地 CTranslate2 int8 转换版；上游模型卡标注 Apache-2.0。）（可商用）
- 许可注意：本仓为上游原版权重的本地 CTranslate2 int8 转换版；上游模型卡标注 Apache-2.0。
- 下载：`modelscope download --model PassByYou888/opus-mt-zh-nl-ct2-int8 --local_dir ./models/opus-mt-zh-nl-ct2-int8`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/opus-mt-zh-nl-ct2-int8 ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/opus-mt-zh-nl-ct2-int8.md

### 39. OPUS-MT 中→乌 CT2 int8（乌克兰语）

- ModelScope 仓库：[PassByYou888/opus-mt-zh-uk-ct2-int8](https://www.modelscope.cn/models/PassByYou888/opus-mt-zh-uk-ct2-int8)
- 在本项目的作用：中→乌翻译演示
- 模型作用（通用）：Helsinki-NLP OPUS-MT 中→乌翻译模型的 CTranslate2 int8 版本（基座 Helsinki-NLP/opus-mt-zh-uk），补 CTranslate2-LF 中文到乌克兰语的离线翻译方向。
- 任务类型 / 批次：机器翻译（Machine Translation） · 第 5 批 · 7 个文件 · 64.8 MiB
- 原始发源地（上游）：Helsinki-NLP/opus-mt-zh-uk（Helsinki-NLP 原版；由本流程用 CTranslate2 4.9.5 本地转换为 int8） — https://huggingface.co/Helsinki-NLP/opus-mt-zh-uk
- 许可：Apache-2.0（本仓为上游原版权重的本地 CTranslate2 int8 转换版；上游模型卡标注 Apache-2.0。）（可商用）
- 许可注意：本仓为上游原版权重的本地 CTranslate2 int8 转换版；上游模型卡标注 Apache-2.0。
- 下载：`modelscope download --model PassByYou888/opus-mt-zh-uk-ct2-int8 --local_dir ./models/opus-mt-zh-uk-ct2-int8`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/opus-mt-zh-uk-ct2-int8 ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/opus-mt-zh-uk-ct2-int8.md

### 40. OPUS-MT 中→德/英/法/葡/西 CT2 int8（德语、英语、法语、葡萄牙语、西班牙语五语）

- ModelScope 仓库：[PassByYou888/opus-mt-tc-bible-big-zhx-multi5-ct2-int8](https://www.modelscope.cn/models/PassByYou888/opus-mt-tc-bible-big-zhx-multi5-ct2-int8)
- 在本项目的作用：中→德/英/法/葡/西翻译演示
- 模型作用（通用）：Helsinki-NLP OPUS-MT 中→德/英/法/葡/西翻译模型的 CTranslate2 int8 版本（基座 Helsinki-NLP/opus-mt-tc-bible-big-zhx-deu_eng_fra_por_spa），补 CTranslate2-LF 中文到德语、英语、法语、葡萄牙语、西班牙语五语的离线翻译方向。
- 任务类型 / 批次：机器翻译（Machine Translation） · 第 5 批 · 8 个文件 · 235.4 MiB
- 原始发源地（上游）：Helsinki-NLP/opus-mt-tc-bible-big-zhx-deu_eng_fra_por_spa（Helsinki-NLP 原版；由本流程用 CTranslate2 4.9.5 本地转换为 int8） — https://huggingface.co/Helsinki-NLP/opus-mt-tc-bible-big-zhx-deu_eng_fra_por_spa
- 许可：Apache-2.0（本仓为上游原版权重的本地 CTranslate2 int8 转换版；上游模型卡标注 Apache-2.0。）（可商用）
- 许可注意：本仓为上游原版权重的本地 CTranslate2 int8 转换版；上游模型卡标注 Apache-2.0。
- 下载：`modelscope download --model PassByYou888/opus-mt-tc-bible-big-zhx-multi5-ct2-int8 --local_dir ./models/opus-mt-tc-bible-big-zhx-multi5-ct2-int8`
- 单模型存档：https://www.modelscope.cn/models/PassByYou888/opus-mt-tc-bible-big-zhx-multi5-ct2-int8 ｜ 模型仓 ARCHIVE.md ｜ 总档案 models/opus-mt-tc-bible-big-zhx-multi5-ct2-int8.md

## 相关链接

- 网站存档（可搜索、按任务与项目筛选）：https://zpascal.net/models.html
- ModelScope 总档案（数据集）：https://www.modelscope.cn/datasets/PassByYou888/z-model-library-archive
- ModelScope 组织主页：https://www.modelscope.cn/organization/PassByYou888
