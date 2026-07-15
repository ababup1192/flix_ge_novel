// TestNovel — 台本の進行(advance / pick)・キットの状態遷移・バックログの記録と
// スクロールを固定する。UI を持たない純テスト(UiStore.empty で World を組む)。
mod TestNovel {

    def start(): World.World =
        World.initial({ x = 480.0, y = 270.0 }, UiStore.empty())

    /// 現在の拍を読み終えた状態にする(文字送りを大きな dt で使い切る)。
    def settled(world: World.World): World.World =
        World.step(10.0, world)

    /// 選択肢待ちになるまで拍を進める(fuel で必ず止まる)。台本が伸びても数え直さない。
    def walkToAsk(fuel: Int32, world: World.World): World.World =
        let w = settled(world);
        if (fuel <= 0 or NovelKit.isAsking(w#kit)) w
        else walkToAsk(fuel - 1, World.advance(w))

    /// 最初の選択肢(飲みもの選び)まで進めた状態。
    def atFirstAsk(): World.World = walkToAsk(40, start())

    @Test
    def testAdvanceWalksScript(): Unit \ Assert =
        // 1 拍目(Say)の advance は文字送りの飛ばしだけで拍は進まない。
        // 進み続ければ start 節の Ask に着いて選択肢待ちになる。
        let w0 = start();
        let asking = atFirstAsk();
        Assert.assertEq(
            expected = (false, true, "start"),
            (NovelKit.isAsking(World.advance(w0)#kit),
             NovelKit.isAsking(asking#kit),
             asking#section))

    @Test
    def testAdvanceIsBlockedWhileAsking(): Unit \ Assert =
        // 選択肢待ちでは advance が効かない(クリックで選ぶまで動かない)。
        let asking = atFirstAsk();
        let after = World.advance(asking);
        Assert.assertEq(
            expected = (asking#section, asking#idx),
            (after#section, after#idx))

    @Test
    def testPickBranches(): Unit \ Assert =
        // 選択肢 0(コーヒー)→ coffee 節、1(紅茶)→ tea 節、2(ココア)→ cocoa 節。
        let asking = atFirstAsk();
        Assert.assertEq(
            expected = ("coffee", "tea", "cocoa"),
            (World.pick(0, asking)#section,
             World.pick(1, asking)#section,
             World.pick(2, asking)#section))

    @Test
    def testCoffeeAsksBrewStyle(): Unit \ Assert =
        // coffee 節は 2 つ目の選択肢(淹れ方)を持ち、0(ブラック)→ black 節へ。
        let brewing = atFirstAsk() |> World.pick(0) |> walkToAsk(40);
        Assert.assertEq(
            expected = (true, "coffee", "black"),
            (NovelKit.isAsking(brewing#kit), brewing#section,
             World.pick(0, brewing)#section))

    @Test
    def testEndingWrapsToStart(): Unit \ Assert =
        // 結末(tea 節)を読み切ると最初の節へ戻り(周回デモ)、次の選択肢は start のもの。
        let atEnd = atFirstAsk() |> World.pick(1) |> walkToAsk(40);
        Assert.assertEq(expected = "start", atEnd#section)

    // ── バックログ ──

    @Test
    def testLogRecordsShownLines(): Unit \ Assert =
        // 表示した拍がそのまま履歴に積まれる(最初の拍も、進めた拍も)。
        let w0 = start();
        let w1 = World.advance(settled(w0)); // 2 拍目へ
        Assert.assertEq(
            expected = (1, 2),
            (List.length(w0#log#entries), List.length(w1#log#entries)))

    @Test
    def testLogRecordsPickedChoice(): Unit \ Assert =
        // 選んだ選択肢が Choice として履歴に残る(セリフとは別の 1 件)。
        let picked = atFirstAsk() |> World.pick(0);
        let hasChoice = picked#log#entries |> List.exists(e -> match e {
            case NovelLog.Entry.Choice(c) => c#label == "コーヒー"
            case _                        => false
        });
        Assert.assertEq(expected = true, hasChoice)

    @Test
    def testLogOpenScrollClose(): Unit \ Assert =
        // 開くと一番下(遡り 0)。遡りは maxScroll で止まり、最新側は 0 で止まる。閉じると None。
        let longLog = List.range(0, 30) |> List.foldLeft(
            (acc, i) -> NovelLog.pushLine("語り", "これは ${i} 行目のセリフ。", acc), NovelLog.empty());
        let opened = NovelLog.openLog(longLog);
        let up = NovelLog.scrollBy(999, opened);
        let down = NovelLog.scrollBy(-999, up);
        Assert.assertEq(
            expected = (Some(0), Some(NovelLog.maxScroll(opened)), Some(0), None),
            (opened#view, up#view, down#view, NovelLog.close(down)#view))

    @Test
    def testLogOverflowsOneScreenByFirstChoice(): Unit \ Assert =
        // 最初の選択肢に着いた時点で履歴が 1 画面を超えている = 遡る(スクロールする)意味がある。
        let asking = atFirstAsk();
        Assert.assertEq(expected = true, NovelLog.maxScroll(asking#log) > 0)

    @Test
    def testLogDoesNotOpenWhenEmpty(): Unit \ Assert =
        // 履歴が空なら開かない(空の画面を出さない)。
        Assert.assertEq(expected = false, NovelLog.isOpen(NovelLog.openLog(NovelLog.empty())))

    @Test
    def testLogLinesFormat(): Unit \ Assert =
        // 話者は自分の行(【店主】)、選択肢は「→」の行になる。地の文は話者行を作らない。
        // (DisplayLine は record なのでタプルへ射影して比べる)
        let log = NovelLog.empty()
            |> NovelLog.pushLine("店主", "いらっしゃい。")
            |> NovelLog.pushChoice("コーヒー")
            |> NovelLog.pushLine("", "— 夜が更けた。");
        Assert.assertEq(
            expected = ("【店主】", NovelLog.Kind.Speaker)
                    :: ("いらっしゃい。", NovelLog.Kind.Body)
                    :: ("→ 「コーヒー」を選んだ", NovelLog.Kind.Choice)
                    :: ("— 夜が更けた。", NovelLog.Kind.Body)
                    :: Nil,
            NovelLog.lines(log) |> List.map(l -> (l#text, l#kind)))

    /// キー・ホイールだけ違う Frame(マウスは触らない)。Controls の入口テスト用。
    def frameWith(wheel: Float64, keys: Set[GameEngine.Key]): App.Frame =
        App.frameOf(prev = Set#{}, current = keys, 0.016, { x = 480.0, y = 270.0 },
            { prevCursor = None, cursor = Vec2.zero() },
            { prevDown = false, down = false, wheel = wheel })

    @Test
    def testWheelOpensLogAndBottomStops(): Unit \ Assert =
        // ホイール上でログが開く。一番下でさらに下へ回しても閉じず、そのまま止まる
        // (回しすぎの誤爆で戻らない)。閉じるのはクリック / Z / X の明示操作だけ。
        let w = settled(start());
        let opened = Controls.interact(frameWith(1.0, Set#{}), w);
        let stillOpen = Controls.interact(frameWith(-1.0, Set#{}), opened);
        Assert.assertEq(
            expected = (false, true, true, Some(0)),
            (NovelLog.isOpen(w#log), NovelLog.isOpen(opened#log),
             NovelLog.isOpen(stillOpen#log), stillOpen#log#view))

    @Test
    def testXKeyTogglesLog(): Unit \ Assert =
        // X キーでもログの開閉ができる(マウスなし運用)。
        let w = settled(start());
        let opened = Controls.interact(frameWith(0.0, Set#{GameEngine.Key.X}), w);
        let closed = Controls.interact(frameWith(0.0, Set#{GameEngine.Key.X}), opened);
        Assert.assertEq(
            expected = (true, false),
            (NovelLog.isOpen(opened#log), NovelLog.isOpen(closed#log)))

    @Test
    def testWrapCountsFullwidthAsTwo(): Unit \ Assert =
        // 半角 1・全角 2 で数えて折り返す。10 単位なら全角 5 文字で 1 行。
        Assert.assertEq(
            expected = "あいうえお" :: "かきく" :: Nil,
            NovelLog.wrap(10, "あいうえおかきく"))

    @Test
    def testWrapKeepsAsciiRuns(): Unit \ Assert =
        // 半角だけなら budget 文字ちょうどまで 1 行に入る。
        Assert.assertEq(
            expected = "abcde" :: "fg" :: Nil,
            NovelLog.wrap(5, "abcdefg"))
}
