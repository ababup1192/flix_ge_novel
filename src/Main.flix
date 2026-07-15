// エントリーポイント。novel_kit の ui.json 2 枚を spawn して World に渡し、
// クリック / Z で進むノベルデモを起動する。F1 で ui.json を読み直す(書き損じは画面に出る)。

def main(): Unit \ IO =
    if (GameEngine.ensureMainThread()) ()
    else {
        run {
            let ui = NovelKit.spawnAssets();
            App.makeWith(design -> World.initial(design, ui))
                |> App.addSystem(Controls.step)
                |> App.addSystem(Controls.interact)
                |> App.reloadOn(GameEngine.Key.F1, World.reloadDocs)
                |> App.withView(View.frame)
                |> App.launch
        } with LwjglLayer.withProject(".")
          with Fs.FileRead.runWithIO
    }
