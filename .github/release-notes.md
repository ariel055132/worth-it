## 安裝

需要 macOS 15 以上（Apple Silicon 或 Intel 都可以）。

1. 下載下方的 `.dmg`，雙擊打開，在跳出的視窗裡把 **WorthIt** 圖示拖到旁邊的 **Applications** 捷徑（要拖的是視窗裡的 App，不是 dmg 檔本身）
2. 第一次開啟時會被 macOS 擋住，因為這個 App 沒有用 Apple Developer ID 簽章。放行方式任選一種：
   - **終端機（最直接）：** 執行 `xattr -dr com.apple.quarantine /Applications/WorthIt.app`，之後就能直接雙擊打開
   - **系統設定：** 雙擊 WorthIt 被擋下後按「完成」，**馬上**到「系統設定 → 隱私權與安全性」最下面按「強制打開」，再確認一次。這個按鈕只會在被擋下後的一段時間內出現，找不到就重新雙擊一次 App，或改用終端機的方法

詳細說明請見 [README](https://github.com/ariel055132/worth-it#readme)。
