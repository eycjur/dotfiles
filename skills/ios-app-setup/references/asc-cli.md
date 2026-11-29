# App Store Connect CLI（`asc`）・公式 API 運用

公式 App Store Connect API を `asc` CLI（[rorkai/App-Store-Connect-CLI](https://github.com/rorkai/App-Store-Connect-CLI) / [ドキュメント](https://docs.asccli.sh)）から呼び、文面反映・録画添付・ビルド紐付け・事前検証を行う。

## 運用原則

- **ASC を基準にする**: 更新・再提出では、リポジトリの下書きではなく ASC の現行値を読み出して土台にする。書き込み後に同じ本文を `marketing/app-store-metadata.md` へ書き戻して揃える
- **読む → 差分を見せる → 書く → 読み戻す**: 書き込み前に必ずユーザーへ差分を提示する。書き込み後は読み戻して内容が一致することを確認する
- **提出直前で止める**: `asc validate` までは進めてよい。提出確定（`submit`）はユーザー確認後に実行する
- **API 非対応はブラウザ**: Resolution Center への返信、App のプライバシー、規制関連の申告は ASC 画面で操作する

## 導入・認証・確認

API キーは [App Store Connect の統合ページ](https://appstoreconnect.apple.com/access/integrations/api) で発行する。

```sh
brew install asc
asc telemetry disable
asc auth login --name <name> --key-id <keyId> --issuer-id <issuerId> --private-key <AuthKey.p8>
# キーチェーンがない環境（sandbox 等）では --bypass-keychain を付ける
asc auth status --validate
```

## 主要コマンド

| 用途 | コマンド |
|------|----------|
| バージョン ID・審査状態の確認 | `asc versions list --app <appId>` / `asc review status` / `asc review doctor` |
| 文面の読み出し（概要・キーワード等） | `asc localizations list --version <versionId>` |
| 審査メモ・添付の読み出し | `asc review details-get --id <reviewDetailId>` / `asc review attachments-list --review-detail <id>` |
| 文面の更新 | `asc localizations update --id <locId> --description "$(cat desc.txt)"`（必要に応じて他フィールドも指定） |
| 審査メモの更新（4,000字以内） | `asc review details-update --id <id> --notes "$(cat notes.txt)"` |
| 画面録画の添付 | `asc review attachments-upload --review-detail <id> ...` |
| ビルド紐付け | `asc builds list` で `VALID` を待つ → `asc versions attach-build --version-id <versionId> --build-id <buildId>` |
| 提出前チェック | `asc validate --app <appId> --version <version>` |
| 却下後の再提出 | `asc review submit` は却下された提出が残っていると失敗する。`asc review items list --submission <submissionId>` で REJECTED の項目を出し、`asc review items update --id <itemId> --resolved true` → `asc review submissions-submit --id <submissionId> --confirm`（ASC 画面の「審査へ再提出」と同じ） |

## CLI で届かない操作を公式 API で行う

CLI に該当コマンドが無い操作（スクリーンショットの差し替えなど）や、CLI を使わず状態確認・提出を直接行いたいときは、公式 REST API（`https://api.appstoreconnect.apple.com`）を直接呼ぶ。認証は ES256 の JWT で、PyJWT 等の外部ライブラリを入れずに `openssl` と標準ライブラリだけでも作れる（標準ライブラリに無いのは ES256 署名だけ。`openssl` が返す DER の `SEQUENCE{INTEGER r, INTEGER s}` を、JWS が求める 32 バイト固定長の `r||s` に直す）。秘密鍵（`.p8`）は `.gitignore` に入れ、引数で受け取ってファイルにもログにも残さない。

### アセットのアップロードは3段階

スクリーンショットも審査添付も同じ形になる。

1. **予約**: `POST /v1/appScreenshots`（添付は `/v1/appStoreReviewAttachments`）にファイル名とサイズを渡し、`uploadOperations`（URL・メソッド・ヘッダ）を受け取る
2. **転送**: 受け取った署名付き URL へ本体を PUT する
3. **コミット**: `PATCH` で `uploaded: true` と `sourceFileChecksum`（MD5）を送る

- **署名付き URL に `Authorization` ヘッダを付けると 400 になる**。S3 互換で URL 自体に署名が入っているため、ここだけ認証を外す。クライアントを書くときは「認証を付けない」経路を用意しておく
- 予約だけして転送に失敗したアセットが残ると、以降の読み出しや控えの取得が 400 を返す。400 エラーを捕まえて続行し、取得できたものだけ処理する
- 完了判定は `assetDeliveryState` の `state: COMPLETE` だけでなく `warnings` と `errors` も見る。審査添付は画面上の自動検証に出てこないため、ここを読まないと不備に気づけない

### スクリーンショットの差し替え

1ロケール10枚が上限なので、**既存を削除してから上げる**。

- **ファイル名の昇順がストアでの表示順**になる
- 削除してからアップロードに失敗すると、そのロケールが0枚になる。**消す前に控えをダウンロードし**、失敗しても戻せる状態で作業する

### ビルドの差し替えと提出

- ビルドの紐付け直しは `PATCH /v1/appStoreVersions/<versionId>/relationships/build`。リレーションシップ単体の更新なので、文面などの属性には触らない
- **提出は `reviewSubmissions` の3段階**（`appStoreVersionSubmissions` は非推奨）
  1. `POST /v1/reviewSubmissions`（`platform` と `app`）で箱を作る — この時点では審査に出ていない
  2. `POST /v1/reviewSubmissionItems` で対象バージョンを入れる
  3. `PATCH /v1/reviewSubmissions/<id>` に `submitted: true` — **ここで初めて提出される**
- **`GET /v1/appStoreVersions/<id>/appStoreVersionSubmission` が 404 なら未提出**。画面表示に頼らず機械的に確認できる
- 提出が起きるのは上の POST / PATCH だけなので、読み取り（`GET`）での提出前チェックは何度でも安全に繰り返せる。提出が成立すると `reviewSubmission` の `state` が `WAITING_FOR_REVIEW` になり `submittedDate` が入る。バージョン側の `appStoreState` も連動する
