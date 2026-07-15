// NovelLog — 会話のバックログ(履歴)。表示したセリフと「どの選択肢を選んだか」を積み、
// ホイール / カーソルキーで遡って読み返せる。枠の見た目は assets/novel_kit/log.ui.json、
// 行の中身はここが組んで描く(純粋)。開閉・スクロールの入力解釈は Controls が行う。

mod NovelLog {

    /// 履歴 1 件。Line = 表示したセリフ、Choice = プレイヤーが選んだ選択肢。
    /// (record を抱えるので Eq は導出できない — 比較したいテストは中身へ射影する)
    pub enum Entry {
        case Line({ speaker = String, text = String })
        case Choice({ label = String })
    }

    /// entries は新しい順(先頭が最新)。view は閉じ = None、開き = Some(遡り行数)
    /// (0 = 一番下 = 最新側。増えるほど過去へ)。
    pub type alias Log = {
        entries = List[Entry],
        view = Option[Int32]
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
        if (List.isEmpty(log#entries)) log else { view = Some(0) | log }

    pub def close(log: Log): Log = { view = None | log }

    /// delta 行ぶん過去へ遡る(負なら最新側へ)。両端で止まる。閉じていれば何もしない。
    pub def scrollBy(delta: Int32, log: Log): Log =
        match log#view {
            case None    => log
            case Some(s) => { view = Some(Int32.max(0, Int32.min(maxScroll(log), s + delta))) | log }
        }

    // ── 行組み(純粋。テストはここを固定する) ──

    /// 行の種類。色の対応は body が持つ。
    pub enum Kind with Eq, ToString {
        case Speaker
        case Body
        case Choice
    }

    /// 表示 1 行。
    pub type alias DisplayLine = { text = String, kind = Kind }

    /// 1 画面に見せる行数。log.ui.json のパネル寸法と対。
    pub def visibleLines(): Int32 = 18

    /// 折返し幅(半角単位)。fontSize 8 の半角 ≒ 4px、パネル内側 436px に収まる幅。
    def lineBudget(): Int32 = 108

    /// 履歴を古い順の表示行へ組む。話者は自分の行、本文は幅で折り返し、選択肢は「→」付き 1 件。
    pub def lines(log: Log): List[DisplayLine] =
        List.reverse(log#entries) |> List.flatMap(entryLines)

    def entryLines(entry: Entry): List[DisplayLine] =
        match entry {
            case Entry.Line(s) => {
                let bodyLines = wrap(lineBudget(), s#text)
                    |> List.map(t -> ({ text = t, kind = Kind.Body }: DisplayLine));
                if (s#speaker == "") bodyLines
                else ({ text = "【${s#speaker}】", kind = Kind.Speaker }: DisplayLine) :: bodyLines
            }
            case Entry.Choice(c) =>
                wrap(lineBudget(), "→ 「${c#label}」を選んだ")
                    |> List.map(t -> ({ text = t, kind = Kind.Choice }: DisplayLine))
        }

    /// これ以上遡れない行数(表示行数を引いた残り)。
    pub def maxScroll(log: Log): Int32 =
        Int32.max(0, List.length(lines(log)) - visibleLines())

    /// 半角 1・全角 2 と数えて budget 単位で字単位に折り返す(日本語向き)。空文字も 1 行残す。
    pub def wrap(budget: Int32, text: String): List[String] =
        wrapGo(budget, String.toList(text), Nil, 0, Nil)

    def wrapGo(budget: Int32, chars: List[Char], lineAcc: List[Char], used: Int32, done: List[String]): List[String] =
        match chars {
            case Nil => List.reverse(lineOf(lineAcc) :: done)
            case ch :: rest => {
                let w = charUnits(ch);
                if (used + w > budget and used > 0)
                    wrapGo(budget, chars, Nil, 0, lineOf(lineAcc) :: done)
                else
                    wrapGo(budget, rest, ch :: lineAcc, used + w, done)
            }
        }

    def lineOf(revChars: List[Char]): String =
        List.reverse(revChars) |> List.map(Char.toString) |> List.foldLeft(String.concat, "")

    def charUnits(ch: Char): Int32 = if (Char.isAscii(ch)) 1 else 2

    // ── UiStore / 描画への投影(名前パスは log.ui.json の宣言と対) ──

    /// 毎フレーム、開閉を UI へ刻む。
    pub def apply(log: Log, ui: UiStore.UiWorld): UiStore.UiWorld =
        UiStore.setVisible("novel_log", isOpen(log), ui)

    /// 見えている範囲の行と、上下に「まだある」印(▲▼)を描く。閉じていれば空。
    pub def body(atlas: FontAtlas, log: Log): List[Render.PlacedItem] =
        match log#view {
            case None => Nil
            case Some(scrollPos) => {
                let all = lines(log);
                let total = List.length(all);
                let top = Int32.max(0, total - visibleLines() - scrollPos);
                let shown = all |> List.drop(top) |> List.take(visibleLines());
                let lineItems = shown |> List.zipWithIndex |> List.flatMap(pair -> {
                    let (i, line) = pair;
                    RichText.place(
                        { atlas = atlas, size = 8.0, baseTint = kindColor(line#kind),
                          z = zBody(), pos = { x = 22.0, y = 30.0 + Int32.toFloat64(i) * 11.0 },
                          maxWidth = 436.0, lineGap = 0.0 },
                        RichText.plain(line#text) :: Nil)
                });
                List.append(lineItems, markers(scrollPos, total, atlas))
            }
        }

    /// 画面の外にまだ行があるときだけ、右端に ▲(上) / ▼(下) を出す。
    def markers(scrollPos: Int32, total: Int32, atlas: FontAtlas): List[Render.PlacedItem] =
        let up = if (total - visibleLines() - scrollPos > 0)
            { at = { x = 446.0, y = 30.0 },
              item = Render.textTinted("▲", atlas, 8.0, hintColor(), zBody()) } :: Nil
        else Nil;
        let down = if (scrollPos > 0)
            { at = { x = 446.0, y = 217.0 },
              item = Render.textTinted("▼", atlas, 8.0, hintColor(), zBody()) } :: Nil
        else Nil;
        List.append(up, down)

    def kindColor(kind: Kind): Color =
        match kind {
            case Kind.Speaker => { r = 1.0f32, g = 0.847059f32, b = 0.290196f32 }
            case Kind.Body    => { r = 0.921569f32, g = 0.941176f32, b = 1.0f32 }
            case Kind.Choice  => { r = 0.545098f32, g = 0.729412f32, b = 1.0f32 }
        }

    def hintColor(): Color = { r = 0.478431f32, g = 0.454902f32, b = 0.611765f32 }

    /// ログ本文の z。パネル(120)より上、見出し(122)より下。
    def zBody(): Int32 = 121
}
