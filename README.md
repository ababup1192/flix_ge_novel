# Flix Novel Kit

flix_game_engine の宣言 UI(ui.json)でノベルゲームの骨格を組む実験プロジェクトです。
会話窓・文字送り・選択肢の「キット」(assets/novel_kit/)と、それを使う短いデモ
(喫茶店で飲み物を選ぶと結末が分かれる)が入っています。

![会話シーン](golden/scene.png)

## 前提

必要なのは [devbox](https://www.jetify.com/devbox) を1つ入れることだけです。

## 始め方

```sh
devbox run make run
```

クリック(または Z)で文字送り・次のセリフへ。選択肢はチップをクリック。
`assets/novel_kit/*.ui.json` を編集して **F1** で即リロードできます
(書き損じたら旧画面のまま、ノード名パス付きのエラーが画面に出ます)。

| コマンド | 何をするか |
|---|---|
| `devbox run make run`   | デモを起動する(窓が開く) |
| `devbox run make check` | 型検査だけ走らせる(一番速い確認) |
| `devbox run make test`  | テストを実行する(台本の進行・分岐の純テスト) |
| `devbox run make bench` | 会話シーン1枚を焼いて golden とバイト比較(回帰検証) |

## 触る場所

- `assets/novel_kit/dialog.ui.json` … 会話窓の見た目(枠・話者タグ・ヒント)。色は **palette** で
  1 箇所にまとまっている。クリックで進むのは panel の `meta: "novel/advance"`。
- `assets/novel_kit/choices.ui.json` … 選択肢パネル。チップは **wrap** で幅に収まらない分が
  次の行へ折り返す。項目は実行時に UiSlots が slot0..slot5 へ流し込む。
- `src/NovelKit.flix` … キットの状態(何を話していて何を選ばせているか)と進め方(純粋)。
  本文の文字送りは UiDialog + RichText.place(字単位折返し)。
- `src/World.flix` … デモの台本(節ごとの Beat 列)と進行位置。選択肢の行き先は節の名前。
- `src/Controls.flix` … クリック(hitTestUi + meta 解釈)と Z キー。
- `src/View.flix` … UI(UiRender)+ 本文(NovelKit.body)+ エラーバナーを重ねるだけ。

## この実験で確かめていること

- **instance/palette/wrap を含む ui.json だけで「配布できる UI キット」が書けるか。**
  見た目の調整は JSON、ふるまいの調整は meta の解釈(update)の差し替えで済む
- 選択肢チップの折り返し(wrap)・パレットの一括テーマ変更・F1 リロードの実用性

## 注記

- エンジンはローカルの `flix_game_engine`(未リリースの 0.3.2)に **symlink** で依存しています
  (`lib/github/...` → エンジンの `engine_full/artifact/`)。エンジンを再ビルドすると即反映されます。
  v0.3.2 の GitHub Release 公開後は通常の依存に戻せます。
- フォントは PixelMplus10(日本語グリフ入り)。Xolonium は日本語を持たないため差し替えました。
