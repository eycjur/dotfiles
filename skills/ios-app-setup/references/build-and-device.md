# ビルド・署名・実機確認

依頼に関係する項目だけを使う。以下の識別子・構成は個人環境の既定値であり、既存プロジェクトやユーザーの指定を優先する。

## Xcode の導入と前提確認

ビルドやシミュレータが動かないときは、コードより先に環境を疑う。

- **初回インストール後はライセンス同意が要る**: `sudo xcodebuild -license accept`（必要なら `sudo xcodebuild -runFirstLaunch` も）。未同意だと `xcodegen`・`simctl`・`xcodebuild` のビルドがまとめて失敗する一方、`xcodebuild -version` だけは答えるため「Xcode は入っているのに何も動かない」という紛らわしい状態になる
- **Simulator.app が同梱されない環境がある**: Xcode 27 以降など `Simulator.app` が無い環境では `open -a Simulator` が失敗する。ビルド・インストール・起動・撮影は `simctl` で完結できるため GUI に依存しない
- **シミュレータランタイムはディスクイメージで管理される**: `Profiles/Runtimes/` が空でも導入済みのことがあるため、導入状況は `xcrun simctl list runtimes` で確認する（実体は `/Library/Developer/CoreSimulator/Images/` と `images.plist`）。未導入なら `xcodebuild -downloadPlatform iOS`（権限が必要なら `sudo`）
- **デバイス名は一覧と一致させる**: `xcrun simctl list devices available` で確認し、`-destination 'platform=iOS Simulator,name=<名前>'` と一致させる

## プロジェクト生成（XcodeGen + Makefile）

新規プロジェクトで生成方式の指定がなければ、`.xcodeproj` をgit管理せず、`project.yml` から XcodeGen で生成する運用を推奨する。既存プロジェクトはその管理方式に従う。
差分レビューが容易になり、pbxprojのコンフリクトがなくなる。

- `.gitignore` に `*.xcodeproj` / `xcuserdata/` / `DerivedData/` / `.build/` / `build/` を追加
- 定型コマンドは [Makefile テンプレート](../templates/Makefile) と [ExportOptions.template.plist](../templates/ExportOptions.template.plist) をコピーし、`MyApp` と `BUNDLE_ID` を置き換える。実機は `DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun devicectl list devices` で物理デバイスの ID を確認し、`make run DEVICE_ID=<ID>` のように渡す。複数台ある場合は対象を特定する
- テンプレートのターゲット: `setup` / `generate` / `open` / `run` / `reinstall` / `run-sim` / `archive` / `upload` / `test` / `clean`
- `open` / `run` / `reinstall` / `run-sim` / `archive` は `generate` に依存させる。`xcodegen generate` は冪等で速いため毎回実行してよい
- TestFlight へ上げるときは `make upload ASC_KEY_PATH=... ASC_KEY_ID=... ASC_ISSUER_ID=...`（有料 Developer Program と App Store Connect API キーが必要）。`upload` は `archive` のあと `ExportOptions.template.plist` の `TEAM_ID_PLACEHOLDER` を `TEAM_ID` に置換して `-exportArchive` する。`TEAM_ID` の既定は署名節と同じ個人 Team ID
  - Homebrew 等の `rsync 3.x` が `PATH` に先にある環境では、`-exportArchive` 内で `/usr/bin/rsync`（openrsync）が受信側として `rsync 3.x` を起動し `-E` が通らず `"Copy failed"` になるため、`xcodebuild -exportArchive` 実行時だけ `env PATH=/usr/bin:/bin:/usr/sbin:/sbin` で標準 `PATH` に限定する
- 複数Xcodeがある環境向けに `export DEVELOPER_DIR = $(XCODE_APP)/Contents/Developer` をMakefileで固定
- **実機で権限ダイアログの再表示を確認する**場合は、削除・再インストールを検討する。権限種別や OS によって状態の保持が異なるため、初期化できたかを実機で確認する。`make reinstall` で残したいデータ（データコンテナ内の `Library` / `Documents` 等）を退避→アンインストール→ビルド＆インストール→復元→起動する。アプリデータ（SwiftData等）と設定（UserDefaults）はコンテナ内なので残る。**ただし UserDefaults のオンボーディング完了フラグも戻るため、そのままでは権限の事前説明画面が出ず、事前説明画面からしか要求しない権限（位置情報・通知など）のダイアログも出ない**。退避した `Library/Preferences/<BUNDLE_ID>.plist` から、完了フラグと権限を前提にした設定（「常に許可」を使う機能のオン/オフなど）のキーを `plutil -remove` で消してから戻す（テンプレートの `PERMISSION_KEYS`）。消す処理はアンインストールより前に置き、plist が見つからなければ削除前に止める。通知許可はOSがしばらく記憶することがあるので、出ないときは端末を再起動する
  - `devicectl device copy` のドメイン種別は、アプリのコンテナが `--domain-type appDataContainer --domain-identifier <bundle id>`、App Group の共有コンテナが `--domain-type appGroupDataContainer --domain-identifier <group id>`
  - `devicectl device copy` にはコンテナアクセスポリシーがあり、**共有コンテナのルート直下にあるファイルは読めない**（`error 11007 Access restricted`）。`Library/` 以下なら読める。退避できる場所に置くため、**共有データの保存先は最初から `Library/` 配下にする**（`containerURL(forSecurityApplicationGroupIdentifier:)?.appending(path: "Library")`）。ルート直下に置いたまま運用を始めると、保存先を移す変更と移行コードが後から必要になる
  - **キャッシュや SQLite WAL があるアプリでは、退避対象を必要なディレクトリだけに絞る**。`Library` を丸ごと取ると外部 SDK のキャッシュ（例: 地図タイルキャッシュ）や `*.sqlite-wal` を拾って転送自体が失敗することがある。復元側（`copy to`）が途中で止まるとデータが戻らないため、残したいもの（例: `Library/Preferences`、`Library/Application Support`、`Documents`、共有コンテナの `Library`）を個別に指定する
  - 復元後は**ファイルサイズを退避前と比べて一致を確かめる**。退避が空振りしていても、アプリは初回起動として問題なく動くため気づきにくい
- Xcode Cloud利用時は `ci_scripts/ci_post_clone.sh` でクローン直後に生成:

```sh
#!/bin/sh
set -e
brew install xcodegen
cd "$CI_PRIMARY_REPOSITORY_PATH"
xcodegen generate
```

## 署名・Team ID・Bundle ID

`project.yml` の settings に記述する:

```yaml
options:
  bundleIdPrefix: com.kmuto          # → PRODUCT_BUNDLE_IDENTIFIER = com.kmuto.<TargetName>。個人環境の既定値
settings:
  base:
    DEVELOPMENT_TEAM: LFTR9WH44N     # ユーザー（kmuto）のTeam ID。個人環境の既定値
    CODE_SIGN_STYLE: Automatic
```

- Team IDは全ターゲット（本体・Widget等のextension・テスト以外の実行物）に同じ値を設定する
- extensionのBundle IDは本体のサフィックスにする（例: `com.kmuto.MyApp.MyWidget`）— これを守らないと埋め込み検証で弾かれる
- App Group等のCapabilityは entitlements ファイルに記述し、自動署名に任せると初回ビルド時にDeveloperポータルへ自動登録される
- App Group IDは `group.<本体Bundle ID>` の形式（アプリ・extension両方のentitlementsに同じIDを列挙）

## バージョン番号の運用

- `CFBundleShortVersionString`（マーケティングバージョン、例 "1.0"）と `CFBundleVersion`（ビルド番号）を分けて管理
- **App Store Connectへアップロードするたびに `CFBundleVersion` を+1する**（同じ番号は重複エラーで拒否される）。XcodeGen では `project.yml` の `CURRENT_PROJECT_VERSION` を +1 し、`info.properties` に `CFBundleVersion: $(CURRENT_PROJECT_VERSION)` を定義しておく
- **extensionのバージョンは本体と完全一致させる**（不一致はApp Store検証で警告）
- **提出するアーカイブが最新 SDK で作られたかは、アーカイブ内の `Info.plist` で確かめられる**。App Store には「提出時点で最新 SDK でビルドされていること」という要件があり、見られるのは対応下限ではなくビルドに使った SDK:

```sh
/usr/libexec/PlistBuddy -c "Print :DTSDKName" \
  <Archive>.xcarchive/Products/Applications/<App>.app/Info.plist   # 例: iphoneos27.2
```

  `DTSDKName` / `DTXcodeBuild` / `DTPlatformVersion` がビルド環境、`MinimumOSVersion` が対応下限で、この2つは別物。新しいフレームワークを使うために下限を上げることはあっても（例: AlarmKit は iOS 26+）、下限を SDK に合わせる必要はない（上げると古い OS の利用者を切り捨てる）
- デバッグビルドと公開ビルドを見分けるため、表示用バージョンにビルド種別を埋め込む:

```swift
enum AppVersion {
    static var marketing: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "-"
    }
    static var display: String {
        #if DEBUG
        "\(marketing) (beta\(betaBuildNumber ?? "?"))"
        #else
        marketing
        #endif
    }
}
```

- 手元ビルドの通し番号は、postCompileScript でカウンタファイル（gitignore済み）を+1し、成果物バンドルへ `beta-build.txt` として埋め込む（スクリプトがビルド成果物へ書き込むため `ENABLE_USER_SCRIPT_SANDBOXING: NO` が必要）

## デバッガなしで実機実行

ベータ OS の実機で起動前の黒画面や pre-main クラッシュが起きた場合、デバッガ接続の影響を切り分けるため、一時的に次の設定を試す:

```yaml
schemes:
  MyApp:
    run:
      debugEnabled: false   # XcodeのGUIでは Edit Scheme > Run > Debug executable のチェックを外すのと同じ
```

問題が再現しなければ通常のデバッガ設定を維持する。デバッガなしの運用を依頼されている場合はその指定を優先する。

## テスト構成

- 発火時刻計算・バージョン比較などの純粋ロジックを Xcode なしでもテストしたい場合は、Foundation のみに依存するファイルに分離し、`Package.swift` を併設する。既存のテスト構成で十分なら増やさない
- テストは `make test`（`swift test`）で実行する — Xcodeがない環境（Linux CI含む）でも回る

## ビルドしないと分からないこと

- **enum に case を足したら、`switch` の網羅性はビルドで検証する**。使用箇所を grep しても、変数経由の `switch`（例: `switch item.kind`）は漏れる
- `xcodebuild` を回せない環境で `swiftc -typecheck` を代用する場合、SwiftUI やマクロ・SDK モジュール依存のファイルでは二次エラーが雪崩を打って `switch must be exhaustive` のような本物のエラーが埋もれる。「通れば安心、落ちたらビルドで確認する」と割り切る

## 永続データの後方互換

保存済みデータを読めなくすると、ユーザーの設定が黙って消える。

- `Codable` な enum の **`rawValue` は資産**。改名・削除すると既存データのデコードが失敗する。一方 `displayName` などの表示用文字列は永続化されないので自由に変えてよい
- **`decodeIfPresent` はキーが無いときだけ `nil` を返し、値が壊れているときは `throw` する**。要素ひとつの失敗が配列全体のデコード失敗に伝播するため、「読み込み失敗なら空配列」とフォールバックする実装では**保存済みデータが丸ごと消える**
- 分類や選択肢を増やすときは、既存の `case` を残したまま新しい `case` を足す。やむを得ず値を変えるならデコード側に旧値の読み替えを入れる
- 過去バージョンが保存した JSON の実物をテストフィクスチャに固定し、デコードできることをテストで確かめる
