<h1 align="center">GlassLine 2.5</h1>

<p align="center">
  <a href="https://github.com/qingquan63/GlassLine/releases/latest/download/GlassLine.dmg"><img src="docs/download-en.svg" width="248" alt="Download latest DMG"></a>
  &nbsp;
  <a href="https://github.com/qingquan63/GlassLine/releases/latest/download/GlassLine.dmg"><img src="docs/download-zh.svg" width="248" alt="下载最新版 DMG"></a>
</p>

<p align="center">
  <strong>Apple silicon · macOS 27.4+ · Apple 芯片 Mac</strong><br>
  <a href="#english">English</a> · <a href="#中文">中文</a> · <a href="https://github.com/qingquan63/GlassLine/releases/latest">Release notes / 版本说明</a>
</p>

## English

GlassLine displays Apple Music lyrics in a transparent desktop overlay. Chinese lyrics appear in their original script. Other languages can show pronunciation, the original line, and a translation.

### MiniPlayer auto-hide in 2.5

Open **Window → MiniPlayer** in Music and turn on **Lyrics**. GlassLine moves the MiniPlayer to a screen corner and leaves a small music note in its place. The lyrics panel stays active so the overlay can keep up with playback.

- Click the note to restore the window and pause auto-hide. Select **♫ 词 → 自动隐藏迷你播放器** to enable it again.
- Keep the lyrics panel open. Hiding Music with ⌘H or minimizing the window may stop updates. Auto-hide pauses in full screen and may be unavailable with some display layouts.

[2.5 release notes and checksum](https://github.com/qingquan63/GlassLine/releases/tag/v2.5)

### Install and use

1. [Download the latest DMG](https://github.com/qingquan63/GlassLine/releases/latest/download/GlassLine.dmg) for Apple silicon Macs running macOS 27.4 or later. The app is ad hoc signed and has not been notarized by Apple. macOS may block the first launch.
2. Quit any older copy before upgrading. Open the DMG, drag GlassLine to Applications, eject the disk image, and launch GlassLine from Applications. When prompted, limit access to the Music app.
3. Open the lyrics panel in Music or its MiniPlayer. Keep the panel open while playing a song with synced lyrics. Other windows can cover it. Minimizing or closing it may interrupt syncing.

Use **♫ 词** in the menu bar to choose a style (歌词样式), text size (字号), or translation language (翻译为). The default is Simplified Chinese. Hover near the center of the lyrics and drag the dotted handle to reposition the overlay. GlassLine remembers your preferences.

GlassLine reads the current line from Music through macOS Accessibility. It uses available annotations first, then local pronunciation tools and installed Apple Translation language packs. Short lines and mixed languages may be misidentified. GlassLine does not save lyrics, search external lyric sites, or require screen recording.

### Build and license

Use the macOS 27.3 SDK or later. Run `./build.sh` in the source directory and launch `./GlassLine.app`. Run `./GlassLine.app/Contents/MacOS/GlassLine --test` to check language support. Rebuilding may require granting access again.

The code is licensed under [MIT](LICENSE). The bundled pronunciation dictionary has its own [CMUdict license](Resources/CMUdict-LICENSE). Neither license covers music or lyrics.

## 中文

[下载最新版 DMG](https://github.com/qingquan63/GlassLine/releases/latest/download/GlassLine.dmg) · [2.5 版本说明与校验值](https://github.com/qingquan63/GlassLine/releases/tag/v2.5)

GlassLine 在桌面上透明显示 Apple Music 的同步歌词。中文只显示原文，外语可同时显示发音、原文和译文。

### 2.5 新功能 · 自动隐藏迷你播放器

在「音乐」中选择「窗口 → 迷你播放器」，打开歌词。GlassLine 默认会把迷你播放器收至屏幕角落，只留一个小音符，让官方歌词面板继续更新。

- 点击小音符即可恢复窗口并暂停自动隐藏。要重新开启，请勾选「♫ 词 → 自动隐藏迷你播放器」。
- 保持歌词面板开启。手动最小化窗口或用 ⌘H 隐藏整个「音乐」应用可能导致歌词停止更新。全屏时自动隐藏会暂停，部分显示器布局可能限制窗口移动。

### 安装

安装包适用于搭载 Apple 芯片、运行 macOS 27.4 或更高版本的 Mac。升级前请退出旧版。打开 DMG，把 GlassLine 拖到「应用程序」，推出磁盘映像，再从「应用程序」启动。安装包采用本地临时签名，未经 Apple 公证，macOS 可能会阻止首次打开。

Apple Music 的 macOS 桌面歌词工具。中文只显示原文，外语可同时显示发音、原文和离线译文。

![六种歌词样式的中外文示例](docs/styles.png)

### 从源码构建

使用 macOS 27.3 或更高版本，并安装包含相应 SDK 的 Xcode 命令行工具。在源码目录运行以下命令。

```sh
./build.sh
open ./GlassLine.app
```

启动音乐 App，在迷你播放器或主窗口中打开歌词面板，保留面板并播放有同步歌词的歌曲。运行 GlassLine，按需只允许访问“音乐”。无需屏幕录制。音乐窗口可被遮挡，最小化或关闭歌词面板可能影响读取。

### 操作

- 点菜单栏「♫ 词 → 歌词样式」切换清透白、夜幕玻璃、暖纸宋体、薄荷青、落日粉或经典描边。在「字号」中选择小、标准、大或特大。选择自动保存在本机。

- 点菜单栏「♫ 词 → 翻译为」选择目标语言，或关闭译文。默认简体中文，选择保存在本机。更换目标语言时会刷新当前行，不会改变系统或音乐 App 的语言。
- 把指针移到歌词中央附近，使用歌词正上方的点阵手柄拖动。已启用三指拖移的 Mac 可以把指针放在手柄上再三指拖动。也可按住鼠标左键拖动。松开后自动保存位置。文字区域保持点穿。
- 「移到顶部或底部」清除自定义位置并切换预设位置。

### 显示与限制

外语歌词从上到下依次为发音、原文和译文，颜色随样式变化。读取 Apple Music 标记的当前行。优先采用当前行可识别的官方附加文本，系统不一定向辅助功能提供这些字段。识别依赖文字和语言特征，短句、混合语言、同形词及多音字可能有误。不会从第三方网站搜索或保存歌词。

缺少译文时使用 Apple Translation 的已安装语言包。简体和繁体中文原词都只显示原文，不显示译文，也不做简繁转换。目标语言设置仅用于外语歌词。原文和目标语言相同时不重复显示。离线语言对不可用时省略译文。发音优先使用可识别的官方信息，否则英语采用 CMUdict 美式宽式音标近似，日语采用系统分词转写，韩语等采用系统拉丁转写。未收录的单词可能保留拼写。发音并非实际歌手录音的逐音分析。

### 构建与许可

用 macOS 27.3 或更新 SDK，在本地非云同步目录运行 `./build.sh`。检查离线语言功能可运行 `./GlassLine.app/Contents/MacOS/GlassLine --test`。重新签名可能需要重新授权。程序代码采用 MIT 许可。Resources 中的 CMUdict 数据取自 cmudict 1.1.3，许可见 CMUdict-LICENSE。项目许可不包含歌曲和歌词。

技术参考 [NotchLyrics](https://github.com/Tiger0821/notch-lyrics) 的辅助功能说明和 [CMUdict](https://github.com/cmusphinx/cmudict)。
