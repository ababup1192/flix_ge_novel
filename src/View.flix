// View — 「UI(枠・話者・選択肢)は UiRender、本文(文字送り)は NovelKit.body、
// ログの行は NovelLog.body」を重ねるだけ。見た目は assets/novel_kit/*.ui.json が持ち、
// ここに座標や色は無い。

mod View {

    pub def frame(ctx: App.ViewCtx, world: World.World): List[Render.PlacedItem] =
        List.append(
            UiRender.itemsWith(_ -> ctx#atlas, _ -> None, world#ui, ctx#visible#size),
            List.append(
                NovelKit.body(ctx#atlas, world#kit),
                List.append(
                    NovelLog.body(ctx#atlas, world#log),
                    errorBanner(ctx#atlas, world#docError))))

    /// F1 リロード失敗の表示。ノード名パス付きのエラーがそのまま画面に出る。
    def errorBanner(atlas: FontAtlas, error: Option[String]): List[Render.PlacedItem] =
        match error {
            case None      => Nil
            case Some(msg) =>
                wrapChunks(msg, 64, 4) |> List.zipWithIndex |> List.map(pair -> {
                    let (i, line) = pair;
                    { at = { x = 8.0, y = 8.0 + Int32.toFloat64(i) * 11.0 },
                      item = Render.textTinted(line, atlas, 8.0, errorColor(), zError()) }
                })
        }

    /// 文字数 width ごとに切り、maxLines 行に収まらない分は末尾を "..." に丸める。
    def wrapChunks(s: String, width: Int32, maxLines: Int32): List[String] =
        if (maxLines <= 0 or s == "") Nil
        else if (String.length(s) <= width) s :: Nil
        else if (maxLines == 1) "${String.take(Int32.max(1, width - 3), s)}..." :: Nil
        else String.take(width, s) :: wrapChunks(String.drop(width, s), width, maxLines - 1)

    def zError(): Int32 = 200
    def errorColor(): Color = { r = 1.0f32, g = 0.4f32, b = 0.4f32 }
}
