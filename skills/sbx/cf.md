# Cloudflare

アカウント API トークン（`cfat_`）は `CLOUDFLARE_API_TOKEN` から読み、`Authorization: Bearer` で送る。sbx では `CLOUDFLARE_ACCOUNT_ID` を渡さない。アカウント ID は URL パスに入るとプロキシが置換しないことがあるため、`cf` には自動検出させ、REST では `GET /accounts` の結果を使う。

## 基本

`cf` は `CLOUDFLARE_ACCOUNT_ID` が無いとき、`cloudflare.config.ts` の `accountId`、なければトークンがアクセスできる唯一のアカウントを選ぶ。複数あるときは対象を確認する。Workers の操作ができるかは、次で確認する。

```sh
cf workers scripts search
```

REST では、先にアカウント一覧を取る。次の例は、アカウントが全体で1件かつ ID が32桁の16進数の場合だけ、サブシェル内で ID を設定してトークンを検証する。

```sh
(
  CLOUDFLARE_ACCOUNT_ID=$(
    printf 'Authorization: Bearer %s\n' "${CLOUDFLARE_API_TOKEN:?未設定}" |
      curl -sS --fail -H @- https://api.cloudflare.com/client/v4/accounts |
      jq -er 'select(.success and .result_info.total_count == 1) |
              .result[0].id | strings | select(test("^[0-9a-fA-F]{32}$"))'
  ) || exit 1
  printf 'Authorization: Bearer %s\n' "${CLOUDFLARE_API_TOKEN}" |
    curl -sS --fail-with-body -H @- \
      "https://api.cloudflare.com/client/v4/accounts/${CLOUDFLARE_ACCOUNT_ID}/tokens/verify" |
    jq -er '.result.status // .errors[].code'
)
```

アカウント API トークンは上記のアカウント用 URL で、ユーザー API トークン（`cfut_`）は `/client/v4/user/tokens/verify` で検証する。`active` はトークンが有効であることを示す。操作に必要な権限（Workers など）は別に確認する。[アカウント API トークンの検証](https://developers.cloudflare.com/fundamentals/api/get-started/account-owned-tokens/#verify-an-account-api-token)

複数アカウントがある場合は対象を確認する。一覧の ID も代替値なら、自動検出でも同じ失敗になり得る。その場合はダッシュボードで確認した ID だけを実行時に指定する。

## アカウント ID を含む URL が 404 / 7003 を返す場合

環境やプロジェクトの `.env` に `CLOUDFLARE_ACCOUNT_ID` が残っていて、値が `sbx-cs-` で始まるなどの代替値なら、URL パスで置換されないことがある。トークンはそのまま使い、コマンド単位で ID を外して `cf` の自動検出を試す。

```sh
env -u CLOUDFLARE_ACCOUNT_ID cf workers scripts search
```

成功したら、以降の `cf` コマンドにも同じく `env -u CLOUDFLARE_ACCOUNT_ID` を付ける。認証エラー（`6003 / 6111`）が出る場合は下記の Undici の設定を併用する。REST では上記の `GET /accounts` から ID を取る。

## REST API は通るが `cf` CLI が失敗する場合

1. 同じトークンで、上記のアカウント一覧と `cf accounts list`、続けてトークン検証と `cf accounts tokens verify` を比較する。
2. `cf` に同梱された Undici を読み込むと、起動時のプロキシ用ディスパッチャーが差し替わることがある。通常の Node.js の `fetch` は `200` になり、同梱ライブラリの読み込み後は `400 / 6003 / 6111` になる。`NODE_USE_ENV_PROXY=1` と `--use-env-proxy` の明示でも解消しないことがある。
3. CLI を使うときは、同じ Undici の `setGlobalDispatcher(new EnvHttpProxyAgent())` を CLI 起動前に設定する。インストール済み `cf` の同梱 Undici を読み込む一時的な初期化ファイルを作り、そのコマンドにだけ `NODE_OPTIONS=--import=…` を適用すると `cf accounts tokens verify` が `active` を返す。同梱ファイルのパスとエクスポートは、入っている `cf` のバージョンで確認する。[Cloudflare CLI の認証仕様](https://developers.cloudflare.com/cf/get-started/#credential-order)
4. 同じ操作を REST API で進めるときは、公式手順のリクエスト順に従い、公開 URL から結果を確認する。
