# The tools this repo is built and tested with. Sourced by the other scripts.
BLOOD_VERSION=0.0.22
BLOOD_SHA256=f2189452575967f00d754e8a9c67dc6a915f9d8e8110b65514dcf52547e20b7b
SQLC_VERSION=1.31.1
SQLC_SHA256=497ae4fcdfa64c5b0c311ffe4c2bd991e43991e82e5367792ed78bc2dca27354

export PATH="$root/target/tools/blood:$root/target/tools/sqlc:$HOME/.blood/bin:$PATH"

has_blood() { [[ $(blood --version 2>/dev/null) == "blood $BLOOD_VERSION "* ]]; }
has_sqlc() { [[ $(sqlc version 2>/dev/null) == "v$SQLC_VERSION" ]]; }
