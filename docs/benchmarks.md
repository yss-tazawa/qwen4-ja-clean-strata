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
- Heretic 派生（第三者の OS-Software 公開、Apache-2.0、`OS-Software/Qwen4-35B-A3B-ja-clean-Uncensored-Heretic-GGUF`）
  - `UD-IQ4_XS`: 00001-of-00002 20,516,282,464 バイト ＋ 00002-of-00002（PLE）11,520,258,240 バイト
  - `GSQ-RCO-IQ3_XXS`: 00001-of-00002 15,537,914,144 バイト ＋ 00002-of-00002（PLE）11,520,258,240 バイト
  - いずれも ja-clean をベースに 18〜39 層の 44 個の 2D 投影テンソルを Heretic で編集したもの（出力層・routed experts・MTP は upstream のまま）。`LICENSE` / `NOTICE.txt` が同梱されている。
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

### Heretic 2種

| 項目 | UD-IQ4_XS | GSQ-RCO-IQ3_XXS |
|---|---:|---:|
| `trunk40.gguf` | 19,922,402,432 バイト（1021 tensors） | 15,051,128,128 バイト（1021 tensors） |
| `pack\dense.bin` | 809,652,736 バイト（arena 0.75 GiB） | 1,868,714,496 バイト（arena 1.74 GiB） |
| `pack\index.txt` | 901 tensors（252 native） | 901 tensors（231 native） |
| `pack\native_experts.txt` | 40 層×256、gu_type 23（IQ4_XS）/ d_type 12（Q4_K）、合計 17,448,304,640 バイト | 40 層×256、層により混合（例: layer 0 は gu_type 16 / d_type 21）、合計 12,108,955,648 バイト |
| `pack\conversions.json` | 382 tensors（80 exact / 302 rounded、max err 0.0156） | 321 tensors（80 exact / 241 rounded、max err 0.0156） |
| `pack\compat-bf16.json` | 302 tensors（0.65 GiB） | 241 tensors（0.63 GiB） |
| `pack\tokenizer\` | vocab 248,320、merges 247,587、pre qwen4 | 同左 |
| PLE（`--ple-gguf`） | `Qwen4-35B-A3B-ja-clean-Uncensored-Heretic-UD-IQ4_XS-00002-of-00002.gguf`（OS-Software GGUF） | `Qwen4-35B-A3B-ja-clean-Uncensored-Heretic-GSQ-RCO-IQ3_XXS-00002-of-00002.gguf`（OS-Software GGUF） |

- 変換は IQ4_XS / IQ3_M と同じ手順・同じツール（control 0.1.82 の `qwen4_split_gguf.py` / `iq_pack.py --compat-bf16`）。
- 旧 UD-Q4_K_XL の変換パックとソースは 2026-12-19 深夜に削除済み。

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
| 追加計測 GPU | NVIDIA GeForce RTX 2070 SUPER 8GB（2026-12-20、5.7 の 8GB 再計測） |

## 4. 起動 profile とサンプリング設定

計測に使った profile は 2 種類あり、IQ4_XS と IQ3_M の正式比較は **同じ 1M profile** で行った。

### 1M profile（条件を揃えた比較に使用）

`configs/iq4xs-1m.json` / `configs/iq3m-1m.json` / `configs/heretic-iq4xs-1m.json` / `configs/heretic-iq3xxs-1m.json`（モデル固有のパスと `model_name` 以外は同一）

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
  "sampling": { "temperature": 0.7, "top_p": 0.8, "top_k": 20, "presence_penalty": 0.7 },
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

- `sampling` は profile（run config）の既定値。起動ログで `sampling defaults from the config: temperature=0.7, top_p=0.8, top_k=20, presence_penalty=0.7` を確認済み。過去の長時間ベンチ（5.1〜5.3）は presence_penalty 導入前の計測で、presence_penalty の検証は 5.6 で行った。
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

### 5.3 Heretic 2種（1M profile、160k クリーン長文、presence_penalty 0）

IQ4_XS / IQ3_M と同じ 1M profile 設定（presence_penalty 導入前）で、プローブと 159,913 トークンのクリーン長文を実行した。

| 項目 | Heretic UD-IQ4_XS（4bit） | Heretic GSQ-RCO-IQ3_XXS（3bit） |
|---|---:|---:|
| プローブ（36 tok） | 「こんにちは。1+1は**2**です。」正常、生成 59.5 tok/s | 「2です」正常 |
| 159,913 tok / 4,000 出力のプリフィル | **1,635.1 tok/s**（97.80 秒、engine ログ 97.65 秒・1,637.7 tok/s） | **1,659.5 tok/s**（96.36 秒） |
| 159,913 tok / 4,000 出力の生成 | **78.1 tok/s**（50.99 秒） | **94.3 tok/s**（42.23 秒） |
| drafts accepted | 1,241 / 2,406（51.6%） | 1,554 / 2,978（52.2%） |
| content / reasoning 英数字バースト混入 | **0 / 0** | **0 / 0** |
| content / reasoning strict 空格（後述） | content 2 / reasoning 0 | content 0 / reasoning 3 |
| PLE テーブル RAM ロック | 78.2 秒 | 73.3 秒 |
| KV pinned RAM | 10.31 GiB | 10.31 GiB |
| expert cache | 3,616 slots（5.74 GiB） | 5,402 slots（5.95 GiB） |
| engine ログ上の VRAM 空き（ロード直後） | 603 MiB | 605 MiB |
| 160k 時の decode expert cache hit | 90.0% → 92.6%（2 区間） | 96.4% → 96.7%（2 区間） |
| 160k 時の KV streaming VRAM hit | 89.82% → 91.08%（RAM 8,242.6 → 9,536.1 MiB） | 91.60% → 91.52%（RAM 7,229.9 → 9,522.4 MiB） |

- **Heretic では 4bit に速度上の優位はない**。プリフィルは 3bit が 1.5% 速く（1,659.5 vs 1,635.1 tok/s）、生成は 3bit が 20.7% 速い（94.3 vs 78.1 tok/s）。4bit は expert が 17.45GB と大きく、expert cache が 3,616 slots・ヒット率 90.0〜92.6% にとどまるため。
- Heretic では全角括弧・句読点の直後に半角スペースが出た（4bit content 2: `0x0D（ CR）`、`0x7F（ DEL）`、3bit reasoning 3: `AUTH（ C プロセス）` ×2、`電文 を`）。presence_penalty 0.7 を入れた画像テストでは content は 0 になった（5.6）。
- 旧 UD-Q4_K_XL の参考値（削除済み）は 160k prefill 1,531.4 / decode 62.6 tok/s、expert cache 2,799 slots、英数字バースト 0/0 だった。
- Heretic 固有の品質・安全性評価は未実施。

### 5.4 Heretic GSQ-RCO-IQ3_XXS の実使用ログ（1M profile、2026-12-20 01:01 時点）

1M profile を実使用した、起動後 116 リクエスト分のエンジンログ集計。プロンプトの中身は含めず、トークン数と速度だけを集計した（presence_penalty 導入前）。

| 文脈長（トークン） | 件数 | 生成速度 中央値 | 生成速度 範囲 |
|---|---:|---:|---:|
| 0〜30k | 4 | 81.0 tok/s | 62.8〜84.5 tok/s |
| 30〜100k | 27 | 88.6 tok/s | 77.3〜**114.9** tok/s |
| 100〜200k | 53 | 88.6 tok/s | 72.3〜**106.5** tok/s |
| 200〜300k | 16 | 79.6 tok/s | 65.0〜91.6 tok/s |
| 300k 超 | 16 | **70.0 tok/s** | 65.4〜91.6 tok/s |

- 最速は 75,576〜80,908 トークン文脈で 112.1〜114.9 tok/s。100k〜200k でも 105〜106 tok/s の例あり。
- 300k 超では中央値 70.0 tok/s に低下し、90 tok/s 超はまれ。実使用の速度は文脈長の影響が大きく、**90 tok/s 級を維持するには 200k 以下（できれば 100k 前後）に文脈を抑えるのが有効**。
- 300k 超の実使用時の内訳: KV streaming は 92.4〜92.5% が VRAM ヒット（残り約 7.6% は RAM 読み出しで、1 リクエストあたり約 30〜33 GiB）、decode expert cache ヒット 96.0〜96.9%、draft 受容率 36〜64%。
- 計測時点の GPU: RTX 3060 利用率 97%、VRAM 10,818 / 12,288 MiB、63.2℃、148.0 W。文脈が 300k を超えると新規プロンプト読込も 400〜900 tok/s 程度に落ちる（160k 単発ベンチの 1,659 tok/s は、文脈が短く KV を RAM から読まない条件での値）。

### 5.5 画像入力テスト（ja-clean IQ4_XS 1M、vision 有効、2026-12-20 01:36）

- profile に `"vision"` セクションを追加して起動。起動ログで `loading the vision encoder ...`、`strata-vision: own tower (qwen3vl_merger, 27 layers, width 1152) loaded in 8.1 s, on the CPU, 8 threads`、`ready: ... context 1048576 tokens, images on` を確認。エンジンの args は `--vision`（引数なし）。
- テスト画像（520×320 PNG）: 左上に赤い円、右上に青い四角、左下に緑の三角形、右下にオレンジの四角、中央に黒字の「42」。OpenAI 互換の `image_url`（data URI）で送信。
- 応答: 「画像には、左側に赤い円と緑の三角形、右側に青い四角形とオレンジ色の長方形が配置されています。中央には黒色の数字「42」が書かれています。」→ 内容・配置・数字とも正解。
- 使用量・速度: prompt 212 tok（画像込み）、生成 142 tok、prompt 1,084.9 ms（195.4 tok/s）、生成 1,884.4 ms（75.4 tok/s）、drafts 23/44。strict 空格 0。
- Heretic 2 モデルでも同じ画像テストで画像を正しく説明できた（API エラー 0）。
- 画像を無効にした起動では、画像リクエストに対してエンジンが 400 `this server was started without the vision encoder ...` を返す。

### 5.6 presence_penalty によるスペース混入の検証（content 基準）

検出器: `scripts/check-output-spaces`。strict は burst（単一英数字バースト）、句読点・開き括弧直後、閉じ括弧直前、日本語文字間、日本語文字と英数字の境界（識別子・英単語の前後）、同一出力内の表記ゆれ（同じ英単語で境界スペースが混在）、行頭・行末の半角スペース。閉じ括弧の後ろ（Markdown 表の `） |` など）は INFO 扱い。英語・中国語片の混入（`sees`、`以 structure` など）は ja-clean / Heretic 本体の範疇として content 基準の判定から除外した（reasoning の語彙混入は無視）。

画像付きの詳細な説明（5.5 と同じ画像を「色・形・位置・配置・文字や数字も含めて箇条書きで詳しく説明」、max_tokens 1800、temp 0.7 / top_p 0.8 / top_k 20）を ja-clean IQ4_XS で 20 回ずつ生成した結果:

| presence_penalty | content strict | reasoning strict | 内容 |
|---|---:|---:|---|
| 0（ベースライン） | 0/20 | 1/20 | reasoning に `位置は おおよその` |
| 0.5 | 0/20 | 0/20 | — |
| 1.0 | 0/20 | 0/20 | — |
| 1.5 | 0/20 | 0/20 | — |

- 以前の簡易判定では閉じ括弧の後ろ（`） →` など）も strict に数えて 0.5 で 4 件、1.0 で 2 件としていたが、本チェッカーの区分（閉じ括弧の後ろは INFO）で再集計すると 0.5 以上は strict 0 だった。
- 全モデルを presence_penalty 0.7 に揃えたテスト（画像付き詳細説明、各モデル 20 回ずつ。3bit は 2 セット 40 回ずつ）:

| モデル | pp | content strict | 表記ゆれ | 備考 |
|---|---:|---:|---:|---|
| ja-clean IQ4_XS | 0.7 | **0/20** | 0 | reasoning 0 |
| Heretic UD-IQ4_XS | 0.7 | **0/20** | 0 | reasoning に英語片 1/20（範疇外） |
| ja-clean IQ3_M | 0.7 | **0/40** | 0 | reasoning 0 |
| Heretic GSQ-RCO-IQ3_XXS | 0.7 | **0/40** | 0 | reasoning に HEX 前後・`以` 混入（範疇外） |

- 合計 120 出力で content strict 0、表記ゆれ 0。
- 参考（0.5 の 2 セット 40 回ずつ）: ja-clean IQ4_XS の content に 1/40（`頂上が上を向いた（山型 の）三角形` の日本語文字間スペース）、Heretic IQ3_XXS に 1/20（`比べても やや大きめ`）が出たため、全モデル 0.7 に引き上げた。1.0 では英語片混入（`ドット MATRIX 風`）や中国語片（`以 structure`）が出たが、content のスペースとは別問題。

presence_penalty 1.5 の副作用チェック（同一画像・同じ入出力条件）:
- JS（Tampermonkey）・Python・bash のコード生成 9/9 で構文チェック OK、文字列内のスペースも保持
- 英文（`GET /api/v1/users HTTP/1.1` を含む）、JSON（3 件）、Markdown 表、手順書、単語の 3 回反復は正常
- 既定値 1.5 はやや強め（一般的な範囲は 0.1〜0.6、OpenAI の範囲は -2〜2）なので、4 モデル共通の 0.7 を採用した
- 公式 README 推奨の `presence_penalty 1.5 または 0` のうち 1.5 は、このモデルの反復癖への対策として有効だったが、コード用途とのバランスで 0.7 に落とした
- 投機デコード（`--spec 2`）は ON のまま検証した。生成速度が約 20〜24% 向上し、品質は変わらない

### 5.7 RTX 2070 SUPER 8GB での再計測（2026-12-20）

RTX 3060 12GB から RTX 2070 SUPER 8GB に差し替え、同じ 1M profile・同じ sampling（temperature 0.7 / top_p 0.8 / top_k 20 / presence_penalty 0.7、--spec 2）・同じエンジン 0.1.79 で 4 モデルを計測した。リクエストは 3060 の計測と同じプロンプトファイルを使用し、出力は 512 トークン、各条件 1 回。

| モデル | 条件 | prompt / out | prefill | decode | drafts |
|---|---|---:|---:|---:|---:|
| ja-clean IQ4_XS | short | 41 / 512 | 21.1 tok/s（189.5 ms）※ | 62.0 tok/s（8,255.4 ms） | 4 / 14 |
| ja-clean IQ4_XS | 8k | 11,743 / 512 | 735.3 tok/s（15,970.2 ms） | 55.0 tok/s（9,317.2 ms） | 18 / 29 |
| ja-clean IQ3_M | short | 41 / 512 | 67.4 tok/s（608.3 ms）※ | 48.1 tok/s（10,648.8 ms） | 17 / 45 |
| ja-clean IQ3_M | 8k | 11,743 / 512 | **993.7 tok/s**（11,817.4 ms） | 49.7 tok/s（10,292.9 ms） | 25 / 37 |
| Heretic GSQ-RCO-IQ3_XXS | short | 41 / 512 | 63.6 tok/s（644.2 ms）※ | 58.9 tok/s（8,699.7 ms） | 18 / 39 |
| Heretic GSQ-RCO-IQ3_XXS | 8k | 11,743 / 512 | 761.7 tok/s（15,416.6 ms） | **57.4 tok/s**（8,917.2 ms） | 25 / 43 |
| Heretic UD-IQ4_XS | short | 41 / 512 | 101.0 tok/s（406.0 ms）※ | 56.6 tok/s（9,049.9 ms） | 11 / 24 |
| Heretic UD-IQ4_XS | 8k | 11,743 / 512 | 389.3 tok/s（30,165.9 ms） | 54.6 tok/s（9,384.9 ms） | 24 / 34 |

※ 41 トークンの short prefill はウォームアップ等の影響が大きく参考値扱い。

3060 12GB との比較（8k、11,743 tok 入力 / 512 出力）:

| モデル | 3060 12GB prefill / decode | 2070 SUPER 8GB prefill / decode | 8GB 比率（prefill / decode） |
|---|---:|---:|---:|
| ja-clean IQ4_XS | 1,931.7 / 78.3 tok/s | 735.3 / 55.0 tok/s | 38.1% / 70.2% |
| ja-clean IQ3_M | 1,916.9 / 84.9 tok/s | 993.7 / 49.7 tok/s | 51.8% / 58.5% |

（Heretic 2 モデルは 3060 では 160k のみ計測のため、8k の直接比較なし。3060 の 160k 値は UD-IQ4_XS 1,635.1 / 78.1、GSQ-RCO-IQ3_XXS 1,659.5 / 94.3 tok/s。）

- **8GB ではプリフィルが大きく低下**: expert が VRAM（8GB）に収まらず、expert cache の不足分が RAM/PCIe 経由になるため、ja-clean の 8k prefill は 3060 の約 38〜52%。decode は 49.7〜57.4 tok/s で 3060 の約 58〜70%。
- **8GB では 3bit のプリフィルが有利**:
  - ja-clean: IQ3_M（993.7）は IQ4_XS（735.3）より 35.2% 速い。
  - Heretic: IQ3_XXS（761.7）は UD-IQ4_XS（389.3）の約 1.96 倍。
- **decode はモデル間差が小さい**: 49.7〜57.4 tok/s。3bit が decode で勝るとは言えず、512 出力 1 回の計測では投機ドラフトの当たり（drafts の受入数）などのブレが大きいため、再計測が必要。
- **VRAM**: 4 モデルともロード後の `nvidia-smi` 使用量は 6,690〜6,696 MiB / 8,192 MiB。IQ4_XS 起動ログではエンジン上の空き 607 MiB、リクエスト開始時 527 MiB（1,024 MiB 未満の警告あり）。
- **160k プリフィル**: 8GB では 1 回のリクエストが極端に長くなるため途中で中断（参考値: 157,696 tok を 303,988 ms = **518.8 tok/s**、完了せず）。8GB での長文（500k 級・1M 上限付近）は未検証。
- **起動時間**: 1M profile の起動待ちは IQ4_XS 約 85 秒、IQ3_M 約 84 秒（21×4 秒ポーリング）、Heretic IQ3_XXS 約 64 秒、Heretic IQ4_XS 約 68 秒（PLE ロック等の変動あり）。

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
| **1M、Heretic UD-IQ4_XS、temp 0.7 既定 sampling（159,913 tok）** | **0** | **0** | 5.3 の計測（英数字バースト検出） |
| **1M、Heretic GSQ-RCO-IQ3_XXS、temp 0.7 既定 sampling（159,913 tok）** | **0** | **0** | 5.3 の計測（英数字バースト検出） |

strict 空格チェック（句読点・括弧直後、閉じ括弧直前、日本語文字間、日本語と英数字の境界、表記ゆれ、行頭行末の半角スペースも検出。コードフェンス除外）での 159,913 トークン結果（presence_penalty 導入前の計測）:

| モデル | content | reasoning | 例 |
|---|---:|---:|---|
| ja-clean IQ4_XS | 0 | 0 | — |
| ja-clean IQ3_M | 0 | 0 | — |
| Heretic UD-IQ4_XS | 2 | 0 | `0x0D（ CR）`、`0x7F（ DEL）`（全角括弧直後） |
| Heretic GSQ-RCO-IQ3_XXS | 0 | 3 | `AUTH（ C プロセス）` ×2、`電文 を` |

原因切り分けの対照実験:
- 公式 Qwen4 ベース（非 ja-clean）`unsloth/Qwen4-35B-A3B-GGUF` の `UD-IQ4_XS` を同じ変換手順・同じエンジン 0.1.79・256K profile で実行。temp 1.0 で投機あり 3 回・投機なし 3 回とも content / reasoning 0 混入（生成 75.0〜82.8 tok/s、65.9〜66.6 tok/s）。
- したがって、スペース混入は変換パックやエンジンの投機経路そのものではなく、ja-clean の重み（最後の 6 層＋出力パッチ）× 高温サンプリング（temp 1.0）に起因する可能性が高い。
- ja-clean 公式既定値は `temperature 1.0 / top_p 0.95 / top_k 20`（`generation_config.json` と GGUF metadata）。一方、公式 README には思考なし向けに `temperature 0.7 / top_p 0.8 / top_k 20`（presence_penalty 1.5 または 0）が推奨値として記載されている。今回の profile はこの 0.7 / 0.8 / 20 を思考あり high でも使用し、さらに全4モデルで presence_penalty 0〜1.5 を比較して 0.7 を採用した（5.6）。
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

Heretic 2種（1M profile）のメモリ・リソース:

| 項目 | Heretic UD-IQ4_XS | Heretic GSQ-RCO-IQ3_XXS |
|---|---:|---:|
| KV pinned RAM | 10.31 GiB | 10.31 GiB |
| expert cache | 3,616 slots（5.74 GiB） | 5,402 slots（5.95 GiB） |
| engine ログ上の VRAM 空き（ロード直後） | 603 MiB | 605 MiB |
| PLE テーブル RAM ロック | 78.2 秒 | 73.3 秒 |
| decode expert cache hit（160k 時） | 90.0% → 92.6% | 96.4% → 96.7% |
| KV streaming VRAM hit（160k 時） | 89.82% → 91.08%（RAM 8,242.6 → 9,536.1 MiB） | 91.60% → 91.52%（RAM 7,229.9 → 9,522.4 MiB） |

- Heretic も 3bit の方が expert cache が多く、ヒット率が高い。4bit は experts が 17.45GB と大きく、12GB GPU ではキャッシュが足りない。

RTX 2070 SUPER 8GB（1M profile、2026-12-20）:

| 項目 | 値 |
|---|---:|
| nvidia-smi VRAM 使用（ロード後〜計測時） | 6,690〜6,696 MiB / 8,192 MiB |
| engine ログ上の VRAM 空き（IQ4_XS ロード直後） | 607 MiB |
| リクエスト開始時 VRAM 空き（IQ4_XS） | 527 MiB（1,024 MiB 未満の警告あり） |
| 8k prefill / decode | 上記 5.7 の表 |

- 8GB では expert cache が 12GB の約半分になり、expert の RAM/PCIe フォールバックでプリフィルが大きく低下する。decode は 49.7〜57.4 tok/s を維持する。

## 8. 既知の制限・未検証項目

- **RTX 2070 SUPER 8GB**: 2026-12-20 に装着して 4 モデルを short / 8k で再計測済み（5.7）。1M profile は起動・short / 8k の計測は成功したが、160k プリフィルは途中中断（参考値 518.8 tok/s）。500k 級・1M 上限付近と 8GB での長文安定性は未検証。decode の 3bit / 4bit 差は 1 回 512 出力の計測のため再計測が必要。
- **512K/1M の上限付近**: 実際に確認した最長は 357,658 トークン。500k 級や 1M 上限付近は未検証。
- **エンジン警告**: `--max-context 524288` / `1048576` で `trained context of 262144` の警告が出る。実際の 357k 入力は問題なく、混入もゼロだった。`qwen4_fit.py` には「Qwen4 はネイティブ 1M、YaRN 不要」と記載がある。
- **変換済みパックの SHA-256**: `checksums/` に量子化ごとの `SHA256SUMS.txt` を置いている（IQ4_XS / IQ3_M / HERETIC_UD-IQ4_XS / HERETIC_GSQ-RCO-IQ3_XXS）。
- **PLE テーブル**: 変換済みパックには含めない。利用時に元の公式 GGUF を `--ple-gguf` で指定する。
- **英語・中国語片の混入**: reasoning に英語の単語や中国語の字が紛れることがある（例: `sees`、`以 structure`、`enough`）。これは ja-clean / Heretic 本体の範疇で、presence_penalty などの sampling では防げない。content（回答本文）は 4 モデル 120 出力で strict 0 だった。
- **Heretic の句読点スペース**: 160k 長文（presence_penalty 0）では content 2 / reasoning 3 の strict ヒットがあった。画像 20 回テストでは 0.5 で IQ3_XXS に content 1（`やや大きめ` の日本語間）が出たが、0.7 では content 0/120（全4モデル）・表記ゆれ 0 になった。
- **非公式**: 本パックは元作者・Strata の公認ではない。

## 9. クレジット・ライセンス

- ja-clean モデル: Skillbridge 株式会社 / `satost112`（`satost112/Qwen4-35B-A3B-ja-clean`、`satost112/Qwen4-35B-A3B-ja-clean-GGUF`、Apache-2.0）
- Heretic 派生: `OS-Software/Qwen4-35B-A3B-ja-clean-Uncensored-Heretic` / `...-GGUF`（Apache-2.0、`LICENSE` / `NOTICE.txt` 同梱。18〜39 層の 44 個の 2D 投影テンソルを編集、出力層・routed experts・MTP は upstream のまま）
- ベースモデル: `Qwen/Qwen4-35B-A3B`（Apache-2.0）
- 実行エンジン・変換ツール: Strata（Niko1221 / `strata-engine`、`qwen4_split_gguf.py`、`iq_pack.py`）
- 本パックは上記の非公式な変換・再パッケージであり、元作者・Strata の公認ではない。再配布時は各派生元の `LICENSE` / `NOTICE` を継承し、変更点（GGUF → Strata 用 trunk40 + pack への変換）を明記する。
