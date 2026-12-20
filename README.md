# Qwen4 ja-clean for Strata（非公式変換）

Qwen4-35B-A3B ja-clean（Skillbridge / satost112）の公式 GGUF と、その Heretic 派生（OS-Software）の GGUF を、**Strata の Qwen4 エンジン（`q4_lite` 形状 0.1.79）** で動かすための非公式な変換手順・設定・評価資料です。

- 対象モデル: `satost112/Qwen4-35B-A3B-ja-clean-GGUF` の **IQ4_XS / IQ3_M**
- Heretic 派生: `OS-Software/Qwen4-35B-A3B-ja-clean-Uncensored-Heretic-GGUF` の **UD-IQ4_XS / GSQ-RCO-IQ3_XXS**
- 画像入力: Qwen4 の vision tower は ja-clean でも無変更。profile の `"vision"` セクション（mmproj = Qwen4 の `mmproj-Qwen4-35B-A3B-BF16.gguf`）と `--vision` で画像を読めます（CPU の `strata-vision.exe` で動作）
- 実行環境の実測: Windows 11、RTX 3060 12GB（メイン計測）／ RTX 2070 SUPER 8GB（8GB 再計測）、i9-9900K、RAM 64GB、Strata control 0.1.82、エンジン 0.1.79

> 本リポジトリは **非公式** です。Skillbridge / satost112、OS-Software、Qwen、Strata の公認ではありません。
>
> **Heretic 派生について（重要）**: Heretic は OS-Software による ja-clean の uncensored 派生です。上流モデルカードと同様、**研究・実験（安全性研究、アラインメント研究、レッドチーミングなど）向け**であり、**公開サービスやエンドユーザー向けの運用には使用しないでください**。通常版より安全側の出力制限が弱く、有害・不正確・偏った内容を生成する可能性があります。通常用途では ja-clean 通常版を使用してください。Heretic 固有の品質・安全性評価は本リポジトリでは行っていません。

## English summary

Unofficial conversion recipes, Strata `q4_lite` profiles (1M/512K, KV int8, prompt-lookup drafting, sampling 0.7/0.8/20 + presence_penalty 0.7, image input), and benchmark results for running Skillbridge's **Qwen4-35B-A3B ja-clean** GGUF (IQ4_XS / IQ3_M) and the OS-Software **ja-clean Uncensored-Heretic** GGUF (UD-IQ4_XS / GSQ-RCO-IQ3_XXS) on Strata's Qwen4 engine 0.1.79. On RTX 3060 12GB we measured up to ~1,930 tok/s prefill and ~98 tok/s decode at 160k–357k-token contexts; on RTX 2070 SUPER 8GB (same 1M profiles), 8k-prompt prefill reached ~994 tok/s (ja-clean IQ3_M) and decode ~50–57 tok/s across all four models. With the profile defaults `temperature 0.7 / top_p 0.8 / top_k 20 / presence_penalty 0.7`, content outputs had no punctuation/bracket space-mixing across all 4 models (120 sampled outputs). Converted packs are published on Hugging Face (see below); see `docs/benchmarks.md` for full numbers and settings.

## 公開物・モデル一覧

| 公開 model id | 量子化 | 元 GGUF | 内容 |
|---|---|---|---|
| `qwen4-ja-clean-strata-iq4xs` | IQ4_XS（4bit） | satost112 公式 | **メイン推奨**。公式の標準推奨版、プリフィル最速 |
| `qwen4-ja-clean-strata-iq3m` | IQ3_M（3bit） | satost112 公式 | 省メモリ・3bit 版 |
| `qwen4-ja-clean-heretic-strata-iq4xs` | UD-IQ4_XS（4bit） | OS-Software Heretic | Heretic 派生（uncensored）・比較用 |
| `qwen4-ja-clean-heretic-strata-iq3xxs` | GSQ-RCO-IQ3_XXS（3bit） | OS-Software Heretic | Heretic 派生・高速 3bit 版 |

変換済みパック（`trunk40.gguf` ＋ `pack/`）は Hugging Face の系列別リポジトリで公開しています。

- `yss-tazawa/qwen4-ja-clean-strata` … `IQ4_XS/`、`IQ3_M/`
- `yss-tazawa/qwen4-ja-clean-heretic-strata` … `IQ4_XS/`、`IQ3_XXS/`

各モデルリポジトリには `README.md`（モデルカード）、`LICENSE`、`NOTICE.txt`、`SHA256SUMS.txt`、`config-example-1m.json`、`ple.gguf` を置いています。GitHub 側の `checksums/` にも同じ SHA-256 を置いています（ファイル名は公開用名に読み替えています）。

**PLE テーブル（`ple.gguf`）も各モデルフォルダに同梱しています。** 上流の公式 GGUF から抽出した PLE テーブル（テンソルバイトは上流と同一）で、各フォルダの `config-example-1m.json` の `--ple-gguf` は同梱の `ple.gguf` を参照します。

## ベンチマーク概要（RTX 3060 12GB / RAM 64GB）

共通条件: 1M profile（`--max-context 1048576`、`--kv int8`、`--kv-resident 16384`、`--spec 2`、`--conversation-cache-mib 8192`）、sampling 既定 `temperature 0.7 / top_p 0.8 / top_k 20 / presence_penalty 0.7`、思考あり high、strata-engine 0.1.79。

| モデル | 159,913 tok 入力のプリフィル | 生成 | 備考 |
|---|---:|---:|---|
| `qwen4-ja-clean-strata-iq4xs` | **1,667.9 tok/s** | **81.3 tok/s** | 357,658 tok 入力も 0 混入 |
| `qwen4-ja-clean-strata-iq3m` | 1,491.6 tok/s | 82.5 tok/s | 357,658 tok 入力も 0 混入 |
| `qwen4-ja-clean-heretic-strata-iq4xs` | 1,635.1 tok/s | 78.1 tok/s | 160k で strict 2（全角括弧直後） |
| `qwen4-ja-clean-heretic-strata-iq3xxs` | 1,659.5 tok/s | 94.3 tok/s | 160k で strict 3（reasoning） |

- **ja-clean では 4bit IQ4_XS が全条件でプリフィル最速**でした。3bit は expert が小さくメモリ・8GB 向けに有利ですが、この計測ではプリフィルは IQ4_XS が上回りました。
- **Heretic では 3bit GSQ-RCO-IQ3_XXS が速い**です（プリフィルはほぼ同等、生成は 20.7% 速い）。
- 357,658 トークン（147,926 cached + 209,732 read）では IQ4_XS が prefill 1,224.8 tok/s・decode 98.3 tok/s、IQ3_M が prefill 1,127.3 tok/s・decode 78.7 tok/s でした。
- 長文で識別子にスペースが混入する問題は、**sampling を 0.7/0.8/20 にすることで解消**しました（temp 1.0 では ja-clean の重みでまれに発生）。全角括弧・句読点まわりの半角スペースも **presence_penalty 0.7** で content は 120 出力中 0 件、表記ゆれも 0 件でした。詳細と切り分け実験は `docs/benchmarks.md` を参照してください。
- 画像入力テスト（ja-clean IQ4_XS）: 図形と数字「42」の画像を正しく説明し、strict 0 でした。Heretic 2 モデルでも画像入力は動作しました。
- 英語・中国語片の混入は ja-clean / Heretic 本体の範疇で、本設定（sampling）では扱いません。

### RTX 2070 SUPER 8GB での再計測（2026-12-20）

同じ 1M profile・sampling（0.7 / 0.8 / 20 + presence_penalty 0.7）・エンジン 0.1.79 で、2070 SUPER 8GB（VRAM 使用約 6,690〜6,696 MiB）の実測です。出力 512 トークン、各 3 回計測した中央値です。

| モデル | short decode | 8k prefill | 8k decode |
|---|---:|---:|---:|
| `qwen4-ja-clean-strata-iq4xs` | 60.8 tok/s | 735.3 tok/s | 59.2 tok/s |
| `qwen4-ja-clean-strata-iq3m` | 55.4 tok/s | **996.8 tok/s** | 55.7 tok/s |
| `qwen4-ja-clean-heretic-strata-iq3xxs` | 58.9 tok/s | 773.1 tok/s | **61.4 tok/s** |
| `qwen4-ja-clean-heretic-strata-iq4xs` | 56.0 tok/s | 390.9 tok/s | 54.6 tok/s |

- 3060 12GB の 8k prefill（1,916.9〜1,931.7 tok/s）と比べると、8GB では約 38〜52% に低下します（expert が VRAM に収まらず RAM/PCIe 経由になるため）。decode は全モデル 54.6〜61.4 tok/s です。
- **8GB では 3bit のプリフィルが有利**: ja-clean は IQ3_M が IQ4_XS より 35% 速く（996.8 vs 735.3 tok/s）、Heretic は IQ3_XXS が UD-IQ4_XS の約 2 倍（773.1 vs 390.9 tok/s）でした。decode の差は小さく、モデル間で 54.6〜61.4 tok/s です。
- short の prefill は 41 トークンのみでウォームアップの影響が大きく、参考値扱いです。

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
- Heretic の2シャード版は `-00001-of-00002.gguf` を `-Gguf` に渡します。`-00002-of-00002.gguf` は PLE テーブルです（配布パックでは `ple.gguf` として同梱しています）
- `expert-profile.bin` は同梱のもの（または既存の Qwen4 用 profile）を使ってください
- 変換には Strata control の `tools` ディレクトリと Python が必要です。バージョンが違う場合は `-ToolsDir` / `-Python` を指定してください

## 起動設定

`configs/` に profile 例があります。パスを自分の環境に合わせて書き換えてください。

- `configs/iq4xs-1m.json`（IQ4_XS・1M）
- `configs/iq4xs-512k.json`（IQ4_XS・512K）
- `configs/iq3m-1m.json`（IQ3_M・1M）
- `configs/heretic-iq4xs-1m.json`（Heretic UD-IQ4_XS・1M）
- `configs/heretic-iq3xxs-1m.json`（Heretic GSQ-RCO-IQ3_XXS・1M）

主な設定:

| 項目 | 値 |
|---|---|
| エンジン | `strata.exe` 0.1.79（`shapes\q4_lite\engine\0.1.79-windows-x86_64-cuda-cuda13`） |
| `--expert-cache` | `auto` |
| `--prefill` | `4096` |
| `--vram-reserve-mib` | `512` |
| `--kv` | `int8` |
| `--max-context` | `1048576`（1M profile） / `524288`（512K profile） |
| `--spec` | `2`（prompt-lookup 投機デコード。速度のため ON 推奨） |
| `--kv-resident` | `16384` |
| `--vision` + `vision` セクション | 画像入力（`vision` セクションに `strata-vision.exe`・mmproj・モデル GGUF を指定。CPU 動作。画像なしなら外して可） |
| `--conversation-cache-mib` | `8192`（1M profile） |
| sampling 既定 | `temperature 0.7`、`top_p 0.8`、`top_k 20`、`presence_penalty 0.7` |
| 実行オプション | `drafting: off`、`effort: high`、`thinking: on` |

起動例:

```powershell
strata.cmd serve --profile "C:\Strata\models\qwen4-ja-clean-strata\IQ4_XS\iq4xs-1m.json" --port 18080
```

`--ple-gguf` には同梱の `ple.gguf` のパスを指定します（`configs/` の例はダウンロード先のフォルダ構成に合わせてあります）。プロファイルの `sampling` ブロックはサーバー既定の sampling になり、クライアントが温度等を指定しない場合に適用されます（起動ログに `sampling defaults from the config: temperature=0.7, top_p=0.8, top_k=20, presence_penalty=0.7` と表示されます）。

画像入力を有効にするには、profile の args に `--vision`（引数なし）を入れ、トップレベルの `"vision"` セクションで `strata-vision.exe`・mmproj（`mmproj-Qwen4-35B-A3B-BF16.gguf`）・モデルの trunk40.gguf を指定します（`configs/` の例を参照）。起動ログに `loading the vision encoder ...` と `strata-vision: own tower (qwen3vl_merger, ...) loaded ... on the CPU` が出れば有効です。`--vision` の後にパスを書くと `unknown argument` で起動に失敗するので注意してください。画像が不要なら `--vision` と `"vision"` セクションを外してください。

## 注意事項・既知の制限

- **sampling は `temperature 0.7 / top_p 0.8 / top_k 20 / presence_penalty 0.7` を推奨**します。ja-clean 公式の既定値は `1.0 / 0.95 / 20` ですが、temp 1.0 では長文でまれに識別子へスペースが混入し、0.7 / 0.8 / 20 で解消しました。全角括弧・句読点まわりの半角スペースは 0.7 / 0.8 / 20 だけでは残ることがあり、**presence_penalty 0.7** を加えると content は 4 モデル合計 120 出力で 0 件になりました（表記ゆれ 0）
- presence_penalty 0.7 は反復抑制のための一般的な範囲（0.1〜0.6 のやや強め）です。コード生成（JS / Python / bash）9/9 で構文 OK、英文・JSON・表・手順書も正常でしたが、長いコーディング作業では副作用が出ないか確認してください
- 英語・中国語片の混入（例: reasoning に英語の単語や中国語の字が紛れる）は ja-clean / Heretic 本体の範疇で、この設定では防げません
- 投機デコード（`--spec 2`）は ON 推奨です（生成速度が約 20〜24% 向上。品質は変えません）
- `--max-context 524288` / `1048576` ではエンジンが `trained context of 262144` の警告を出します。実際に確認した最長は **357,658 トークン**で問題ありませんでしたが、500k 級や 1M 上限付近は未検証です
- PLE テーブル（`ple.gguf`）は各モデルフォルダに同梱しています（上流 GGUF の PLE テーブルと同一のテンソルバイト）
- 8GB GPU（RTX 2070 SUPER）では expert が RAM/PCIe に落ちるため、3060 12GB より prefill が約 2 倍遅くなります（詳細は上の 8GB 再計測と `docs/benchmarks.md`）
- 画像入力は profile の `"vision"` セクション（`exe`・`mmproj`・`model`）と引数 `--vision` の両方が必要です（`--vision` は引数なし）
- Heretic は OS-Software による第三者派生（uncensored）で、**研究・実験向け**です。公開サービスやエンドユーザー向けの運用には使用しないでください。Heretic 固有の品質・安全性評価は行っていません。通常用途では ja-clean 通常版を使用してください
- エンジンの更新により `q4_lite` の仕様や変換ツールのパスが変わる可能性があります
- 本パックは非公式の変換・再パッケージであり、元作者・Strata のサポート対象ではありません

## 評価資料

- `docs/benchmarks.md`: 条件を揃えた 4bit / 3bit 比較、512K/1M 計測、スペース混入の切り分け、presence_penalty の検証、画像入力、メモリ使用量、設定値の詳細
- `checksums/`: 変換済みパックの SHA-256（量子化ごと）
- `scripts/check-output-spaces`: 出力のスペース混入・表記ゆれを検査するスクリプト（Python 3、標準ライブラリのみ）

## クレジット・ライセンス

- **ja-clean**: Skillbridge 株式会社 / `satost112`（`satost112/Qwen4-35B-A3B-ja-clean`、`satost112/Qwen4-35B-A3B-ja-clean-GGUF`、Apache-2.0）
- **Heretic 派生**: `OS-Software/Qwen4-35B-A3B-ja-clean-Uncensored-Heretic` / `...-GGUF`（Apache-2.0。18〜39 層の 44 個の 2D 投影テンソルを編集、出力層・routed experts・MTP は upstream のまま）
- **ベースモデル**: `Qwen/Qwen4-35B-A3B`（Apache-2.0）
- **実行エンジン・変換ツール**: Strata（Niko1221 / `strata-engine`、`qwen4_split_gguf.py`、`iq_pack.py`）

本リポジトリの内容は Apache-2.0 で提供します。詳細な帰属表示は `NOTICE` を参照してください。再配布時は各派生元の `LICENSE` / `NOTICE` を継承し、変更点（GGUF → Strata 用 trunk40 + pack への変換）を明記してください。
