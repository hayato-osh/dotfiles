# ssh 設定

ssh は Secure Enclave の鍵ハンドル `~/.ssh/id_secure_enclave` と Apple の `ssh-keychain.dylib` で認証し、マシン固有の設定を先頭の `Include ~/.ssh/config.local` から読む。

## Sub-features

- `identity` 全ホストで IdentityFile が `id_secure_enclave`、SecurityKeyProvider が `/usr/lib/ssh-keychain.dylib`
- `include-first` `Include` がファイル先頭にある (ssh は先勝ち)

## How to get to it (user POV)

- `ssh <host>`、`git push` (ssh リモート)

## Driving it with verify.sh

Preconditions:

- `$V doctor` が `ok:`

- **解決後の設定。** `$V run ssh-config /usr/bin/ssh -F "${VERIFY_ROOT:-$TMPDIR/verify-dotfiles}/run/home/.ssh/config" -G github.com`。`identityfile` と `securitykeyprovider` の行が上の値
- **Include が先頭。** `$V run ssh-include head -1 "${VERIFY_ROOT:-$TMPDIR/verify-dotfiles}/run/home/.ssh/config"`。`Include` で始まる

## Gotchas

- `-F` を外すと ssh は passwd の HOME から実 `~/.ssh/config` を読み、sandbox を見ない
- ssh は nixpkgs でなく `/usr/bin/ssh`。home-path に無い
