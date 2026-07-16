// Shot — 代表シーンを画面なしで PNG に焼く(README 用 & 回帰検証の源)。
// 実行: flix run --entrypoint Shot.all → gallery/scene.png(選択肢) と gallery/log.png(バックログ)。
// scene は台本の最初の Ask を全文表示 + 選択肢が出た状態。台本が伸びても拍数を数え直さずに済むよう、
// 「選択肢待ちになるまで進める」で位置を決める。

mod Shot {
    import java.io.File

    def design(): Vec2.Vec2 = { x = 480.0, y = 270.0 }

    pub def all(): Unit \ IO =
        discard (new File("gallery")).mkdirs();
        let atlas = HeadlessFont.buildUiAtlas("assets/PixelMplus10-Regular.ttf", "assets/none.txt");
        let cfg = { design = design(), scale = 2, background = { r = 0.086275f32, g = 0.078431f32, b = 0.145098f32 },
                    texturePath = Map.empty(), fontTtf = "assets/PixelMplus10-Regular.ttf", fontAtlas = atlas,
                    outDir = "gallery", frameW = 960, frameH = 540, gifDelayMs = 66, gifFps = 15 };
        let ui = run { NovelKit.spawnAssets() } with Fs.FileRead.runWithIO;
        let asking = walkToAsk(40, World.initial(design(), ui));
        bake(cfg, atlas, asking, "scene");
        // ログ: 選択肢を選んで少し進めた履歴を開いた状態(選んだ選択肢の行が写る)。
        let logged = World.pick(0, asking) |> settle |> World.advance |> settle |> World.openLog;
        bake(cfg, atlas, World.step(0.0, logged), "log");
        // 行の途中(16.5px 遡り)で止めた絵: 部分行の切り口 = clip、半透明パネル = 下のシーンの透け。
        // ピクセルスクロールと clip の回帰をこの 1 枚で見張る。
        bake(cfg, atlas, World.step(0.0, World.scrollLogPx(16.5, logged)), "log_mid")

    def bake(cfg: Bakery.BakeConfig, atlas: FontAtlas, world: World.World, name: String): Unit \ IO =
        let ctx = { atlas = atlas, visible = { position = Vec2.zero(), size = design() } };
        let (drawables, polygons) = Render.draw(View.frame(ctx, world));
        Bakery.renderPng(cfg, drawables, polygons, name);
        println("baked: gallery/${name}.png")

    /// 文字送りを使い切って 1 拍読み終えた状態にする。
    def settle(world: World.World): World.World = World.step(10.0, world)

    /// 選択肢待ちになるまで拍を進める(fuel で必ず止まる)。
    def walkToAsk(fuel: Int32, world: World.World): World.World =
        let settled = settle(world);
        if (fuel <= 0 or NovelKit.isAsking(settled#kit)) settled
        else walkToAsk(fuel - 1, World.advance(settled))
}
