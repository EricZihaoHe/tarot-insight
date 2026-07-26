# Arcana 项目上下文

> 新对话首先读取本文件。项目路径：`/Users/eriche/Documents/Codex/Arcana.swiftpm`

## 一、项目目标

Arcana 是仅支持 iPad、界面为英文的 SwiftUI 塔罗 App Playground（`.swiftpm`，iOS 17+）。使用用户提供的韦特塔罗 78 张牌面和背面，提供抽牌、正逆位解读、牌库探索、反思日记、AR 摆牌、音乐与个人设置。定位是自我反思工具，不预测未来。

## 二、当前目录结构

```text
Arcana.swiftpm/
├── Package.swift / Info.plist
├── App/MyApp.swift / App/ContentView.swift
├── Features/                 # Home、Draw、Book、Profile、Settings
├── Shared/ArcanaUI.swift     # 主题、牌面与通用 SwiftUI 组件
├── Services/SoundscapeManager.swift
├── Sources/ArcanaCore/
│   ├── TarotDeck.swift
│   └── OracleService.swift
├── Assets.xcassets/          # App Icon、Accent Color
├── CardImages/               # tarot_1...78、tarot_back
├── Audio/                    # 3 首背景音乐
├── Tests/TarotDeckTests.swift
├── documentation/            # 架构、流程、权限、配置、测试说明
├── .github/workflows/ci.yml
├── README.md / ASSETS_LICENSE.md / .gitignore
└── PROJECT_CONTEXT.md
```

## 三、完成的功能

- 欢迎页：每次冷启动显示；紫金视觉，内容约放大 20%、整体上移约 10%。
- Sanctuary：心情记录、稳定的每日牌和每日正逆位、牌义详情。
- Draw：One Card、Three Cards、Celtic Cross；洗牌、按顺序翻牌、随机正逆位和对应解读。
- Constellation：78 张牌浏览/搜索、发现进度、收藏及完整详情。
- Book：保存、搜索、编辑反思记录并导出 PDF。
- AR：一张/三张牌阵、真实牌图、顺序翻牌、正逆位及移动/旋转/缩放。
- Settings：个人资料、意图和声音设置，本机保存。
- 音频：`Rain → Nah → Nanjing` 循环；音乐/音效开关、音量和交互音效。
- 所有主要按钮有轻微按压动画；翻开的牌保持明亮且不能重复翻动。
- 本地 Oracle 已通过协议接入界面；远程失败可回退本地解读。
- SwiftData 持久化失败时回退临时内存容器并提示用户，避免普通启动崩溃。
- 已接入正式 App 图标、README、资源许可说明、GitHub Actions 和核心测试；CI 会执行 Release 构建及 iPad 模拟器测试。
- 最新验证：Release iOS Simulator 构建成功；5 个 XCTest 全部通过；图标、79 张牌图和音频均正常打包。

## 四、正在开发的功能

当前没有半完成的代码改动。剩余工作主要是实体 iPad 验证、发布前打磨和公开仓库准备。

## 五、关键技术

- Swift 6、SwiftUI、Swift Package App Playground、iPadOS 17+。
- `ArcanaCore`：牌组领域模型、正逆位规则、SwiftData 模型、Oracle 协议与服务。
- SwiftData：`ReflectionEntry`、`DailyCheckIn`；UserDefaults：资料、发现、收藏、声音设置。
- ARKit + RealityKit：平面检测、牌面材质、碰撞与手势。
- AVFoundation：`AVAudioPlayer` 播放列表、`AVAudioEngine` 程序化音效。
- UIKit：JPEG 缓存、触觉反馈、`UIGraphicsPDFRenderer`。
- 架构属于 SwiftUI 数据驱动的 Model-View + Observable Store/Service，不是严格 MVVM。

## 六、重要文件说明

- `Package.swift`：仅 iPad、iOS 17+、App Icon、`ArcanaCore`、资源和测试 target；不要破坏 App Playground 格式。
- `App/MyApp.swift`：App 入口、SwiftData 容器及内存回退。
- `App/ContentView.swift`：仅负责导航、`ArcanaStore` 和环境对象注入。
- `Features/`：按 Home、Draw、Book、Profile、Settings 拆分的功能 View。
- `Shared/ArcanaUI.swift`：主题、牌面加载和通用 SwiftUI 样式。
- `Sources/ArcanaCore/TarotDeck.swift`：78 张牌、图片映射、`DrawnCard`、每日牌和 SwiftData 模型；牌序不可随意改。
- `Sources/ArcanaCore/OracleService.swift`：本地/远程 Oracle 抽象；远程 endpoint 当前未配置。
- `Features/Draw/ARTarotView.swift`：ARKit/RealityKit 桥接、牌面和手势；必须用实体 iPad 完成最终验证。
- `Services/SoundscapeManager.swift`：三首歌按顺序循环，不是同时播放。
- `Features/Book/ReflectionPDF.swift`：日记 PDF 生成，支持长文本分页。
- `Tests/TarotDeckTests.swift`：覆盖 78 张映射、抽牌不重复、每日牌稳定、正逆位牌义和本地 Oracle。
- `documentation/`：面向维护者的架构、数据边界、配置和测试覆盖说明。

## 七、已知问题

1. AR 尚未在实体 iPad 验证平面追踪、材质方向和多牌手势。
2. 缺少 UI Test、SwiftData 持久化测试和实体设备音频测试。
3. 六个 Tab 在部分 iPad 布局中会分页，导航体验可继续优化。
4. PDF 长文本可能被固定单页区域截断。
5. 部分牌义由模板生成，文案存在重复感，需人工校对。
6. 远程 Oracle 后端未接通；当前使用本地服务。
7. 牌图和商业录音公开分发前必须确认版权；仓库尚未选择代码许可证。
8. 个人资料、收藏和进度仅存本机，无账户、加密或跨设备同步。
9. App Playground 构建会提示 `Assets.xcassets` duplicate build file；属自动资源发现警告，Release 构建和图标打包正常。

## 八、下一步要做什么

1. 用实体 iPad 验证 AR、冷启动、横竖屏和声音行为。
2. 修复 PDF 长文本分页并验证实际导出。
3. 增加 UI Test、SwiftData/资源完整性测试，并让 CI 实际运行测试。
4. 优化六 Tab 导航；功能代码已按目录模块化，无需再次拆分 `App/ContentView.swift`。
5. 人工校对 78 张牌义。
6. 上传 GitHub 前确认媒体版权、选择代码许可证并检查仓库内容。

## 九、不能改动、需要注意的约束

- 禁止删除用户电脑上的文件、覆盖原始素材或执行破坏性 Git 操作。
- 必须保留用户提供的 78 张牌面和背面；不要重新生成或改变图片映射。
- 保持 `.swiftpm` App Playground、仅 iPad、英文 UI、深色紫金风格。
- 欢迎页必须每次冷启动显示。
- 翻牌必须按顺序；已翻牌保持明亮、不可重复；正逆位必须同时影响方向和牌义。
- 保留音乐顺序 `Rain → Nah → Nanjing → Rain`、声音开关和音量控制，除非用户明确要求修改。
- `CardImages` 和 `Audio` 必须继续打包；`CardImages/背面B.jpg` 保留在项目但不进入 App 包。
- 修改后至少执行一次 Release iOS Simulator 构建；AR 改动必须注明是否经过实体 iPad 验证。
- 保留免责声明：不用于医疗、心理、财务或重大人生决策。
