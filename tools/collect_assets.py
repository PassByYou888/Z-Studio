#!/usr/bin/env python3
"""Collect Z ecosystem assets into portable seed JSON files.

Maintainer helper (optional at runtime). All local source roots are passed as
arguments; no machine path is written into the generated JSON files.

Example:
  python tools/collect_assets.py \
    --kb-dir <knowledge-base-dir> \
    --demo-root <demo-root> \
    --modelscope-exe modelscope \
    --out-dir data/seed
"""

from __future__ import annotations

import argparse
import csv
import json
import os
import re
import subprocess
import sys
from datetime import date
from pathlib import Path

TODAY = "2026-12-25"

OWN_REPOS = [
    "Z-CVTool", "zVision", "Z-Chart", "Z-NLP", "zNetV2", "zAnalysis", "Z-MQTT",
    "FFMPEG-9.0.2-ForPascal", "MiniAudioPortPascal", "Z-H265", "Z-H264",
    "Z-MediaKit", "zGameWare", "Z-Raster", "Z-MP3", "Z-Opus", "Z-Flac", "Z-AAC",
    "Z-Script", "zCore", "Z-PasMake", "LayaForPascal", "SAM3.Pascal", "LingoFuse",
    "LingoFuse-Tools", "LingoFuse-pasAgent-v3", "CudaColorUnmixing",
    "LingoFuse-pasAgent", "CoreCipher", "LingoFuse-tsAgent", "LingoFuse-csharpAgent",
    "LingoFuse-cppAgent", "zIPC", "zAPI", "mimalloc4p", "ZNet", "Z-AI1.4",
    "ZAI_1.41", "tcmalloc4p", "jemalloc4p", "ZSnappy", "zMonitor_3rd_Core",
    "zCloud", "ZServer4D", "zShell", "ZDB2.0", "zChinese", "zSound", "zExpression",
    "ZInstaller2.0", "zAI", "NetFileService", "FastMM5", "PascalString", "zInstaller",
    "zTranslate", "FFMPEG-Header", "FastMD5", "Delphi-Cross-Socket", "JsonDataObjects",
    "fc_malloc", "CTranslator", "TTS-LF", "CTranslate2-LF", "zASR-SenseVoice",
    "zASR-Whisper", "zASR-WhisperCPP", "zASR-sherpa-onnx", "zASR-vosk-api",
    "zASR-Qwen3-ASR", "zASR-FireRedASR2", "zASR-zh-context", "zCaption-LF",
    "zTTS-Kokoro", "zTTS-MeloTTS", "zTTS-CosyVoice2", "InfiniteIoT",
    "StableDiffusion4P", "zRasterization", "PassByYou888.github.io", "PassByYou888",
]

CATEGORY_BY_REPO = {
    "AI 应用": {
        "TTS-LF", "zASR-SenseVoice", "zASR-Whisper", "zASR-WhisperCPP",
        "zASR-sherpa-onnx", "zASR-vosk-api", "zASR-Qwen3-ASR", "zASR-FireRedASR2",
        "zASR-zh-context", "zCaption-LF", "zTTS-Kokoro", "zTTS-MeloTTS",
        "zTTS-CosyVoice2", "SAM3.Pascal", "zAI", "Z-AI1.4", "ZAI_1.41",
        "LingoFuse-pasAgent", "LingoFuse-pasAgent-v3", "LingoFuse-cppAgent",
        "LingoFuse-csharpAgent", "LingoFuse-tsAgent",
    },
    "视觉与图形": {
        "Z-CVTool", "zVision", "Z-Chart", "zAnalysis", "Z-H264", "Z-H265",
        "zGameWare", "Z-Raster", "CudaColorUnmixing",
    },
    "媒体与音频": {
        "Z-MediaKit", "MiniAudioPortPascal", "Z-MP3", "Z-Opus", "Z-Flac",
        "Z-AAC", "FFMPEG-9.0.2-ForPascal", "FFMPEG-Header", "zSound",
    },
    "网络与分布式": {
        "zNetV2", "ZNet", "ZServer4D", "Z-MQTT", "zIPC", "NetFileService",
        "LingoFuse", "LingoFuse-Tools", "zCloud",
    },
    "语言与运行时": {
        "Z-Script", "zCore", "zExpression", "zAPI", "zChinese", "CoreCipher",
        "ZDB2.0", "ZInstaller2.0", "zInstaller", "Z-PasMake",
    },
    "工具与其他": {
        "mimalloc4p", "tcmalloc4p", "jemalloc4p", "ZSnappy", "zMonitor_3rd_Core",
        "FastMM5", "PascalString", "zTranslate", "FastMD5", "Delphi-Cross-Socket",
        "JsonDataObjects", "fc_malloc", "InfiniteIoT", "StableDiffusion4P",
        "zRasterization", "PassByYou888.github.io", "PassByYou888",
    },
}

FEATURED_REPOS = {
    "TTS-LF", "zASR-SenseVoice", "zASR-Whisper", "zASR-WhisperCPP",
    "zASR-sherpa-onnx", "zASR-vosk-api", "zASR-Qwen3-ASR", "zCaption-LF",
    "zTTS-Kokoro", "zTTS-MeloTTS", "zTTS-CosyVoice2", "SAM3.Pascal",
    "LayaForPascal", "CTranslate2-LF", "Z-Chart", "zVision", "zAnalysis",
    "Z-CVTool", "Z-MediaKit", "MiniAudioPortPascal", "zNetV2", "LingoFuse",
    "ZDB2.0", "Z-Script", "Z-NLP", "zGameWare",
}

REPO_SUMMARY_OVERRIDES = {
    "TTS-LF": "多引擎本地文字转语音服务与 Pascal 客户端，覆盖多套 TTS 引擎，模型经 ModelScope 下载。",
    "zASR-SenseVoice": "SenseVoice 本地语音转文字项目：Python / FunASR 服务、Pascal 客户端与 CLI / WebUI / 批处理 Demo。",
    "zASR-Whisper": "Whisper 本地语音转文字项目，Python 后端经 LingoFuse IPC 对接 Pascal 客户端与多形态 Demo。",
    "zASR-WhisperCPP": "Whisper large-v3-turbo 的 GGML 本地语音转文字项目，CPU 路径与 Pascal 客户端闭环。",
    "zASR-sherpa-onnx": "基于 sherpa-onnx 的 SenseVoiceSmall int8 本地语音转文字项目，覆盖 CLI、WebUI 与批处理。",
    "zASR-vosk-api": "基于 Vosk small Chinese 模型的本地语音转文字项目，轻量 CPU 路径与 Pascal 客户端。",
    "zASR-Qwen3-ASR": "Qwen3-ASR 本地语音转文字项目，含中文识别评测与 Pascal 客户端。",
    "zASR-FireRedASR2": "FireRedASR2 本地语音转文字项目，含 AED / LLM 权重托管与 Pascal 客户端。",
    "zASR-zh-context": "中文语音识别上下文与热词工具，为多套 zASR 后端提供统一上下文透传。",
    "zCaption-LF": "本地图像语义描述服务与 Pascal 客户端，支持 6 个图像描述模型含中文 OFA-CN。",
    "zTTS-Kokoro": "Kokoro-82M 单后端本地文字转语音项目：ONNX 模型、LingoFuse 服务与 Pascal CLI Demo。",
    "zTTS-MeloTTS": "MeloTTS 单后端本地文字转语音项目：LingoFuse 服务与 Pascal 客户端。",
    "zTTS-CosyVoice2": "CosyVoice2-0.5B 单后端本地文字转语音项目：PyTorch 后端、零样本克隆与 Pascal 客户端。",
    "CTranslator": "CTranslate2-LF 的 GitHub 副本：C++ CTranslate2 后端、LingoFuse 服务与 Pascal 前端。",
    "CTranslate2-LF": "C++ CTranslate2 0.3.0 后端、LingoFuse ipc:ct2 服务与 Pascal 5 单元前端，支持 CPU / GPU 变体。",
    "zExpression": "跨 FPC / Lazarus 与 Delphi 的表达式与序列引擎，含 LCL 设计器窗体 Demo 与自测。",
    "ZInstaller2.0": "现代 ZDB2.0 体系安装器与构建工具，提供 Delphi FMX / VCL 与 Lazarus / FPC LCL 多主题界面。",
    "zShell": "跨平台 Shell 与进程执行工具库，含 Pascal 单元与多组 Demo。",
    "InfiniteIoT": "万物共算引擎方向的预留仓库，当前为占位内容。",
    "StableDiffusion4P": "Pascal 接入 Stable Diffusion 方向的预留仓库，当前为占位内容。",
    "LingoFuse-tsAgent": "LingoFuse 的 TypeScript / JS Agent 集成方向预留仓库，当前为占位内容。",
    "zRasterization": "历史光栅化仓库，GitHub 侧因 DMCA 投诉不可访问。",
    "PassByYou888.github.io": "GitHub Pages 索引站，Z Libraries 项目索引页面。",
    "PassByYou888": "GitHub Profile 仓库，作者个人介绍与公开入口。",
}

EMPTY_REPOS = {"StableDiffusion4P", "LingoFuse-tsAgent", "InfiniteIoT", "zRasterization"}

# Folder / exe-pattern to repository mapping for the local demo binaries.
DEMO_FOLDER_REPO = {
    "aac_demo": "Z-AAC",
    "CaptionPascal_Demo": "zCaption-LF",
    "Chart_Demo": "Z-Chart",
    "CrossScoket_Demo": "zNetV2",
    "CTranslate2Pascal_Demo": "CTranslate2-LF",
    "CVTool_Demo": "Z-CVTool",
    "FFMPEG_Demo": "FFMPEG-9.0.2-ForPascal",
    "flac_demo": "Z-Flac",
    "h264_demo": "Z-H264",
    "h265_demo": "Z-H265",
    "Industry_Demo": "zAnalysis",
    "LayaPascal_Demo": "LayaForPascal",
    "Learn_Demo": "zAnalysis",
    "mediakit_Demo": "Z-MediaKit",
    "MiniAudio_Demo": "MiniAudioPortPascal",
    "MP3_Demo": "Z-MP3",
    "MQTT_Demo": "Z-MQTT",
    "Nav_Demo": "zAnalysis",
    "NLP_Demo": "Z-NLP",
    "Opus_demo": "Z-Opus",
    "PascalScript_Demo": "Z-Script",
    "player_Demo": "Z-MediaKit",
    "Render_Demo": "zVision",
    "Sam3Pascal_Demo": "SAM3.Pascal",
    "TTSPascal_Demo": "TTS-LF",
    "zChinese_Demo": "zChinese",
    "ZDB2_Demo": "ZDB2.0",
    "ZNet_Demo": "zNetV2",
}

ASR_PATTERNS = [
    ("_1704_", "zASR-Whisper"),
    ("_1705_", "zASR-Qwen3-ASR"),
    ("_1706_", "zASR-FireRedASR2"),
    ("_1707_", "zASR-sherpa-onnx"),
    ("_1708_", "zASR-vosk-api"),
    ("_1709_", "zASR-WhisperCPP"),
]

CURATED_DEMOS = {
    "_1501_TTS_LF_Studio.exe": {
        "id": "tts-studio",
        "name": "TTS-LF Voice Studio",
        "product": "TTS-LF",
        "category": "文字转语音",
        "summary": "在 Windows 桌面上选引擎、选音色、试听并保存输出，不想把文本发给在线配音网站。",
        "problem": "不想把文本发给在线配音网站，想在 Windows 桌面上选引擎、选音色、试听并保存输出。",
        "scenarios": "给本地工具或视频草稿配音；批量生成中文语音并试听音色；需要离线可控的 TTS 工作台",
        "input_output": "输入脚本文本、引擎与音色选择 → 输出试听与本地音频文件",
        "dependencies": "Windows；Lazarus / FPC 原生客户端；本地 TTS 服务（经 LingoFuse 对接）",
        "requires_local_service": True,
        "image": "assets/tts_studio.png",
        "keywords": "文字转语音 语音合成 TTS 配音 音色 试听 Voice Studio LingoFuse 本地模型",
        "status": "已实跑",
        "click_path": "先启动本地 TTS 服务，再点 [一键运行]；点详情看输入输出与边界。",
        "featured": 3,
    },
    "_1703_ZASR_SenseVoice_LCL.exe": {
        "id": "asr-sensevoice",
        "name": "zASR-SenseVoice LCL",
        "product": "zASR-SenseVoice",
        "category": "语音转文字",
        "summary": "在本机验证语音转文字，能看见转写文本、耗时与失败分支，而不是只有一个黑盒结果。",
        "problem": "需要一个能在本机验证的语音转文字方案，并且能看见转写文本、耗时与失败分支，而不是只有一个黑盒结果。",
        "scenarios": "会议录音或口述内容转写；语音输入链路验证与自检；给本地工具增加语音转文字入口",
        "input_output": "输入音频文件或采集语音 → 输出转写文本、耗时与自检结果",
        "dependencies": "Windows；Pascal / LCL 客户端；本地 ASR 服务（Python / FunASR worker）",
        "requires_local_service": True,
        "image": "assets/asr_sensevoice.png",
        "keywords": "语音转文字 语音识别 ASR 转写 录音 SenseVoice FunASR LingoFuse 自检",
        "status": "已实跑",
        "click_path": "先启动本地 ASR 服务，再点 [一键运行]；详情中查看自检与边界。",
        "featured": 3,
    },
    "_1504_zCaption_Studio.exe": {
        "id": "caption-studio",
        "name": "zCaption Studio",
        "product": "zCaption-LF",
        "category": "图片描述",
        "summary": "让图片自动得到一句自然语言描述，用于素材整理、无障碍说明或内容理解，模型运行在自己的电脑上。",
        "problem": "想让图片自动得到一句自然语言描述，用于素材整理、无障碍说明或内容理解，同时希望模型运行在自己的电脑上。",
        "scenarios": "给素材图片生成中文描述；本地图片内容理解与管理；把图像描述接入自建工具",
        "input_output": "输入图片与模型 / 粒度选择 → 输出一句中文描述与推理耗时",
        "dependencies": "Windows；Pascal / LCL 客户端；本地 Caption 服务（经 LingoFuse ipc:caption 调用）",
        "requires_local_service": True,
        "image": "assets/caption_studio.png",
        "keywords": "图片描述 图像描述 图像理解 Caption 中文描述 视觉模型 zCaption LingoFuse",
        "status": "已实跑",
        "click_path": "先启动本地 Caption 服务，再点 [一键运行]；详情中查看模型与边界。",
        "featured": 3,
    },
    "_280_Chart_Overview.exe": {
        "id": "chart-overview",
        "name": "Z-Chart Overview",
        "product": "Z-Chart",
        "category": "图表报表",
        "summary": "不想为了几张图表把整个程序塞进浏览器控件，希望桌面程序里用 Pascal / LCL 直接渲染图表。",
        "problem": "不想为了几张图表把整个程序塞进浏览器控件，希望桌面程序里用 Pascal / LCL 直接渲染折线、面积、柱状和环形图。",
        "scenarios": "工业上位机实时曲线与监控看板；检测软件内置统计报表；桌面工具中的 2D / 3D 图表",
        "input_output": "输入结构化数据与图表类型 → 输出界面图表或导出图像",
        "dependencies": "Windows；Lazarus / FPC 或 Delphi；LCL / VCL 渲染",
        "requires_local_service": False,
        "image": "assets/chart_overview.png",
        "keywords": "图表 报表 折线图 柱状图 面积图 环形图 Chart Pascal Lazarus LCL 可视化 2D 3D",
        "status": "已实跑",
        "click_path": "点 [一键运行] 打开图表总览；详情中查看图表类型与边界。",
        "featured": 3,
    },
    "_298_Industry_VisionGauge.exe": {
        "id": "vision-gauge",
        "name": "zAnalysis Vision Gauge",
        "product": "zAnalysis",
        "category": "视觉测量",
        "summary": "在一帧工业图像里同时得到尺寸和数量结果，并看见灰度均值平面、边缘穿越、阈值分割与连通域标记过程。",
        "problem": "需要在一帧工业图像里同时得到尺寸和数量结果，并且能看见灰度均值平面、边缘穿越、阈值分割与连通域标记的过程。",
        "scenarios": "工业零件宽度 / 间距测量示例；焊盘或目标区域分割与计数示例；视觉算法教学与自检界面",
        "input_output": "输入示例图像 → 输出亚像素测宽结果、焊盘计数与分割可视化",
        "dependencies": "Windows；Lazarus / FPC 或 Delphi；示例图像",
        "requires_local_service": False,
        "image": "assets/vision_gauge.png",
        "keywords": "机器视觉 视觉测量 工业视觉 亚像素 测宽 焊盘 分割 连通域 zAnalysis Pascal",
        "status": "已实跑",
        "click_path": "点 [一键运行] 打开视觉测量台；详情中查看测量流程与边界。",
        "featured": 3,
    },
    "_181_MediaKit_StreamLab.exe": {
        "id": "mediakit-streamlab",
        "name": "Z-MediaKit Stream Lab",
        "product": "Z-MediaKit",
        "category": "媒体推流",
        "summary": "验证本地推流与拉流链路是否跑通，同时看清视频编码、音频编码和封装组合的测试结果。",
        "problem": "想验证本地推流与拉流链路是否跑通，同时看清视频编码、音频编码和封装组合的测试结果。",
        "scenarios": "RTSP / RTMP 推拉流链路自检；H.264 / H.265 与多种音频组合测试；MP4 / MKV / FLAC 等容器能力验证",
        "input_output": "输入本地媒体或测试源与协议组合 → 输出推拉流状态、媒体组合结果与自检信息",
        "dependencies": "Windows；Lazarus / FPC；流媒体与编码依赖按仓库 README 说明",
        "requires_local_service": False,
        "image": "assets/mediakit_streamlab.png",
        "keywords": "RTSP RTMP 推流 拉流 流媒体 H.264 H.265 AAC MP3 FLAC Opus MediaKit 容器 Pascal",
        "status": "已实跑",
        "click_path": "点 [一键运行] 打开推拉流自检台；详情中查看媒体依赖与边界。",
        "featured": 3,
    },
}

GUIDES = [
    {
        "slug": "start-here",
        "title": "从需求找能力：Z-Studio 使用路径",
        "category": "入门",
        "summary": "用统一搜索、类型筛选和分类筛选，从 Demo、仓库、模型与知识四类资产中找到可运行入口。",
        "body": "Z-Studio 是 Z 系开源项目的本地体验启动器。顶部搜索框同时检索演示、仓库、模型和知识条目；类型下拉框可以只看 Demo、只看仓库、只看 ModelScope 模型或只看知识；分类下拉框按技术方向过滤。\n\n选中任意条目后，右侧显示元数据、依赖和边界，底部按钮执行当前条目的主操作：Demo 是一键运行，仓库是一键下载，模型是一键下载，知识是阅读全文。第一次使用建议先用 Demo 类型浏览标为“已实跑”的精选条目。\n\n公开数据库只保存仓库地址、相对路径提示与公开说明，不包含任何本机绝对路径。本机目录通过设置窗口、环境变量或命令行参数指定。",
        "keywords": "Z-Studio 使用 搜索 分类 筛选 一键运行 Demo 仓库 模型 知识",
    },
    {
        "slug": "local-experience",
        "title": "本地体验流程：下载仓库 → 定位程序 → 启动 Demo",
        "category": "使用指南",
        "summary": "Z-Studio 如何在本地 Demo 根目录、已下载仓库和自动构建之间定位并启动演示程序。",
        "body": "启动 Demo 时，Z-Studio 按以下顺序解析可执行文件：先在本机 Demo 根目录按登记的相对路径查找；再在已下载仓库目录中按相对路径和可执行文件名递归查找。\n\n如果可执行文件不存在，一键运行会先确保仓库已经下载到安装目录，然后再次查找；若仓库包含 pmmake.pms 且本机可用 pmmake，则自动执行 Release 构建后再查找。构建仍找不到目标程序时，界面会给出明确的日志和下一步命令，不会假装启动成功。\n\n部分 AI Demo 依赖本地服务（TTS、ASR、Caption）。Z-Studio 负责定位并启动桌面 Demo，不自动拉起用户自己的模型服务进程；模型权重可由模型页一键下载。",
        "keywords": "本地体验 下载 仓库 定位 可执行文件 启动 Demo pmmake 构建 依赖 服务",
    },
    {
        "slug": "modelscope-download",
        "title": "通过 ModelScope 下载模型到本机",
        "category": "模型",
        "summary": "模型页展示 PassByYou888 名下公开与私有模型仓，主操作调用 ModelScope CLI 下载到本机模型目录。",
        "body": "模型条目来自 ModelScope 个人主页 PassByYou888。每条记录包含仓库 ID、可见性、任务方向、关联项目、许可、下载量与点赞数。\n\n点击模型的一键下载后，Z-Studio 调用 modelscope download --model <owner/name> --local-dir <目录>，把整个模型仓快照拉取到本机模型根目录下的同名文件夹。需要先安装 ModelScope CLI 并保证 modelscope 命令在 PATH 中；私有仓还需要先在本机完成 ModelScope 登录。\n\n如果只要验证链路或只缺某个文件，可在命令行的模型下载命令里加 --include 参数，例如 --include README.md，只下载匹配的文件。",
        "keywords": "ModelScope 模型 下载 modelscope download 权重 本地 目录 私有仓 CLI",
    },
    {
        "slug": "tts-guide",
        "title": "文字转语音（TTS）技术路线",
        "category": "AI 应用",
        "summary": "TTS-LF 多引擎工作台与 zTTS-Kokoro、zTTS-MeloTTS、zTTS-CosyVoice2 单后端项目的分工。",
        "body": "TTS-LF 是本地多引擎文字转语音总入口，提供统一 LingoFuse 服务、Pascal 客户端、Voice Studio 桌面演示与批量脚本；模型与引擎变体通过 ModelScope 托管。\n\nzTTS 系列按后端拆分：zTTS-Kokoro 使用 Kokoro-82M ONNX，适合轻量 CPU 路径；zTTS-CosyVoice2 使用 PyTorch 后端并支持零样本参考克隆；zTTS-MeloTTS 提供 MeloTTS 后端。每个项目都有独立模型下载器与 Pascal CLI，部分后端提供 WebUI 与文件批处理。\n\n先看 Demo 的截图与依赖，再在模型页下载对应权重。TTS Demo 需要先启动项目自带的本地 TTS 服务。",
        "keywords": "TTS 文字转语音 语音合成 TTS-LF zTTS Kokoro MeloTTS CosyVoice2 模型 引擎",
    },
    {
        "slug": "asr-guide",
        "title": "语音转文字（ASR）技术路线",
        "category": "AI 应用",
        "summary": "zASR 系列覆盖 SenseVoice、Whisper、WhisperCPP、sherpa-onnx、Vosk、Qwen3-ASR 与 FireRedASR2。",
        "body": "zASR 系列按模型后端拆分，每个仓库保持独立的模型下载、服务、Pascal 客户端与验收边界。zASR-SenseVoice 是入门项目，提供 10 项自检与 LCL 界面；zASR-sherpa-onnx 走 CPU int8 路径；zASR-vosk-api 体积小、适合轻量中文识别；zASR-Whisper 与 zASR-WhisperCPP 覆盖 Whisper 后端；zASR-Qwen3-ASR 与 zASR-FireRedASR2 面向更高精度的中文场景。\n\nzASR-zh-context 为多个后端提供上下文与热词透传。所有模型权重托管在 ModelScope 的 PassByYou888 仓库下。\n\nASR Demo 启动前需要对应项目的本地服务；CPU / GPU 性能、CER / WER 与 RTF 以各仓库验收记录为准。",
        "keywords": "ASR 语音转文字 语音识别 zASR SenseVoice Whisper WhisperCPP sherpa-onnx Vosk Qwen3 FireRed 模型",
    },
    {
        "slug": "caption-guide",
        "title": "图像语义描述：zCaption-LF",
        "category": "AI 应用",
        "summary": "zCaption-LF 通过 LingoFuse ipc:caption 服务接入 Pascal，支持 6 个图像描述模型与中文 OFA-CN。",
        "body": "zCaption-LF 把图像语义描述能力接到本地桌面：Python 服务加载模型，经 LingoFuse 命名管道或共享内存 IPC 提供给 Pascal 客户端；仓库包含 CLI、Studio 与 Compare 三个 Demo。\n\n公开托管的图像描述模型包括 Florence-2、BLIP、GIT 与 OFA-CN 中文系列，模型页按任务标注“图像描述”。使用 Studio 前先启动项目提供的 Caption 服务，并确保对应模型已下载到服务配置的目录。\n\n边界：描述结果是自然语言句子，不等同于 OCR 文本提取，也不替代目标检测框；具体模型许可见各仓库与模型卡。",
        "keywords": "图像描述 图像语义描述 Caption zCaption Florence BLIP GIT OFA 中文 模型 LingoFuse",
    },
    {
        "slug": "vision-guide",
        "title": "视觉、图表与工业分析路线",
        "category": "视觉与图形",
        "summary": "zVision、Z-Raster、Z-Chart、Z-CVTool 与 zAnalysis 的能力分工和代表 Demo。",
        "body": "zVision 是独立 Object Pascal 视觉库，覆盖光栅、编解码、AGG、DrawEngine / Chart / UI、CVTool、H.264 / H.265 与 FFmpeg 绑定；Z-Raster 是独立光栅与渲染栈；Z-Chart 专注图表与脚本图表；Z-CVTool 提供 60 个图像处理与计算机视觉单元、78 台实验台；zAnalysis 覆盖数据分析、渲染、统计学习、行业套件与机器视觉测量。\n\n如果要在桌面程序里直接画图表，从 Z-Chart 的 Overview Demo 开始；要验证工业视觉测量与分割，从 zAnalysis 的 Vision Gauge Demo 开始；要批量找图像处理实验台，浏览 Z-CVTool 的 Demo 记录。\n\nDemo 目录里的每个可执行程序都是独立条目，按仓库归类，可直接搜索名称或分类。",
        "keywords": "视觉 图表 工业分析 zVision Z-Raster Z-Chart Z-CVTool zAnalysis 机器视觉 图表 渲染",
    },
    {
        "slug": "media-guide",
        "title": "媒体与编解码：Z-MediaKit 与音频库",
        "category": "媒体与音频",
        "summary": "Z-MediaKit 容器与流媒体、MiniAudioPortPascal 音频栈，以及 MP3 / Opus / FLAC / AAC / H.264 / H.265 独立库。",
        "body": "Z-MediaKit 提供纯 Pascal 媒体容器、播放器与流媒体能力，包含 MP4 / MKV / FLAC、RTSP / RTMP 推拉流；代表 Demo 是 Stream Lab 自检台。MiniAudioPortPascal 是纯 Pascal MiniAudio 音频栈，覆盖 MP3 / AAC / FLAC / Opus 编解码、播放、采集与混音。\n\n独立编解码仓库按格式拆分：Z-MP3、Z-Opus、Z-Flac、Z-AAC、Z-H264、Z-H265。FFMPEG-9.0.2-ForPascal 提供 FFmpeg 9.0.2 的 Pascal 动态绑定、媒体单元与多平台预编译库。\n\n媒体 Demo 的边界以各仓库 README 与 THIRD_PARTY_NOTICES 为准，涉及编码标准、专利或第三方绑定时不要跨仓库推断能力。",
        "keywords": "媒体 编解码 MediaKit MiniAudio MP3 Opus FLAC AAC H264 H265 FFmpeg RTSP RTMP 容器 流媒体",
    },
    {
        "slug": "network-guide",
        "title": "网络、跨语言与 Agent 路线",
        "category": "网络与分布式",
        "summary": "zNetV2、Z-MQTT、LingoFuse 家族与 zIPC 在网络与跨语言集成中的位置。",
        "body": "zNetV2 是纯 Pascal 网络与分布式应用内核，整合 Z.Net、C4、ZDB2、FS3 与统一接口；Z-MQTT 提供 MQTT 3.1 / 3.1.1 / 5.0 客户端与代理；zIPC 提供跨进程通信基础；NetFileService 提供文件服务能力。\n\nLingoFuse 是跨语言 RPC 地基，提供 21 种语言原生绑定，零 IDL，共享内存 IPC 与跨机网格；LingoFuse-Tools 是接口生成层；LingoFuse-pasAgent 系列让 Pascal 与 AI Agent 互操作；LingoFuse-cppAgent / csharpAgent / tsAgent 负责其他语言的集成层。\n\n如果目标是给本地 AI 服务接 Pascal 客户端，优先看 LingoFuse 与对应项目的服务端口；如果目标是网络协议或 MQTT，直接看 zNetV2 与 Z-MQTT。",
        "keywords": "网络 分布式 跨语言 Agent zNetV2 Z-MQTT LingoFuse zIPC NetFileService MQTT RPC IPC",
    },
    {
        "slug": "database-runtime",
        "title": "数据库与运行时：ZDB2.0、zCore、Z-Script、zExpression",
        "category": "语言与运行时",
        "summary": "Z 系自有数据、核心运行时、脚本引擎与表达式引擎的定位。",
        "body": "ZDB2.0 是 Z 系自有的现代数据库体系，包含块存储引擎、DataSet 关系层、SQL、脚本与命令行工具，强调断电恢复与事务型写入。zCore 是基础库，面向 App 构建引用，不含网络、图像与 AI。\n\nZ-Script 是跨 FPC / Lazarus 与 Delphi 的 Pascal 脚本引擎，包含 AST、字节码 VM、调试器与大量示例；zExpression 是表达式与序列引擎，提供 LCL 设计器窗体 Demo 与自测；zAPI 提供统一 API 基础；CoreCipher 是 Delphi / FPC 标准化密码库。\n\nZInstaller2.0 与 Z-PasMake 负责工程构建与安装体验：PascalMake 可从脚本生成 Lazarus .lpi 与 Delphi .dproj 并驱动构建。",
        "keywords": "数据库 运行时 ZDB2 zCore Z-Script zExpression zAPI CoreCipher Z-PasMake 构建 安装",
    },
    {
        "slug": "build-pascal",
        "title": "PascalMake 构建与 Lazarus / FPC 环境",
        "category": "使用指南",
        "summary": "Z 系桌面项目使用 Lazarus / FPC LCL 与设计器窗体，PascalMake 负责工程生成与构建。",
        "body": "带界面的 Delphi / Lazarus 项目采用设计器窗体文件与代码成对实现：Lazarus 使用 .lfm 与 .pas，Delphi 使用 .dfm / .fmx 与 .pas。Z-Studio 本身也遵循这一规则，界面控件与布局定义在 .lfm 中，代码只处理事件与数据绑定。\n\n使用 PascalMake 的仓库通常含 pmmake.pms。生成并构建 Release 的通用命令是：pmmake pmmake.pms --build --mode=Release。运行前确认 lazbuild 与 FPC 已在 PATH 中；Z-Studio 的自动构建只在仓库存在 pmmake.pms 且本机可找到 pmmake 时触发。\n\n某些仓库同时提供 Delphi 与 Lazarus 工程，或需要 CUDA、FFmpeg、Python 服务等外部依赖；请以仓库 README 与验收记录为准。",
        "keywords": "PascalMake pmmake Lazarus FPC LCL LFM 设计器 构建 Release 环境 依赖",
    },
    {
        "slug": "github-gitee",
        "title": "GitHub、Gitee 与 ModelScope 入口关系",
        "category": "使用指南",
        "summary": "仓库清单同时登记 GitHub 与 Gitee 地址；模型统一从 ModelScope 个人主页下载。",
        "body": "公开仓库主地址在 GitHub 的 PassByYou888 账号下，Gitee 的 passbyyou888 账号作为国内镜像入口。Z-Studio 数据库为每个仓库保存两个地址，界面优先打开 GitHub，下载失败时引擎会尝试备用源。\n\n模型不进入源码 Git，统一托管在 ModelScope 的 PassByYou888 主页；模型条目的 ID 即 owner/name，可直接用 modelscope download 拉取。\n\n知识条目分为两类：随数据库发布的公开指南与项目摘要，以及用户通过 --import-kb 从本机 Markdown 目录导入的个人知识。导入内容只写入本机数据库副本，不回写公开种子库。",
        "keywords": "GitHub Gitee ModelScope 仓库 镜像 模型 下载 知识 导入 --import-kb",
    },
]


def slugify(text: str) -> str:
    import hashlib
    s = text.lower()
    s = re.sub(r"[^a-z0-9]+", "-", s).strip("-")
    if not s:
        return "u" + hashlib.md5(text.encode("utf-8")).hexdigest()[:8]
    return s


def parse_size_mb(text: str) -> float:
    m = re.search(r"([0-9.]+)\s*(GB|MB|KB)", text or "")
    if not m:
        return 0.0
    v = float(m.group(1))
    unit = m.group(2)
    if unit == "GB":
        return round(v * 1024, 2)
    if unit == "KB":
        return round(v / 1024, 3)
    return round(v, 2)


def humanize_exe(stem: str) -> str:
    s = re.sub(r"^_?\d+_", "", stem)
    s = s.replace("_", " ").replace("-", " ")
    s = re.sub(r"\s+", " ", s).strip()
    return s or stem


def parse_status_md(path: Path) -> dict:
    info = {}
    if not path.exists():
        return info
    text = path.read_text(encoding="utf-8", errors="replace")
    for line in text.splitlines():
        if not line.startswith("| ") or line.count("|") < 6:
            continue
        cols = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cols) < 5:
            continue
        name = cols[0].strip("` ")
        if not name or name in ("项目", "空项目", "---") or set(name) <= set("-: "):
            continue
        # Main inventory table: 项目 / 体积 / 最近维护 / 空项目 / 一句话用途
        if re.match(r"^[0-9.]+ ?(GB|MB|KB)$", cols[1]):
            info[name] = {
                "size_mb": parse_size_mb(cols[1]),
                "updated": cols[2],
                "empty": "是" in cols[3],
                "summary": cols[4],
            }
        elif name in EMPTY_REPOS and len(cols) >= 4:
            info.setdefault(name, {"summary": cols[3], "empty": True})
    return info


def parse_code_csv(path: Path) -> dict:
    data = {}
    if not path.exists():
        return data
    with path.open(encoding="utf-8-sig", newline="") as f:
        for row in csv.DictReader(f):
            name = (row.get("仓库") or "").strip()
            if not name:
                continue
            def iv(k):
                try:
                    return int(float((row.get(k) or "0").replace(",", "")))
                except Exception:
                    return 0
            data[name] = {
                "code_lines": iv("总代码行"),
                "pascal": iv("Pascal"),
                "cpp": iv("C/C++"),
                "python": iv("Python"),
                "files": iv("代码文件数"),
            }
    return data


def repo_category(name: str) -> str:
    for cat, names in CATEGORY_BY_REPO.items():
        if name in names:
            return cat
    return "工具与其他"


def build_repos(kb_dir: Path, demo_repo_primary: dict) -> list:
    status = parse_status_md(kb_dir / "10_MAP" / "GitHub公开仓库状态总览.md")
    code = parse_code_csv(kb_dir / "10_MAP" / "R盘GitHub仓库代码量统计.csv")
    repos = []
    for name in OWN_REPOS:
        st = status.get(name, {})
        cd = code.get(name, {})
        summary = REPO_SUMMARY_OVERRIDES.get(name) or st.get("summary") or ""
        summary = re.sub(r"`", "", summary).strip()
        if not summary:
            summary = f"{name} 开源项目仓库。"
        if name in EMPTY_REPOS or st.get("empty"):
            has_code = 0
        else:
            has_code = 1
        if cd:
            if cd["cpp"] > 0 and cd["cpp"] >= max(cd["pascal"], cd["python"]):
                language = "C/C++"
            elif cd["python"] > 0 and cd["python"] >= cd["pascal"]:
                language = "Python"
            else:
                language = "Pascal"
        else:
            language = "Pascal"
        updated = st.get("updated") or TODAY
        keywords = " ".join([
            name, repo_category(name), language, summary[:120],
            "GitHub Gitee 开源 仓库 下载",
        ])
        repos.append({
            "id": name,
            "name": name,
            "owner": "PassByYou888",
            "url": f"https://github.com/PassByYou888/{name}",
            "gitee_url": f"https://gitee.com/passbyyou888/{name}",
            "category": repo_category(name),
            "language": language,
            "summary": summary,
            "license": "MIT" if name not in ("Delphi-Cross-Socket", "JsonDataObjects", "fc_malloc", "FastMM5") else "见仓库",
            "size_mb": st.get("size_mb", 0.0),
            "updated_at": updated,
            "has_code": has_code,
            "code_lines": cd.get("code_lines", 0),
            "code_files": cd.get("files", 0),
            "archived": 1 if name in ("ZServer4D", "ZNet", "FastMD5", "PascalString", "zCloud") else 0,
            "featured": 2 if name in FEATURED_REPOS else 0,
            "primary_demo_id": demo_repo_primary.get(name, ""),
            "build_hint": "pmmake pmmake.pms --build --mode=Release",
            "keywords": keywords,
            "search_text": " ".join([name, repo_category(name), language, summary, keywords]),
        })
    return repos


def resolve_demo_repo(folder: str, exe_name: str) -> str:
    if folder == "zASRPascal_Demo":
        for pat, repo in ASR_PATTERNS:
            if pat in exe_name:
                return repo
        if "Whisper" in exe_name:
            return "zASR-Whisper"
        return "zASR-SenseVoice"
    return DEMO_FOLDER_REPO.get(folder, "")


def build_demos(demo_root: Path, repo_by_id: dict) -> tuple[list, dict]:
    demos = []
    used_ids = set()
    folder_primary = {}
    if not demo_root.exists():
        print(f"warning: demo root does not exist: {demo_root}", file=sys.stderr)
        return demos, folder_primary
    for folder in sorted([p for p in demo_root.iterdir() if p.is_dir()], key=lambda p: p.name.lower()):
        if not folder.name.lower().endswith("demo"):
            continue
        exes = []
        for p in folder.rglob("*.exe"):
            low = p.name.lower()
            if any(x in low for x in ("setup", "install", "unins", "update", "crash", "report")):
                continue
            if p.name.lower() == "ct2_lf_service.exe":
                continue
            exes.append(p)
        exes.sort(key=lambda p: p.name.lower())
        for exe in exes:
            rel = exe.relative_to(demo_root).as_posix()
            repo_id = resolve_demo_repo(folder.name, exe.name)
            if not repo_id or repo_id not in repo_by_id:
                continue
            stem = exe.stem
            curated = CURATED_DEMOS.get(exe.name)
            if curated:
                demo_id = curated["id"]
                name = curated["name"]
                category = curated["category"]
                summary = curated["summary"]
                problem = curated.get("problem", summary)
                scenarios = curated.get("scenarios", "")
                input_output = curated.get("input_output", "")
                dependencies = curated.get("dependencies", "")
                req_service = curated.get("requires_local_service", False)
                image = curated.get("image", "")
                keywords = curated.get("keywords", "")
                status = curated.get("status", "已实跑")
                click_path = curated.get("click_path", "")
                featured = curated.get("featured", 1)
            else:
                base_id = f"{slugify(repo_id)}-{slugify(humanize_exe(stem))}"
                demo_id = base_id
                n = 2
                while demo_id in used_ids:
                    demo_id = f"{base_id}-{n}"
                    n += 1
                name = f"{humanize_exe(stem)}"
                category = repo_by_id[repo_id]["category"]
                if repo_id.startswith("zASR-"):
                    category = "语音转文字"
                elif repo_id in ("TTS-LF", "zTTS-Kokoro", "zTTS-MeloTTS", "zTTS-CosyVoice2"):
                    category = "文字转语音"
                elif repo_id == "zCaption-LF":
                    category = "图片描述"
                elif repo_id == "Z-Chart":
                    category = "图表报表"
                summary = f"{repo_id} 的本机示例程序（{exe.name}），来自 {folder.name} 目录，可在 Z-Studio 中定位、下载仓库并一键运行。"
                problem = summary
                scenarios = f"验证 {repo_id} 的 {humanize_exe(stem)} 功能；作为二次开发的参考界面；本机回归与演示"
                input_output = "以该 Demo 界面实际输入输出为准；详情与仓库 README 提供能力边界。"
                dependencies = f"Windows；{repo_by_id[repo_id]['language']}；{repo_id} 仓库"
                req_service = repo_id in ("TTS-LF", "zTTS-Kokoro", "zTTS-MeloTTS", "zTTS-CosyVoice2", "zCaption-LF", "zASR-SenseVoice", "zASR-Whisper", "zASR-WhisperCPP", "zASR-sherpa-onnx", "zASR-vosk-api", "zASR-Qwen3-ASR", "zASR-FireRedASR2")
                image = ""
                keywords = f"{repo_id} {folder.name} {humanize_exe(stem)} {category} Demo 桌面 本地 运行"
                status = "目录已登记"
                click_path = "点 [一键运行]：若本机已有 Demo 根目录则直接启动，否则下载仓库并尝试定位或构建。"
                featured = 0
            used_ids.add(demo_id)
            exe_rel = rel
            demos.append({
                "id": demo_id,
                "repo_id": repo_id,
                "name": name,
                "product": repo_id,
                "category": category,
                "summary": summary,
                "problem": problem,
                "scenarios": scenarios,
                "input_output": input_output,
                "dependencies": dependencies,
                "requires_local_service": 1 if req_service else 0,
                "exe_name": exe.name,
                "exe_rel": exe_rel,
                "local_dir_hint": folder.name,
                "image": image,
                "keywords": keywords,
                "status": status,
                "click_path": click_path,
                "build_hint": "pmmake pmmake.pms --build --mode=Release",
                "featured": featured,
                "updated_at": TODAY,
                "search_text": " ".join([
                    demo_id, name, repo_id, category, summary, problem, dependencies,
                    keywords, exe.name, folder.name, "Demo 演示 本地 运行",
                ]),
            })
            folder_primary.setdefault(repo_id, demo_id)
    # Curated demos should win as primary entries when present.
    for d in sorted(demos, key=lambda x: (-x["featured"], x["id"])):
        if d["featured"] > 0:
            folder_primary[d["repo_id"]] = d["id"]
    return demos, folder_primary


def map_model(name: str) -> tuple[str, str]:
    low = name.lower()
    project = ""
    task = "其他模型"
    if "tts-lf" in low:
        task = "文字转语音"
        if "kokoro" in low:
            project = "zTTS-Kokoro"
        elif "melotts" in low:
            project = "zTTS-MeloTTS"
        elif "cosyvoice2" in low:
            project = "zTTS-CosyVoice2"
        else:
            project = "TTS-LF"
    if low.startswith("moss-tts") or low.startswith("vibevoice"):
        task = "文字转语音"
        project = "TTS-LF"
    elif low.startswith("dolphin") or low.startswith("tele-speech") or low.startswith("seaco-paraformer") or low.startswith("belle-whisper"):
        task = "语音转文字"
        project = "zASR"
    elif low.startswith("m2m100") or low.startswith("opus-mt"):
        task = "机器翻译"
        project = "CTranslate2-LF"
    elif low.startswith("frcrn"):
        task = "语音增强"
        project = "zASR"
    elif low.startswith("emotion2vec"):
        task = "语音情感识别"
        project = "zASR"
    elif low.startswith("zipformer-audio-tagging"):
        task = "音频事件识别"
        project = "zASR"
    elif low.startswith("pp-lcnet-doc-ori"):
        task = "文档方向分类"
        project = "zOCR"
    elif low.startswith("pp-ocrv5"):
        task = "图像文字识别"
        project = "zOCR"
    elif low.startswith("pp-formulanet"):
        task = "公式识别"
        project = "zOCR"
    elif low.startswith("slanet"):
        task = "表格结构识别"
        project = "zOCR"
    elif low.startswith("qwen2.5-coder"):
        task = "代码大模型"
        project = "Z-AgentHub"
    elif low.startswith("bge-reranker") or low.startswith("qwen3-reranker"):
        task = "文本重排序"
        project = "Z-AgentHub"
    elif low.startswith("bge-large-zh"):
        task = "文本向量"
        project = "Z-Studio"
    elif low.startswith("qwen3-embedding"):
        task = "文本向量"
        project = "Z-AgentHub"
    elif low.startswith("chinese-clip"):
        task = "图文匹配"
        project = "Z-Studio"
    elif low.startswith("campplus"):
        task = "声纹识别"
        project = "zASR"
    elif low.startswith("pp-doclayout"):
        task = "文档版面分析"
        project = "zOCR"
    elif low.startswith("qwen3-8b") or low.startswith("qwen3-0.6b"):
        task = "语言大模型"
        project = "Z-AgentHub"
    elif low.startswith("qwen3-4b-instruct") or low.startswith("nomic-embed"):
        task = "语言大模型" if low.startswith("qwen3-4b-instruct") else "文本向量"
        project = "LingoFuse-pasAgent-v3"
    elif low.startswith("qwen3.5-9b") or low.startswith("qwen3-vl") or low.startswith("qwen2.5-vl"):
        task = "视觉语言大模型"
        project = "Z-AgentHub"
    elif low.startswith("bge-m3"):
        task = "文本向量"
        project = "Z-AgentHub"
    elif low.startswith("paddleocr") or low.startswith("deepseek-ocr"):
        task = "图像文字识别"
        project = "zOCR"
    elif low.startswith("nllb"):
        task = "机器翻译"
        project = "CTranslate2-LF"
    elif low.startswith("laya"):
        task = "决策模型"
        project = "LayaForPascal"
    elif low.startswith("sam3"):
        task = "图像分割"
        project = "SAM3.Pascal"
    elif "ctranslate2" in low:
        task = "机器翻译"
        project = "CTranslate2-LF"
    elif any(x in low for x in ("firered",)):
        task = "语音转文字"
        project = "zASR-FireRedASR2"
    elif "vosk" in low:
        task = "语音转文字"
        project = "zASR-vosk-api"
    elif "sherpa" in low or "paraformer" in low:
        task = "语音转文字"
        project = "zASR-sherpa-onnx"
    elif "qwen3-asr" in low or "forcedaligner" in low:
        task = "语音转文字"
        project = "zASR-Qwen3-ASR"
    elif "whisper" in low and "ggml" in low:
        task = "语音转文字"
        project = "zASR-WhisperCPP"
    elif "whisper" in low:
        task = "语音转文字"
        project = "zASR-Whisper"
    elif "sensevoice" in low:
        task = "语音转文字"
        project = "zASR-SenseVoice"
    elif any(x in low for x in ("asr", "fsmn")):
        task = "语音转文字"
        project = "zASR-SenseVoice"
    elif any(x in low for x in ("mplug", "git-base", "git-large", "blip", "ofa-cn")):
        task = "图像描述"
        project = "zCaption-LF"
    elif low.startswith("sd-models"):
        task = "图像生成"
        project = "StableDiffusion4P"
    return project, task


def build_models(modelscope_exe: str) -> list:
    models = []
    try:
        out = subprocess.check_output(
            [modelscope_exe, "list", "--repo-type", "model", "--owner", "PassByYou888", "--all", "--page-size", "100"],
            stderr=subprocess.STDOUT, text=True, encoding="utf-8", errors="replace", timeout=120,
        )
    except Exception as exc:
        print(f"warning: modelscope list failed: {exc}", file=sys.stderr)
        return models
    for line in out.splitlines():
        m = re.match(r"^(PassByYou888/\S+)\s+(public|private|internal)\s+(\d+)\s+(\d+)\s+(\S.*)?$", line.strip())
        if not m:
            continue
        repo_id, visibility, downloads, likes, license_name = m.groups()
        name = repo_id.split("/", 1)[1]
        project, task = map_model(name)
        license_name = (license_name or "-").strip()
        if license_name == "-":
            license_name = "未标注"
        if visibility == "public":
            summary = f"{project or '通用'} 方向的{task}模型仓，公开托管在 ModelScope，可用 modelscope download 一键下载到本机。"
        else:
            summary = f"{project or '通用'} 方向的{task}模型仓，当前为{visibility}仓，需要先登录且具备权限后才能下载。"
        keywords = f"{repo_id} {name} {task} {project} ModelScope 模型 下载 权重"
        models.append({
            "id": repo_id,
            "owner": "PassByYou888",
            "name": name,
            "url": f"https://www.modelscope.cn/models/{repo_id}",
            "visibility": visibility,
            "task": task,
            "project_id": project,
            "downloads": int(downloads),
            "likes": int(likes),
            "license": license_name,
            "summary": summary,
            "keywords": keywords,
            "updated_at": TODAY,
            "search_text": " ".join([repo_id, name, task, project, visibility, license_name, summary, keywords]),
        })
    return models


def build_knowledge(repos: list, demos: list, models: list) -> list:
    entries = []
    demo_by_repo = {}
    for d in demos:
        demo_by_repo.setdefault(d["repo_id"], []).append(d)
    model_by_project = {}
    for m in models:
        if m["project_id"]:
            model_by_project.setdefault(m["project_id"], []).append(m)
    for g in GUIDES:
        entries.append({
            "slug": g["slug"],
            "title": g["title"],
            "kind": "guide",
            "category": g["category"],
            "source": "docs/guides",
            "summary": g["summary"],
            "body": g["body"],
            "keywords": g["keywords"],
            "updated_at": TODAY,
            "featured": 1,
            "search_text": " ".join([g["title"], g["category"], g["summary"], g["body"], g["keywords"], "知识 指南"]),
        })
    for r in repos:
        if r["has_code"] == 0:
            continue
        ds = demo_by_repo.get(r["id"], [])
        ms = model_by_project.get(r["id"], [])
        lines = [
            r["summary"],
            "",
            f"技术方向：{r['category']}；主要语言：{r['language']}；公开仓库：{r['url']}",
            f"国内镜像：{r['gitee_url']}",
        ]
        if r["code_lines"]:
            lines.append(f"代码规模：主仓库工作树约 {r['code_lines']:,} 行代码、{r['code_files']} 个代码文件。")
        if ds:
            lines.append(f"已登记 Demo：{len(ds)} 个。代表入口：{ds[0]['name']}（{ds[0]['exe_name']}）。")
        if ms:
            lines.append("关联 ModelScope 模型：" + "、".join(m["name"] for m in ms[:8]) + (" 等。" if len(ms) > 8 else "。"))
        if r["build_hint"]:
            lines.append(f"构建提示：{r['build_hint']}。")
        lines.append("以上信息来自公开仓库清单与项目摘要；具体依赖、许可与实跑边界以仓库 README 与验收记录为准。")
        body = "\n".join(lines)
        entries.append({
            "slug": "repo-" + slugify(r["id"]),
            "title": f"{r['id']}：{r['summary'][:48]}",
            "kind": "repo",
            "category": r["category"],
            "source": r["url"],
            "summary": r["summary"],
            "body": body,
            "keywords": f"{r['id']} {r['category']} {r['language']} {r['keywords']}",
            "updated_at": r["updated_at"],
            "featured": 0,
            "search_text": " ".join([r["id"], r["category"], r["summary"], body, "知识 项目 仓库"]),
        })
    # One aggregate knowledge page per model task, grouping ModelScope assets.
    tasks = {}
    for m in models:
        tasks.setdefault(m["task"], []).append(m)
    for task, items in sorted(tasks.items()):
        names = [x["name"] for x in items]
        body = (
            f"该任务方向在 ModelScope 共登记 {len(items)} 个模型仓：\n\n"
            + "\n".join(f"- {x['id']}（{x['visibility']}，{x['license']}，关联 {x['project_id'] or '未指定'}）" for x in items)
            + "\n\n下载方式：modelscope download --model <owner/name> --local-dir <目录>。"
        )
        entries.append({
            "slug": "models-" + slugify(task),
            "title": f"{task}模型清单",
            "kind": "guide",
            "category": "模型",
            "source": "https://www.modelscope.cn/models/PassByYou888",
            "summary": f"ModelScope 上 PassByYou888 名下的{task}模型仓清单。",
            "body": body,
            "keywords": f"{task} 模型 ModelScope 清单 下载",
            "updated_at": TODAY,
            "featured": 0,
            "search_text": " ".join([task, "模型 清单 ModelScope 下载", " ".join(names)]),
        })
    return entries


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--kb-dir", required=True)
    ap.add_argument("--demo-root", required=True)
    ap.add_argument("--modelscope-exe", default="modelscope")
    ap.add_argument("--out-dir", required=True)
    args = ap.parse_args()

    kb_dir = Path(args.kb_dir)
    demo_root = Path(args.demo_root)
    out_dir = Path(args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)

    # First pass: scan demos to establish primary demo per repo, then repos.
    demos, primary = build_demos(demo_root, {n: {"id": n, "category": repo_category(n), "language": "Pascal"} for n in OWN_REPOS})
    repos = build_repos(kb_dir, primary)
    repo_by_id = {r["id"]: r for r in repos}
    # Re-run demos with real repo metadata (language/category) for consistent records.
    demos, primary = build_demos(demo_root, repo_by_id)
    for r in repos:
        r["primary_demo_id"] = primary.get(r["id"], "")
        if r["primary_demo_id"]:
            d = next((x for x in demos if x["id"] == r["primary_demo_id"]), None)
            if d and not d["image"]:
                pass
    models = build_models(args.modelscope_exe)
    knowledge = build_knowledge(repos, demos, models)

    def write(name, obj):
        p = out_dir / name
        p.write_text(json.dumps(obj, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        print(f"wrote {p} ({p.stat().st_size:,} bytes)")

    write("repos.json", repos)
    write("demos.json", demos)
    write("models.json", models)
    write("knowledge.json", knowledge)
    print(f"summary: repos={len(repos)} demos={len(demos)} models={len(models)} knowledge={len(knowledge)}")
    print(f"demos_with_image={sum(1 for d in demos if d['image'])} repos_with_primary={sum(1 for r in repos if r['primary_demo_id'])}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())