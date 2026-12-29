# The tools this repo is built and tested with. Sourced by the other scripts.
BLOOD_VERSION=0.0.26
BLOOD_SHA256=48d8559540831112ae35d5699db990eec5176566eee8e3ac29505fd34e62c1e6
SQLC_VERSION=1.31.1
SQLC_SHA256=497ae4fcdfa64c5b0c311ffe4c2bd991e43991e82e5367792ed78bc2dca27354

export PATH="$root/target/tools/blood:$root/target/tools/sqlc:$HOME/.blood/bin:$PATH"

has_blood() { [[ $(blood --version 2>/dev/null) == "blood $BLOOD_VERSION "* ]]; }
has_sqlc() { [[ $(sqlc version 2>/dev/null) == "v$SQLC_VERSION" ]]; }
