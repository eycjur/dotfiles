# Dotfiles

## Installation

### Remote Install

This command is only required for zsh and curl.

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
sudo apt update && sudo apt install -y git neovim vim zsh
chsh -s /bin/zsh
git clone https://github.com/eycjur/dotfiles.git ~/dotfiles
~/dotfiles/install.sh

```

### Docker

```Dockerfile
RUN apt-get update && apt-get install -y sudo git neovim vim zsh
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
