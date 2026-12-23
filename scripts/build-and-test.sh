#!/usr/bin/env bash
# build-and-test.sh builds the plugin, checks that each generated folder is what it writes, and runs every generated
# query: example/ against PostgreSQL, example-sqlite/ in memory.
#
#   bash scripts/build-and-test.sh                  the checks
#   bash scripts/build-and-test.sh mutants [TEXT]   the same tests against each deliberate bug in scripts/mutants.txt,
#                                                    or only those described with TEXT
#
# PostgreSQL is a throwaway container, or whatever DATABASE_URL names. Its tables are emptied.
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
source "$root/scripts/versions.sh"
if ! has_blood || ! has_sqlc; then
	echo "needs Blood $BLOOD_VERSION and sqlc $SQLC_VERSION: bash scripts/setup.sh" >&2
	exit 1
fi

# A kept verdict would say what the database answered last time.
export BLOOD_NO_VERDICT_CACHE=1
export BLOOD_TEST_TIMEOUT_MS=${BLOOD_TEST_TIMEOUT_MS:-60000}

start_postgres() {
	if [[ -n ${DATABASE_URL:-} ]]; then
		psql "$DATABASE_URL" -q -v ON_ERROR_STOP=1 <"$root/example/schema.sql"
		return
	fi
	container=$(docker run -d --rm -e POSTGRES_PASSWORD=postgres -p 127.0.0.1::5432 postgres:18-alpine)
	trap 'docker stop -t 0 "$container" >/dev/null' EXIT
	# The image starts a first server on its socket only, to initialise. Asking over TCP waits for the second.
	until docker exec "$container" pg_isready -q -h 127.0.0.1; do sleep 0.2; done
	docker exec -i "$container" psql -q -v ON_ERROR_STOP=1 -U postgres <"$root/example/schema.sql"
	DATABASE_URL="postgres://postgres:postgres@$(docker port "$container" 5432/tcp)/postgres?sslmode=disable"
	export DATABASE_URL
}

# build FOLDER: builds the plugin of the checkout in FOLDER.
build() (
	cd "$1"
	mkdir -p target
	blood pkg fetch
	blood build sqlc_gen_blood.main --release -o target/sqlc-gen-blood
)

# each_example FOLDER COMMAND...: runs a command in every example of the checkout in FOLDER.
each_example() {
	local folder=$1 example
	shift
	for example in example example-sqlite; do (cd "$folder/$example" && "$@") || return; done
}

# A debug build of the tests doesn't link against Blood 0.0.19's precompiled std outside Blood's own repo.
run_tests() (
	cd "$1"
	blood check && blood test --release
)

case ${1:-all} in
all)
	build "$root"
	each_example "$root" sqlc diff
	start_postgres
	run_tests "$root"
	;;
mutants)
	start_postgres
	copy=$(mktemp -d)
	missed=0
	total=0
	# One copy of the working tree, without what git ignores. It is reused, so each bug only recompiles what it touches.
	# Copying it again undoes a bug and what the bug generated.
	reset_copy() { git -C "$root" ls-files -z --cached --others --exclude-standard | (cd "$root" && xargs -0 cp --parents -t "$copy"); }
	reset_copy
	# Without a bug the copy has to pass, or every bug below would look caught.
	if ! { build "$copy" && each_example "$copy" sqlc generate && run_tests "$copy"; } >"$copy/none.log" 2>&1; then
		echo "the tests fail before any bug is added" >&2
		cat "$copy/none.log" >&2
		exit 1
	fi
	while IFS=$'\t' read -r file from to why; do
		[[ -z $file || $file == \#* || $why != *"${2:-}"* ]] && continue
		total=$((total + 1))
		target=$copy/$file
		text=$(<"$root/$file")
		if [[ $text != *"$from"* ]]; then
			echo "STALE   $why: \`$from\` is not in $file" >&2
			exit 1
		fi
		printf '%s\n' "${text/"$from"/"$to"}" >"$target"
		if ! build "$copy" >"$copy/$total.log" 2>&1; then
			echo "BROKEN  $why: the plugin no longer compiles" >&2
			cat "$copy/$total.log" >&2
			exit 1
		fi
		# The generated text changing isn't counted: only a failing compile or test shows that the bug matters.
		if each_example "$copy" sqlc generate >>"$copy/$total.log" 2>&1 && run_tests "$copy" >>"$copy/$total.log" 2>&1; then
			echo "MISSED  $why"
			missed=$((missed + 1))
		else
			echo "caught  $why"
		fi
		reset_copy
	done <"$root/scripts/mutants.txt"
	echo "$((total - missed)) of $total caught; logs in $copy"
	[[ $missed == 0 ]]
	;;
*)
	echo "usage: build-and-test.sh [mutants [TEXT]]" >&2
	exit 2
	;;
esac
