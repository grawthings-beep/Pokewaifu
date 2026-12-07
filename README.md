# Pokewaifu

RunPod用のWAI-ANIMA画像生成環境。元の「02_プロンプト一括_latent高解像度」だけをインストールします。
モデル本体はDockerイメージに含めず、Pod起動時に [専用の一覧](config/models.json) から取得します。

## RunPodで使う

| 設定 | 値 |
|---|---|
| Container image | `ghcr.io/grawthings-beep/pokewaifu:cuda12.8` |
| Expose HTTP ports | `8188` |
| Start command | 空欄（イメージの既定値） |
| 環境変数 | `HF_TOKEN`。RunPod Secretを割り当て、`uwgm/Poke` と `uwgm/nikke-loras` の両方を読み取り可能にする |

GHCRパッケージが非公開の場合は、RunPodの **Registry authentication** にGitHubのユーザー名と
当該パッケージを読めるトークン（classic PATの `read:packages`）を指定します。HF_TOKENとは別です。
CUDA 12.8の親イメージはダイジェスト固定。ビルドにHugging FaceやCivitaiのトークンは不要です。

親イメージに同梱された `/opt/comfyui-baked` を直接使うため、`COMFYUI_DIR` の指定は不要です。
空のボリュームを `/workspace` にマウントしても起動できます。公開前に、空の `/workspace`・CPU・モデルなしで
起動して、一括生成ノードとZIP保存ノードがHTTP APIに登録されることをテストします。

## 初期ダウンロード

| 種類 | 対象 |
|---|---|
| 生成に必須 | WAI-ANIMA v1.0、Qwen 3 0.6Bテキストエンコーダー、Qwen Image VAE |
| 共通LoRA | Anima Turbo v0.2、Skin Texture Detail |
| ポケモンLoRA | Lillie White、Iono（ナンジャモ）、Serena XY 000004、Jasmine HGSS、Koharu、Lana、May ORAS、Misty、Skyla BW、Whitney HGSS、Taunie ZA、Canari ZA、Dawn Handsfree、Dawn V1.0 by Konan、Lisia ORAS、Marnie SWSH、Pokemon XY 4、Legends ZA |
| 原神LoRA | Furina（フリーナ）、Hu Tao（胡桃） |

上記25ファイルだけを対象にし、HFリポジトリ全体は同期しません。共通LoRA以外のLoRAは任意ダウンロードなので、
1本が取得できなくても他のキャラで起動できます（ログの `WARN optional model failed` で確認）。
WAI・エンコーダー・VAE・Turbo・Skin Textureは既定のワークフローで使用するため必須です。
NIKKEキャラ、別チェックポイント、ControlNet、ESRGANなどはダウンロードしません。

モデルの保存先は既定で `/workspace/comfyui/models`。既存のボリュームを使う場合、
以前からある別のモデルは削除しないため、ComfyUIで引き続き表示されることがあります。
ユーザー設定とワークフローの既定保存先は `/workspace/comfyui/pokewaifu-user` です。

## 一括生成

ComfyUIで **Anima Apps → 02_プロンプト一括_latent高解像度** を開きます。プロンプトを空行で区切り、
LoRA 2で使いたいキャラを選択。LoRA 1はTurbo（0.60）、LoRA 3はSkin Texture（0.70）です。
同じモデルとLoRAを両パスに適用します。既定は1152×1536で18ステップ、latentをbislerpで1.5倍にして
1728×2304で8ステップ（denoise 0.55、両方CFG 1）。最終画像の保存とZIP出力も元の構成のままです。

## 出典と検証

ワークフローは [anima-image-runpod](https://github.com/grawthings-beep/anima-image-runpod/tree/05b71df1226f826e4e4c0d7ebb27a7e98a41a36b)、
一括プロンプト・ZIPノードは [comfyui-anima-variation-batch](https://github.com/grawthings-beep/comfyui-anima-variation-batch)
由来です（[GPL-3.0](LICENSE)）。`python -m unittest discover -s tests -v` でモデル一覧とグラフ配線を検証できます。
