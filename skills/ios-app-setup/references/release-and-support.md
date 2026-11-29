# 公開・サポート・診断

機能追加や提出準備で必要な項目だけを使う。ストアの提出要件・API の挙動・文字数制限は作業時の公式資料で確認する。公開先の作成・更新は依頼や既存の承認範囲で実施する。

## 起動時のアップデート確認

iTunes Lookup API で公開中バージョンを取得し、現行より新しければ控えめに案内する。

- エンドポイント: `https://itunes.apple.com/lookup?id=<AppStoreのアプリID>&country=jp`（レスポンスの `results[0].version` を使う）
- App StoreのアプリIDはApp Store Connectの「アプリ情報」で確認（URL `apps.apple.com/app/id<ID>` の数字）
- **公開直後は最大24時間ほど古い値が返る**ことを許容する設計にする
- オフライン・API 不調で起動を妨げたりエラーダイアログを出したりしない。失敗は既存の診断ログへ残し、更新なしとは区別する
- バージョン比較は文字列比較でなく数値の列として比較する（"1.10" > "1.9" を正しく判定。純粋ロジックなのでユニットテスト対象にする）

## サポート・不具合報告

- **サポートページとプライバシーポリシーはApp Store提出に必須**。本体リポジトリがprivateでも、公開用リポジトリ＋GitHub Pagesで無料公開できる（本体リポジトリからはsubmoduleとして参照すると管理しやすい）
- 公開用リポジトリはGitHubの `eycjur` アカウントに `<アプリ名>-pages` の命名で作り、`https://eycjur.github.io/<アプリ名>-pages/` で公開する。ページの構成・内容は https://github.com/eycjur/infinite-alarm-pages を参考にする
- ブランチ運用: GitHub Pagesは `main` から公開されるため、**`main` は常にApp Storeで公開中のアプリの状態と一致させる**。未リリース版に向けたページ更新は `develop` ブランチで進め、アプリのアップデートが公開されたタイミングで `main` にマージする（審査中の機能説明が先にページへ出てしまうのを防ぐ）
- アプリの対応言語（「ローカライズ」参照）に合わせ、日本語＋英語の場合は `/ja/support.html` `/en/support.html` のようにディレクトリを分け、アプリからは `Bundle.main.preferredLocalizations.first` で振り分ける
- 問い合わせ窓口は公開リポジトリのGitHub Issuesで足りる。Issueテンプレート（`bug_report.yml` / `feature_request.yml`）を用意し、アプリからはクエリパラメータで環境情報をプリセットしたURLを開く:

```swift
var components = URLComponents(string: "https://github.com/eycjur/<アプリ名>-pages/issues/new")!
components.queryItems = [
    URLQueryItem(name: "template", value: "bug_report.yml"),
    URLQueryItem(name: "ios-version", value: "iOS \(UIDevice.current.systemVersion)"),
    URLQueryItem(name: "app-version", value: AppVersion.display),
]
```

- 「このアプリについて」画面に置くもの: バージョン＋iOSバージョン表示、アップデート案内、サポート・プライバシーポリシーへのリンク、不具合報告・機能要望ボタン、開発者を知る（https://x.com/eycjur）、診断情報の書き出し（ShareLink）、言語変更（`UIApplication.openSettingsURLString` でiOSのアプリ別言語設定へ誘導）

## ログ・診断情報

ユーザーからの不具合報告を調査可能にする仕組み:

- `os.Logger`（Xcodeコンソール用）と書き出し用ファイル（Documents配下）の**二重出力**にする
- ファイルはサイズ上限（例: 512KB）を超えたら後半（新しい側）だけ残す簡易ローテーション。行の途中で切れないよう最初の改行までは捨てる
- タイムスタンプは**UTCでなく端末のローカル時刻**にする（「朝7時に鳴らなかった」等のユーザー報告と突き合わせるため）
- 複数Taskからの書き込みに備え、専用 `DispatchQueue` で直列化
- ログ書き込みの失敗でアプリ動作を妨げない（コンソールにのみ残して握り潰す）
- 起動時に「アプリ起動 vX.X iOSXX」を記録する（その時刻にアプリを開いていたかが調査の手がかりになる）
- 診断情報エクスポートは「環境情報（アプリ・OSバージョン、権限状態）＋アプリ内の設定内容＋OS側の実状態＋操作ログ」を1テキストにまとめる。**ユーザー自由入力（ラベル等）は伏せ字にする**（Issueは公開されるため）

## Info.plist・App Store提出の要点

- `GENERATE_INFOPLIST_FILE: false` にして Info.plist を明示管理（XcodeGenの `info.properties` で上書き）
- 使用する機能の UsageDescription を必ず書く（例: `NSAlarmKitUsageDescription`）。日本語＋英語対応の場合、ローカライズは `InfoPlist.xcstrings` で行う（アプリ名 `CFBundleDisplayName` もここで対応）
- 権限の事前説明画面（プライミング）を出す場合、ボタンは「次へ」「続ける」にする。「許可する」「許可して始める」など同意を代行する語は [Guideline 5.1.1(iv)](https://developer.apple.com/app-store/review/guidelines/#5.1.1) で却下される。説明文は用途に限定し、「次の画面で項目ごとに選べます」と可否がシステム側にあることを書く。権限なしで動かない機能は、拒否後に `UIApplication.openSettingsURLString` で設定アプリへ誘導する。拒否した権限ごとに「何が使えないか」と設定アプリへのリンクを、その機能を使う画面に出す（例: 位置情報を拒否したら計測開始ボタンの近く）。特に位置情報のように拒否で中心機能が止まる権限は、案内がないと審査担当者が拒否して試したときに理由がわからない（5.1.1(iv) の「同意しない人への代替」）。権限状態を `@Observable` で持てば、設定アプリから戻ったときの変化も自動で反映される
- `UIBackgroundModes` は実際にバックグラウンドで動かす機能だけ宣言する。`audio` はロック中の音声出力にも必要（`location` だけでは AVAudioSession をバックグラウンドで有効化できない）。宣言した値ごとに、審査担当者が実演を確認できる根拠を [app-store-connect.md](app-store-connect.md) に沿って用意する（[Guideline 2.5.4](https://developer.apple.com/app-store/review/guidelines/#2.5.4)）
- `ITSAppUsesNonExemptEncryption: false` — OS標準の暗号化のみなら、提出ごとの輸出コンプライアンス質問をスキップできる
- `LSApplicationCategoryType` を設定（例: `public.app-category.utilities`）
- `UILaunchScreen` に `UIColorName`（Assets のカラー）＋ `UIImageName` を指定し、起動中の無地画面（ダークモードだと真っ黒）を避ける
- 対応方向を絞るなら `UISupportedInterfaceOrientations`、iPhone専用なら `TARGETED_DEVICE_FAMILY: "1"`
- App Store Connectのメタデータ（アプリ名30字/サブタイトル30字/プロモ170字/説明4000字/キーワード100字）は `marketing/app-store-metadata.md` のようにリポジトリでドラフト管理する。キーワード欄にアプリ名・サブタイトル内の語を入れても重複インデックスされない
- **提出の自律実行・判断ルール**は [app-store-connect.md](app-store-connect.md)、**全項目の一覧と決め方**は [app-store-connect-fields.md](app-store-connect-fields.md) を読む
- **ストア用スクリーンショットの加工**は [ParthJadhav/app-store-screenshots](https://github.com/ParthJadhav/app-store-screenshots) を使う（`npx skills add ParthJadhav/app-store-screenshots` でエージェント用スキルを入れ、シミュレータ等の生キャプチャからストア向けスライドを作る）。方針は [app-store-connect.md](app-store-connect.md) の「スクリーンショット」節

## ストア用スクリーンショットの自動撮影

シミュレータの画面遷移を手でなぞると、ロケール×枚数ぶんの手数がかかり、撮り直しのたびに再現性も落ちる。**起動引数で開く画面を指定する仕組み**を入れると1コマンドで全スライドを撮れる。XCUITest より軽く、UI 要素の指定も `.xcresult` からの取り出しも要らない。

- `#if DEBUG` の enum（例: `CaptureScreen`）を用意し、`ProcessInfo.processInfo.arguments` から `-captureScreen <画面名>` を読む。ルート View の `.task` で該当画面を開く。Release ビルドには入らないので公開版の挙動は変わらない
- 起動引数は UserDefaults の引数ドメイン（`-AppleLanguages` と同じ仕組み）でも読めるが、反映されないことがあるため `ProcessInfo` を直接見る
- **`simctl launch --terminate-running-process` を必ず付ける**。`terminate` と `launch` を別コマンドに分けると、終了しきっていないプロセスの再開扱いになって起動引数が無視され、前の画面が撮れてしまう
- **バックグラウンドセッションを持つアプリは、終了後に OS が引数なしで再起動することがある**（例: `CLBackgroundActivitySession`）。撮影モードの起動ログに「どの画面指定で起動したか」を必ず出し、引数が渡っていないのか画面が出ていないのかを切り分けられるようにする（必要なら撮影モードではバックグラウンドセッションを開始しない）
- `simctl launch` はプロセス起動の時点で戻り、UI 描画の完了を待たない。**画面描画や非同期読み込み（地図タイル・通信等）が終わるまで十分に待つ**（例: 通常画面は数秒〜十数秒、地図など外部読込がある画面は長めに取る）。短いと起動中の画面（LaunchScreen）が写る
- **App Group の共有コンテナは、アプリが一度 `containerURL(forSecurityApplicationGroupIdentifier:)` を呼ぶまで作られない**。インストール直後にデータをシードすると失敗するため、コンテナが見つからなければ一度空起動させてから取り直す
- `simctl get_app_container <dev> <bundle> <group-id>` を受け付けない環境があるため、`simctl get_app_container <dev> <bundle> groups` で「グループID〈TAB〉パス」の一覧を取って引き当てる
- **撮影中は権限要求ダイアログや未許可バナーを抑止する**。許可ダイアログは全カットに写り込む。位置情報など TCC 管理の権限は `xcrun simctl privacy <dev> grant <service> <bundle>` で事前付与できるが、TCC 管理外の権限（例: AlarmKit 等）は付与できない。撮影モードでは要求自体をスキップし、UI 上も許可済み扱いにしておく
- **シードしたテストデータが起動直後に自動発火・自動消費されないようにする**（例: 位置情報トリガーなら `simctl location set` の現在地から判定範囲外に置く、時刻トリガーなら十分先の時刻にする）
- ステータスバーは `xcrun simctl status_bar <dev> override --time "9:41" --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3` で整える
- Debug ビルドでバージョン表示に `(betaN)` のような開発用表記を付けている場合、バージョン情報画面を撮るときにそのまま写り込まないようにする（撮影モード時は公開表記にするか、Release ビルドで撮る）
- 撮影・録画スクリプトを用意した場合は Makefile から呼べるようにしておくと（例: `make capture-setup` / `make shots LOCALE=ja` / `make record`）、実行の入口が1つになり手順を覚え直さずに済む
- 撮った PNG は直接確認し、解像度・価格表現の混入・画面の過不足・各ロケールの対応をチェックする
- 地図や第三者データを含む画面では、重ねた UI が**ロゴや帰属表示を隠していないか**確認する（例: Google Maps なら `GMSMapView.padding` で下部の重なりを避ける）

### 成果物の置き場所

既存構成がなければ、**生キャプチャ・書き出したスライド・録画はリポジトリ直下の `app-store-assets/` のような浅い場所に集約する**（既存構成がある場合はそれに合わせる）。

```
app-store-assets/
  screenshots_original/{ja,en}/NN.png        アプリ画面そのまま（撮影スクリプトの出力先）
  screenshots_edited/<解像度>/{ja,en}/*.png  加工後（ストアに上げるもの）
  demo-<ロケール>.mp4                        録画（gitignore）
```

- 加工に [app-store-screenshots](https://github.com/ParthJadhav/app-store-screenshots) の Next.js エディタを使うと、既定では生キャプチャが `marketing/screenshots/public/screenshots/apple/iphone/<locale>/NN.png` のように深い階層になる。人が何度も開くファイルがツールの内部構造に埋もれないよう、実体は浅い場所に置く
- **素材と提出物が一目で区別できる名前にする**。`screenshots_original` / `screenshots_edited` のように対で命名すると隣り合って並び、どちらをストアに上げるのか迷わない
- Next.js は `public/` 配下しか静的配信できないため、`public/shots` などを実体へのシンボリックリンクにし、`app-store-screenshots.json` の参照を `/shots/{locale}/NN.png` に変える
- 既にコミット済みのファイルを動かすときは `git mv` を使い、リネームとして履歴に残す
- **加工済みの画像は素材より古くなりやすい**。アプリの画面を撮り直したら再出力し、提出前に更新日時だけでなく画像の中身も最新画面と一致しているか確認する

### 審査用の画面録画

`xcrun simctl io <dev> recordVideo out.mp4 --codec h264` でシミュレータの録画ができる。撮影モードの起動引数と `simctl location` を組み合わせれば、位置情報の移動シナリオなども1コマンドで再現できる。

- **`recordVideo` は画面が変化したフレームだけを符号化する**。静止画面を長く録っても数フレームの短い動画になり、**動画の尺は実時間ではなく「変化があった時間」**を表す。実時間と合わないことを不具合と誤認しない
- 同じ理由で、**動画は最後の視覚的変化で終わる**。撮りたい変化が最後にある場合、後ろに待ち時間を足しても尺は伸びない。「録画が途中で切れた」ように見えるときは、`ffmpeg -sseof -1 -i out.mp4 -vf fps=6 f%02d.png` のように末尾を細かく展開して確かめる（粗いサンプリングだと一瞬の変化を見落とす）
- 位置情報の移動再現は `xcrun simctl location <dev> start --speed <m/s> <lat1,lon1> <lat2,lon2>`（出発点は判定範囲外に置く）
- **シミュレータで動かない機能は撮れない**。例えば AlarmKit の予約・発火、プッシュ通知、カメラ、Bluetooth など実機固有の機能を含む場面はシミュレータ録画で再現できない
- `simctl` にはタップ操作を注入する手段がない。操作自体を自動録画したい場合は XCUITest（UI テストターゲット）が要るが、地図 SDK のビューなどアクセシビリティ要素が露出しない UI は座標依存の脆いテストになりやすい。実機でしか撮れない機能が1つでもあるなら、XCUITest に投資せず実機収録に寄せる
- 録画ファイルは数MB〜数十MBになるため `.gitignore` に追加する

### 実機での収録

バックグラウンド動作の実演（[Guideline 2.5.4](https://developer.apple.com/app-store/review/guidelines/#2.5.4)）やシミュレータ非対応機能の確認は、実機の iOS 画面収録で撮る。

- **提出するビルドで撮る**（TestFlight 版が確実）。Debug ビルドは開発用のバージョン表記（例: `(betaN)`）などが写り込む
- **初回起動や許可ダイアログを収録に含める場合は、アプリを完全削除してから入れ直す**。オンボーディング完了フラグ等のデータを残す再インストールでは、事前説明や許可ダイアログがスキップされる（通知許可など OS がしばらく記憶する権限が出ないときは端末を再起動する）
- 英語対応アプリなら、審査担当者が追いやすいよう端末のアプリ別言語設定を **English** にして撮る（日本語のみ対応のアプリは日本語のままでよい）
- 集中モード・おやすみモードをオフにし、画面収録のマイクはオフにする
- バックグラウンド動作を示す場合は、**ホーム画面から起動 → 権限許可 → 機能の設定／開始 → ホーム画面へ戻る → バックグラウンドでの動作・発火**までを1本の連続した録画にする
- **ロックすると画面収録が止まる**。バックグラウンド動作はホーム画面に戻った状態で撮り、ロック中も同じバックグラウンド状態で動くことは審査メモに文章で書く（「ロックすると画面収録が止まるため録画できない」と理由も添える）
- **位置情報の許可ダイアログは画面収録に映らないことがある**（その間は画面が暗くなるだけ）。映らない区間の時刻と理由を審査メモに書き、許可を求めていないと誤解されないようにする
- **設定直後にフォアグラウンドのまま発火する条件で撮らない**。ホーム画面に戻ってから条件を満たして動作する状態を作る（例: 位置情報トリガーなら判定範囲外から始める）
- ファイルが大きすぎる場合は `ffmpeg -i in.mov -vf scale=-2:1280 -crf 28 -pix_fmt yuv420p out.mp4` で圧縮する
- 添付は `asc review attachments-upload --review-detail <id>`、または App Store Connect の App Review 情報画面から行う

## ローカライズ

- 対応言語は「日本語のみ」か「日本語＋英語」のどちらかにする。海外でも利用可能な内容なら日本語＋英語、国内利用が前提の内容（日本固有のサービス・制度に依存する等）なら日本語のみと判断してよい。判断がつかない場合はユーザーに確認する
- 日本語のみの場合: `developmentLanguage: ja` にし、文字列は日本語を直接書く（String Catalogは不要）
- 日本語＋英語の場合: `developmentLanguage: en` にする（それ以外の環境では英語にフォールバック）。コード内の日本語文字列をキーとして、ja/en両方の訳をString Catalogに明示的に持つ
- UI文字列は `Localizable.xcstrings`、Info.plist系は `InfoPlist.xcstrings` の String Catalog で管理
- アプリ内に言語切り替えは実装せず、`UIApplication.openSettingsURLString` でiOSのアプリ別言語設定へ誘導するのが簡単

