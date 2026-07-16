# Flix Novel Kit

flix_game_engine の宣言 UI(ui.json)でノベルゲームの骨格を組む実験プロジェクトです。
会話窓・文字送り・選択肢・バックログの「キット」(assets/novel_kit/)と、それを使う短いデモ
(夜の喫茶店で飲み物を選ぶと結末が分かれる)が入っています。

![会話シーン](golden/scene.png)

過去のセリフと「どの選択肢を選んだか」は、ホイールを上に回す(または **X**)と
バックログで読み返せます。

![バックログ](golden/log.png)

## 前提

必要なのは [devbox](https://www.jetify.com/devbox) を1つ入れることだけです。

## 始め方

```sh
devbox run make run
```

クリック(または Z / Enter)で文字送り・次のセリフへ。選択肢はチップのクリックでも、
**矢印(または WASD)カーソル + Z / Enter** でも選べます。
**ホイール上(または X)** でバックログが開きます。ホイール(トラックパッドの端数も
そのまま反映される**ピクセル単位のなめらかスクロール**)で遡り、**↑↓ は 1 行ずつ**
行の格子に揃えて動きます。スクロールは両端で止まるだけなので回しすぎても安心。
閉じるのはクリック / Z / X です。
`assets/novel_kit/*.ui.json` を編集して **F1** で即リロードできます
(書き損じたら旧画面のまま、ノード名パス付きのエラーが画面に出ます)。

| コマンド | 何をするか |
|---|---|
| `devbox run make run`   | デモを起動する(窓が開く) |
| `devbox run make check` | 型検査だけ走らせる(一番速い確認) |
| `devbox run make test`  | テストを実行する(台本の進行・分岐・ログの純テスト) |
| `devbox run make bench` | 代表シーン(会話・ログ)を焼いて golden とバイト比較(回帰検証) |

## 触る場所

- `assets/novel_kit/palette.json` … キット全体の色。dialog / choices / log の 3 枚が
  **paletteFile** で共有する(テーマ変更はこの 1 ファイル)。
- `assets/novel_kit/dialog.ui.json` … 会話窓の見た目(枠・話者タグ・ヒント)。
  クリックで進むのは panel の `meta: "novel/advance"`。
- `assets/novel_kit/choices.ui.json` … 選択肢パネル。チップは **wrap** で幅に収まらない分が
  次の行へ折り返す。項目は実行時に UiSlots が slot0..slot5 へ流し込む。
- `assets/novel_kit/log.ui.json` … バックログの枠(**半透明** — 下の会話シーンが透ける)・見出し・ヒント。
  行の中身は NovelLog.body が描き、はみ出しはエンジンの **clip**(Render.clippedAll)が切る。
- `src/NovelKit.flix` … キットの状態(何を話していて何を選ばせているか)と進め方(純粋)。
  本文の文字送りは UiDialog + RichText.place(字単位折返し)。
- `src/NovelLog.flix` … バックログ。セリフと選んだ選択肢を積み、「履歴をどう行にするか」だけを持つ(純粋)。
  行折りはエンジンの RichText.wrapLinesBy、遡りの勘定は UiScroll に委譲。
- `src/World.flix` … デモの台本(節ごとの Beat 列)と進行位置。選択肢の行き先は節の名前。
  表示した拍と選んだ選択肢はここでログへ積まれる。
- `src/Controls.flix` … クリック(hitTestUi + meta 解釈)・キー(InputMap の意図表)・
  ホイール(`frame#wheel`)の解釈。ログ表示中は操作の意味が変わる。
- `src/View.flix` … UI(UiRender)+ 本文(NovelKit.body)+ ログ行(NovelLog.body)+ エラーバナーを重ねるだけ。

## この実験で確かめていること

- **instance/palette/wrap を含む ui.json だけで「配布できる UI キット」が書けるか。**
  見た目の調整は JSON、ふるまいの調整は meta の解釈(update)の差し替えで済む
- 選択肢チップの折り返し(wrap)・**paletteFile での色の一括共有**・F1 リロードの実用性
- バックログのような「可変長の文章 UI」を、枠 = ui.json / 行 = RichText の分担で組めるか

## 注記

- エンジンはローカルの `flix_game_engine`(v0.4.0)に **symlink** で依存しています
  (`lib/github/...` → エンジンの `engine_full/artifact/`)。エンジンを再ビルドすると即反映されます。
  v0.4.0 は GitHub Release として公開済みです。symlink は共同開発(エンジンと同時に変更を試す)のために
  維持していますが、通常の Release 依存(自動ダウンロード)でも動きます。
  ホイール入力(`App.Frame` の `wheel`)と、このデモから昇格した
  RichText.wrapLinesBy(行折り)/ UiScroll(スクロール勘定)/ InputMap.wheelSteps(ホイールの目盛り化)は
  エンジン側の新 API です。
- フォントは PixelMplus10(日本語グリフ入り)。Xolonium は日本語を持たないため差し替えました。
