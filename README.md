# Plainly

macOS 選單列小工具。按熱鍵（預設 `⇧⌘V`，可從選單自訂）把剪貼簿貼為純文字，**原始剪貼簿內容保留不變**，之後的 `⌘V` 還是貼原本的格式版。

支援三種來源：

- **Rich text**（RTF / RTFD）— Pages、Word、備忘錄
- **HTML** — Safari、郵件、網頁
- **Markdown 原始碼** — 啟發式偵測，看起來像 Markdown 才處理

## 為什麼

macOS 內建 `⌘⌥⇧V`（貼上並符合樣式）只剝 HTML/RTF，對 Markdown 原始碼無能為力。Plainly 把富文本、HTML、Markdown 三種情境包在一起，保留原始剪貼簿，零設定。

## 建置

只需要 Xcode Command Line Tools（`xcode-select --install`），不需要完整 Xcode.app。

第一次使用前先建一張自簽 code-signing cert（一次就好）：

```bash
./setup-cert.sh
```

之後：

```bash
./build.sh        # SPM build → 打包 .app → 用自簽 cert codesign
./install.sh      # 把 build/Plainly.app 複製到 /Applications/ 並重啟
./uninstall.sh    # 從 /Applications/ 移除 + 清 TCC 權限
./dev-reset.sh    # 開發快捷：build + 重啟 SystemUIServer + 重開
```

為什麼要自簽 cert：macOS 的 TCC（權限資料庫）把授權綁在簽章 identity 上。Ad-hoc 簽章（`codesign -s -`）沒有穩定 identity，TCC 會改用 cdhash，每次 rebuild cdhash 變就失效。自簽 cert 提供穩定 identity，TCC 授權可以跨 rebuild 保留。

## 使用方式

1. 啟動 Plainly（選單列會出現 📄 圖示，未授權時為 ⚠️）
2. 首次啟動會跳視窗引導到「系統設定 → 隱私權與安全性 → 輔助使用」勾選 Plainly
3. 複製任何內容（富文本、HTML、Markdown）
4. 按熱鍵（預設 `⇧⌘V`）→ 貼出純文字
5. 原剪貼簿自動還原，之後的 `⌘V` 照原格式

想換熱鍵（例如輸入法切換是靠 `⇧`、會跟 `⇧⌘V` 打架），從選單點「變更熱鍵…」→ 按一次想要的組合即可，需包含 `⌘` / `⌥` / `⌃` 至少一個。

## 權限

只需要一個：**隱私權與安全性 → 輔助使用**。

macOS 規定任何 app 送模擬按鍵都要這個權限。Plainly 用 `CGEvent.post` 送 `⌘V`，所以必須開啟。

## 架構

```
HotkeyManager       Carbon RegisterEventHotKey 註冊熱鍵（預設 ⇧⌘V，可重綁）
    ↓
PastePipeline       流程控管
    │
    ├─ ClipboardSnapshot.capture()      暫存整個 NSPasteboard（type + data）
    ├─ PlainTextifier.convert()         擷取純文字
    │    ├─ RichTextConverter           HTML/RTF/RTFD → NSAttributedString → .string
    │    ├─ MarkdownDetector            九條啟發式規則判斷是否為 Markdown
    │    └─ MarkdownConverter           swift-markdown AST walker → 純文字（dedent 後）
    ├─ NSPasteboard.setString()         寫入純文字
    ├─ waitForNoModifiers()             輪詢等使用者放開修飾鍵，避免 ⇧⌘V 卡在 ⇧ 變成 ⇧⌘V
    ├─ KeySimulator.pressCmdV()         CGEvent.post 送 ⌘V（annotated session tap）
    └─ ClipboardSnapshot.restore()      200ms 後還原，若 changeCount 不符就放棄（使用者又複製了）
```

檔案位置：

```
Sources/Plainly/
├── main.swift                              啟動入口
├── AppDelegate.swift                       選單列 UI、權限引導
├── Core/
│   ├── HotkeyManager.swift                 全域熱鍵（Carbon RegisterEventHotKey，可重綁）
│   ├── HotkeyBinding.swift                 keyCode + 修飾鍵 + UserDefaults 持久化
│   ├── PastePipeline.swift                 主流程
│   ├── ClipboardSnapshot.swift             剪貼簿暫存/還原
│   └── KeySimulator.swift                  模擬 ⌘V
├── UI/
│   └── HotkeyRecorderWindow.swift          「變更熱鍵…」錄製視窗
└── TextProcessing/
    ├── PlainTextifier.swift                入口：依來源分派
    ├── RichTextConverter.swift             HTML / RTF / RTFD 解碼
    ├── MarkdownDetector.swift              9 條啟發式規則
    └── MarkdownConverter.swift             AST walker + dedent

Tests/PlainlyTests/
├── MarkdownDetectorTests.swift             26 tests（swift-testing）
└── MarkdownConverterTests.swift

Resources/
├── Info.plist                              LSUIElement, CFBundle* metadata
└── Plainly.entitlements                    Accessibility
```

## Markdown 偵測規則

保守版，只有命中**任一**強訊號才算：

1. `# 標題` / `## 標題` …（最多六層）
2. ` ``` ` 或 `~~~` fenced code block
3. `**粗體**` / `__粗體__`
4. `[文字](url)`
5. `![alt](url)`
6. 行首 `> ` 引用
7. 連續 2 行以上 `- ` / `* ` / `+ ` 列表
8. 連續 2 行以上 `1. ` / `2. ` 數字列表
9. 表格分隔線 `| --- |`

單個 `*`、`_`、反引號、URL 都不算。寧可漏判不要誤判。

## 為什麼剪貼簿還原用 changeCount 驗證

暫存 → 寫純文字 → 模擬 ⌘V → 200ms 後還原。如果這 200ms 內使用者又複製了新東西，我們不該覆蓋他的新剪貼簿。`restore()` 會檢查 `changeCount` 是否還是我們寫入後的值，不符就放棄還原。

## 開發陷阱

### Sequoia SystemUIServer cache

新的選單列圖示第一次註冊時可能不會立刻出現，因為 Sequoia 的 SystemUIServer 有 cache。解法：`killall SystemUIServer`（`dev-reset.sh` 已包含）。

### Terminal 複製的 Markdown 被當成 indented code block

從終端機複製的文字常帶有統一的前導空白（4+ 格），CommonMark 解讀為縮排代碼區塊。`MarkdownConverter` 在 parse 前會先做 dedent（移除所有非空行的最長共同前導空白）。

## 測試

```bash
swift test
```

使用 swift-testing（`import Testing`，`#expect`）。XCTest 沒有隨 Command Line Tools 出貨，只有完整 Xcode 才有。

## 依賴

- [swift-markdown](https://github.com/swiftlang/swift-markdown) — Apple 官方 CommonMark 解析器

## License

MIT。見 [LICENSE](LICENSE)。
