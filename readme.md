# Dotfiles

## Installation

### Remote Install

Requires zsh, curl, and Git.

```shell
curl -sSL https://raw.githubusercontent.com/eycjur/dotfiles/main/remote-install.sh | zsh

```

### Mac

```shell
brew install git neovim vim
git clone https://github.com/eycjur/dotfiles.git ~/dotfiles
~/dotfiles/install.sh

```

### Linux

```shell
sudo apt update && sudo apt install -y curl git neovim vim zsh
chsh -s /bin/zsh
git clone https://github.com/eycjur/dotfiles.git ~/dotfiles
~/dotfiles/install.sh

```

### Docker

```Dockerfile
RUN apt-get update && apt-get install -y sudo curl ca-certificates git neovim vim zsh
ADD https://api.github.com/repos/eycjur/dotfiles/git/refs/heads/main version.json
RUN git clone https://github.com/eycjur/dotfiles.git ~/dotfiles && \
    ~/dotfiles/install.sh
CMD ["/bin/zsh"]
```

### Dev Container

Add the following to user settings.json  

```json
{
    "dotfiles.repository": "https://github.com/eycjur/dotfiles.git",
    "dotfiles.targetPath": "~/dotfiles",
    "dotfiles.installCommand": "install.sh",
}
```

## スキルの管理

`install.sh` は [skm](https://github.com/eycjur/skm) がなければ公式インストーラーで導入し、
`skm install -g` で `.skm-lock.json` の内容を `~/.{agents,claude,codex,cursor,grok}/skills` に復元します。
`~/.config/skm/dotfiles` はこのリポジトリへのリンクです。

`skm` は既定で現在のディレクトリを対象にします。dotfiles で共有するスキルには `-g` を付けます。

```sh
skm list -g
skm add -g owner/repo -s skill-name
skm add -g ~/.config/skm/dotfiles/skills
skm update -g skill-name
skm remove -g skill-name
```

`.config/skm/config.json` の `agents` を変更したら `skm sync -g` で配置先を反映します。
追加・更新・削除や配置先の変更後は `.skm-lock.json` もコミットします。
登録済みのローカルスキルは `skills/` を編集するとすぐに反映されます。

`skm validate -g --ai スキル名` で Codex CLI による検証もできます。
対象のスキルと配下のテキストが Codex に送られるため、実行前に内容を確認してください。
スキル名を省略すると全件が対象です。

## エージェントの監視

`ccps` で Claude Code、`cdps` でローカルの Codex を監視できます。
通常は3秒ごとに更新し、パイプに渡す場合と `-1` を付けた場合は1回だけ表示します。

```sh
ccps -1
cdps -a -v
```

`-a` は終了済みの履歴も表示し、`-v` は補足とシェル出力を長めに表示します。
`cdps` は Python 3.10 以降と `lsof` を使い、Codex のローカル履歴を参照します。
実行開始が履歴に記録されないシェルは、終了後に `-a` で確認できます。

## Customization

There are some files that are not tracked by git. You can customize them as you like.

> [!WARNING]
> `.gitconfig.local` is not tracked. Copy the sample file and set your own `name` and `email`:
>
> ```shell
> cp ~/dotfiles/.gitconfig.local.sample ~/dotfiles/.gitconfig.local
> ```

- ~/dotfiles/.zsh/custom.zsh
- ~/dotfiles/.gitconfig.local
