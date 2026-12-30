$deadline=60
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
 while(!$p.WaitForExit(150)){if($flag.stop -or $clock.Elapsed.TotalSeconds -gt $deadline){$p.Kill();throw 'Прервано или превышено время ожидания'}}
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

function Device-Key($value){
 return [BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($value))).Replace('-','')
}
