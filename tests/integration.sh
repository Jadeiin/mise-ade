#!/usr/bin/env bash
set -euo pipefail

config=${MISE_CONFIG_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/mise}
scratch=$(mktemp -d)
fixture_server=
cleanup() {
    if [[ -n "$fixture_server" ]]; then kill "$fixture_server" 2>/dev/null || true; fi
    rm -rf -- "$scratch"
}
trap cleanup EXIT

assert_failure() {
    if "$@"; then
        printf 'Unexpected success: %s\n' "$*" >&2
        return 1
    fi
}

test ! -e "$config/config.toml"
test ! -e "$config/config.local.toml"
test ! -e "$config/miserc.local.toml"
systemctl --user show-environment >/dev/null

# The fixture has to go through the configured local mirror both times.
for version in 1.0.0 1.1.0; do
    printf '#!/bin/sh\nprintf "%%s\\n" "%s"\n' "$version" > "$scratch/fixture-$version"
done
printf '%s\n' 1.0.0 > "$scratch/versions.txt"
python3 -u -m http.server 0 --bind 127.0.0.1 --directory "$scratch" >"$scratch/http.log" 2>&1 &
fixture_server=$!
for ((attempt = 0; attempt < 50; attempt++)); do
    mirror_port=$(sed -nE 's/.* port ([0-9]+) .*/\1/p' "$scratch/http.log")
    [[ -n "$mirror_port" ]] && break
    sleep 0.1
done
test -n "$mirror_port"

cat > "$config/config.toml" <<'EOF'
[settings]
fetch_remote_versions_cache = "0s"
registry_floating = false
upgrade.prune_after = "20s"

[tools."http:ade-ci-fixture"]
version = "1"
url = "http://ade-download.invalid/fixture-{{ version }}"
version_list_url = "http://ade-download.invalid/versions.txt"
bin = "ade-ci-fixture"
format = "raw"
auto_update = true

[bootstrap.services.unrelated-portable]
builtin = "history-watch"

[bootstrap.linux.systemd.units.unrelated-linux]
exec_start = "/bin/sleep infinity"
EOF
printf 'env = ["ade-t3"]\n' > "$config/miserc.local.toml"
printf '[vars]\nt3_port = 13773\n' > "$config/config.local.toml"
printf "MISE_URL_REPLACEMENTS='{\"http://ade-download.invalid/\":\"http://127.0.0.1:%s/\"}'\n" "$mirror_port" > "$config/install.env"
printf 'UV_DEFAULT_INDEX=https://runtime.invalid/simple/\n' > "$config/runtime.env"

mkdir "$scratch/project"
cat > "$scratch/project/mise.toml" <<'EOF'
[tools."http:project-only"]
version = "1.0.0"
url = "http://127.0.0.1:1/project-only"
EOF

cd /
mise run --skip-tools ade:plan
assert_failure mise where http:ade-ci-fixture@1.0.0
(
    cd "$scratch/project"
    mise run --skip-tools ade:deploy --tools-only
)
old_install=$(mise where http:ade-ci-fixture@1.0.0)
test "$("$old_install/ade-ci-fixture")" = 1.0.0

updater=dev.mise.mise-tool-update.service
t3_unit=dev.mise.ade-t3.service
assert_failure systemctl --user is-active --quiet "$updater" "$t3_unit"

drop_in=${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user/$t3_unit.d
mkdir -p "$drop_in"
printf '[Service]\nRestart=always\n' > "$drop_in/override.conf"
mise run --skip-tools ade:deploy
for service in unrelated-portable unrelated-linux; do
    assert_failure systemctl --user cat "dev.mise.$service.service"
done

# Exercise the discovery helper used by the T3 desktop SSH launcher.
t3_binary=$(mise where github:pingdotgg/t3code)/t3
t3_pid=$(systemctl --user show -p MainPID --value "$t3_unit")
runtime_file=$HOME/.t3/userdata/server-runtime.json
for ((attempt = 0; attempt < 50; attempt++)); do
    [[ -s "$runtime_file" ]] && break
    sleep 0.1
done
test "$("$t3_binary" __ssh-helper runtime-port "$runtime_file")" = "$t3_pid 13773"
curl -fsS --noproxy '*' http://127.0.0.1:13773/.well-known/t3/environment >/dev/null
test "$(systemctl --user show -p Restart --value "$t3_unit")" = always
tr '\0' '\n' < "/proc/$t3_pid/environ" | grep -Fx 'UV_DEFAULT_INDEX=https://runtime.invalid/simple/'

printf 'env = ["ade-t3", "tool-update"]\n' > "$config/miserc.local.toml"
printf '%s\n' 1.0.0 1.1.0 > "$scratch/versions.txt"
mise run --skip-tools ade:deploy
systemctl --user is-active --quiet "$updater"
test -d "$old_install"
for ((attempt = 0; attempt < 80; attempt++)); do
    if mise where http:ade-ci-fixture@1.1.0 >/dev/null 2>&1; then break; fi
    sleep 0.2
done
new_install=$(mise where http:ade-ci-fixture@1.1.0)
test "$("$new_install/ade-ci-fixture")" = 1.1.0
test -d "$old_install"
for ((attempt = 0; attempt < 150; attempt++)); do
    mise config ls >/dev/null
    [[ ! -e "$old_install" ]] && break
    sleep 0.2
done
test ! -e "$old_install"

mise run --skip-tools ade:deploy
test "$(systemctl --user show -p MainPID --value "$t3_unit")" = "$t3_pid"
mise run --skip-tools ade:restart t3
test "$(systemctl --user show -p MainPID --value "$t3_unit")" != "$t3_pid"
printf 'env = []\n' > "$config/miserc.local.toml"
mise bootstrap services remove ade-t3 --yes
mise bootstrap services remove mise-tool-update --yes
assert_failure systemctl --user is-active --quiet "$t3_unit" "$updater"
test -d "$HOME/.t3/userdata"
