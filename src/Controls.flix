// Controls — 入力の解釈。キーは InputMap の表で「操作の意図」に写してから解釈する。
// クリックは hitTestUi で当たりを引き、当たった meta を World の操作へ写す。ここは純粋。

mod Controls {
    use GameEngine.Key

    /// このゲームの操作の意図。キーとの対応は tapTable が持つ。
    enum Act with Eq {
        case Confirm   // 進める・選ぶ(Z / Enter)
        case NavPrev   // カーソル前へ・ログを過去へ(← ↑ / A W)
        case NavNext   // カーソル後ろへ・ログを最新へ(→ ↓ / D S)
        case Log       // バックログの開閉(X)
    }

    /// 単発操作の表。同時押しは firstTap がこの順で先勝ちにする。
    def tapTable(): InputMap.Table[Act] =
            (Key.Z,     Act.Confirm)
        :: (Key.Enter, Act.Confirm)
        :: (Key.Left,  Act.NavPrev) :: (Key.Up,   Act.NavPrev)
        :: (Key.A,     Act.NavPrev) :: (Key.W,    Act.NavPrev)
        :: (Key.Right, Act.NavNext) :: (Key.Down, Act.NavNext)
        :: (Key.D,     Act.NavNext) :: (Key.S,    Act.NavNext)
        :: (Key.X,     Act.Log)
        :: Nil

    /// ホイール 1 目盛りで動くログの行数(キーの ↑↓ は 1 行ずつ)。
    def wheelLines(): Int32 = 3

    /// 毎フレームのシステム: 文字送りと UI 投影を 1 歩進める。
    pub def step(frame: App.Frame, world: World.World): World.World =
        World.step(frame#dt, world)

    /// 毎フレームのシステム: 入力の解釈。ログ表示中はログ操作だけ、
    /// それ以外はホイール上 / X でログを開き、選択肢待ちと通常時で決定の意味を分ける。
    pub def interact(frame: App.Frame, world: World.World): World.World =
        if (NovelLog.isOpen(world#log))
            logInteract(frame, world)
        else if (frame#wheel > 0.0 or InputMap.firstTap(tapTable(), frame) == Some(Act.Log))
            World.openLog(world)
        else {
            let hit = UiFocus.hitTestUi(world#ui, frame#viewport, frame#cursor);
            if (NovelKit.isAsking(world#kit)) askInteract(frame, hit, world)
            else talkInteract(frame, hit, world)
        }

    /// ログ表示中: ホイール / ↑↓ で遡る。スクロールは両端で止まるだけで、
    /// 誤って回しすぎても閉じない。閉じるのはクリック / Z / X の明示操作だけ。
    def logInteract(frame: App.Frame, world: World.World): World.World =
        if (frame#mouseClicked)
            World.closeLog(world)
        else if (frame#wheel > 0.0)
            World.scrollLog(wheelLines(), world)
        else if (frame#wheel < 0.0)
            World.scrollLog(-wheelLines(), world)
        else
            match InputMap.firstTap(tapTable(), frame) {
                case Some(Act.NavPrev) => World.scrollLog(1, world)
                case Some(Act.NavNext) => World.scrollLog(-1, world)
                case Some(Act.Confirm) => World.closeLog(world)
                case Some(Act.Log)     => World.closeLog(world)
                case None              => world
            }

    /// 選択肢なしの通常時: ホバーは当たった要素へ。advance のクリック / Confirm で進める。
    def talkInteract(frame: App.Frame, hit: Option[EntityId], world: World.World): World.World =
        let hovered = { ui = UiStore.setHovered(
            hit |> Option.flatMap(id -> UiStore.pathOf(id, world#ui)), world#ui) | world };
        if (frame#mouseClicked)
            (if (hitMeta(hit, hovered) == Some("novel/advance")) World.advance(hovered) else hovered)
        else
            match InputMap.firstTap(tapTable(), frame) {
                case Some(Act.Confirm) => World.advance(hovered)
                case _                 => hovered
            }

    /// 選択肢待ち: キーボードのカーソルを基準にし、マウスは動いたフレームだけ吸着(UiMenu.syncCursor)。
    /// ホバー強調はカーソル位置のチップへ。Nav で移動、Confirm かチップのクリックで決定。
    def askInteract(frame: App.Frame, hit: Option[EntityId], world: World.World): World.World =
        let synced = UiMenu.syncCursor(NovelKit.choicesPath(),
                                       { mouseMoved = frame#mouseMoved, hit = hit },
                                       world#cursor, world#ui);
        let hovered = { cursor = synced#cursor,
                        ui = UiStore.setHovered(synced#hoverPath, world#ui) | world };
        if (frame#mouseClicked)
            pickClicked(hit, hovered)
        else
            match InputMap.firstTap(tapTable(), frame) {
                case Some(Act.NavPrev) => World.moveCursor(-1, hovered)
                case Some(Act.NavNext) => World.moveCursor(1, hovered)
                case Some(Act.Confirm) => World.pick(hovered#cursor, hovered)
                case _                 => hovered
            }

    /// クリックが選択肢チップ(novel/choice/N)なら、その番号を選ぶ。
    def pickClicked(hit: Option[EntityId], world: World.World): World.World =
        match hitMeta(hit, world) |> Option.flatMap(meta -> UiMeta.indexOf(NovelKit.choicePrefix(), meta)) {
            case Some(i) => World.pick(i, world)
            case None    => world
        }

    /// 当たった entity の meta 文字列を引く。
    def hitMeta(hit: Option[EntityId], world: World.World): Option[String] =
        hit |> Option.flatMap(id -> Map.get(id, world#ui#metas))
}
