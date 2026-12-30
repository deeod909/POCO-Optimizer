$ErrorActionPreference='Stop'
$root="$pwd"
$config=@{repo='example/Private';id='123'}
$allowed=@((Get-Content app.ps1 -Encoding UTF8|Where-Object {$_ -like 'com.*|*'})|ForEach-Object {$_.Split('|')[0]})
$base="$root/local"
$events=[Collections.Concurrent.ConcurrentQueue[string]]::new()
$flag=[hashtable]::Synchronized(@{stop=$false;root=$root;base=$base;allowed=$allowed})
. ./usb.ps1
$bound=Device-Key 'test-serial'
$flag.verified=$bound
$src=[IO.File]::ReadAllText("$root/dot.ps1")
[IO.File]::WriteAllText("$root/request.json",'{"schema":"poco.job.v1","id":"sim-session","action":"inspect","profile":"full"}')
$dotRun=[powershell]::Create()
[void]$dotRun.AddScript($src).AddArgument($root).AddArgument($config).AddArgument('github_pat_dummy').AddArgument($flag).AddArgument($events).AddArgument($allowed).AddArgument($base).AddArgument($bound)
$dotJob=$dotRun.BeginInvoke()
for($i=0;$i -lt 100;$i++){
 if($dotJob.IsCompleted -or ($events -like 'Результат отправлен*')){break}
 Start-Sleep -Milliseconds 100
}
$flag.stop=$true
[void]$dotRun.EndInvoke($dotJob)
$events
if($dotRun.Streams.Error.Count){throw $dotRun.Streams.Error[0]}
$dotRun.Dispose()
if((Get-Content result.json -Raw|ConvertFrom-Json).id -ne 'sim-session'){throw 'Full session failed'}
$old=./exchange.ps1 $config github_pat_dummy check '' '' $allowed $root
if($old -notmatch 'приватный'){throw $old}
'Full session OK'
