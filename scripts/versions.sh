# The tools this repo is built and tested with. Sourced by the other scripts.
BLOOD_VERSION=0.0.25
BLOOD_SHA256=0c5e90877eda2a174500dbe02f37b35b0c5e771a7e60919b3eb42cb517fd7e84
SQLC_VERSION=1.31.1
SQLC_SHA256=497ae4fcdfa64c5b0c311ffe4c2bd991e43991e82e5367792ed78bc2dca27354

export PATH="$root/target/tools/blood:$root/target/tools/sqlc:$HOME/.blood/bin:$PATH"

has_blood() { [[ $(blood --version 2>/dev/null) == "blood $BLOOD_VERSION "* ]]; }
has_sqlc() { [[ $(sqlc version 2>/dev/null) == "v$SQLC_VERSION" ]]; }
