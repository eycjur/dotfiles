# Cloudflare

アカウント API トークン（`cfat_`）は `CLOUDFLARE_API_TOKEN` から読み、`Authorization: Bearer` で送る。`CLOUDFLARE_ACCOUNT_ID` は接続先アカウントの ID。

アカウント ID を含む API が `404 / 7003` を返し、アカウント一覧の取得は成功する場合、URL 内の ID が代替値のまま届いていないか疑う。パス上のアカウント ID はプロキシが置換しないことがあり、その ID だけを実行時にダッシュボードの実値へ上書きすると通る。

```sh
printf 'Authorization: Bearer %s\n' "${CLOUDFLARE_API_TOKEN:?未設定}" |
  curl -sS --fail-with-body -H @- \
    "https://api.cloudflare.com/client/v4/accounts/${CLOUDFLARE_ACCOUNT_ID:?未設定}/tokens/verify"
```

アカウント API トークンは上記のアカウント用 URL で、ユーザー API トークン（`cfut_`）は `/client/v4/user/tokens/verify` で検証する。`active` はトークンが有効であることを示す。操作に必要な権限（Workers など）は別に確認する。[アカウント API トークンの検証](https://developers.cloudflare.com/fundamentals/api/get-started/account-owned-tokens/#verify-an-account-api-token)

## REST API は通るが `cf` CLI が失敗する場合

1. 同じトークン・同じアカウント ID で、上記の curl と `cf accounts tokens verify` を比較する。
2. `cf` に同梱された Undici を読み込むと、起動時のプロキシ用ディスパッチャーが差し替わることがある。通常の Node.js の `fetch` は `200` になり、同梱ライブラリの読み込み後は `400 / 6003 / 6111` になる。`NODE_USE_ENV_PROXY=1` と `--use-env-proxy` の明示でも解消しないことがある。
3. CLI を使うときは、同じ Undici の `setGlobalDispatcher(new EnvHttpProxyAgent())` を CLI 起動前に設定する。インストール済み `cf` の同梱 Undici を読み込む一時的な初期化ファイルを作り、そのコマンドにだけ `NODE_OPTIONS=--import=…` を適用すると `cf accounts tokens verify` が `active` を返す。同梱ファイルのパスとエクスポートは、入っている `cf` のバージョンで確認する。[Cloudflare CLI の認証仕様](https://developers.cloudflare.com/cf/get-started/#credential-order)
4. 同じ操作を REST API で進めるときは、公式手順のリクエスト順に従い、公開 URL から結果を確認する。
