// TestNovel — 台本の進行(advance / pick)とキットの状態遷移を固定する。
// UI を持たない純テスト(UiStore.empty で World を組む)。
mod TestNovel {

    def start(): World.World =
        World.initial({ x = 480.0, y = 270.0 }, UiStore.empty())

    /// 現在の拍を読み終えた状態にする(文字送りを大きな dt で使い切る)。
    def settled(world: World.World): World.World =
        World.step(10.0, world)

    @Test
    def testAdvanceWalksScript(): Unit \ Assert =
        // 1 拍目(Say)→ advance で全文 → advance で 2 拍目(Ask)に入り、読み終えると選択肢待ち。
        let w0 = start();
        let w1 = World.advance(w0);            // 文字送りを全文へ(拍は進まない)
        let w2 = World.advance(w1) |> settled; // 次の拍(Ask)へ → 読み終える
        Assert.assertEq(
            expected = (false, true, "start"),
            (NovelKit.isAsking(World.advance(w0)#kit),
             NovelKit.isAsking(w2#kit),
             w2#section))

    @Test
    def testAdvanceIsBlockedWhileAsking(): Unit \ Assert =
        // 選択肢待ちでは advance が効かない(クリックで選ぶまで動かない)。
        let asking = start() |> World.advance |> World.advance |> settled;
        let after = World.advance(asking);
        Assert.assertEq(
            expected = (asking#section, asking#idx),
            (after#section, after#idx))

    @Test
    def testPickBranches(): Unit \ Assert =
        // 選択肢 0(コーヒー)→ coffee 節、1(紅茶)→ tea 節。
        let asking = start() |> World.advance |> World.advance |> settled;
        Assert.assertEq(
            expected = ("coffee", "tea"),
            (World.pick(0, asking)#section, World.pick(1, asking)#section))

    @Test
    def testEndingWrapsToStart(): Unit \ Assert =
        // 結末の最後で advance すると最初の節へ戻る(周回デモ)。
        let ending = start() |> World.advance |> World.advance |> settled |> World.pick(0);
        let atEnd = ending |> World.advance |> World.advance   // coffee の 2 拍を読み進める
                           |> World.advance |> World.advance;
        Assert.assertEq(expected = "start", atEnd#section)
}
