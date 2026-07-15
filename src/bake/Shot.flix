// Shot — 会話シーン1枚を画面なしで PNG に焼く(README 用 & 回帰検証の源)。
// 実行: flix run --entrypoint Shot.all → gallery/scene.png
// 選択肢まで見せたいので、台本の 2 拍目(Ask)を全文表示 + 選択肢が出た状態で焼く。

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
        // 選択肢の拍まで進める: 1 拍目を全文へ → 次の拍(Ask)へ → 文字送りを終わらせる(dt 大きく 1 歩)。
        let world = World.initial(design(), ui)
            |> World.advance
            |> World.advance
            |> World.step(10.0);
        let ctx = { atlas = atlas, visible = { position = Vec2.zero(), size = design() } };
        let (drawables, polygons) = Render.draw(View.frame(ctx, world));
        Bakery.renderPng(cfg, drawables, polygons, "scene");
        println("baked: gallery/scene.png")
}
