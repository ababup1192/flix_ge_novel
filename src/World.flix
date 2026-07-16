// World — デモの台本と進行位置。台本は「節(section)ごとの拍(Beat)の列」で、
// 選択肢の行き先は節の名前。キットの状態(NovelKit.Kit)・バックログ(NovelLog.Log)・
// UI(UiStore)もここに持つ。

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
        cursor = Int32,
        log = NovelLog.Log,
        wheelAcc = Float64,          // ホイールの目盛り未満の持ち越し(InputMap.wheelSteps)
        wheelHold = Bool,            // ログを閉じた直後、慣性スクロールで開き直さないための抑え
        ui = UiStore.UiWorld,
        docError = Option[String]
    }

    // ── デモの台本 ──

    def sections(): Map[String, List[Beat]] = Map#{
        "start" =>
               Beat.Say({ speaker = "店主", text = "いらっしゃい。外は冷えたでしょう、好きな席にどうぞ。" })
            :: Beat.Say({ speaker = "わたし", text = "(ドアベルの音が、まだ耳の奥で鳴っている。仕事帰り、初めて入る店だ。)" })
            :: Beat.Say({ speaker = "店主", text = "この店は「よりみち珈琲店」。夜にしか開かない、ちょっと変わった喫茶店でね。" })
            :: Beat.Say({ speaker = "店主", text = "電車を一本逃した人とか、家に帰る前にひと息つきたい人とか。そういう人が流れ着くんだ。" })
            :: Beat.Say({ speaker = "わたし", text = "「……じゃあ、わたしも流れ着いたクチですね。」" })
            :: Beat.Say({ speaker = "店主", text = "はは、いい顔で言うね。カウンターの端、その席が一番あったかいよ。" })
            :: Beat.Say({ speaker = "わたし", text = "(棚には豆の瓶と茶葉の缶がずらり。奥からは、甘い湯気の匂いもする。)" })
            :: Beat.Say({ speaker = "わたし", text = "(窓際では白い猫が一匹、丸くなって眠っていた。店主より店主らしい顔で。)" })
            :: Beat.Say({ speaker = "店主", text = "さあ、注文を聞こうか。今夜のおすすめは 4 つ。どれも自信作だよ。" })
            :: Beat.Ask({ speaker = "店主", text = "さて、今夜は何にしよう?",
                          options = { label = "コーヒー", goto = "coffee" }
                                 :: { label = "紅茶", goto = "tea" }
                                 :: { label = "ココア", goto = "cocoa" }
                                 :: { label = "水でいい", goto = "water" } :: Nil })
            :: Nil,
        "coffee" =>
               Beat.Say({ speaker = "店主", text = "苦いのが好きなんだね。今夜の豆は深煎りのマンデリン。どっしり来るよ。" })
            :: Beat.Say({ speaker = "店主", text = "豆はね、挽く直前まで眠らせておくんだ。起こすのは淹れる人の仕事。" })
            :: Beat.Say({ speaker = "わたし", text = "(ミルの音がして、香りが少しずつ濃くなっていく。)" })
            :: Beat.Say({ speaker = "わたし", text = "「いい音ですね。なんだか、遠くの雨の音みたいだ。」" })
            :: Beat.Say({ speaker = "店主", text = "お、詩人だ。夜の客はみんな、少しだけ詩人になるんだよ。" })
            :: Beat.Ask({ speaker = "店主", text = "淹れ方はどうする?",
                          options = { label = "ブラックで", goto = "black" }
                                 :: { label = "ミルクを少し", goto = "milk" } :: Nil })
            :: Nil,
        "black" =>
               Beat.Say({ speaker = "店主", text = "潔いね。それなら豆の力をそのまま出そう。少しだけ待ってて。" })
            :: Beat.Say({ speaker = "わたし", text = "(お湯が円を描いて注がれ、粉がゆっくりふくらむ。小さな山が呼吸をしているみたいだ。)" })
            :: Beat.Say({ speaker = "店主", text = "はい、どうぞ。最初のひと口は、砂糖もミルクも我慢してみて。" })
            :: Beat.Say({ speaker = "わたし", text = "一口すすると、苦さの奥にかすかな甘みが見えた。" })
            :: Beat.Say({ speaker = "わたし", text = "「……苦いのに、甘い。なんですか、これ。」" })
            :: Beat.Say({ speaker = "店主", text = "それが深煎りの魔法。疲れた日ほど、よく効くんだ。" })
            :: Beat.Say({ speaker = "", text = "— 香ばしい湯気の向こうで、夜が静かに更けていった。おしまい。クリックで最初から。" })
            :: Nil,
        "milk" =>
               Beat.Say({ speaker = "店主", text = "いい選択だ。深煎りはミルクを少し垂らすと、ぐっと丸くなる。" })
            :: Beat.Say({ speaker = "店主", text = "うちのミルクは近くの牧場のでね。朝いちばんに届いたのを、夜まで大事に取っておくんだ。" })
            :: Beat.Say({ speaker = "わたし", text = "(カップの中で白い渦がほどけて、色がびろうどみたいになった。)" })
            :: Beat.Say({ speaker = "わたし", text = "「まろやか……。角がぜんぶ取れてる。」" })
            :: Beat.Say({ speaker = "店主", text = "人もコーヒーも、少し丸いくらいがちょうどいいのさ。" })
            :: Beat.Say({ speaker = "わたし", text = "カップの中で渦を巻く白を眺めていたら、肩の力が抜けていた。" })
            :: Beat.Say({ speaker = "", text = "— ミルクの渦に、今日の疲れが溶けていった。おしまい。クリックで最初から。" })
            :: Nil,
        "tea" =>
               Beat.Say({ speaker = "店主", text = "落ち着くよね。茶葉は今朝届いたばかりのダージリンだよ。" })
            :: Beat.Say({ speaker = "店主", text = "セカンドフラッシュ、夏摘みってやつ。香りが一番ふくらむ時期のものだ。" })
            :: Beat.Say({ speaker = "わたし", text = "(店主が茶葉を缶からすくうと、乾いた葉のさらさらという音がした。)" })
            :: Beat.Say({ speaker = "店主", text = "蒸らしは 3 分。砂時計の砂が落ちきるまで、窓の外でも眺めていて。" })
            :: Beat.Say({ speaker = "わたし", text = "(窓の外、街灯の下を猫が一匹横切っていく。さっきの白猫の友だちだろうか。)" })
            :: Beat.Say({ speaker = "店主", text = "はい、3 分。……ほら、いい色だ。" })
            :: Beat.Say({ speaker = "わたし", text = "琥珀色のお茶から、ふわりと花のような香りが立った。" })
            :: Beat.Say({ speaker = "わたし", text = "「マスカットみたいな香り……。お茶なのに、果物の匂いがする。」" })
            :: Beat.Say({ speaker = "店主", text = "それに気づけたなら、今夜はもう上出来だよ。" })
            :: Beat.Say({ speaker = "", text = "— カップの底に、静かな夜が残った。おしまい。クリックで最初から。" })
            :: Nil,
        "cocoa" =>
               Beat.Say({ speaker = "店主", text = "甘いのがいい夜もあるよね。刻んだチョコから練る、うちの自慢だ。" })
            :: Beat.Say({ speaker = "店主", text = "ココアは粉から作ると思われがちだけど、うちは板チョコを刻むところから始める。" })
            :: Beat.Say({ speaker = "わたし", text = "(小鍋の中で、チョコとミルクがゆっくりひとつになっていく。)" })
            :: Beat.Say({ speaker = "店主", text = "焦らないのがコツ。強火にすると、チョコが拗ねるんだ。" })
            :: Beat.Say({ speaker = "わたし", text = "「拗ねる、って。……ふふ、なんだか子どもみたいですね。」" })
            :: Beat.Say({ speaker = "店主", text = "そうだよ。だからうんと甘やかして、最後にマシュマロをひとつ。" })
            :: Beat.Say({ speaker = "わたし", text = "(白いマシュマロが、湯気の上でゆっくり溶けはじめる。)" })
            :: Beat.Say({ speaker = "わたし", text = "ひと口飲むと、体の芯に小さなストーブが灯ったみたいになった。" })
            :: Beat.Say({ speaker = "店主", text = "火傷しないように、ゆっくりどうぞ。夜は長いんだから。" })
            :: Beat.Say({ speaker = "", text = "— 甘い湯気が、子どもの頃の冬を連れてきた。おしまい。クリックで最初から。" })
            :: Nil,
        "water" =>
               Beat.Say({ speaker = "店主", text = "はは、それも立派な注文だ。うちの水は裏山の湧き水でね。" })
            :: Beat.Say({ speaker = "店主", text = "毎朝汲みに行くんだよ。重いのなんの。でもね、その価値はある。" })
            :: Beat.Say({ speaker = "わたし", text = "(グラスに注がれた水が、カウンターの明かりを受けてきらりと揺れた。)" })
            :: Beat.Say({ speaker = "店主", text = "よく冷えたのをグラスで。……どう、飲みものの味がするでしょう。" })
            :: Beat.Say({ speaker = "わたし", text = "たしかに、ほんのり甘い。水の味がわかる夜なんて、久しぶりだ。" })
            :: Beat.Say({ speaker = "わたし", text = "「コーヒーも紅茶もあるのに、水を頼んでごめんなさい。」" })
            :: Beat.Say({ speaker = "店主", text = "謝ることないさ。一番いい素材を一番シンプルに。それが一番むずかしい注文だよ。" })
            :: Beat.Say({ speaker = "わたし", text = "(店主は少し得意げに、グラスをもうひとつ磨きはじめた。)" })
            :: Beat.Say({ speaker = "店主", text = "おかわりはいくらでも。今夜はゆっくりしていくといい。" })
            :: Beat.Say({ speaker = "", text = "— グラスの露が、月明かりを丸く映していた。おしまい。クリックで最初から。" })
            :: Nil
    }

    /// (section, idx) の拍をキットに乗せ、セリフをバックログへ積む。
    /// 節の外に出たら最初へ戻る(周回デモ)。"start" 自体が引けない台本は窓を閉じて止まる(再帰で落ちない)。
    def enter(section: String, idx: Int32, world: World): World =
        match Map.get(section, sections()) |> Option.flatMap(beats -> List.nth(idx, beats)) {
            case None =>
                if (section == "start" and idx == 0)
                    { section = section, idx = idx, kit = NovelKit.closed() | world }
                else enter("start", 0, world)
            case Some(Beat.Say(s)) =>
                { section = section, idx = idx, kit = NovelKit.say(s#speaker, s#text),
                  log = NovelLog.pushLine(s#speaker, s#text, world#log) | world }
            case Some(Beat.Ask(a)) =>
                let entries = a#options |> List.zipWithIndex |> List.map(pair -> {
                    let (i, opt) = pair;
                    ({ text = opt#label, meta = Some("${NovelKit.choicePrefix()}${i}") }: UiSlots.Entry)
                });
                { section = section, idx = idx, cursor = 0,
                  kit = NovelKit.ask(a#speaker, a#text, entries),
                  log = NovelLog.pushLine(a#speaker, a#text, world#log) | world }
        }

    pub def initial(_design: Vec2.Vec2, ui: UiStore.UiWorld): World =
        enter("start", 0, { section = "start", idx = 0, kit = NovelKit.closed(),
                            cursor = 0, log = NovelLog.empty(), wheelAcc = 0.0,
                            wheelHold = false, ui = ui, docError = None })

    /// 毎フレーム: 文字送りを進め、キットとログの状態を UI へ刻む。
    pub def step(dt: Float64, world: World): World =
        let kit = NovelKit.step(dt, world#kit);
        { kit = kit, ui = NovelLog.apply(world#log, NovelKit.apply(kit, world#ui)) | world }

    /// 決定(クリック / Z): 文字送り中なら全文へ、読み終えていれば次の拍へ。選択肢待ちは動かない。
    pub def advance(world: World): World =
        if (NovelKit.isAsking(world#kit)) world
        else if (not UiDialog.lineDone(world#kit#dialog))
            { kit = NovelKit.advance(world#kit) | world }
        else enter(world#section, world#idx + 1, world)

    /// 選択肢カーソルを delta ぶん動かす(端で反対側へ回り込む)。
    pub def moveCursor(delta: Int32, world: World): World =
        let count = UiMenu.count(NovelKit.choicesPath(), world#ui);
        { cursor = UiMenu.moveCursor(delta, count, world#cursor) | world }

    /// 選択肢 i を選ぶ(choose は Flix の予約語なので pick): 選んだ label をログへ残して
    /// 行き先の節の先頭へ。
    pub def pick(i: Int32, world: World): World =
        match currentOptions(world) |> List.nth(i) {
            case Some(opt) => enter(opt#goto, 0,
                { log = NovelLog.pushChoice(opt#label, world#log) | world })
            case None      => world
        }

    def currentOptions(world: World): List[{ label = String, goto = String }] =
        match Map.get(world#section, sections()) |> Option.flatMap(beats -> List.nth(world#idx, beats)) {
            case Some(Beat.Ask(a)) => a#options
            case _                 => Nil
        }

    // ── バックログの操作(中身は NovelLog が持つ) ──

    pub def openLog(world: World): World = { log = NovelLog.openLog(world#log) | world }

    /// ログを閉じる。トラックパッドの慣性スクロールが続いていても即座に開き直さないよう、
    /// ホイールが一度静かになるまでの抑え(wheelHold)も立てる。
    pub def closeLog(world: World): World =
        { log = NovelLog.close(world#log), wheelHold = true | world }

    /// ホイール由来: ピクセルでなめらかに遡る(端数もそのまま位置になる)。
    pub def scrollLogPx(deltaPx: Float64, world: World): World =
        { log = NovelLog.scrollPx(deltaPx, world#log) | world }

    /// キー由来: 1 行単位で動かして行の格子に揃える。
    pub def scrollLogRows(delta: Int32, world: World): World =
        { log = NovelLog.scrollRows(delta, world#log) | world }

    /// F1 リロード: novel_kit の ui.json を読み直す。失敗した分は元の表示のまま残し、
    /// エラー文字列を画面に出す(直して F1 で消える)。
    pub def reloadDocs(world: World): World \ {Fs.FileRead} =
        let (ui2, errs) = UiSpec.reloadAllWithReport(world#ui);
        let msgs = errs |> List.map(entry -> { let (rootName, msg) = entry; "${rootName}: ${msg}" });
        { ui = ui2,
          docError = if (List.isEmpty(msgs)) None else Some(String.intercalate(" / ", msgs))
          | world }
}
