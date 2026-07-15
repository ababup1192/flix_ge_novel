// World — デモの台本と進行位置。台本は「節(section)ごとの拍(Beat)の列」で、
// 選択肢の行き先は節の名前。キットの状態(NovelKit.Kit)と UI(UiStore)もここに持つ。

mod World {

    /// 台本の 1 拍。Say = 1 行しゃべる、Ask = しゃべって選択肢(label と行き先の節)を出す。
    pub enum Beat {
        case Say({ speaker = String, text = String })
        case Ask({ speaker = String, text = String,
                   options = List[{ label = String, goto = String }] })
    }

    pub type alias World = {
        section = String, idx = Int32,
        kit = NovelKit.Kit,
        ui = UiStore.UiWorld,
        docError = Option[String]
    }

    // ── デモの台本 ──

    def sections(): Map[String, List[Beat]] = Map#{
        "start" => Beat.Say({ speaker = "店主", text = "いらっしゃい。今日は何にする?ゆっくり選んでいってよ。" })
                :: Beat.Ask({ speaker = "店主", text = "おすすめはこの 4 つ。どれにする?",
                              options = { label = "コーヒー", goto = "coffee" }
                                     :: { label = "紅茶", goto = "tea" }
                                     :: { label = "ココア", goto = "coffee" }
                                     :: { label = "水でいい", goto = "tea" } :: Nil })
                :: Nil,
        "coffee" => Beat.Say({ speaker = "店主", text = "苦いのが好きなんだね。深煎りを淹れるよ。" })
                 :: Beat.Say({ speaker = "", text = "— 香ばしい湯気の向こうで、夜が更けていった。おしまい。クリックで最初から。" })
                 :: Nil,
        "tea" => Beat.Say({ speaker = "店主", text = "落ち着くよね。茶葉は今朝届いたばかりだよ。" })
              :: Beat.Say({ speaker = "", text = "— カップの底に、静かな夜が残った。おしまい。クリックで最初から。" })
              :: Nil
    }

    /// (section, idx) の拍をキットに乗せる。節の外に出たら最初へ戻る(周回デモ)。
    /// "start" 自体が引けない台本は窓を閉じて止まる(再帰で落ちない)。
    def enter(section: String, idx: Int32, world: World): World =
        match Map.get(section, sections()) |> Option.flatMap(beats -> List.nth(idx, beats)) {
            case None =>
                if (section == "start" and idx == 0)
                    { section = section, idx = idx, kit = NovelKit.closed() | world }
                else enter("start", 0, world)
            case Some(Beat.Say(s)) =>
                { section = section, idx = idx, kit = NovelKit.say(s#speaker, s#text) | world }
            case Some(Beat.Ask(a)) =>
                let entries = a#options |> List.zipWithIndex |> List.map(pair -> {
                    let (i, opt) = pair;
                    ({ text = opt#label, meta = Some("novel/choice/${i}") }: UiSlots.Entry)
                });
                { section = section, idx = idx,
                  kit = NovelKit.ask(a#speaker, a#text, entries) | world }
        }

    pub def initial(_design: Vec2.Vec2, ui: UiStore.UiWorld): World =
        enter("start", 0, { section = "start", idx = 0, kit = NovelKit.closed(),
                            ui = ui, docError = None })

    /// 毎フレーム: 文字送りを進め、キットの状態を UI へ刻む。
    pub def step(dt: Float64, world: World): World =
        let kit = NovelKit.step(dt, world#kit);
        { kit = kit, ui = NovelKit.apply(kit, world#ui) | world }

    /// 決定(クリック / Z): 文字送り中なら全文へ、読み終えていれば次の拍へ。選択肢待ちは動かない。
    pub def advance(world: World): World =
        if (NovelKit.isAsking(world#kit)) world
        else if (not UiDialog.lineDone(world#kit#dialog))
            { kit = NovelKit.advance(world#kit) | world }
        else enter(world#section, world#idx + 1, world)

    /// 選択肢 i を選ぶ(choose は Flix の予約語なので pick): 行き先の節の先頭へ。
    pub def pick(i: Int32, world: World): World =
        match currentOptions(world) |> List.nth(i) {
            case Some(opt) => enter(opt#goto, 0, world)
            case None      => world
        }

    def currentOptions(world: World): List[{ label = String, goto = String }] =
        match Map.get(world#section, sections()) |> Option.flatMap(beats -> List.nth(world#idx, beats)) {
            case Some(Beat.Ask(a)) => a#options
            case _                 => Nil
        }

    /// F1 リロード: novel_kit の ui.json を読み直す。失敗した分は元の表示のまま残し、
    /// エラー文字列を画面に出す(直して F1 で消える)。
    pub def reloadDocs(world: World): World \ {Fs.FileRead} =
        let (ui2, errs) = UiSpec.reloadAllWithReport(world#ui);
        let msgs = errs |> List.map(entry -> { let (rootName, msg) = entry; "${rootName}: ${msg}" });
        { ui = ui2,
          docError = if (List.isEmpty(msgs)) None else Some(String.intercalate(" / ", msgs))
          | world }
}
