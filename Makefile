# ゲーム開発の入口。
#   make run    … ノベルデモを起動する（窓が開く。クリック / Z で進む・F1 でUIリロード）
#   make test   … テストを実行する
#   make build  … 実行できる形にビルドする
#   make check  … 型検査だけ走らせる（一番速い確認）
#   make bench  … 代表シーン（会話・ログ）をヘッドレスで焼いて golden/ とバイト比較（回帰検証）
#   make golden … いまの gallery/ の代表シーンを新しい golden として祝福する

.PHONY: run test build check bench golden

run:
	flix run

test:
	JAVA_TOOL_OPTIONS="-Djava.awt.headless=true" flix test

build:
	flix build

check:
	flix check

SHOTS := scene log log_mid

bench:
	JAVA_TOOL_OPTIONS="-Djava.awt.headless=true" flix run --entrypoint Shot.all
	@for name in $(SHOTS); do \
		cmp "gallery/$$name.png" "golden/$$name.png" \
			&& echo "bench OK: gallery/$$name.png is byte-identical to golden/$$name.png (no regression)" \
			|| { echo "bench FAILED: gallery/$$name.png differs from golden/$$name.png."; \
			     echo "Inspect both images; if the change is intentional, bless it with: make golden"; \
			     exit 1; }; \
	done

golden:
	@for name in $(SHOTS); do \
		cp "gallery/$$name.png" "golden/$$name.png"; \
		echo "blessed: golden/$$name.png updated from gallery/$$name.png"; \
	done
