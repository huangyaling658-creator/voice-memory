# Voice Memory

> 用声音记录思考，用AI整理记忆。

## 项目概述

Voice Memory 是一款 iOS 语音笔记应用，让用户通过语音快速记录想法和灵感。应用利用 AI 技术将录音自动转录为文字、润色优化文本内容，并智能生成相关话题标签，帮助用户高效管理和回顾自己的思考记录。

## 功能需求

### 核心功能

| 功能 | 说明 |
|------|------|
| **录音** | 点击底部录音按钮开始录音，不限时长，用户手动结束 |
| **语音转文字** | 录音结束后通过 SiliconFlow ASR API 将语音转为文字 |
| **文字润色** | 通过 SiliconFlow Chat API 对转录文本进行润色，减少错别字，提升流畅度 |
| **智能标签** | AI 根据内容提出3个相关话题标签（#标签格式），指引下一步思考方向 |
| **今日总结** | 汇总当日所有录音，AI 生成当日思考总结 |
| **录音播放** | 支持原始录音的回放 |
| **历史记录** | 按时间倒序展示所有录音记录 |
| **分享** | 每条录音支持分享到其他应用 |
| **笔记同步** | 支持将内容同步到第三方笔记软件 |

### 每条录音的四要素

1. 🎙️ 原始录音（可点击播放）
2. 📝 语音转文字（AI 直接转录结果）
3. ✨ AI 润色文本（优化后的流畅文本）
4. 🏷️ 智能标签（3个相关话题标签）

## 页面结构

### 首页（Home）
- 展示产品名称 "Voice Memory" 和 slogan
- 底部居中录音按钮
- 录音中展示波浪动画
- 录音完成后展示最近一条结果（转录 → 润色 → 标签）
- 右上角"今日总结"入口

### 历史（History）
- 列表展示所有录音记录
- 每条记录以卡片形式展示四要素
- 按时间倒序排列
- 支持分享单条记录

### 我的（Profile）
- 笔记同步设置（Notion / Flomo / Evernote）
- 应用设置

## 技术架构

### 架构模式
- **MVVM**（Model-View-ViewModel）
- **SwiftUI** 构建界面
- **UIKit** 生命周期（AppDelegate + SceneDelegate + UIHostingController）

### 技术栈
| 模块 | 技术方案 |
|------|----------|
| 界面 | SwiftUI + @Observable |
| 录音 | AVFoundation (AVAudioRecorder) |
| 播放 | AVFoundation (AVAudioPlayer) |
| 网络 | URLSession (async/await) |
| 存储 | FileManager + JSON 序列化 |
| AI 转录 | SiliconFlow Audio Transcription API |
| AI 润色 | SiliconFlow Chat Completions API |

### 项目结构
```
voice memory/
├── Models/
│   └── VoiceMemory.swift              # 数据模型
├── Services/
│   ├── AudioRecorderService.swift     # 录音服务
│   ├── AudioPlayerService.swift       # 播放服务
│   ├── SiliconFlowService.swift       # AI API 调用
│   └── StorageService.swift           # 本地存储
├── ViewModels/
│   └── VoiceMemoryViewModel.swift     # 主 ViewModel
├── Views/
│   ├── ContentView.swift              # 主 TabView
│   ├── HomeView.swift                 # 首页
│   ├── HistoryView.swift              # 历史页
│   ├── ProfileView.swift              # 我的页
│   ├── MemoryCardView.swift           # 录音记录卡片
│   ├── DailySummaryView.swift         # 今日总结
│   └── WaveformView.swift             # 录音波形动画
├── AppDelegate.swift
├── SceneDelegate.swift
├── Info.plist
└── Assets.xcassets/
```

## API 集成

### 语音转文字
- **端点**: `POST https://api.siliconflow.cn/v1/audio/transcriptions`
- **格式**: multipart/form-data
- **模型**: `FunAudioLLM/SenseVoiceSmall`
- **限制**: 时长 ≤ 1小时，文件 ≤ 50MB

### 文字润色 + 标签生成
- **端点**: `POST https://api.siliconflow.cn/v1/chat/completions`
- **格式**: application/json
- **模型**: `Qwen/Qwen2.5-7B-Instruct`
- 通过 system prompt 引导 AI 同时完成文本润色和标签生成

## 笔记同步调研

| 平台 | API 支持 | 说明 |
|------|----------|------|
| **Notion** | ✅ 官方 REST API | 功能完善，支持创建页面和数据库条目，有官方 SDK |
| **Flomo** | ✅ POST API | 会员可用，支持通过 POST 方式上传笔记 |
| **Evernote** | ✅ 官方 API + SDK | 支持多语言 SDK（含 iOS），需申请 API Key |

### 同步实现方案
- **Notion**: 通过 REST API 创建 Page，将录音内容写入指定数据库
- **Flomo**: 通过 POST API 发送笔记，内容包含润色文本和标签
- **Evernote**: 通过 SDK 创建笔记，支持富文本格式

## 实现计划

### Phase 1：基础框架 ✅
- [x] 项目结构搭建
- [x] 数据模型设计
- [x] 服务层实现
- [x] 界面开发

### Phase 2：核心功能
- [x] 录音功能（AVAudioRecorder）
- [x] 语音转文字（SiliconFlow API）
- [x] 文字润色 + 标签生成
- [x] 本地存储

### Phase 3：完善体验
- [x] 录音波形动画
- [x] 历史记录列表
- [x] 录音播放
- [x] 今日总结
- [x] 分享功能

### Phase 4：扩展功能（后续）
- [ ] 笔记同步实际对接
- [ ] 离线模式
- [ ] iCloud 同步
- [ ] Widget 支持
