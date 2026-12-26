---
name: second-opinion
description: 難解な問題、重要な設計・意思決定、行き詰まり、または独立したレビュー・検証が必要なときに、自分とは異なる AI エージェントから中立的なセカンドオピニオンを取得する。単純な作業や軽微な確認では使用しない。
---

# Second Opinion

## Purpose

異なる AI エージェントの視点と推論を活用し、問題解決・意思決定・成果物の品質を高める。

難しい問題、行き詰まり、重要な判断、独立したレビュー、仮説の検証、多角的な分析が必要な場合に使用する。単純な作業や軽微な確認では使用しない。

## Approach

- 自分とは異なる AI エージェントを選択する。
- 必要な背景・目的・制約・参照資料を共有する。
- 原則として自分の結論を先に伝えず、独立した分析を求める。
- 既存の結論や成果物を評価させる場合も、誘導的な依頼を避ける。
- 根拠、見落とし、代替案、リスク、不確実性を検討させる。
- 得られた意見を自分の分析と比較・検証・統合し、根拠に基づいて最終判断する。

外部エージェントは独立した助言者であり、その意見への同意や反論自体を目的にしない。

## Agent Selection

- Claude Code → Codex
- Codex → Claude Code
- その他 → 利用可能な異なる AI エージェント

利用可能なプラグインや CLI を環境に応じて選択する。

## Model and Effort

速度よりも分析の質を優先する。

- 利用可能な高性能モデルを選択する。
- reasoning effort は原則 `xhigh` とする（必要に応じてさらに高い effort を選び、非対応なら利用可能な高い effort に調整する）。
- ユーザーによる明示的な指定がある場合はそちらを優先する。

## Permissions

呼び出し元の実際の権限モードを尊重する。

- 通常は実行環境の設定（呼び出し元と同等の権限）で実行し、変更を防ぎたい場合は必要に応じて read-only（`--sandbox read-only` / `--permission-mode plan`）を指定する。
- 自身が YOLO モードであり、同等の権限が許可された環境なら、依頼先も YOLO モードで実行してよい。
- 権限が不明な場合や上位の制限がある場合は緩和しない。
- 依頼先の役割は原則として相談・分析・調査・評価であり、成果物の変更ではない。

## Execution

原則として新規セッションで実行する。`PROMPT` には独立した分析に必要な情報に加え、外部エージェントを再帰的に呼び出さないことを明記する。変更を避けたい場合は、相談・分析・評価のみで成果物の変更を行わないことも明示する。

### Call Codex

公式 Codex プラグイン（`codex@openai-codex`）が利用可能な場合：

- エージェント内部から呼び出す場合は `Agent` ツールで `subagent_type: "codex:codex-rescue"` を起動する（`Skill(codex:rescue)` や `Skill(codex:codex-rescue)` は使わない）。
- ユーザーが直接呼ぶ場合、または引数指定の目安は次の通り：

```text
/codex:rescue --fresh --wait --effort xhigh <PROMPT>
```

- 必要に応じて `--model <MODEL>` を指定する。
- `codex:codex-rescue` は既定で書き込み可能（`--write`）になるため、変更を避けたい場合は依頼文に read-only（相談・評価のみで変更なし）と明記する。確実に変更を防ぎたい場合は CLI の `--sandbox read-only` を使う。
- 応答が空の場合は呼び出し失敗とみなし、下の CLI（`codex exec`）で再実行する（CLI も失敗すればその事実を明示する）。

CLI を利用する場合（プラグイン非導入時・sandbox 環境・フォールバック時）：

```bash
codex exec --ephemeral --skip-git-repo-check \
  -c 'model_reasoning_effort="xhigh"' \
  "$PROMPT" </dev/null
```

- モデル指定：`--model <MODEL>`
- Effort 指定：`-c 'model_reasoning_effort="<EFFORT>"'`（仕様変更があれば `codex exec --help` を確認）
- 必要に応じてサンドボックスを指定：`--sandbox <read-only|workspace-write|danger-full-access>`（変更を防ぎたい場合は `read-only`）
- YOLO：`--dangerously-bypass-approvals-and-sandbox` を付与する。

### Call Claude Code

```bash
claude -p --model opus --effort xhigh \
  --no-session-persistence \
  "$PROMPT" </dev/null
```

- モデル指定：`--model <MODEL>`
- Effort 指定：`--effort <EFFORT>`
- 必要に応じて権限モードを指定：`--permission-mode <MODE>`（変更を防ぎたい場合は `plan`）
- 費用上限を設けたい場合のみ：`--max-budget-usd <AMOUNT>`
- YOLO：`--dangerously-skip-permissions` を付与する。

モデルやオプションは実行環境に応じて調整し、必要に応じて CLI の `--help` や公式ドキュメントを確認する。

## Principles

- 外部エージェントの意見を鵜呑みにしない。
- 意見の一致を正しさの証明とみなさない。
- 無理に問題や反論を作り出させない。
- 不必要な機密情報を共有しない。
- 依頼先に外部エージェントの再帰的な呼び出しを禁止する。
- 自身が外部エージェントから相談を受けている場合は使用しない。
- 不必要な反復を避け、有益な場合のみ追加相談を行う。
- 呼び出しに失敗した場合（認証・サンドボックス制約など）は、その事実を明示する。

得られた意見を自分の分析と統合し、ユーザーにとって最も有益な形で回答する。
