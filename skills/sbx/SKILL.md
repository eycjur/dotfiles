---
name: sbx
description: SBX_AGENT が設定されているとき、作業環境は agentsb の Docker Sandboxes（sbx）である。シークレットの環境変数は sbx-cs- や proxy-managed などの代替値に見え、外向きリクエストへの実値注入はプロキシが行う。外部 API の認証失敗や、CLI と REST で結果が食い違うときの切り分けに使う。サービス固有の手順は同梱ファイルを読む。
---

# sbx

`SBX_AGENT` が設定されているとき、作業環境は [agentsb](https://github.com/eycjur/agentsb) が起動した Docker Sandboxes（`sbx`）の microVM である。その中では、シークレットは代替値として見え、対応するリクエストへ実値を入れるのは sbx のプロキシである。

## サンドボックスかどうか

`SBX_AGENT` の有無で見極める。値は起動したエージェント名（`shell` など）で、中身は見ない。設定されているとき、以降の前提で扱う。シークレットの設定元は、ホストの `~/.config/agentsb/secrets.toml` または設定された 1Password の Secure Note。ホストで変えたあとの反映は、利用中の agentsb の README で確認する。

## プロキシ

- シークレットの環境変数には `sbx-cs-` や `proxy-managed` などの代替値が見える。代替値はそのままクライアントに渡す。認証の成否は接続先の API 応答で見る。
- 確認で出してよいのは、変数名、設定の有無、必要なときだけ値のプレフィックス。実値はチャット、ログ、コマンド引数、リポジトリに出さない。
- `HTTP_PROXY`、`HTTPS_PROXY`、`NO_PROXY` と、クライアントが選んだプロキシ経路を確認する。同じ環境変数でも、クライアントやヘッダーによって注入結果が異なる。[Docker Sandboxes の認証情報管理](https://docs.docker.com/sandboxes-cli/configuration/credentials/)
- URL のパスに入る ID は、代替値の環境変数をそのまま使わない。CLI が ID なしで対象を選べるなら、その変数を外して自動検出する。REST では、ID をパスに含まない一覧から実 ID を取り、その値だけを実行時のパスに使う。
- シークレットの登録変更やサンドボックスの再作成は、自動では行わない。

## パス上の ID が置換されないとき

ID を含む API が失敗し、ID を含まない一覧取得は成功する場合は、パス上の値が代替値のまま届いていないかを疑う。一覧の ID も代替値なら、自動検出でも同じ失敗になり得る。その場合は、ダッシュボードなどで確認した実 ID だけを実行時に指定する。

## サービス別

認証方式、検証用リクエスト、CLI がプロキシを外すときの対処、Git の接続方式は、サービスごとのファイルに書く。

- Cloudflare: [cf.md](cf.md)
- GitHub: [github.md](github.md)
- Kaggle: [kaggle.md](kaggle.md)
