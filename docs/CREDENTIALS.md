# Whiteforest credential recovery

Only encrypted `.age` files belong in `secrets/`. The private key and
plaintext stay outside the checkout, including when using `path:` flakes.
This is manual recovery: boot, login and services still use the existing
`/persist` files. Nothing in activation needs a decryption key or GitHub.

Use the pinned `age` tools from a Bash shell in this checkout:

```bash
nix shell .#age --command bash
set -eo pipefail
umask 077
key=/path/on/offline-media/whiteforest.key
age-keygen -pq -o "$key"  # once, on trusted media
recipient=$(age-keygen -y "$key")
[[ $recipient == age1pq1* && $recipient != *$'\n'* ]]
```

Keep a second protected offline copy of the key. `-pq` combines ML-KEM-768
and X25519. Do not add a classical fallback recipient: either recipient
could decrypt the data. Use a trusted copy of the public recipient.

For example, after [provisioning Miniflux](ARCHITECTURE.md#whiteforest-credentials),
seal and verify the existing file before staging it:

```bash
mkdir -p secrets
file=/persist/etc/miniflux/admin.env
out=secrets/miniflux.env.age
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
sudo cat -- "$file" | age -r "$recipient" -o "$tmp/sealed"
age-inspect "$tmp/sealed"
age -d -i "$key" "$tmp/sealed" | sudo cmp -s -- "$file" -
install -m 0600 "$tmp/sealed" "$out"
git add -- "$out"
```

Check that `age-inspect` reports **only** `mlkem768x25519`. The round trip
verifies the key and the original bytes without printing them. Repeat with
distinct output names for other static files (e.g. WireGuard or password
hashes). Never put live tokens, unencrypted files or the identity in Git.
Encryption does not retract secrets in earlier commits or store generations.

To recover Miniflux on an offline replacement with `/mnt/persist` mounted,
verify the checkout revision independently, then decrypt into a private
temporary file **outside the repository**. Do not overwrite existing state:

```bash
mountpoint -q /mnt/persist
dst=/mnt/persist/etc/miniflux/admin.env
sudo install -d -m 0700 /mnt/persist/etc/miniflux
stage=$(sudo mktemp /mnt/persist/etc/miniflux/.restore.XXXXXXXX)
age -d -i "$key" secrets/miniflux.env.age | sudo tee "$stage" >/dev/null
sudo test -s "$stage"
sudo ln -T "$stage" "$dst"
sudo rm -- "$stage"
```

Use the same Bash error and pipe handling as above. If recovery fails,
remove only the temporary file. Before installation check the final file
is root-owned, mode 0600. A credential copy does not restore databases.
