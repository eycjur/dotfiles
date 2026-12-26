---
name: second-opinion
description: 難解な問題、重要な設計・意思決定、行き詰まり、独立したレビュー・検証、または文章の推敲・改善が必要なときに、自分とは異なる AI エージェント（Codex / Claude Code / Gemini）から中立的なセカンドオピニオンを取得する。単純な作業や軽微な確認では使用しない。
---

# Second Opinion

## Purpose

異なる AI エージェントの専門性・視点・推論を活用し、問題解決・意思決定・成果物（文章を含む）の品質を高める。

難しい問題、行き詰まり、重要な判断、独立したレビュー、仮説の検証、多角的な分析、文章の推敲など、他モデルの意見が有益な場合に使用する。単純な作業や軽微な確認では使用しない。

## Agent Selection

自身とは異なるモデル系列を優先し、課題の性質・各モデルの得意分野・環境での利用可能性に応じて選択する。

- **Codex**: 難しい問題、深い推論、複雑な分析、論理的な検証、問題解決、厳密なレビュー。
- **Claude**: 自律性の高い調査、探索、検証、曖昧な課題の具体化、多段階の作業、試行錯誤。
- **Gemini**: 自然な日本語、文章の推敲、表現の改善、文体・ニュアンス・読みやすさの評価、別視点からの分析。

CLI の優先順と使い分け：

- Gemini の呼び出しは **`grok > agy`** を優先する（`grok` が利用可能な場合は `grok models` から Gemini 系の高性能モデルを `--model` 指定して実行し、`grok` が未導入・利用不可の場合に `agy` を使う）。
- 未導入や利用不可の CLI はスキップし、利用可能な異なるエージェントを選ぶ。
- 上記の役割は目安であり固定ではない。モデルの進化や課題との相性に応じて判断する。
- 通常は外部エージェント 1 つに相談する。特に難しい問題や重要な評価では、複数エージェントへ並列に独立した意見を求めてよい。

## Approach

- 必要な背景・目的・制約・参照資料を共有する。
- 原則として自分の結論を先に伝えず、独立した分析を求める。
- 既存の結論や成果物を評価させる場合も、誘導的な依頼を避ける。
- 根拠、前提、見落とし、代替案、リスク、不確実性を検討させる。
- 無理に問題や反論を作り出させない。
- 外部エージェントの意見を鵜呑みにせず、意見の一致を正しさの証明とみなさない。
- 不必要な機密情報や個人情報は共有しない。
- 依頼先には外部エージェントの再帰的な呼び出しを禁止する。自身が外部エージェントから相談を受けている場合も使用しない。
- 不必要な反復を避け、有益な場合のみ追加相談を行う。
- 呼び出しに失敗した場合（認証・サンドボックス制約・未導入など）はその事実を明示し、結果を捏造しない。

得られた意見を自分の分析と比較・検証・統合し、根拠に基づいて最終判断・回答を行う。

## Execution

原則として新規セッションで実行する。`PROMPT` には独立した分析に必要な情報に加え、外部エージェントを再帰的に呼び出さないことを明記する。変更を避けたい場合は、相談・分析・評価のみで成果物の変更を行わないことも明示する。

### Model and Effort

速度よりも分析の質を優先する。

- 利用可能な高性能モデルを選択する。
- reasoning effort は原則 `xhigh` とする（必要に応じてさらに高い effort を選び、非対応なら利用可能な高い effort に調整する）。
- ターン数や実行時間は原則制限せず、十分な実行時間を確保して結果を待つ。
- ユーザーによる明示的な指定がある場合はそちらを優先する。

### Permissions

呼び出し元の実際の権限モードを尊重する。

- 通常は実行環境の設定（呼び出し元と同等の権限）で実行し、変更を防ぎたい場合は必要に応じて read-only / plan モードを指定する。
- 自身が YOLO モードであり、同等の権限が許可された信頼できる環境なら、依頼先も YOLO モードで実行してよい。
- 権限が不明な場合や上位の制限がある場合は緩和しない。
- 依頼先の役割は原則として相談・分析・調査・評価・改善案の提示であり、成果物の変更や外部操作は依頼された範囲に限る。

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

### Call Gemini

`grok` を第1優先とし、利用できない場合に `agy` を使う（`grok > agy`）。いずれも `models` で Gemini 系の高性能モデルを確認して `--model` に明示指定する。

#### 1. Grok Build CLI（`grok`・優先）

```bash
grok -p "$PROMPT" --model "$GEMINI_MODEL" \
  --effort xhigh --no-memory </dev/null
```

- モデル確認：`grok models`（Gemini 系の高性能モデルを選択して `--model` に指定）
- Effort 指定：`--effort <EFFORT>`
- 必要に応じてサンドボックスを指定：`--sandbox <PROFILE>`（変更を防ぎたい場合は `read-only`）
- ターン制限が必要な場合のみ：`--max-turns <N>`
- YOLO：`--always-approve --sandbox off`（または `--yolo`）を付与する。

#### 2. Antigravity CLI（`agy`・フォールバック）

`grok` が未導入・利用不可の場合に使用する。

```bash
agy -p "$PROMPT" --model "$GEMINI_MODEL" \
  --effort xhigh </dev/null
```

- モデル確認：`agy models`（Gemini 系の高性能モデルを選択して `--model` に指定）
- Effort 指定：`--effort <EFFORT>`（または対応するモデル名）
- 変更を防ぎたい場合：`--mode plan --sandbox` を付与する。
- YOLO：`--dangerously-skip-permissions` を付与する。

### Notes

- `$PROMPT` は依頼文、`$GEMINI_MODEL` は `models` で確認した Gemini 系モデル名。
- モデル名やオプションは実行環境に応じて調整し、必要に応じて各 CLI の `--help` や公式ドキュメントを確認する。
