# Worth It

[![CI](https://github.com/ariel055132/worth-it/actions/workflows/ci.yml/badge.svg)](https://github.com/ariel055132/worth-it/actions/workflows/ci.yml)

**繁體中文** | [English](README.en.md)

一款 macOS App，用來記錄你擁有的物品，算出每件東西「每天花你多少錢」，幫你看清楚哪些東西真的值得。

<p align="center">
  <img src="docs/images/Overview.png" alt="物品清單：依分類顯示每件物品的日均成本與已使用天數" width="720">
</p>
<p align="center">
  <img src="docs/images/AddItem.png" alt="新增物品：填寫名稱、分類、購買價格、日期與狀態" width="360">
</p>

## 功能

- **日均成本**：淨成本 ÷ 使用天數。購買當天算第 1 天，使用中的物品會每天更新。
- **退役與售出**：退役的物品只算到退役那天；售出時填二手售價，會從成本扣掉。先退役再售出的物品，閒置期間不算進成本。
- **自訂分類**：第一次開啟會建立預設分類（3C 電子、服飾配件、家具家電等），之後可以自由新增、修改、刪除。
- **排序**：可以依日均成本、購買日、價格或名稱排序。
- **封存**：退役和已售出的物品會集中在一個獨立清單，不會跟使用中的混在一起。
- **匯出資料**：從選單「檔案 → 匯出資料…」（⇧⌘E）把所有分類和物品存成一份 JSON 檔，可以當作備份。

## 系統需求

- macOS 15（Sequoia）以上
- Apple Silicon 或 Intel Mac 都可以

## 安裝

1. 到 [Releases](https://github.com/ariel055132/worth-it/releases/latest) 下載最新版的 `WorthIt-<版本>.dmg`（也可以下載 `.zip`）。
2. 雙擊 dmg 打開它，在跳出的視窗裡把 **WorthIt** 圖示拖到旁邊的 **Applications** 捷徑。
   要拖的是視窗裡的 App，不是 dmg 檔本身：把 dmg 檔放進「應用程式」資料夾並不算安裝。
3. 第一次開啟的時候，macOS 會跳出「無法打開 WorthIt」的警告（原因見下方說明），請依下面任一方式放行。

### 第一次開啟被擋住怎麼辦

**方法一：用終端機（最直接）**

打開「終端機」App，貼上這行再按 Enter：

```bash
xattr -dr com.apple.quarantine /Applications/WorthIt.app
```

這行只會移除 Worth It 的「從網路下載」標記，不會改到系統其他的安全設定。執行後就能直接雙擊打開。

**方法二：從系統設定放行**

1. 從「應用程式」雙擊 WorthIt，看到警告後按 **完成**（不要按「移到垃圾桶」）。
2. **馬上**打開 **系統設定 → 隱私權與安全性**，捲到最下面。
3. 會看到「已阻擋 WorthIt」，按 **強制打開**，再輸入密碼或用 Touch ID 確認。
4. 會再跳出一次確認視窗，按 **強制打開**，App 就會啟動。

「強制打開」按鈕只會在 App 剛被擋下後的一段時間內出現。如果找不到按鈕，回到第 1 步再雙擊一次 WorthIt，然後立刻去設定頁找；還是找不到的話，改用方法一。

放行一次之後就能正常開啟，不用再處理。

> **為什麼會被擋？** Worth It 目前沒有用 Apple Developer ID 簽章，也沒有經過 Apple 公證，macOS 預設會阻擋這類從網路下載的 App。如果想確認檔案沒被改過，可以拿 Release 附的 `SHA256SUMS.txt` 比對：
>
> ```bash
> shasum -a 256 -c SHA256SUMS.txt
> ```

### 資料存放位置

所有資料都只存在你的電腦裡（SwiftData），不會上傳。資料在：

```
~/Library/Containers/dev.worthit.WorthIt/
```

要完全移除的話，把 App 和這個資料夾一起刪掉就可以了。

## 從原始碼建置

需要 Xcode 27.2 以上（與 CI 使用的版本相同）。

```bash
git clone https://github.com/ariel055132/worth-it.git
cd worth-it
open WorthIt.xcodeproj
```

在 Xcode 選 **WorthIt** scheme，按 ⌘R 執行，按 ⌘U 跑測試。

每次推送到 `main` 或開 Pull Request 時，GitHub Actions 都會自動跑一次測試。

## 打包發佈

### 自動發佈（建議）

1. 在 Xcode 更新版本號（`MARKETING_VERSION`），commit 並推到 `main`。
2. 打 tag 並推送：

   ```bash
   git tag v<版本> && git push origin v<版本>
   ```

GitHub Actions 會先跑測試，通過後自動打包並建立 Release，附上 dmg、zip 與校驗碼。如果 tag 跟 App 的版本號對不上，發佈會直接失敗，不會產出錯誤版本的檔案。

### 在本機打包

```bash
scripts/release.sh
```

腳本會打包 Release 版本（同時支援 Apple Silicon 和 Intel，使用 ad-hoc 簽章），產出放在 `build/release/`：

| 檔案 | 說明 |
|---|---|
| `WorthIt-<版本>.zip` | 壓縮好的 App |
| `WorthIt-<版本>.dmg` | 可以拖到「應用程式」安裝的磁碟映像 |
| `SHA256SUMS.txt` | 上面兩個檔案的校驗碼 |

## 授權

以 [MIT License](LICENSE) 釋出。
