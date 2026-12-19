# Qwen4 ja-clean for Strata（非公式変換）

Qwen4-35B-A3B ja-clean（Skillbridge / satost112）の公式 GGUF を、**Strata の Qwen4 エンジン（`q4_lite` 形状 0.1.79）** で動かすための非公式な変換手順・設定・評価資料です。

- 対象モデル: `satost112/Qwen4-35B-A3B-ja-clean-GGUF` の **IQ4_XS / IQ3_M**
- 画像入力: Qwen4 の vision tower は ja-clean でも無変更。profile の `"vision"` セクション（mmproj = Qwen4 の `mmproj-Qwen4-35B-A3B-BF16.gguf`）と `--vision` で画像を読めます（CPU の `strata-vision.exe` で動作）
- 実行環境の実測: Windows 11、RTX 3060 12GB、i9-9900K、RAM 64GB、Strata control 0.1.82、エンジン 0.1.79

> 本リポジトリは **非公式** です。Skillbridge / satost112、Qwen、Strata の公認ではありません。

## English summary

Unofficial conversion recipes, Strata `q4_lite` profiles (1M/512K, KV int8, prompt-lookup drafting, sampling 0.7/0.8/20), and benchmark results for running Skillbridge's **Qwen4-35B-A3B ja-clean** GGUF (IQ4_XS / IQ3_M) on Strata's Qwen4 engine 0.1.79. On RTX 3060 12GB we measured up to ~1,930 tok/s prefill and ~98 tok/s decode at 160k–357k-token contexts, with no identifier space-mixing when using the profile's `temperature 0.7 / top_p 0.8 / top_k 20` defaults. Converted packs are planned for Hugging Face (see below); see `docs/benchmarks.md` for full numbers and settings.

## 公開物・モデル一覧

| 公開 model id | 量子化 | 元 GGUF | 内容 |
|---|---|---|---|
| `qwen4-ja-clean-strata-iq4xs` | IQ4_XS（4bit） | satost112 公式 | **メイン推奨**。公式の標準推奨版、プリフィル最速 |
| `qwen4-ja-clean-strata-iq3m` | IQ3_M（3bit） | satost112 公式 | 省メモリ・3bit 版 |

変換済みパック（`trunk40.gguf` ＋ `pack/`）は Hugging Face のリポジトリ `yss-tazawa/qwen4-ja-clean-strata`（`IQ4_XS/`、`IQ3_M/`）で公開予定です（アップロード準備中）。

- 各モデルリポジトリには `README.md`（モデルカード）、`LICENSE`、`NOTICE.txt`、`SHA256SUMS.txt`、`config-example-1m.json` を置く予定です。GitHub 側の `checksums/` にも同じ SHA-256 を置いています（ファイル名は公開用名に読み替えています）。

**PLE テーブルは変換済みパックに含めていません。** `--ple-gguf` に元の公式 ja-clean GGUF を指定してください。

## ベンチマーク概要（RTX 3060 12GB / RAM 64GB）

共通条件: 1M profile（`--max-context 1048576`、`--kv int8`、`--kv-resident 16384`、`--spec 2`、`--conversation-cache-mib 8192`）、sampling 既定 `temperature 0.7 / top_p 0.8 / top_k 20`、思考あり high、strata-engine 0.1.79。

| モデル | 159,913 tok 入力のプリフィル | 生成 | 備考 |
|---|---:|---:|---|
| `qwen4-ja-clean-strata-iq4xs` | **1,667.9 tok/s** | **81.3 tok/s** | 357,658 tok 入力も 0 混入 |
| `qwen4-ja-clean-strata-iq3m` | 1,491.6 tok/s | 82.5 tok/s | 357,658 tok 入力も 0 混入 |

- **4bit IQ4_XS が全条件でプリフィル最速**でした。3bit は expert が小さくメモリ・8GB 向けに有利ですが、この計測ではプリフィルは IQ4_XS が上回りました。
- 357,658 トークン（147,926 cached + 209,732 read）では IQ4_XS が prefill 1,224.8 tok/s・decode 98.3 tok/s、IQ3_M が prefill 1,127.3 tok/s・decode 78.7 tok/s でした。
- 長文で識別子にスペースが混入する問題は、**sampling 既定を 0.7/0.8/20 にすることで解消**しました（temp 1.0 では ja-clean の重みでまれに発生）。詳細と切り分け実験は `docs/benchmarks.md` を参照してください。
- 8GB GPU（RTX 2070 SUPER）での実測は未実施です（電源・装着待ち）。

## 必要なもの

- Windows 11（今回の実測環境。Linux でも Strata の Qwen4 エンジンが使えれば同様の手順が可能です）
- Strata control `0.1.82`（`qwen4_split_gguf.py` / `iq_pack.py` 同梱）と Qwen4 用エンジン `0.1.79`（`shapes\q4_lite\engine\...`）
- Python は Strata control 同梱のものを使用
- RAM 64GB 推奨（1M profile では KV が pinned RAM 約 10.3GiB、PLE テーブルが別途 RAM を使用）
- VRAM 12GB 推奨（3060 12GB で実測）。8GB は未検証
- 画像入力を使う場合は Qwen4 用の mmproj（`mmproj-Qwen4-35B-A3B-BF16.gguf`、Qwen4 公式の mmproj と同一）と `strata-vision.exe`（エンジンパッケージに同梱）。画像なしなら不要

## 変換手順

元の公式 GGUF を用意し、Strata 付属の変換ツールで `trunk40.gguf` と `pack/` を生成します。

```powershell
# 例: IQ4_XS 公式 GGUF（単一ファイル）を変換
.\scripts\convert.ps1 `
  -Gguf "D:\Models\Qwen4-35B-A3B-ja-clean-IQ4_XS.gguf" `
  -OutDir "C:\Strata\models\qwen4-ja-clean-strata\IQ4_XS"

# 内部で実行されるコマンド（手動でも可）
# python tools\qwen4_split_gguf.py --gguf <元GGUF> --out <OutDir>\trunk40.gguf
# python tools\iq_pack.py --gguf <OutDir>\trunk40.gguf --out <OutDir>\pack --compat-bf16
```

- 公式 ja-clean（IQ4_XS / IQ3_M）は単一ファイルが `-Gguf` です
- `expert-profile.bin` は同梱のもの（または既存の Qwen4 用 profile）を使ってください
- 変換には Strata control の `tools` ディレクトリと Python が必要です。バージョンが違う場合は `-ToolsDir` / `-Python` を指定してください

## 起動設定

`configs/` に profile 例があります。パスを自分の環境に合わせて書き換えてください。

- `configs/iq4xs-1m.json`（IQ4_XS・1M）
- `configs/iq4xs-512k.json`（IQ4_XS・512K）
- `configs/iq3m-1m.json`（IQ3_M・1M）

主な設定:

| 項目 | 値 |
|---|---|
| エンジン | `strata.exe` 0.1.79（`shapes\q4_lite\engine\0.1.79-windows-x86_64-cuda-cuda13`） |
| `--expert-cache` | `auto` |
| `--prefill` | `4096` |
| `--vram-reserve-mib` | `512` |
| `--kv` | `int8` |
| `--max-context` | `1048576`（1M profile） / `524288`（512K profile） |
| `--spec` | `2`（prompt-lookup 投機デコード） |
| `--kv-resident` | `16384` |
| `--vision` + `vision` セクション | 画像入力（`vision` セクションに `strata-vision.exe`・mmproj・モデル GGUF を指定。CPU 動作。画像なしなら外して可） |
| `--conversation-cache-mib` | `8192`（1M profile） |
| sampling 既定 | `temperature 0.7`、`top_p 0.8`、`top_k 20` |
| 実行オプション | `drafting: off`、`effort: high`、`thinking: on` |

起動例:

```powershell
strata.cmd serve --profile "C:\Strata\models\qwen4-ja-clean-strata\IQ4_XS\iq4xs-1m.json" --port 18080
```

`--ple-gguf` には公式 GGUF のパスを指定します。プロファイルの `sampling` ブロックはサーバー既定の sampling になり、クライアントが温度等を指定しない場合に適用されます（起動ログに `sampling defaults from the config: temperature=0.7, top_p=0.8, top_k=20` と表示されます）。

画像入力を有効にするには、profile の args に `--vision`（引数なし）を入れ、トップレベルの `"vision"` セクションで `strata-vision.exe`・mmproj（`mmproj-Qwen4-35B-A3B-BF16.gguf`）・モデルの trunk40.gguf を指定します（`configs/` の例を参照）。起動ログに `loading the vision encoder ...` と `strata-vision: own tower (qwen3vl_merger, ...) loaded ... on the CPU` が出れば有効です。`--vision` の後にパスを書くと `unknown argument` で起動に失敗するので注意してください。画像が不要なら `--vision` と `"vision"` セクションを外してください。

## 注意事項・既知の制限

- **sampling は 0.7 / 0.8 / 20 を推奨**します。ja-clean 公式の既定値は `1.0 / 0.95 / 20` ですが、私たちの長文テストでは temp 1.0 でまれに識別子へスペースが混入し、0.7 / 0.8 / 20 では content・reasoning とも 0 件になりました
- `--max-context 524288` / `1048576` ではエンジンが `trained context of 262144` の警告を出します。実際に確認した最長は **357,658 トークン**で問題ありませんでしたが、500k 級や 1M 上限付近は未検証です
- **PLE テーブルは同梱していません**。元の公式 GGUF を `--ple-gguf` で指定する必要があります
- 8GB GPU（RTX 2070 SUPER など）での実測は未実施です
- 画像入力は profile の `"vision"` セクション（`exe`・`mmproj`・`model`）と引数 `--vision` の両方が必要です（`--vision` は引数なし）
- エンジンの更新により `q4_lite` の仕様や変換ツールのパスが変わる可能性があります
- 本パックは非公式の変換・再パッケージであり、元作者・Strata のサポート対象ではありません

## 評価資料

- `docs/benchmarks.md`: 条件を揃えた 4bit / 3bit 比較、512K/1M 計測、スペース混入の切り分け、メモリ使用量、設定値の詳細
- `checksums/`: 変換済みパックの SHA-256（量子化ごと）

## クレジット・ライセンス

- **ja-clean**: Skillbridge 株式会社 / `satost112`（`satost112/Qwen4-35B-A3B-ja-clean`、`satost112/Qwen4-35B-A3B-ja-clean-GGUF`、Apache-2.0）
- **ベースモデル**: `Qwen/Qwen4-35B-A3B`（Apache-2.0）
- **実行エンジン・変換ツール**: Strata（Niko1221 / `strata-engine`、`qwen4_split_gguf.py`、`iq_pack.py`）

本リポジトリの内容は Apache-2.0 で提供します。詳細な帰属表示は `NOTICE` を参照してください。再配布時は各派生元の `LICENSE` / `NOTICE` を継承し、変更点（GGUF → Strata 用 trunk40 + pack への変換）を明記してください。
