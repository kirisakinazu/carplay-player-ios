# CarPlayPlayer（背景播放實測用）

原生 iOS 音樂播放 App（SwiftUI，iOS 17+），目的是實測：YouTube 官方嵌入播放，
在原生 App + 背景音訊權限下，鎖屏／切到背景／連車上藍牙時能不能繼續播。

歌源是 YouTube IFrame Player API 嵌在 WKWebView（playsinline），
不下載、不抽取音訊、不繞過 YouTube。

## 專案結構

```
carplay-player-ios/
├── Package.swift                  # SwiftPM（xtool 相容：.library product）
├── xtool.yml                      # xtool 設定（bundleID、product、infoPath）
├── project.yml                    # XcodeGen 設定（給 GitHub Actions / Xcode 用）
├── Resources/
│   └── Info.plist                 # UIBackgroundModes: audio
├── Sources/CarPlayPlayer/
│   ├── CarPlayPlayerApp.swift     # @main 入口
│   ├── ContentView.swift          # 大按鈕 UI + 歌單列表
│   ├── Song.swift                 # 歌單陣列（先 3 首，之後擴充到 155 首）
│   ├── PlayerViewModel.swift      # AVAudioSession、Now Playing、Remote Command、JS bridge
│   └── YouTubeWebView.swift       # WKWebView + YouTube IFrame Player API
└── .github/workflows/build.yml    # macOS runner 編譯未簽名 IPA
```

## 功能

- 3 首測試歌：オトノケ（Creepy Nuts）、IRIS OUT（米津玄師）、群青（YOASOBI）
- 大按鈕：播放／暫停、上一首、下一首；點歌單直接切歌
- **自動播放開關**（預設開）：打開 App、播放器載入完成後自動開始播放。
  狀態用 `@AppStorage` 保存，下次開啟記住上次設定。
  注意：iOS／YouTube 嵌入可能要求使用者先互動才出聲，
  若自動播放被擋，按一次播放鍵即可，之後切歌會自動接續；需實測確認。
- **隨機播放開關**（預設關）：開啟時下一首隨機挑、不連續同一首，
  播完自動接歌也走隨機；「上一首」回到剛才播的那首。
  關閉時照歌單順序。狀態用 `@AppStorage` 保存。
- 播完自動下一首（JS bridge 回報 YouTube PlayerState ended）
- 背景播放：`UIBackgroundModes` 含 `audio`、AVAudioSession `.playback`
- 鎖屏／方向盤：MPNowPlayingInfoCenter 顯示歌名，
  MPRemoteCommandCenter 支援 play／pause／next／previous

## 編譯未簽名 IPA（GitHub Actions）

1. 把這個資料夾推到一個 GitHub repo（公開 repo 的 macOS runner 免費；
   私人 repo 按分鐘計費）。
2. 到 repo 的 Actions 頁，執行 **Build unsigned IPA** workflow
   （push 到 main 也會自動跑）。
3. 跑完後在該次 run 的 Artifacts 下載 `CarPlayPlayer-unsigned-ipa`，
   裡面是 `CarPlayPlayer-unsigned.ipa`。

workflow 做的事：macos-14 runner 上用 XcodeGen 依 `project.yml` 產生
Xcode 專案，`xcodebuild` 以 `CODE_SIGNING_ALLOWED=NO` 編譯，
再把 `.app` 包成 IPA。

### 本機 xtool（Linux/Windows，有自己的電腦時）

專案同時是 xtool 相容的 SwiftPM 專案（`.library` product + `xtool.yml`）。
裝好 xtool 與 iOS SDK 後：

```sh
xtool dev build --ipa   # 產出未簽名 IPA
# 或接上 iPhone 直接編譯、簽名、安裝：
xtool dev
```

## 用 SideStore 簽名安裝

1. 電腦第一次設定：用 iloader 把 SideStore 裝到 iPhone
   （Windows／Mac／Linux 都行，只需要這一次），
   iPhone 上信任憑證並開啟開發者模式。
2. iPhone 安裝 LocalDevVPN 並開啟（本機 VPN，讓 SideStore 能自己重簽）。
3. 把 `CarPlayPlayer-unsigned.ipa` 傳到 iPhone（檔案 App）。
4. 開 SideStore，登入自己的 Apple ID，My Apps → ＋ → 選 IPA，
   它會用你的 Apple ID 簽名並安裝。
5. 之後每 7 天 SideStore 會自動重新簽名（保持 LocalDevVPN 與背景重新整理開啟），
   不用再接電腦。免費 Apple ID 同時最多 3 個側載 App（SideStore 本身算一個）。

## 已知限制（重要）

- **自動播放可能被擋，需實測**：開關開啟時 App 會在播放器 ready 後
  自動呼叫播放，但 iOS／YouTube 嵌入可能要求使用者先點一下才出聲。
  若被擋，按一次播放鍵即可；實測結果為準。
- **YouTube 嵌入背景續播需實測**：這是這個 App 存在的目的。
  YouTube IFrame 嵌入在 iOS 上鎖屏／切背景後是否繼續出聲，
  取決於 YouTube 播放器與 WKWebView 的行為，沒有保證。
  MixerBox 是原生 App 用它自己的方式處理背景播放；
  我們用官方嵌入，結果可能不同，實測才知道。
- 沒有 CarPlay 螢幕介面（那需要 Apple 另外核准的 CarPlay 權限，
  免費簽名拿不到）。車上是藍牙／CarPlay 音訊輸出，
  靠鎖屏與方向盤的 Remote Command 控制。
- 免費 Apple ID 簽名 7 天到期，靠 SideStore 自動重簽；
  若錯過重簽，App 會打不開，需要接電腦用 iloader 重裝 SideStore。
- 歌單目前只有 3 首測試歌。擴充到 155 首要逐首找到對應的
  YouTube videoID 填進 `Song.swift` 的 `playlist` 陣列。
- 本專案未在本機編譯驗證（開發環境是 Linux，沒有 Xcode）。
  Swift 程式碼依 iOS 17 API 撰寫，第一次編譯若有錯誤，
  以 GitHub Actions 的 log 為準再修正。
