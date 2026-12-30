# Each change is approved separately on the PC. Only one Android setting is touched.
function Motion-Change($action) {
 Bind-Phone
 $vault=Join-Path $base "Recovery/$bound"
 [void][IO.Directory]::CreateDirectory($vault)
 $file=Join-Path $vault 'window-animation.json'
 $now=(readPhone 'settings get global window_animation_scale').Trim()
 $valid='\A(?:null|[0-9]{1,2}(?:\.[0-9]{1,6})?)\z'
 if($now -cnotmatch $valid){return 'unsupported'}
 if($action -ceq 'window_half'){
 if([IO.File]::Exists($file)){return 'backup_exists'}
 if($now -ne 'null' -and [double]$now -eq 0.5){return 'unchanged'}
 $old=@{bound=$bound;value=$now;utc=[datetime]::UtcNow.ToString('o')}|ConvertTo-Json
 [IO.File]::WriteAllText("$file.tmp",$old)
 [IO.File]::Move("$file.tmp",$file)
 $desired='0.5'
 }elseif($action -ceq 'window_restore'){
 if(![IO.File]::Exists($file)){return 'no_backup'}
 $saved=[IO.File]::ReadAllText($file)|ConvertFrom-Json
 if($saved.bound -cne $bound -or $saved.value -isnot [string] -or $saved.value -cnotmatch $valid){return 'invalid_backup'}
 $desired=$saved.value
 if($now -ceq $desired){
 [IO.File]::Move($file,"$file.$([guid]::NewGuid()).done")
 return 'unchanged'
 }
 if($now -eq 'null' -or [double]$now -ne 0.5){return 'external_change'}
 }else{throw 'FORMAT'}
 if($flag.stop -or (epoch) -ge $expires){return 'expired'}
 if((readPhone 'settings get global window_animation_scale').Trim() -cne $now){return 'external_change'}
 $attempt='unverified'
 try{
 if($desired -ceq 'null'){[void](readPhone 'settings delete global window_animation_scale')}
 else{[void](readPhone "settings put global window_animation_scale $desired")}
 }catch{if($_.Exception.Message -like 'Отказ Android*'){$attempt='denied'}}
 $after=(readPhone 'settings get global window_animation_scale').Trim()
 if($after -cnotmatch $valid){return 'unverified'}
 if($after -ceq $desired -or ($desired -ne 'null' -and $after -ne 'null' -and [double]$after -eq [double]$desired)){
 if($action -ceq 'window_restore'){[IO.File]::Move($file,"$file.$([guid]::NewGuid()).done")}
 return 'completed'
 }
 if($action -ceq 'window_half' -and $after -ceq $now){[IO.File]::Move($file,"$file.$([guid]::NewGuid()).unchanged")}
 return $attempt
}
