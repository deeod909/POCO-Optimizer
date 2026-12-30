param($adb,$dir,$queue,$flag)
$ErrorActionPreference='Stop'
$script:outcome='unverified'
function say($msg){
 if($msg -like 'OK|*'){$script:outcome='completed'}
 if($msg -like 'ERR|*'){$script:outcome=if($msg -match 'Отказ Android'){'denied'}else{'error'}}
 $queue.Enqueue([string]$msg)}
function readPhone($cmd){
 if($flag.stop){throw 'Остановлено пользователем'}
 $p=New-Object Diagnostics.Process
 $s=$p.StartInfo
 $s.FileName=$adb
 $s.Arguments=if(!$cmd){"-d get-serialno"}else{"$selector shell $cmd"}
 $s.UseShellExecute=$false
 $s.CreateNoWindow=$true
 $s.RedirectStandardOutput=$true
 $s.RedirectStandardError=$true
 $s.StandardOutputEncoding=[Text.Encoding]::UTF8
 try{
 [void]$p.Start()
 $o=$p.StandardOutput.ReadToEndAsync()
 $e=$p.StandardError.ReadToEndAsync()
 $clock=[Diagnostics.Stopwatch]::StartNew()
 while(!$p.WaitForExit(150)){if($flag.stop -or $clock.Elapsed.TotalSeconds -gt 60){$p.Kill();throw 'Прервано или превышено время ожидания'}}
 $err=$e.Result
 if($err -match 'unauthorized'){throw 'Разрешите отладку на телефоне для своего ПК'}
 if($err -match 'more than one'){throw 'Оставьте один телефон по USB'}
 $response=$err
 if($p.ExitCode -ne 0 -or $o.Result -match '(?im)^\s*(Permission Denial|SecurityException|java.lang.SecurityException|Error:|Can.t find service|Exception occurred while executing)'){$response+=" "+$o.Result}
 if($response -match '(?i)SecurityException|not allowed|Permission deni|Security exception|cannot disable'){
 $why=$Matches[0]
 if($response -match 'android\.permission\.[A-Z_]+'){$why=$Matches[0]}
 elseif($response -match '(?i)protected package|cannot disable|not allowed to change component state'){$why=$Matches[0]}
 throw "Отказ Android • $cmd • $why."
 }
 if($p.ExitCode -ne 0 -or $response -ne $err){throw "Ошибка ADB $($p.ExitCode) • $cmd."}
 return $o.Result
 }finally{$p.Dispose()}
}
try{
 $selector="-d"
 $serial=(readPhone "").Trim()
 if(!$serial -or $serial -notmatch '^[\w.-]+$') {
 # USB serial may be hidden
 throw "Не удалось определить USB-устройство"
 }else{$selector="-s $serial"}
 $model=(readPhone 'getprop ro.product.model').Trim()
 $device=(readPhone 'getprop ro.product.device').Trim()
 if($model -ne '24095PCADG' -and $model -notmatch '^POCO X7$'){throw "Другая модель ($model). Сбор отменён"}
 say "USB подключён   •   $model   /   $device"
 $mode=$flag.mode
 $target=$flag.target
 $id=[BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($serial))).Replace('-','')
 $build=(readPhone 'getprop ro.build.version.incremental').Trim()
 if($mode -in 'off','undo','list'){
 if((readPhone 'am get-current-user').Trim() -ne '0'){throw 'Требуется основной профиль телефона'}
 $vault=Join-Path $flag.base "Recovery/$id"
 [void][IO.Directory]::CreateDirectory($vault)
 $active=(readPhone 'pm list packages -e --user 0') -split '\r?\n'
 $inactive=(readPhone 'pm list packages -d --user 0') -split '\r?\n'
 if(!$active[0]){throw 'Недоступен перечень приложений'}
 foreach($item in $flag.allowed){
 $label=if($active -contains "package:$item"){'Включён'}elseif($inactive -contains "package:$item"){'Отключён'}else{'Не найден'}
 say "STATE|$item|$label"
 }
 if($mode -eq 'list'){
 $msa='com.miui.msa.global'
 $info=@('Проверка MSA • только чтение')
 $previous="$vault/$msa.json"
 $hist="$vault/History.txt"
 $last=''
 if(Test-Path -LiteralPath $hist){
 $last=Get-Content -LiteralPath $hist -Encoding UTF8 | Where-Object {$_ -match ' com\.miui\.msa\.global (disable-user|enable|default-state) (pending|verified|failed|unknown)$'} | Select-Object -Last 1
 }
 if($last){$info+="Журнал MSA • $(($last -split ' ' | Select-Object -Last 2) -join ' ')"}else{$info+='Запись команды MSA отсутствует'}
 $current=-1
 try{
 $raw=readPhone "dumpsys package $msa"
 if($raw -match '(?m)^\s*User 0:[^\r\n]*installed=true[^\r\n]*\benabled=(\d+)\b'){$current=[int]$Matches[1]}
 }catch{$info+="Проверка состояния • $_"}
 $effective=if($active -contains "package:$msa"){'включён'}elseif($inactive -contains "package:$msa"){'отключён'}else{'не найден'}
 $info+="Сейчас MSA $effective (код $current)"
 if(Test-Path -LiteralPath $previous){
 try{
 $prev=Get-Content -LiteralPath $previous -Raw -Encoding UTF8|ConvertFrom-Json
 if($prev.id -ne $id -or $prev.target -ne $msa -or $prev.initial -notin 0,1){throw 'invalid'}
 $info+="До попытки • код $($prev.initial)"
 if($current -eq $prev.initial -and $effective -eq 'включён'){$info+='MSA в исходном состоянии. Откат не нужен.'}
 elseif($current -eq 3 -and $effective -eq 'отключён'){$info+='MSA отключён для владельца. Не повторяйте отключение.'}
 else{$info+='Состояние требует проверки. Не изменяйте пакет.'}
 }catch{$info+='Не удалось проверить снимок MSA'}
 }else{$info+='Активного снимка MSA нет'}
 foreach($entry in $info){say $entry}
 [IO.File]::WriteAllLines((Join-Path $flag.base 'MSA-check.txt'),[string[]]$info,[Text.Encoding]::UTF8)
 say "DEVICE|$id"
 say 'OK|Сверка готова • Папка отчётов → MSA-check.txt'
 return
 }
 if($flag.verified -ne $id){throw "Телефон сменился. Повторите проверку USB"}
 if($target -notin $flag.allowed){throw 'Неизвестный компонент'}
 $file="$vault/$target.json"
 $journal="$vault/History.txt"
 function state{
 $dump=readPhone "dumpsys package $target"
 if($dump -notmatch '(?m)^\s*User 0:[^\r\n]*installed=true[^\r\n]*\benabled=(\d+)\b'){throw 'Не удалось определить состояние пакета'}
 return [int]$Matches[1]
 }
 function change($verb,$expected){
 if($flag.stop){throw 'Отменено'}
 say 'LOCK'
 Add-Content -LiteralPath $journal -Value "$(Get-Date -Format o) $target $verb pending" -Encoding UTF8
 $reason=''
 try{[void](readPhone "pm $verb --user 0 $target")}catch{$reason=$_.Exception.Message}
 $result=-1
 try{$result=state}catch{say "Не удалось проверить результат • $_"}
 if($result -ne $expected){
 $marker=if($result -lt 0){'unknown'}else{'failed'}
 Add-Content -LiteralPath $journal -Value "$(Get-Date -Format o) $target $verb $marker" -Encoding UTF8
 if($result -lt 0){say "STATE|$target|Не проверен";throw "$reason Итог неизвестен. Проверьте USB"}
 if($result -eq $initial -and $verb -eq 'disable-user'){
 say "STATE|$target|Включён"
 Move-Item -LiteralPath $file -Destination "$file.$([guid]::NewGuid()).unchanged"
 throw "$reason Пакет остался в исходном состоянии"
 }
 throw "$reason Запрошенное состояние не достигнуто (код $result)"
 }
 Add-Content -LiteralPath $journal -Value "$(Get-Date -Format o) $target $verb verified" -Encoding UTF8
 }
 if($mode -eq 'undo'){
 if(!(Test-Path -LiteralPath $file)){throw 'Для пакета нет сохранённого состояния на этом ПК'}
 $saved=Get-Content -LiteralPath $file -Raw -Encoding UTF8|ConvertFrom-Json
 if($saved.target -ne $target -or $saved.id -ne $id -or $saved.initial -notin 0,1){throw 'Некорректный снимок'}
 $current=state
 if($current -eq 3){
 $verb=if($saved.initial -eq 0){'default-state'}else{'enable'}
 change $verb $saved.initial
 }elseif($current -ne $saved.initial){throw 'Состояние изменено вне программы. Откат остановлен'}
 Move-Item -LiteralPath $file -Destination "$file.$([guid]::NewGuid()).done"
 say "STATE|$target|Восстановлен"
 say "OK|Исходное состояние восстановлено • $target"
 return
 }
 if($active -notcontains "package:$target"){throw 'Пакет отсутствует или уже отключён'}
 $initial=state
 if(Test-Path -LiteralPath $file){
 $old=Get-Content -LiteralPath $file -Raw -Encoding UTF8|ConvertFrom-Json
 if($old.target -ne $target -or $old.id -ne $id -or $old.initial -ne $initial -or $initial -notin 0,1){throw 'Состояние отличается от сохранённого. Проверьте снимок'}
 Move-Item -LiteralPath $file -Destination "$file.$([guid]::NewGuid()).unchanged"
 }
 if($initial -notin 0,1){throw 'Нестандартное состояние пакета'}
 }
 if(!$dir){say 'OK|Телефон готов к аудиту';return}
 [void][IO.Directory]::CreateDirectory("$dir/private")
 $plan=[ordered]@{}
$plan['01-model']='getprop ro.product.model'
$plan['02-market-name']='getprop ro.product.marketname'
$plan['03-android-version']='getprop ro.build.version.release'
$plan['04-sdk']='getprop ro.build.version.sdk'
$plan['05-build-version']='getprop ro.build.version.incremental'
$plan['06-hyperos-version']='getprop ro.miui.ui.version.name'
$plan['07-region']='getprop ro.miui.region'
$plan['08-security-patch']='getprop ro.build.version.security_patch'
$plan['10-settings-global']='settings list global'
$plan['11-settings-system']='settings list system'
$plan['12-settings-secure']='settings list secure'
$plan['20-packages-all']='pm list packages -f -i -U'
$plan['21-packages-system']='pm list packages -s'
$plan['22-packages-user']='pm list packages -3'
$plan['23-packages-disabled']='pm list packages -d'
$plan['24-packages-enabled']='pm list packages -e'
$plan['30-appops']='dumpsys appops'
$plan['31-activity-services']='dumpsys activity services'
$plan['32-alarms']='dumpsys alarm'
$plan['33-jobscheduler']='dumpsys jobscheduler'
$plan['34-device-idle']='dumpsys deviceidle'
$plan['35-power']='dumpsys power'
$plan['36-battery']='dumpsys battery'
$plan['37-batterystats']='dumpsys batterystats'
$plan['38-thermal']='dumpsys thermalservice'
$plan['39-memory']='dumpsys meminfo'
$plan['40-procstats']='dumpsys procstats'
$plan['41-netstats']='dumpsys netstats'
$plan['42-connectivity']='dumpsys connectivity'
$plan['43-notifications']='dumpsys notification'
$targets = @('com.miui.msa.global','com.miui.analytics','com.miui.daemon','com.miui.bugreport','com.miui.miservice','com.miui.mipicks','com.google.android.adservices.api','com.google.mainline.telemetry','com.xiaomi.joyose','com.miui.global.packageinstaller','com.mi.android.globalFileexplorer','com.miui.videoplayer','com.android.providers.downloads')
foreach ($pkg in $targets) {

 $plan["50-$pkg"]="dumpsys package $pkg"
}
$failed=@()
$summary=[ordered]@{model='POCO X7';packages=[ordered]@{};battery=[ordered]@{}}
$i=0
foreach($key in $plan.Keys){
 if($flag.stop){throw 'Сбор остановлен. Частичные данные сохранены'}
 $i++
 say "STEP|$i|$($plan.Count)|$($plan[$key])"
 try{
 $data=readPhone $plan[$key]
 if(!$data.Trim() -and $key -match 'settings|packages-(enabled|all)'){throw 'Пустой ответ'}
 if($key -match "settings" -and $data -notmatch "(?m)^.+="){throw "Недоступны настройки"}
 }catch{$failed+=$key;say "Пропущено   $key   •   $_";continue}
 [IO.File]::WriteAllText("$dir/private/$key.txt",$data)
 if($key -eq '24-packages-enabled'){$enabled=$data.Trim() -split '\r?\n'}
 if($key -eq '23-packages-disabled'){$disabled=$data.Trim() -split '\r?\n'}
 if($key -eq '36-battery'){
 foreach($m in [regex]::Matches($data,'(?m)^\s*(level|temperature|voltage|health|scale):\s*(-?\d+)')){$summary.battery[$m.Groups[1].Value]=[int]$m.Groups[2].Value}
 }
}
if($flag.stop){throw 'Сбор остановлен'}
foreach($pkg in $targets){
 $state=if($enabled -contains "package:$pkg"){'enabled'}elseif($disabled -contains "package:$pkg"){'disabled'}else{'unknown'}
 $summary.packages[$pkg]=$state
 if($state -eq 'enabled'){say "Включено   •   $pkg"}
}
$summary.failed=$failed
[IO.File]::WriteAllText("$dir/ChatGPT.json",($summary|ConvertTo-Json -Depth 5))
if($mode -eq 'off'){
 if($failed.Count){throw 'Снимок неполный. Отключение отменено'}
 if((state) -ne $initial -or (readPhone 'am get-current-user').Trim() -ne '0'){throw 'Изменился профиль или состояние'}
 $record=@{initial=$initial;target=$target;id=$id;build=$build;backup=$dir}|ConvertTo-Json
 [IO.File]::WriteAllText("$file.tmp",$record)
 [IO.File]::Move("$file.tmp",$file)
 change 'disable-user' 3
 say "STATE|$target|Отключён"
 say "OK|Отключено для владельца • $target"
 return
}
say "OK|Сохранено $($i-$failed.Count) из $i   •   пропущено $($failed.Count)"
}catch{say "ERR|$($_.Exception.Message)"}
finally{
 if($mode -in 'audit','off','undo' -and !$flag.stop -and $id -and $flag.allowed.Count -eq 9 -and ($model -eq '24095PCADG' -or $model -eq 'POCO X7')){
 try{
 if((readPhone 'am get-current-user').Trim() -ne '0'){throw 'profile'}
 $yes=(readPhone 'pm list packages -e --user 0') -split '\r?\n'
 $no=(readPhone 'pm list packages -d --user 0') -split '\r?\n'
 if(!$yes[0]){throw 'empty'}
 $rows=[ordered]@{}
 foreach($name in $flag.allowed){
 $rows[$name]=if($yes -contains "package:$name"){'enabled'}elseif($no -contains "package:$name"){'disabled'}else{'unknown'}
 }
 $observed=$null
 try{
 $services=readPhone 'dumpsys activity services'
 $observed=@(foreach($name in $flag.allowed){if($services -match ('(?m)^\s*\* ServiceRecord[^\r\n]*\s'+[regex]::Escape($name)+'/')){$name}})
 }catch{}
 $power=[ordered]@{}
 try{
 $battery=readPhone 'dumpsys battery'
 foreach($m in [regex]::Matches($battery,'(?m)^\s*(level|scale|temperature|voltage|health):\s*(-?\d+)')){$power[$m.Groups[1].Value]=[int]$m.Groups[2].Value}
 }catch{}
 $targetName=if($target -cin $flag.allowed){$target}else{$null}
 $flag.report=([ordered]@{schema='poco.report.v1';reportId=[guid]::NewGuid().ToString('N');model='POCO X7';operation=$mode;target=$targetName;result=$script:outcome;packages=$rows;services=$observed;battery=$power}|ConvertTo-Json -Depth 5)
 }catch{say 'Сводка для обмена недоступна. Проверьте USB и повторите аудит.'}
 }
}
