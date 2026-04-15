# Plainly

macOS 選單列小工具。按 `⇧⌘V` 把剪貼簿貼為純文字，**原始剪貼簿內容保留不變**，之後的 `⌘V` 還是貼原本的格式版。

支援三種來源：

- **Rich text**（RTF / RTFD）— Pages、Word、備忘錄
- **HTML** — Safari、郵件、網頁
- **Markdown 原始碼** — 啟發式偵測，看起來像 Markdown 才處理

## 為什麼

現有工具都只解決部分問題：

- macOS 內建 `⌘⌥⇧V`（貼上並符合樣式）— 剝 HTML/RTF，但不處理 Markdown 語法
- [Plain Pasta](https://github.com/hisaac/PlainPasta) — 已停更，會自動改寫剪貼簿，拿不回原始格式
- [Maccy](https://github.com/p0deje/Maccy) — 剪貼簿管理器，不處理 Markdown
- [Pure Paste](https://sindresorhus.com/pure-paste) — 閉源

Plainly 把三種情境包在一起，開源 MIT、保留原始剪貼簿、零設定。

## 建置

只需要 Xcode Command Line Tools（`xcode-select --install`），不需要完整 Xcode.app。

```bash
./build.sh        # SPM build → 打包 .app → ad-hoc codesign
./install.sh      # 把 build/Plainly.app 複製到 /Applications/ 並重啟
./uninstall.sh    # 從 /Applications/ 移除 + 清 TCC 權限
./dev-reset.sh    # 開發快捷：build + 清 TCC + 重啟 SystemUIServer + 重開
```

## 使用方式

1. 啟動 Plainly（選單列會出現 📄 圖示，未授權時為 ⚠️）
2. 首次啟動會跳視窗引導到「系統設定 → 隱私權與安全性 → 輔助使用」勾選 Plainly
3. 複製任何內容（富文本、HTML、Markdown）
4. 按 `⇧⌘V` — 第一次會跳「允許 Plainly 控制 System Events」的 Automation 提示，按允許
5. 貼出純文字；原剪貼簿自動還原，之後的 `⌘V` 照原格式

## 架構

```
HotkeyManager       Carbon RegisterEventHotKey 註冊 ⇧⌘V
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
    ├─ KeySimulator.pressCmdV()         透過 NSAppleScript 委託 System Events 送 ⌘V
    └─ ClipboardSnapshot.restore()      200ms 後還原，若 changeCount 不符就放棄（使用者又複製了）
```

檔案位置：

```
Sources/Plainly/
├── main.swift                              啟動入口
├── AppDelegate.swift                       選單列 UI、權限引導
├── Core/
│   ├── HotkeyManager.swift                 ⇧⌘V 全域熱鍵
│   ├── PastePipeline.swift                 主流程
│   ├── ClipboardSnapshot.swift             剪貼簿暫存/還原
│   └── KeySimulator.swift                  模擬 ⌘V
└── TextProcessing/
    ├── PlainTextifier.swift                入口：依來源分派
    ├── RichTextConverter.swift             HTML / RTF / RTFD 解碼
    ├── MarkdownDetector.swift              9 條啟發式規則
    └── MarkdownConverter.swift             AST walker + dedent

Tests/PlainlyTests/
├── MarkdownDetectorTests.swift             26 tests（swift-testing）
└── MarkdownConverterTests.swift

Resources/
├── Info.plist                              LSUIElement, NSAppleEventsUsageDescription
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

## 為什麼要透過 NSAppleScript 送 ⌘V

試過的都失敗：

- `CGEvent.post(.cghidEventTap)` — ad-hoc 簽章的 app 被 macOS 14/15 靜默拒絕
- `CGEvent.post(.cgSessionEventTap)` / `.cgAnnotatedSessionEventTap` — 事件進入系統但前景 app 拒絕處理

最終解：呼叫 NSAppleScript 跑 `tell application "System Events" to keystroke "v" using command down`。System Events 是 Apple bundled helper，有發送 synthetic keystroke 的權限，前景 app 信任它。

代價：需要在 Info.plist 加 `NSAppleEventsUsageDescription`，首次觸發會跳 Automation 授權提示。

## 為什麼剪貼簿還原用 changeCount 驗證

暫存 → 寫純文字 → 模擬 ⌘V → 200ms 後還原。如果這 200ms 內使用者又複製了新東西，我們不該覆蓋他的新剪貼簿。`restore()` 會檢查 `changeCount` 是否還是我們寫入後的值，不符就放棄還原。

## 開發陷阱

### Ad-hoc 簽章 + TCC

`codesign -s -` 簽出來的 app 每次 rebuild 都會產生新的 cdhash。macOS 的 TCC 權限資料庫是綁 cdhash 的，所以每次 rebuild 後：

- 輔助使用的勾選仍在但失效，⌘V 模擬會失敗
- Automation 提示會再跳一次

**解法**：跑 `./dev-reset.sh`，會自動：
1. `./build.sh`
2. `tccutil reset Accessibility com.anson.Plainly`
3. `tccutil reset AppleEvents com.anson.Plainly`
4. `killall SystemUIServer`（見下）
5. `open build/Plainly.app`

然後到系統設定重新授權，按 `⇧⌘V` 時同意 Automation 提示。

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

## Credits

- [Plain Pasta](https://github.com/hisaac/PlainPasta) — pasteboard type 過濾
- [Maccy](https://github.com/p0deje/Maccy) — `Clipboard.paste()` CGEvent 參考
- [Clipy](https://github.com/Clipy/Clipy) — `PasteService` 參考
- yabomish — CLT-only macOS build pipeline 參考

## License

MIT。見 [LICENSE](LICENSE)。
