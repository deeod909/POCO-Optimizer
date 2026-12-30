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
$src=$src.Substring(0,$src.LastIndexOf("try{`n [void][IO.Directory]"))
. ([scriptblock]::Create($src)) $root $config github_pat_dummy $flag $events $allowed $base $bound
[void][IO.Directory]::CreateDirectory($path)
function request($id,$action='inspect',$modules=@(),$package=$null){
 $j=@{schema='poco.job.v1';id="sim-$id";action=$action;modules=$modules}
 if($package){$j.package=$package}
 [IO.File]::WriteAllText("$root/request.json",($j|ConvertTo-Json))
}
function expect($status){
 $r=Get-Content result.json -Raw|ConvertFrom-Json
 if($r.status -cne $status -or $r.id -ne (Get-Content request.json -Raw|ConvertFrom-Json).id){throw "Unexpected result $($r|ConvertTo-Json)"}
 Write-Host "$($r.id) $status"
}
function reject($tag){
 try{Tick;throw 'accepted'}catch{if($_.Exception.Message -ne $tag){throw};Write-Host "rejected $tag"}
}
function choice($id,$yes){
 $p=[powershell]::Create()
 [void]$p.AddScript('param($f,$id,$yes);for($i=0;$i -lt 200;$i++){if($f.decision -eq "wait"){$f.decision=if($yes){"yes-sim-$id"}else{"no"};return};Start-Sleep -Milliseconds 10}').AddArgument($flag).AddArgument($id).AddArgument($yes)
 $t=$p.BeginInvoke()
 Tick
 [void]$p.EndInvoke($t);$p.Dispose()
}
request full inspect @('system','battery','cpu','memory','storage','packages','services','network')
Tick
expect completed
$r=Get-Content result.json -Raw|ConvertFrom-Json
if($r.data.cpu.totalPercent -ne 17.2 -or $r.data.network.txBytes -ne 700 -or $r.data.battery.level -ne 75 -or $r.data.packages.'com.miui.analytics' -ne 'enabled' -or $r.data.services.observed -notcontains 'com.miui.analytics'){throw 'metrics'}
Copy-Item result.json sample-result.json
$before=(Get-Content calls.log).Count
Tick
$script:memorySha=''
Tick
if((Get-Content calls.log).Count -ne $before){throw 'duplicate'}
request badjob inspect @('shell')
reject FORMAT
request badjob2 disable @() 'android'
reject FORMAT
request badjob3 inspect @('battery')
New-Item stale|Out-Null;reject STALE;Remove-Item stale
New-Item public|Out-Null;reject PRIVATE;Remove-Item public
Set-Content serial other
Tick;expect device_unavailable
Set-Content serial test-serial
request netretry inspect @('memory')
New-Item forbidden|Out-Null;reject HTTP403-PERM;Remove-Item forbidden
$before=(Get-Content calls.log).Count
New-Item limit|Out-Null;reject HTTP403-LIMIT;Remove-Item limit
Tick;expect completed
if((Get-Content calls.log).Count -ne $before){throw 'repeat collection'}
[IO.File]::WriteAllText("$root/request.json",'{"schema":"poco.job.v1","id":"sim-profile","action":"inspect","profile":"quick"}')
Tick;expect completed
$r=Get-Content result.json -Raw|ConvertFrom-Json
if($r.data.cpu -or !$r.data.system){throw 'scope'}
request refuse disable @() 'com.miui.analytics'
choice refuse $false;expect declined
if((Get-Content calls.log) -match 'pm disable|settings put'){throw 'unexpected writes'}
request allow disable @() 'com.miui.analytics'
choice allow $true;expect completed
request undo restore @() 'com.miui.analytics'
choice undo $true;expect completed
request half window_half
choice half $true;expect completed
request restore window_restore
choice restore $true;expect completed
if((Get-Content motion) -ne '1.0' -or (Get-Content pkg) -ne '0'){throw 'restore'}
'End-to-end OK'
