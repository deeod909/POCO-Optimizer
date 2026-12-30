param($root,$config,$secret,$flag,$events,$allowed,$base,$bound)
$ErrorActionPreference='Stop'
. (Join-Path $root 'github.ps1')
. (Join-Path $root 'usb.ps1')
. (Join-Path $root 'metrics.ps1')
$adb=Join-Path $root 'platform-tools/adb.exe'
. (Join-Path $root 'motion.ps1')
$deadline=14
$path=Join-Path $base "Dot5/$($config.id)"
$branch='dot-results-v5'
$memorySha=''
$pending=$null
function notifyUI($msg){$events.Enqueue([string]$msg)}
function epoch {return [DateTimeOffset]::UtcNow.ToUnixTimeSeconds()}
function pauseDot($seconds){
 for($i=0;$i -lt $seconds*5 -and !$flag.stop;$i++){Start-Sleep -Milliseconds 200}
}
function Bind-Phone {
 $script:stage='USB'
 try{
 $s=(readPhone '').Trim()
 if($s -cnotmatch '\A[A-Za-z0-9_.-]{1,128}\z' -or (Device-Key $s) -cne $bound){throw 'DEVICE'}
 $script:selector="-s $s"
 if((readPhone 'am get-current-user').Trim() -ne '0'){throw 'DEVICE'}
 }catch{throw 'DEVICE'}
}
function Read-Doc($file){
 if($file.type -ne 'file' -or $file.encoding -ne 'base64' -or $file.size -gt 16384){throw 'FORMAT'}
 try{return [Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($file.content))|ConvertFrom-Json}catch{throw 'FORMAT'}
}
function Validate-Job($j){
 if($j -isnot [pscustomobject] -or $j.schema -isnot [string] -or $j.schema -cne 'poco.job.v1' -or $j.id -isnot [string] -or $j.id -cnotmatch '\A[a-z0-9][a-z0-9-]{7,60}\z' -or $j.action -isnot [string] -or $j.modules -isnot [array]){throw 'FORMAT'}
 foreach($field in $j.PSObject.Properties.Name){if($field -cnotin 'schema','id','action','modules','package'){throw 'FORMAT'}}
 $kinds='system','battery','memory','storage','cpu','network','packages','services'
 if($j.action -ceq 'idle'){return}
 if($j.action -ceq 'inspect'){
 if($null -ne $j.package -or !$j.modules.Count -or $j.modules.Count -gt 8){throw 'FORMAT'}
 $seen=@{}
 foreach($m in $j.modules){
 if($m -isnot [string] -or $m -cnotin $kinds -or $seen.ContainsKey($m)){throw 'FORMAT'}
 $seen[$m]=1
 }
 }elseif($j.action -cin 'window_half','window_restore'){
 if($j.modules.Count -or $null -ne $j.package){throw 'FORMAT'}
 }elseif($j.action -cin 'disable','restore'){
 if($j.modules.Count -or $j.package -isnot [string] -or $j.package -cnotin $allowed){throw 'FORMAT'}
 }else{throw 'FORMAT'}
}
function Resolve-Profile($request,$revision){
 if($request.PSObject.Properties.Name -ccontains 'profile'){
 if($request.action -cne 'inspect' -or $request.profile -isnot [string] -or $request.profile -cnotin 'full','quick','privacy','performance' -or $request.PSObject.Properties.Name -contains 'modules'){throw 'FORMAT'}
 $def=Read-Doc (Invoke-GitHub "/contents/dot/profiles.json?ref=$revision")
 if($def.schema -cne 'poco.profiles.v1'){throw 'FORMAT'}
 $list=$def.profiles.($request.profile)
 $request.PSObject.Properties.Remove('profile')
 Add-Member -InputObject $request -MemberType NoteProperty -Name modules -Value $list
 }
 Validate-Job $request
}
function Read-Request {return Invoke-GitHub '/contents/dot/request.json?ref=main'}
function Get-Expiry($file){
 $history=Invoke-GitHub '/commits?path=dot/request.json&sha=main&per_page=1'
 $head=@($history)[0]
 if($head.sha -cnotmatch '^[a-f0-9]{40}$'){throw 'FORMAT'}
 $point=Invoke-GitHub "/contents/dot/request.json?ref=$($head.sha)"
 if($point.sha -cne $file.sha){throw 'CHANGED'}
 $script:revision=$head.sha
 $date=$head.commit.committer.date
 $issued=if($date -is [datetime]){([DateTimeOffset]$date.ToUniversalTime()).ToUnixTimeSeconds()}else{([DateTimeOffset]::Parse($date)).ToUnixTimeSeconds()}
 if($issued -gt (epoch)+120 -or $issued+900 -le (epoch)){throw 'STALE'}
 return ($issued+900)
}
function Reserve($req){
 $receipt=Join-Path $path ("job-"+$req.id+".txt")
 if([IO.File]::Exists($receipt)){return $false}
 $file=[IO.File]::Open($receipt,'CreateNew','Write','None')
 $file.Close()
 [IO.File]::AppendAllText($receipt,"$(epoch) $($req.action) reserved`r`n")
 return $true
}
function Process-Request($request,$sha,$expires){
 $result=[ordered]@{schema='poco.result.v1';id=$request.id;requestSha=$sha;synthetic=$false;action=$request.action;status='error';measuredUtc=[datetime]::UtcNow.ToString('o');data=[ordered]@{};unavailable=@()}
 try{
 Bind-Phone
 if($request.action -ceq 'inspect'){
 foreach($m in $request.modules){
 if($flag.stop -or (epoch) -ge $expires){$result.status='stopped';return $result}
 notifyUI "Сбор • $m"
 try{$result.data[$m]=Metric $m}catch{$result.unavailable+=@($m)}
 }
 $result.status=if(!$result.data.Count){'unavailable'}elseif($result.unavailable.Count){'partial'}else{'completed'}
 }else{
 $result.package=$request.package
 $result.status='declined'
 if($request.package -and (readPhone 'getprop ro.product.model').Trim() -notin '24095PCADG','POCO X7'){$result.status='unsupported';return $result}
 $flag.decision='wait'
 notifyUI "CONFIRM|$($request.action)|$($request.package)|$($request.id)|$expires"
 while($flag.decision -eq 'wait' -and !$flag.stop -and (epoch) -lt $expires){Start-Sleep -Milliseconds 200}
 if((epoch) -ge $expires){$result.status='expired';return $result}
 if($flag.stop -or $flag.decision -cne "yes-$($request.id)"){return $result}
 Assert-Private
 if((Read-Request).sha -cne $sha){$result.status='superseded';return $result}
 Bind-Phone
 if(!$request.package){$result.status=Motion-Change $request.action;return $result}
 $mode=if($request.action -ceq 'disable'){'off'}else{'undo'}
 $flag.mode=$mode;$flag.target=$request.package;$flag.verified=$bound;$flag.expires=$expires
 $local=Join-Path $base (Get-Date -Format 'yyyyMMdd-HHmmss-fff')
 $log=[Collections.Concurrent.ConcurrentQueue[string]]::new()
 $flag.report=$null
 notifyUI 'Проверка выбранного пакета • запись в локальный журнал'
 & (Join-Path $root 'audit.ps1') $adb $local $log $flag
 $result.status='unverified'
 if($flag.report){
 $r=$flag.report|ConvertFrom-Json
 if($r.result -cin 'completed','denied','error','unverified'){$result.status=$r.result}
 $result.data.packageState=$r.packages.($request.package)
 }
 $entry=@($log|Where-Object {$_ -like 'ERR|*' -or $_ -like 'OK|*'}|Select-Object -Last 1)
 if($entry.Count){notifyUI ("Локально • "+$entry[0].Substring(3))}
 }
 }catch{if($_.Exception.Message -eq 'DEVICE'){$result.status='device_unavailable'}else{$result.status='error'}}
 return $result
}
function Publish-Result($out){
 Assert-Private
 $old=Invoke-GitHub "/contents/dot/result.json?ref=$branch"
 $prev=Read-Doc $old
 if($prev.id -ceq $out.id -and $prev.requestSha -ceq $out.requestSha){return}
 if($flag.stop){throw 'STOP'}
 $json=$out|ConvertTo-Json -Compress -Depth 7
 $body=@{message="Android diagnostics • $($out.id)";branch=$branch;sha=$old.sha;content=[Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($json))}
 $receipt=Invoke-GitHub '/contents/dot/result.json' $body
 if(!$receipt.content.sha){throw 'RESULT'}
}
function Tick {
 if($null -eq $script:pending){
 Assert-Private
 $f=Read-Request
 if($f.sha -ceq $script:memorySha){return}
 $r=Read-Doc $f
 if($r.id -isnot [string] -or $r.id -cnotmatch '\A[a-z0-9][a-z0-9-]{7,60}\z'){throw 'FORMAT'}
 if($r.action -ceq 'idle' -or [IO.File]::Exists((Join-Path $path "job-$($r.id).txt"))){
 $script:memorySha=$f.sha;return
 }
 $until=Get-Expiry $f
 Resolve-Profile $r $script:revision
 $prior=Read-Doc (Invoke-GitHub "/contents/dot/result.json?ref=$branch")
 if($prior.id -ceq $r.id){$script:memorySha=$f.sha;return}
 if((Read-Request).sha -cne $f.sha){return}
 if($flag.stop -or !(Reserve $r)){return}
 $script:memorySha=$f.sha
 notifyUI "Задание $($r.id) • $($r.action)"
 $script:pending=Process-Request $r $f.sha $until
 $script:sendUntil=(epoch)+900
 [IO.File]::AppendAllText((Join-Path $path "job-$($r.id).txt"),"$(epoch) $($script:pending.status)`r`n")
 }
 if($flag.stop){return}
 if((epoch) -ge $script:sendUntil){$script:pending=$null;throw 'STALE'}
 Publish-Result $script:pending
 notifyUI "Результат отправлен • $($script:pending.id) • $($script:pending.status)"
 $script:pending=$null
}
try{
 [void][IO.Directory]::CreateDirectory($path)
 $script:stage='сеанс Dot'
 $lock=[IO.File]::Open((Join-Path $path 'session.lock'),'OpenOrCreate','ReadWrite','None')
 Bind-Phone
 Assert-Private
 [void](Read-Doc (Invoke-GitHub "/contents/dot/result.json?ref=$branch"))
 notifyUI 'Dot подключён • ожидание задания'
 $failures=0
 while(!$flag.stop){
 try{Tick;$failures=0;pauseDot 10}
 catch{
 if($flag.stop){break}
 $tag=$_.Exception.Message
 notifyUI (Explain $tag)
 if($tag -in 'HTTP401','HTTP403-PERM','PRIVATE','CONFIG','HTTP404','TOKEN'){break}
 if($tag -in 'FORMAT','STALE'){pauseDot 30;continue}
 $failures++
 pauseDot ([Math]::Max([double]$script:backoff,[Math]::Min(300.0,10*[Math]::Pow(2,$failures))))
 }
 }
}catch{if(!$flag.stop){notifyUI (Explain $_.Exception.Message)}}
finally{if($lock){$lock.Dispose()};$flag.stop=$true}
