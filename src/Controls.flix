// Controls — 入力の解釈。クリックは hitTestUi で当たりを引き、当たった meta
// (novel/advance・novel/choice/N)を World の操作へ写す。Z キーでも進める。ここは純粋。

mod Controls {
    use GameEngine.Key

    /// 毎フレームのシステム: 文字送りと UI 投影を 1 歩進める。
    pub def step(frame: App.Frame, world: World.World): World.World =
        World.step(frame#dt, world)

    /// 毎フレームのシステム: ホバーとクリック / Z キーの解釈。
    pub def interact(frame: App.Frame, world: World.World): World.World =
        let hit = UiFocus.hitTestUi(world#ui, frame#viewport, frame#cursor);
        let hovered = { ui = UiStore.setHovered(
            hit |> Option.flatMap(id -> UiStore.pathOf(id, world#ui)), world#ui) | world };
        let clicked = hit |> Option.flatMap(id -> Map.get(id, world#ui#metas));
        if (frame#mouseClicked)
            match clicked {
                case Some("novel/advance")  => World.advance(hovered)
                case Some("novel/choice/0") => World.pick(0, hovered)
                case Some("novel/choice/1") => World.pick(1, hovered)
                case Some("novel/choice/2") => World.pick(2, hovered)
                case Some("novel/choice/3") => World.pick(3, hovered)
                case Some("novel/choice/4") => World.pick(4, hovered)
                case Some("novel/choice/5") => World.pick(5, hovered)
                case _                      => hovered
            }
        else if (Set.memberOf(Key.Z, frame#justPressed))
            World.advance(hovered)
        else hovered
}
