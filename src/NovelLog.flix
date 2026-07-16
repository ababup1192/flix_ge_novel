// NovelLog — 会話のバックログ(履歴)。表示したセリフと「どの選択肢を選んだか」を積み、
// ホイール / カーソルキーで遡って読み返せる。枠の見た目は assets/novel_kit/log.ui.json、
// 行折りは RichText.wrapLinesBy、遡りの勘定は UiScroll に任せ、ここは「履歴をどう行に
// するか(話者行・選択肢の印・色)」だけを持つ(純粋)。開閉・スクロールの入力解釈は Controls。

mod NovelLog {

    /// 履歴 1 件。Line = 表示したセリフ、Choice = プレイヤーが選んだ選択肢。
    /// (record を抱えるので Eq は導出できない — 比較したいテストは中身へ射影する)
    pub enum Entry {
        case Line({ speaker = String, text = String })
        case Choice({ label = String })
    }

    /// entries は新しい順(先頭が最新)。view は閉じ = None、開き = Some(遡りピクセル)
    /// (0.0 = 一番下 = 最新側。増えるほど過去へ)。トラックパッドの端数がそのまま
    /// 位置になる「なめらかスクロール」で、行単位の操作は scrollRows が格子に揃える。
    pub type alias Log = {
        entries = List[Entry],
        view = Option[Float64]
    }

    pub def empty(): Log = { entries = Nil, view = None }

    /// 覚える履歴の上限。周回デモで際限なく伸びないための蓋。
    def maxEntries(): Int32 = 200

    /// セリフを 1 件積む。
    pub def pushLine(speaker: String, text: String, log: Log): Log =
        push(Entry.Line({ speaker = speaker, text = text }), log)

    /// 選んだ選択肢を 1 件積む。
    pub def pushChoice(label: String, log: Log): Log =
        push(Entry.Choice({ label = label }), log)

    def push(entry: Entry, log: Log): Log =
        { entries = List.take(maxEntries(), entry :: log#entries) | log }

    pub def isOpen(log: Log): Bool = Option.nonEmpty(log#view)

    /// 一番下(最新)を見ている状態で開く。履歴が空なら開かない(空の画面を出さない)。
    pub def openLog(log: Log): Log =
        if (List.isEmpty(log#entries)) log else { view = Some(0.0) | log }

    pub def close(log: Log): Log = { view = None | log }

    /// deltaPx ピクセルぶん過去へ遡る(負なら最新側へ)。両端で止まる。閉じていれば何もしない。
    /// ホイールの端数もそのまま位置になる(なめらかスクロール)。
    pub def scrollPx(deltaPx: Float64, log: Log): Log =
        match log#view {
            case None    => log
            case Some(s) => { view = Some(UiScroll.scrollByPx(deltaPx, sizePx(log), s)) | log }
        }

    /// delta 行ぶん動かして行の格子に揃える(キーの ↑↓ 用)。ピクセル位置の途中からでも
    /// 次の行境界へ届く — なめらかスクロールと行単位の操作の同居。
    pub def scrollRows(delta: Int32, log: Log): Log =
        match log#view {
            case None    => log
            case Some(s) => { view = Some(UiScroll.stepRow(rowH(), delta, sizePx(log), s)) | log }
        }

    // ── 行組み(純粋。テストはここを固定する) ──

    /// 表示 1 行(色つきスパンの列)。話者行・選択肢行は色を自分で持つ。
    pub type alias DisplayLine = List[RichText.Span]

    /// 行の高さ(fontSize 8 + 行間 3)。log.ui.json のパネル寸法と対。
    def rowH(): Float64 = 11.0

    /// 本文の窓の高さ(18 行ぶん)。覆い板(coverTop/coverBottom)の内側と対。
    def viewportPx(): Float64 = 198.0

    /// 折返し幅(半角単位)。fontSize 8 の PixelMplus10 は半角ちょうど 4px なので、
    /// 104 単位 = 416px。描画側(body)の maxWidth 436px と右端の ▲▼(x=446)に対して
    /// 余白を残す — 近似がフォント替えで数 px ずれても、place での再折返しや印との
    /// 重なりが起きないための保険。
    def lineBudget(): Float64 = 104.0

    /// 近似の字幅(半角 1・全角 2)。勘定を atlas なしの純粋計算に保つ —
    /// 描画(body)も同じ関数で折るので、スクロールの行数と描く行はずれない。
    def charUnits(ch: Char): Float64 = if (Char.isAscii(ch)) 1.0 else 2.0

    /// 履歴を古い順の表示行へ組む。話者は自分の行、本文は幅で折り返し、選択肢は「→」付き。
    pub def lines(log: Log): List[DisplayLine] =
        List.reverse(log#entries) |> List.flatMap(entryLines)

    def entryLines(entry: Entry): List[DisplayLine] =
        match entry {
            case Entry.Line(s) => {
                let bodyLines = wrap(RichText.plain(s#text) :: Nil);
                if (s#speaker == "") bodyLines
                else (RichText.colored("【${s#speaker}】", speakerColor()) :: Nil) :: bodyLines
            }
            case Entry.Choice(c) =>
                wrap(RichText.colored("→ 「${c#label}」を選んだ", choiceColor()) :: Nil)
        }

    def wrap(spans: List[RichText.Span]): List[DisplayLine] =
        RichText.wrapLinesBy(charUnits, lineBudget(), spans)

    /// これ以上遡れないピクセル数(窓の高さを引いた残り)。
    pub def maxScrollPx(log: Log): Float64 = UiScroll.maxOffsetPx(sizePx(log))

    def sizePx(log: Log): { contentPx = Float64, viewportPx = Float64 } =
        { contentPx = Int32.toFloat64(List.length(lines(log))) * rowH(), viewportPx = viewportPx() }

    // ── UiStore / 描画への投影(名前パスは log.ui.json の宣言と対) ──

    /// 毎フレーム、開閉を UI へ刻む。
    pub def apply(log: Log, ui: UiStore.UiWorld): UiStore.UiWorld =
        UiStore.setVisible("novel_log", isOpen(log), ui)

    /// 本文の窓。行はこの矩形で切り抜かれる(パネルが半透明でも、はみ出しは clip が消す)。
    def bodyWindow(): Rect2.Rect2 =
        { position = { x = 22.0, y = 30.0 }, size = { x = 436.0, y = viewportPx() } }

    /// 見えている範囲の行と、上下に「まだある」印(▲▼)を描く。閉じていれば空。
    /// ピクセル位置の途中では部分行も描き、窓の端からはみ出すぶんは clip が切る。
    pub def body(atlas: FontAtlas, log: Log): List[Render.PlacedItem] =
        match log#view {
            case None => Nil
            case Some(offsetPx) => {
                let all = lines(log);
                let size = { contentPx = Int32.toFloat64(List.length(all)) * rowH(), viewportPx = viewportPx() };
                let w = UiScroll.rowWindow(rowH(), size, offsetPx);
                let shown = all |> List.drop(w#first) |> List.take(w#count);
                let lineItems = shown |> List.zipWithIndex |> List.flatMap(pair -> {
                    let (i, line) = pair;
                    RichText.place(
                        { atlas = atlas, size = 8.0, baseTint = bodyColor(),
                          z = zBody(), pos = { x = 22.0, y = 30.0 - w#shift + Int32.toFloat64(i) * rowH() },
                          maxWidth = 436.0, lineGap = 0.0 },
                        line)
                });
                List.append(Render.clippedAll(bodyWindow(), lineItems),
                            markers(size, offsetPx, atlas))
            }
        }

    /// 画面の外にまだ行があるときだけ、右端に ▲(上) / ▼(下) を出す。
    def markers(size: { contentPx = Float64, viewportPx = Float64 }, offsetPx: Float64, atlas: FontAtlas): List[Render.PlacedItem] =
        let up = if (UiScroll.moreAbovePx(size, offsetPx))
            { at = { x = 446.0, y = 30.0 },
              item = Render.textTinted("▲", atlas, 8.0, hintColor(), zBody()) } :: Nil
        else Nil;
        let down = if (UiScroll.moreBelowPx(size, offsetPx))
            { at = { x = 446.0, y = 217.0 },
              item = Render.textTinted("▼", atlas, 8.0, hintColor(), zBody()) } :: Nil
        else Nil;
        List.append(up, down)

    def speakerColor(): Color = { r = 1.0f32, g = 0.847059f32, b = 0.290196f32 }

    def choiceColor(): Color = { r = 0.545098f32, g = 0.729412f32, b = 1.0f32 }

    def bodyColor(): Color = { r = 0.921569f32, g = 0.941176f32, b = 1.0f32 }

    def hintColor(): Color = { r = 0.478431f32, g = 0.454902f32, b = 0.611765f32 }

    /// ログ本文の z。パネル(120)より上、見出し(122)より下。
    def zBody(): Int32 = 121
}
