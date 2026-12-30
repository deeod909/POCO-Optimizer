set -eu
cd "$(dirname "$0")/.."
s=$(mktemp -d)
cp app/templates/profiles.json app/*.ps1 tests/{server.py,sim.ps1,session.ps1} "$s/"
mkdir "$s/platform-tools"
cp tests/adb "$s/platform-tools/adb.exe"
chmod +x "$s/platform-tools/adb.exe"
exe=${PWSH:-pwsh}
cd "$s"
echo "$s"
sed -i 's@https://api.github.com@http://127.0.0.1:18670@' github.ps1
printf '{"id":"idle"}' >result.json
echo test-serial >serial
echo 1.0 >motion
echo 0 >pkg
python server.py 2>requests &
pid=$!
trap 'kill $pid' EXIT
"$exe" -nop -file sim.ps1
"$exe" -nop -file session.ps1
