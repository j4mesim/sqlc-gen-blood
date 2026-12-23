#!/usr/bin/env bash
# setup.sh installs the pinned Blood and sqlc into target/tools, where build-and-test.sh looks first. A tool whose version
# already matches is left alone. PostgreSQL and MySQL need Docker, or a DATABASE_URL and MYSQL_URL of your own.
#
#   bash scripts/setup.sh
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
source "$root/scripts/versions.sh"

if [[ $(uname -sm) != "Linux x86_64" ]]; then
	echo "setup.sh only knows Linux x86_64; install Blood $BLOOD_VERSION and sqlc $SQLC_VERSION yourself" >&2
	exit 1
fi

# fetch URL SHA256 FOLDER: downloads an archive, checks it and unpacks it.
fetch() {
	local archive
	archive=$(mktemp)
	curl -fsSL -o "$archive" "$1"
	echo "$2  $archive" | sha256sum -c --quiet
	mkdir -p "$3"
	tar xzf "$archive" -C "$3"
}

if ! has_blood; then
	fetch "https://github.com/anomalyco/blood/releases/download/v$BLOOD_VERSION/blood-$BLOOD_VERSION-linux-x86_64.tar.gz" \
		"$BLOOD_SHA256" "$root/target/tools/blood"
fi
if ! has_sqlc; then
	fetch "https://github.com/sqlc-dev/sqlc/releases/download/v$SQLC_VERSION/sqlc_${SQLC_VERSION}_linux_amd64.tar.gz" \
		"$SQLC_SHA256" "$root/target/tools/sqlc"
fi
has_blood && has_sqlc
command -v clang >/dev/null || echo "missing clang 16 or newer, which Blood links with" >&2
command -v docker >/dev/null || echo "missing Docker; without it, set DATABASE_URL and MYSQL_URL to databases that may be wiped" >&2
