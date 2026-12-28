# The apps are locked in here, because their project is not public. The key is the secret APK_KEY of this repository.
set -euo pipefail
[ -n "${APK_KEY:-}" ] || { echo "BAD  the secret APK_KEY is missing: Settings, Secrets and variables, Actions"; exit 1; }
for f in locked/*.enc; do openssl enc -d -aes-256-cbc -pbkdf2 -iter 200000 -pass env:APK_KEY -in "$f" 2>/dev/null | xz -dc | tar -xf - || { echo "BAD  $f cannot be opened: is the key right?"; exit 1; }; done
sha256sum --quiet -c locked/sums.txt && echo "OK   the apps are the ones that were locked"
