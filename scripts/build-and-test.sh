#!/usr/bin/env bash
# build-and-test.sh builds the plugin, checks that each generated folder is what it writes, and runs every generated
# query: example/ against PostgreSQL, example-mysql/ against MySQL, example-sqlite/ in memory.
#
#   bash scripts/build-and-test.sh                  the checks
#   bash scripts/build-and-test.sh mutants [TEXT]   the same tests against each deliberate bug in scripts/mutants.txt,
#                                                    or only those described with TEXT
#   PART=2/4 bash scripts/build-and-test.sh mutants  only every fourth bug, from the second, to share them between machines
#
# PostgreSQL and MySQL are throwaway containers. DATABASE_URL names a PostgreSQL to use instead, and MYSQL_URL a MySQL
# that already has example-mysql/schema.sql. Their tables are emptied.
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

containers=()
trap '((${#containers[@]} == 0)) || docker stop -t 0 "${containers[@]}" >/dev/null' EXIT

start_postgres() {
	if [[ -n ${DATABASE_URL:-} ]]; then
		psql "$DATABASE_URL" -q -v ON_ERROR_STOP=1 <"$root/example/schema.sql"
		return
	fi
	local container
	container=$(docker run -d --rm -e POSTGRES_PASSWORD=postgres -p 127.0.0.1::5432 postgres:18-alpine)
	containers+=("$container")
	# The image starts a first server on its socket only, to initialise. Asking over TCP waits for the second.
	until docker exec "$container" pg_isready -q -h 127.0.0.1; do sleep 0.2; done
	docker exec -i "$container" psql -q -v ON_ERROR_STOP=1 -U postgres <"$root/example/schema.sql"
	DATABASE_URL="postgres://postgres:postgres@$(docker port "$container" 5432/tcp)/postgres?sslmode=disable"
	export DATABASE_URL
}

start_mysql() {
	if [[ -n ${MYSQL_URL:-} ]]; then return; fi
	local container
	# Blood's driver can't use MySQL's default password check without TLS.
	container=$(docker run -d --rm -e MYSQL_ROOT_PASSWORD=root -e MYSQL_DATABASE=shop -p 127.0.0.1::3306 mysql:8.4 --mysql-native-password=ON)
	containers+=("$container")
	# This image also starts a first server without TCP.
	until docker exec -e MYSQL_PWD=root "$container" mysql -h 127.0.0.1 -e "select 1" >/dev/null 2>&1; do sleep 0.5; done
	docker exec -e MYSQL_PWD=root "$container" mysql -e "create user shop identified with mysql_native_password by 'shop'; grant all on shop.* to shop"
	docker exec -i -e MYSQL_PWD=root "$container" mysql shop <"$root/example-mysql/schema.sql"
	export MYSQL_URL="mysql://shop:shop@$(docker port "$container" 3306/tcp)/shop?sslmode=disable"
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
	for example in example example-sqlite example-mysql; do (cd "$folder/$example" && "$@") || return; done
}

# With one worker, because more run the tests at the same time and they share one database.
run_tests() (
	cd "$1"
	blood check && BLOOD_JOBS=1 blood test --release && cd example-mysql && blood pkg fetch && blood check && BLOOD_JOBS=1 blood test --release
)

case ${1:-all} in
all)
	build "$root"
	each_example "$root" sqlc diff
	start_postgres
	start_mysql
	run_tests "$root"
	;;
mutants)
	part=${PART:-1/1}
	if [[ ! $part =~ ^([1-9][0-9]*)/([1-9][0-9]*)$ ]] || ((BASH_REMATCH[1] > BASH_REMATCH[2])); then
		echo "PART is like 2/4, not $part" >&2
		exit 2
	fi
	part_number=${BASH_REMATCH[1]}
	parts=${BASH_REMATCH[2]}
	start_postgres
	start_mysql
	copy=$(mktemp -d)
	missed=0
	total=0
	matched=0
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
		matched=$((matched + 1))
		(((matched - part_number) % parts == 0)) || continue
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
