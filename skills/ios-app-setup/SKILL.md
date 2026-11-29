---
name: ios-app-setup
description: iOS アプリの初期構成、署名・実機実行、公開準備、サポート・診断、App Store Connect の全項目入力・提出準備、ストア用スクリーンショット撮影・加工を支援する。ストア提出・アップデート・審査落ち対応では、リポジトリから入力値を自律的に決めて metadata を揃える。権限の事前説明画面や UIBackgroundModes の宣言・審査根拠にも使う。通常の UI 修正には使わない。
---
# iOS アプリの設定と運用

新規アプリの構成や依頼された運用機能に、個人環境の既定値と既存テンプレートを使う。既存プロジェクトの構成を優先し、チェック項目を一括で実装しない。

必要な内容を含む参照文書だけを読む:

- [ビルド・署名・実機確認](references/build-and-device.md): Xcode の導入確認、XcodeGen、Team ID、バージョン番号、実機 ID、再インストール、デバッガ、テスト構成、永続データの後方互換。
- [公開・サポート・診断](references/release-and-support.md): 更新確認、GitHub Pages、問い合わせ、ログ、Info.plist、権限の事前説明、UIBackgroundModes、ストア提出の要点、スクリーンショットの自動撮影と加工、審査用の画面録画、ローカライズ。
- [App Store Connect 入力・提出](references/app-store-connect.md): 自律実行の原則、提出フロー、提出前のガイドライン照合、横断の判断ルール、スクリーンショット。
- [App Store Connect CLI（asc）・公式 API](references/asc-cli.md): `asc` による現行値の読み出し、文面反映、録画添付、ビルド紐付け、事前検証と停止点。CLI に無い操作や直接呼び出し（スクリーンショットの差し替え、公式 API 経由の提出・確認）の手順。
- [App Store Connect 項目一覧](references/app-store-connect-fields.md): 左メニュー順の全項目と決め方。審査で指摘されやすい点。

個人の Team ID や公開先は既存設定・今回の対象と一致する場合に使う。過去の不具合への回避策は、同じ条件があるときだけ適用する。
