# Qwen4-35B-A3B ja-clean Strata 変換パック ベンチマーク・設定記録（2026-12-20 更新）

Qwen4-35B-A3B ja-clean の公式 GGUF を Strata の Qwen4 エンジン（`q4_lite` 形状 0.1.79）用に変換したパックの実測値と設定です。非公式の変換パックであり、Skillbridge / satost112、Qwen、Strata の公認ではありません。ライセンスとクレジットは末尾に記載します。

## 1. 使用したモデル

- 公式配布元: `satost112/Qwen4-35B-A3B-ja-clean-GGUF`（Hugging Face、2026-12-11 公開、Apache-2.0）
- 計測した公式 GGUF:
  - `Qwen4-35B-A3B-ja-clean-IQ4_XS.gguf`（4bit・公式の標準推奨版）
    - サイズ: 31,511,409,280 バイト
    - SHA-256: `0966f8b85922735ddfa54c5078c42e20aa2b97b49dd00bc5de868f4bf1f5dd27`
  - `Qwen4-35B-A3B-ja-clean-IQ3_M.gguf`（3bit・公式の重要度較正版）
    - サイズ: 28,195,787,392 バイト
    - SHA-256: `244c9da5973cd44e12c038ba92df3b4ff19fc9192dd7d390edd6dc84b1ac9b44`
- 未使用（参考）:
  - `Q4_K_M.gguf`: 34,010,976,896 バイト、SHA-256 `57080665d4a7119ea16cdb359024cc85c3aac7be8f86c05a2572d57c9fc386e5`
  - `imatrix.gguf`: 399,252,480 バイト（日本語 imatrix 較正データ）
  - 2026-12-09 に手元で作られていた非公式 Q4_K_M（36,078,192,256 バイト、`general.name=Hf_Model`）と旧 ja-clean 変換パックは 2026-12-19 深夜に削除済み。

## 2. 変換手順と生成物

使用ツール: Strata control `0.1.82` の `tools/qwen4_split_gguf.py` と `tools/iq_pack.py`（Python は control 同梱）。0.1.78 と 0.1.82 の両ツールは同一内容であることを確認済み。

```powershell
# 1) trunk40.gguf（MTP ブロックを除き、merged tensor を分割）
python tools\qwen4_split_gguf.py `
  --gguf <公式GGUF> `
  --out  <trunk40.gguf>

# 2) Strata 用 pack（dense.bin / index.txt / native_experts.txt / tokenizer）
python tools\iq_pack.py `
  --gguf <trunk40.gguf> `
  --out  <pack ディレクトリ> `
  --compat-bf16
```

### IQ4_XS

| ファイル | サイズ | 内容 |
|---|---:|---|
| `ja-clean-iq4xs-trunk40.gguf` | 19,518,127,776 バイト | 1021 tensors、trunk 40 層（+1 MTP は除外）、320 splits |
| `pack\dense.bin` | 776,098,304 バイト | dense テンソル（arena 0.72 GiB） |
| `pack\index.txt` | 77,071 バイト | 901 tensors（うち 253 は native 配信） |
| `pack\native_experts.txt` | 2,711 バイト | 40 層 × 256 experts、全層型コード 23（IQ4_XS）、合計 17,112,760,320 バイト |
| `pack\conversions.json` | 136,365 バイト | 383 tensors を変換（142 exact、241 rounded、max abs err 0.00781） |
| `pack\compat-bf16.json` | 33,969 バイト | 302 tensors（0.65 GiB）を BF16 化 |
| `pack\tokenizer\` | — | vocab 248,320、merges 247,587、pre qwen4 |

- 元 GGUF のヘッダ: 912 tensors（Q8_0 291 / F32 335 / IQ4_XS 188 / Q5_K 41 / F16 33 / BF16 22 / IQ4_NL 1 / Q6_K 1）、41 ブロック（MTP 1 を含む）、PLE は `per_layer_token_embd.weight` = IQ4_NL。
- PLE テーブルは trunk40 に含めず、公式 IQ4_XS の元 GGUF を `--ple-gguf` で参照する。
- expert-profile は各フォルダの `expert-profile.bin`（Qwen4 用 10240 ranked pairs）を使用。

### IQ3_M

| ファイル | サイズ | 内容 |
|---|---:|---|
| `ja-clean-iq3m-trunk40.gguf` | 16,285,974,176 バイト | 1021 tensors、trunk 40 層（+1 MTP は除外）、320 splits |
| `pack\dense.bin` | 809,652,736 バイト | dense テンソル（arena 0.75 GiB） |
| `pack\index.txt` | 77,165 バイト | 901 tensors（うち 252 は native 配信） |
| `pack\native_experts.txt` | 2,693 バイト | 40 層 × 256 experts、全層 gu_type 21（IQ3_S）/ d_type 12（Q4_K）、合計 14,019,461,120 バイト |
| `pack\conversions.json` | 136,341 バイト | 384 tensors を変換（142 exact、242 rounded、max abs err 0.00781） |
| `pack\compat-bf16.json` | 34,076 バイト | 304 tensors（0.68 GiB）を BF16 化 |
| `pack\tokenizer\` | — | vocab 248,320、merges 247,587、pre qwen4 |

- 元 GGUF のヘッダ: 912 tensors（Q8_0 291 / F32 335 / IQ3_S 172 / Q4_K 57 / F16 33 / BF16 22 / IQ4_NL 1 / Q6_K 1）、41 ブロック（MTP 1 を含む）、PLE は IQ4_NL。expert は gate/up が IQ3_S、down が Q4_K の混合。
- PLE テーブルは公式 IQ3_M の元 GGUF を `--ple-gguf` で参照する。

## 3. 実行環境

| 項目 | 値 |
|---|---|
| OS | Windows 11 |
| GPU | NVIDIA GeForce RTX 3060 12GB（compute capability 8.6） |
| CPU | Intel Core i9-9900K |
| RAM | 64GB |
| ドライバー / CUDA | 621.40 / CUDA 13.5 |
| Strata control | 0.1.82 |
| エンジン | `components\shapes\q4_lite\engine\0.1.79-windows-x86_64-cuda-cuda13\strata.exe` |
| API | `http://127.0.0.1:18080/v1`（OpenAI 互換） |

## 4. 起動 profile とサンプリング設定

計測に使った profile は 2 種類あり、IQ4_XS と IQ3_M の正式比較は **同じ 1M profile** で行った。

### 1M profile（条件を揃えた比較に使用）

`configs/iq4xs-1m.json` / `configs/iq3m-1m.json`（モデル固有のパスと `model_name` 以外は同一）

```json
{
  "args": [
    "--pack", "<model-dir>\\pack",
    "--native", "<model-dir>\\<trunk40.gguf>",
    "--native-dense-gguf", "<model-dir>\\<trunk40.gguf>",
    "--ple-gguf", "<公式GGUFへのパス>",
    "--expert-profile", "<model-dir>\\expert-profile.bin",
    "--expert-cache", "auto",
    "--prefill", "4096",
    "--vram-reserve-mib", "512",
    "--kv", "int8",
    "--max-context", "1048576",
    "--spec", "2",
    "--kv-resident", "16384",
    "--vision",
    "--conversation-cache-mib", "8192"
  ],
  "sampling": { "temperature": 0.7, "top_p": 0.8, "top_k": 20 },
  "arch": "qwen4exp",
  "drafting": "off",
  "effort": "high",
  "thinking": "on",
  "gpu": 0,
  "port": 18080,
  "vision": {
    "exe": "C:\\Strata\\engine\\q4_lite\\0.1.79-windows-x86_64-cuda-cuda13\\strata-vision.exe",
    "mmproj": "D:\\Models\\mmproj-Qwen4-35B-A3B-BF16.gguf",
    "model": "C:\\Strata\\models\\qwen4-ja-clean-strata\\IQ4_XS\\Qwen4-35B-A3B-ja-clean-Strata-IQ4_XS-trunk40.gguf",
    "gpu": false
  }
}
```

- `sampling` は profile（run config）の既定値。起動ログで `sampling defaults from the config: temperature=0.7, top_p=0.8, top_k=20` を確認済み。ベンチのリクエスト JSON には temperature 等を含めず、この既定値を使った。
- `effort: high`、`thinking: on`（思考あり high）。
- `--spec 2` により prompt-lookup の投機デコード（suffix draft）が有効。MTP は使用しない。
- `--kv int8`、`--kv-resident 16384`（各 QSA 層 16384 cells を VRAM、残りを pinned RAM）。
- `--vision`（引数なし）と profile の `"vision"` セクションで画像入力を有効化（`vision` セクションに `strata-vision.exe`・mmproj `mmproj-Qwen4-35B-A3B-BF16.gguf`・モデル GGUF を指定。CPU の `strata-vision` で動き、VRAM は使わない）。不要なら両方外してよい。`--vision` の後にパスを書くと `unknown argument` で起動に失敗し、`--vision` だけでは vision encoder が読み込まれず画像リクエストが拒否される。
- 1M 用は `--conversation-cache-mib 8192` を明示（512K 用は未指定で自動 12,032 MiB）。

### 512K profile（追加計測に使用）

`configs/iq4xs-512k.json` は上記から `--max-context 524288`、`--conversation-cache-mib` を外したもの。IQ4_XS の初期計測と 12K 生成テストはこちらで実施した。

## 5. ベンチマーク結果（RTX 3060 12GB / RAM 64GB）

### 5.1 条件を揃えた比較（1M profile、IQ4_XS vs IQ3_M）

同じプロンプトファイル（model 名のみ差し替え）、同じ順序、同じ profile 設定で連続実行した。すべて sampling 既定 `temperature 0.7 / top_p 0.8 / top_k 20`、投機デコードあり。

| シナリオ | IQ4_XS（4bit） | IQ3_M（3bit） |
|---|---|---|
| プローブ（36 tok） | 「2です。」正常、生成 59.9 tok/s | 「2です。」正常、生成 57.6 tok/s |
| 短いプロンプト（41 tok / 512 出力） | prefill 172.3 tok/s（0.24 秒）、生成 **75.1 tok/s**、drafts 14/50 | prefill 157.6 tok/s（0.26 秒）、生成 **79.8 tok/s**、drafts 12/33 |
| 11,743 tok / 512 出力 | prefill **1,931.7 tok/s**（6.08 秒）、生成 **78.3 tok/s**（6.54 秒）、drafts 59/91 | prefill **1,916.9 tok/s**（6.13 秒）、生成 **84.9 tok/s**（6.03 秒）、drafts 68/82 |
| 159,913 tok / 4,000 出力 | prefill **1,667.9 tok/s**（95.88 秒）、生成 **81.3 tok/s**（48.98 秒）、drafts 1,271/2,417、混入 0 / 0 | prefill **1,491.6 tok/s**（107.21 秒）、生成 **82.5 tok/s**（48.27 秒）、drafts 1,200/2,374、混入 0 / 0 |
| 357,658 tok / 4,000 出力（147,926 cached + 209,732 read） | 新規分 prefill **1,224.8 tok/s**（171.23 秒）、生成 **98.3 tok/s**（40.51 秒）、drafts 2,550/3,489、混入 0 / 0 | 新規分 prefill **1,127.3 tok/s**（186.05 秒）、生成 **78.7 tok/s**（50.63 秒）、drafts 1,513/3,106、混入 0 / 0 |

ポイント:
- **プリフィルは IQ4_XS が全条件で速い**: 短い 9.3% 増、8k 0.8% 増、160k **11.8% 増**、357k 新規分 8.7% 増。3bit の方が軽いのにプリフィルは遅い（IQ3_S の量子化解除・カーネル効率、expert 形式の違いが原因と見られる）。
- **生成（decode）は条件で混在**: 短い・8k では IQ3_M がやや速いが、160k はほぼ同等、357k は IQ4_XS が速い。draft 受入率の差（IQ4_XS 2,550/3,489 = 73%、IQ3_M 1,513/3,106 = 49%）が大きく影響しており、decode の優劣は出力内容に依存する。
- **357k は両方とも 147,926 トークンがキャッシュ再利用**（160k テストとの共通先頭部）。新規 209,732 トークンの速度で比較した。コールド 357k の参考値は 5.2 の IQ4_XS 512K profile（1,403.1 tok/s）。
- 出力のスペース混入は **両モデル・全シナリオで content 0 / reasoning 0**。

### 5.2 IQ4_XS の追加計測（512K / 256K profile）

| シナリオ | 入力 | 出力 | プリフィル | 生成 | 備考 |
|---|---:|---:|---:|---:|---|
| 512K profile、11,743 tok | 11,743 | 512 | 1,953.7 tok/s（6.01 秒） | 76.5 tok/s（6.70 秒） | drafts 55/90 |
| 512K profile、159,913 tok（temp 0.7 明示、コールド） | 159,913 | 4,000 | 1,694.7 tok/s（94.36 秒） | 85.1 tok/s（46.81 秒） | drafts 1,376/2,688、混入 0 / 0 |
| 512K profile、159,913 tok（temp 0.7 明示、キャッシュあり 2 回） | 159,913 | 4,000 | —（prompt 4 のみ新規） | 84.1 / 83.5 tok/s | 混入 0 / 0 |
| 512K profile、159,913 tok（サンプリング未指定） | 159,913（20,325 cached） | 4,000 | 1,632.6 tok/s（新規 139,588 を 85.50 秒） | 82.7 tok/s（48.15 秒） | drafts 1,567/3,564、混入 0 / 0 |
| 512K profile、159,913 tok・長時間生成 | 159,913（cached 159,909） | 10,850（自然終了） | — | 94.3 tok/s（114.88 秒） | reasoning 9,017、`finish_reason=stop`、混入 0 / 0 |
| 512K profile、357,658 tok（コールド） | 357,658 | 4,000 | 1,403.1 tok/s（254.91 秒） | 84.7 tok/s（47.02 秒） | drafts 1,913/3,406、混入 0 / 0 |

- 投機デコードなし（`--suffix-draft 0`、256K profile）では生成 68.4〜69.2 tok/s（temp 0.7、159,913 tok 入力）。投機ありは 83.5〜85.1 tok/s（同条件）で約 20〜24% 高速。
- 短いプロンプト単体のプリフィル速度は 41 トークンではウォームアップ等の影響が大きく参考値扱い。
- 512K profile の 357k はサーバーログ上、前半 3,000 トークン（32.33 秒、92.8 tok/s）と後半 982 トークン（14.69 秒、66.8 tok/s、360,657 トークン再利用）の 2 区間に分かれて記録された。合計 4,000 トークン。

## 6. 安定性（長文でのスペース混入）検証

評価プロンプトは、実運用の日本語技術ログ（約 47 万文字、159,913 トークン）からスペース混入を含むパートを除外したもの。357k 用はさらに日本語の資料・ソース約 60 万文字を追加した約 107 万文字（357,658 トークン）。検出は content と reasoning それぞれで `[A-Za-z0-9](?: [A-Za-z0-9]){2,}`（単一英数字のスペース区切り連続）をカウントした。

| 条件 | content 混入 | reasoning 混入 | 備考 |
|---|---:|---:|---|
| 256K、temp 1.0 + 投機あり（1 回） | 7 件 | 3 件 | 例: `execute/ t ool/d ev/ MQ H OST S imu l ato r`、`AEC MQ SIMUL A T OR`、`SC RU L 001` |
| 256K、temp 1.0 + 投機なし（3 回） | 0 / 0 / 0 | 1 / 0 / 0 | 3 回中 1 回に 1 件（`r AE IPro file AUTH.profile`） |
| 256K、temp 1.0 + 投機なし + speed switches OFF（3 回） | 0 / 0 / 0 | 0 / 0 / 1 | 3 回中 1 回に 1 件（`A E C`） |
| **256K、temp 0.7 + 投機なし（3 回）** | **0 / 0 / 0** | **0 / 0 / 0** | 生成 68.4〜69.2 tok/s |
| **256K、temp 0.7 + 投機あり（3 回）** | **0 / 0 / 0** | **0 / 0 / 0** | 生成 83.5〜85.1 tok/s |
| **256K、temp 0.7 + 投機あり 12K 生成（1 回）** | **0** | **0** | 10,850 トークン生成、94.3 tok/s |
| **512K、IQ4_XS、temp 0.7（357,658 tok）** | **0** | **0** | 生成 84.7 tok/s |
| **512K、IQ4_XS、temp 0.7 既定 sampling（159,913 tok）** | **0** | **0** | 生成 82.7 tok/s |
| **1M、IQ4_XS、temp 0.7 既定 sampling（159,913 / 357,658 tok）** | **0 / 0** | **0 / 0** | 5.1 の計測 |
| **1M、IQ3_M、temp 0.7 既定 sampling（159,913 / 357,658 tok）** | **0 / 0** | **0 / 0** | 5.1 の計測 |

strict 空格チェック（句読点・括弧直後、日本語文字間、行頭行末の半角スペースも検出。コードフェンス除外）での 159,913 トークン結果:

| モデル | content | reasoning | 例 |
|---|---:|---:|---|
| ja-clean IQ4_XS | 0 | 0 | — |
| ja-clean IQ3_M | 0 | 0 | — |

原因切り分けの対照実験:
- 公式 Qwen4 ベース（非 ja-clean）`unsloth/Qwen4-35B-A3B-GGUF` の `UD-IQ4_XS` を同じ変換手順・同じエンジン 0.1.79・256K profile で実行。temp 1.0 で投機あり 3 回・投機なし 3 回とも content / reasoning 0 混入（生成 75.0〜82.8 tok/s、65.9〜66.6 tok/s）。
- したがって、スペース混入は変換パックやエンジンの投機経路そのものではなく、ja-clean の重み（最後の 6 層＋出力パッチ）× 高温サンプリング（temp 1.0）に起因する可能性が高い。
- ja-clean 公式既定値は `temperature 1.0 / top_p 0.95 / top_k 20`（`generation_config.json` と GGUF metadata）。一方、公式 README には思考なし向けに `temperature 0.7 / top_p 0.8 / top_k 20`（presence_penalty 1.5 または 0）が推奨値として記載されている。今回の profile はこの 0.7 / 0.8 / 20 を思考あり high でも使用している。
- engine の sm_86 speed switches（19 個、ADAPT_FETCH を含む）を `STRATA_SM86_PERF=0` / `STRATA_ADAPT_FETCH=0` で切っても、temp 1.0 の reasoning 混入傾向は変わらなかった。

## 7. メモリ・リソース

| 項目 | IQ4_XS 512K | IQ4_XS 1M | IQ3_M 1M |
|---|---:|---:|---:|
| KV pinned RAM | 5.16 GiB | **10.31 GiB** | **10.31 GiB** |
| expert cache | 4,293 slots（6.68 GiB） | 3,808 slots（5.93 GiB） | 4,738 slots（6.04 GiB） |
| engine ログ上の VRAM 空き（ロード直後） | 609 MiB | 601 MiB | 603 MiB |
| nvidia-smi VRAM 使用 / 空き（計測時） | 10,814 / 1,302 MiB | 10,822 / 1,294 MiB | 10,830 / 1,286 MiB |
| エンジン WorkingSet | 25.59 GiB → 34.19 GiB（2 リクエスト後） | 27.5 GiB（ベンチ後） | 24.69 GiB（160k 後） |
| PLE テーブル RAM ロック | — | 243.9 秒 | 101.8 秒（OS キャッシュの影響あり） |
| decode expert cache hit（160k 時） | — | 91.9% | 94.6% |
| decode expert cache hit（357k 時） | — | 93.4% | 95.9% |
| KV streaming VRAM hit（357k 時） | — | 87.8% | 88.1% |

- expert cache のスロット数は IQ3_M の方が多く、ヒット率も高い（expert が 3bit で小さいため）。それでもプリフィル速度は IQ4_XS が上回った。
- 1M profile は `--conversation-cache-mib 8192` で計測。512K profile は自動設定 12,032 MiB。

## 8. 既知の制限・未検証項目

- **RTX 2070 SUPER 8GB**: 未装着のため 8GB 実測値なし。装着後に ja-clean IQ4_XS / IQ3_M を同条件で再計測予定。
- **512K/1M の上限付近**: 実際に確認した最長は 357,658 トークン。500k 級や 1M 上限付近は未検証。
- **エンジン警告**: `--max-context 524288` / `1048576` で `trained context of 262144` の警告が出る。実際の 357k 入力は問題なく、混入もゼロだった。`qwen4_fit.py` には「Qwen4 はネイティブ 1M、YaRN 不要」と記載がある。
- **変換済みパックの SHA-256**: `checksums/` に量子化ごとの `SHA256SUMS.txt` を置いている。
- **PLE テーブル**: 変換済みパックには含めない。利用時に元の公式 GGUF を `--ple-gguf` で指定する。
- **非公式**: 本パックは元作者・Strata の公認ではない。

## 9. クレジット・ライセンス

- ja-clean モデル: Skillbridge 株式会社 / `satost112`（`satost112/Qwen4-35B-A3B-ja-clean`、`satost112/Qwen4-35B-A3B-ja-clean-GGUF`、Apache-2.0）
- ベースモデル: `Qwen/Qwen4-35B-A3B`（Apache-2.0）
- 実行エンジン・変換ツール: Strata（Niko1221 / `strata-engine`、`qwen4_split_gguf.py`、`iq_pack.py`）
- 本パックは上記の非公式な変換・再パッケージであり、元作者・Strata の公認ではない。再配布時は各派生元の `LICENSE` / `NOTICE` を継承し、変更点（GGUF → Strata 用 trunk40 + pack への変換）を明記する。
