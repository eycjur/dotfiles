# GitHub

GitHub の Git 操作には、ホストから転送された SSH agent が使えれば SSH を使い、使えなければ HTTPS を使う。既存の remote やグローバル設定は書き換えない。

1. `test -S "$SSH_AUTH_SOCK" && ssh-add -l >/dev/null` でソケットと鍵の有無を確認する。使える鍵がなければ HTTPS に進む。
2. 初回接続で GitHub のホスト鍵が未登録なら、[GitHub 公式のフィンガープリント](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/githubs-ssh-key-fingerprints)と照合し、一致した鍵だけを `known_hosts` に登録する。登録済みの鍵と異なる場合は接続を止め、原因を確認する。
3. `GIT_SSH_COMMAND='ssh -o BatchMode=yes' git ls-remote git@github.com:OWNER/REPO.git HEAD` で対象を読めれば SSH を使う。SSH 接続や鍵認証が利用できなければ HTTPS を使う。

HTTPS では `GH_TOKEN` を `gh` が読む。値が代替値でも、`gh auth status` と対象リポジトリの取得可否で判断する。

既存の `origin` が HTTPS で SSH を使う場合と、SSH で HTTPS を使う場合の例。対象の URL に合わせ、必要な方だけ実行する。

```sh
# HTTPS → SSH
git -c 'url.git@github.com:OWNER/REPO.git.insteadOf=https://github.com/OWNER/REPO.git' fetch origin

# SSH → HTTPS（gh で認証済みの場合）
git -c 'url.https://github.com/OWNER/REPO.git.insteadOf=git@github.com:OWNER/REPO.git' \
    -c credential.helper='!gh auth git-credential' fetch origin
```

push する場合も接続方式は事前に選ぶ。push 後に通信が途切れた場合は、再実行する前にリモートの反映状況を確認する。
