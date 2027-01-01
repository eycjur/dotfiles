# Kaggle

API トークン（`KGAT_`）は `KAGGLE_API_TOKEN` から読み、`Authorization: Bearer` で送る。sbx では `kaggle` CLI を使わず、REST API を使う。

`kaggle` CLI は Bearer ヘッダーに加えて、トークン検証の JSON 本文にもトークンを入れる。sbx のプロキシは `Authorization` ヘッダーだけを置換し、本文の代替値はそのまま届く。[Docker Sandboxes の認証情報管理](https://docs.docker.com/sandboxes-cli/configuration/credentials/)

## 基本

認証できるかは、次で確認する。トークンはヘッダーだけに載せ、JSON 本文やクエリには入れない。

```sh
printf 'Authorization: Bearer %s\n' "${KAGGLE_API_TOKEN:?未設定}" |
  curl -sS --fail-with-body -H @- \
    https://www.kaggle.com/api/v1/competitions/list
```

一覧が返ればトークンは有効である。`datasets/list` は認証なしでも通るので、確認には使わない。操作は同じヘッダーで REST API を呼ぶ。[Kaggle API](https://www.kaggle.com/docs/api)
