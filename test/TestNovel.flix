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
        // 開くと一番下(遡り 0px)。遡りは maxScrollPx で止まり、最新側は 0 で止まる。閉じると None。
        let longLog = List.range(0, 30) |> List.foldLeft(
            (acc, i) -> NovelLog.pushLine("語り", "これは ${i} 行目のセリフ。", acc), NovelLog.empty());
        let opened = NovelLog.openLog(longLog);
        let up = NovelLog.scrollPx(99999.0, opened);
        let down = NovelLog.scrollPx(-99999.0, up);
        Assert.assertEq(
            expected = (Some(0.0), Some(NovelLog.maxScrollPx(opened)), Some(0.0), None),
            (opened#view, up#view, down#view, NovelLog.close(down)#view))

    @Test
    def testLogOverflowsOneScreenByFirstChoice(): Unit \ Assert =
        // 最初の選択肢に着いた時点で履歴が 1 画面を超えている = 遡る(スクロールする)意味がある。
        let asking = atFirstAsk();
        Assert.assertEq(expected = true, NovelLog.maxScrollPx(asking#log) > 0.0)

    @Test
    def testLogDoesNotOpenWhenEmpty(): Unit \ Assert =
        // 履歴が空なら開かない(空の画面を出さない)。
        Assert.assertEq(expected = false, NovelLog.isOpen(NovelLog.openLog(NovelLog.empty())))

    @Test
    def testLogLinesFormat(): Unit \ Assert =
        // 話者は自分の行(【店主】)、選択肢は「→」の行になる。地の文は話者行を作らない。
        // 行の中身はスパンなので、素の文章(plainText)へ射影して比べる。
        let log = NovelLog.empty()
            |> NovelLog.pushLine("店主", "いらっしゃい。")
            |> NovelLog.pushChoice("コーヒー")
            |> NovelLog.pushLine("", "— 夜が更けた。");
        Assert.assertEq(
            expected = "【店主】"
                    :: "いらっしゃい。"
                    :: "→ 「コーヒー」を選んだ"
                    :: "— 夜が更けた。"
                    :: Nil,
            NovelLog.lines(log) |> List.map(RichText.plainText))

    @Test
    def testLogColorsSpeakerAndChoice(): Unit \ Assert =
        // 話者行と選択肢行は自分の色(tint)を持ち、本文は持たない(描画時の基本色で描く)。
        let log = NovelLog.empty()
            |> NovelLog.pushLine("店主", "いらっしゃい。")
            |> NovelLog.pushChoice("コーヒー");
        let tinted = NovelLog.lines(log)
            |> List.map(line -> line |> List.forAll(span -> Option.nonEmpty(span#tint)));
        Assert.assertEq(expected = true :: false :: true :: Nil, tinted)

    /// キー・ホイールだけ違う Frame(マウスは触らない)。Controls の入口テスト用。
    def frameWith(wheel: Float64, keys: Set[GameEngine.Key]): App.Frame =
        App.frameOf(prev = Set#{}, current = keys, 0.016, { x = 480.0, y = 270.0 },
            { prevCursor = None, cursor = Vec2.zero() },
            { prevDown = false, down = false, wheel = wheel })

    /// 左クリックのエッジだけ立った Frame(カーソルは原点 = UI には当たらない)。
    def clickFrame(): App.Frame =
        App.frameOf(prev = Set#{}, current = Set#{}, 0.016, { x = 480.0, y = 270.0 },
            { prevCursor = None, cursor = Vec2.zero() },
            { prevDown = false, down = true, wheel = 0.0 })

    @Test
    def testWheelOpensLogAndBottomStops(): Unit \ Assert =
        // ホイール上でログが開く。一番下でさらに下へ回しても閉じず、そのまま止まる
        // (回しすぎの誤爆で戻らない)。閉じるのはクリック / Z / X の明示操作だけ。
        let w = settled(start());
        let opened = Controls.interact(frameWith(1.0, Set#{}), w);
        let stillOpen = Controls.interact(frameWith(-1.0, Set#{}), opened);
        Assert.assertEq(
            expected = (false, true, true, Some(0.0)),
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
    def testWheelFractionsAccumulateAcrossFrames(): Unit \ Assert =
        // トラックパッドの半目盛り × 2 フレームで 1 目盛りぶん = 2 フレーム目でログが開く。
        let w = settled(start());
        let half = Controls.interact(frameWith(0.5, Set#{}), w);
        let opened = Controls.interact(frameWith(0.5, Set#{}), half);
        Assert.assertEq(expected = (false, true),
            (NovelLog.isOpen(half#log), NovelLog.isOpen(opened#log)))

    @Test
    def testWheelResidueDiesWhenIdle(): Unit \ Assert =
        // ホイールが止まったフレームで端数は捨てられる — 前のジェスチャの残り(-0.9)が
        // 生き残って、あとの丸 1 目盛りを食わない。
        let w = settled(start());
        let drifted = Controls.interact(frameWith(-0.9, Set#{}), w);
        let idle = Controls.interact(frameWith(0.0, Set#{}), drifted);
        let opened = Controls.interact(frameWith(1.0, Set#{}), idle);
        Assert.assertEq(expected = (0.0, true),
            (idle#wheelAcc, NovelLog.isOpen(opened#log)))

    @Test
    def testMomentumDoesNotReopenAfterClose(): Unit \ Assert =
        // クリックで閉じた直後、慣性の上回しが続いていても開き直さない。
        // ホイールが一度静かになってから回せば、また開く。
        let opened = Controls.interact(frameWith(1.0, Set#{}), settled(start()));
        let closed = Controls.interact(clickFrame(), opened);
        let still = Controls.interact(frameWith(1.0, Set#{}), closed);
        let calm = Controls.interact(frameWith(0.0, Set#{}), still);
        let reopened = Controls.interact(frameWith(1.0, Set#{}), calm);
        Assert.assertEq(expected = (false, false, true),
            (NovelLog.isOpen(closed#log), NovelLog.isOpen(still#log), NovelLog.isOpen(reopened#log)))

    @Test
    def testWheelScrollsThreeRowsKeyScrollsOne(): Unit \ Assert =
        // ログ内のスクロール量: ホイール 1 目盛り = 3 行(33px)、↑ キー = 1 行(11px)。
        let opened = World.openLog(atFirstAsk() |> World.pick(0) |> walkToAsk(40));
        let byWheel = Controls.interact(frameWith(1.0, Set#{}), opened);
        let byKey = Controls.interact(frameWith(0.0, Set#{GameEngine.Key.Up}), opened);
        Assert.assertEq(expected = (Some(33.0), Some(11.0)),
            (byWheel#log#view, byKey#log#view))

    @Test
    def testTrackpadScrollsByPixelsAndKeySnapsToRow(): Unit \ Assert =
        // トラックパッドの端数(0.5 目盛り)は 16.5px のなめらかスクロールになり、
        // そこから ↑ キーは次の行境界(22px)へスナップする = 行単位の操作は生きている。
        let opened = World.openLog(atFirstAsk() |> World.pick(0) |> walkToAsk(40));
        let smooth = Controls.interact(frameWith(0.5, Set#{}), opened);
        let snapped = Controls.interact(frameWith(0.0, Set#{GameEngine.Key.Up}), smooth);
        Assert.assertEq(expected = (Some(16.5), Some(22.0)),
            (smooth#log#view, snapped#log#view))

    @Test
    def testLogCapsEntries(): Unit \ Assert =
        // 履歴は 200 件で頭打ち(周回デモで際限なく伸びない)。
        let logFull = List.range(0, 250) |> List.foldLeft(
            (acc, i) -> NovelLog.pushLine("語り", "これは ${i} 件目。", acc), NovelLog.empty());
        Assert.assertEq(expected = 200, List.length(logFull#entries))

    @Test
    def testLogWrapsByApproxWidth(): Unit \ Assert =
        // 折返しは半角 1・全角 2 の近似幅(104 単位 = 全角 52 字で折れる)。atlas なしで
        // 行数が決まるので、スクロールの勘定(maxScroll)が純粋なまま描画の行割りと一致する。
        let text = List.repeat(60, "あ") |> List.foldLeft(String.concat, "");
        let log = NovelLog.pushLine("", text, NovelLog.empty());
        Assert.assertEq(
            expected = 52 :: 8 :: Nil,
            NovelLog.lines(log) |> List.map(l -> String.length(RichText.plainText(l))))
}
