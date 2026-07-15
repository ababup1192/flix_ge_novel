# ゲーム開発の入口。
#   make run    … ノベルデモを起動する（窓が開く。クリック / Z で進む・F1 でUIリロード）
#   make test   … テストを実行する
#   make build  … 実行できる形にビルドする
#   make check  … 型検査だけ走らせる（一番速い確認）
#   make bench  … 会話シーン1枚をヘッドレスで焼いて golden/scene.png とバイト比較（回帰検証）
#   make golden … いまの gallery/scene.png を新しい golden として祝福する

.PHONY: run test build check bench golden

run:
	flix run

test:
	JAVA_TOOL_OPTIONS="-Djava.awt.headless=true" flix test

build:
	flix build

check:
	flix check

bench:
	JAVA_TOOL_OPTIONS="-Djava.awt.headless=true" flix run --entrypoint Shot.all
	@cmp gallery/scene.png golden/scene.png \
		&& echo "bench OK: gallery/scene.png is byte-identical to golden/scene.png (no regression)" \
		|| { echo "bench FAILED: gallery/scene.png differs from golden/scene.png."; \
		     echo "Inspect both images; if the change is intentional, bless it with: make golden"; \
		     exit 1; }

golden:
	cp gallery/scene.png golden/scene.png
	@echo "blessed: golden/scene.png updated from gallery/scene.png"
