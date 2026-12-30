param($config,$secret,$job,$payload,$reportId,$allowed)
$ErrorActionPreference='Stop'
function Invoke-GitHub([string]$suffix,$body=$null){
 $url="https://api.github.com/repos/$($config.repo)$suffix"
 $req=[Net.HttpWebRequest]::Create($url)
 $req.AllowAutoRedirect=$false
 $req.UserAgent='POCO-Optimizer/4.0'
 $req.Accept='application/vnd.github+json'
 $req.Timeout=14000
 $req.ReadWriteTimeout=14000
 $req.Headers['Authorization']='Bearer '+$secret
 $req.Headers['Cache-Control']='no-cache'
 $res=$null
 try{
 if($null -ne $body){
 $req.Method='PUT'
 $req.ContentType='application/json; charset=utf-8'
 $bytes=[Text.Encoding]::UTF8.GetBytes(($body|ConvertTo-Json -Compress))
 $req.ContentLength=$bytes.Length
 $stream=$req.GetRequestStream()
 try{$stream.Write($bytes,0,$bytes.Length)}finally{$stream.Dispose()}
 }
 $res=$req.GetResponse()
 if([int]$res.StatusCode -notin 200,201){throw 'STATUS'}
 $reader=[IO.StreamReader]::new($res.GetResponseStream())
 try{
 $buf=New-Object char[] 131073
 $count=$reader.ReadBlock($buf,0,$buf.Length)
 if($count -ge $buf.Length){throw 'SIZE'}
 return ([string]::new($buf,0,$count)|ConvertFrom-Json)
 }finally{$reader.Dispose()}
 }catch [Net.WebException]{
 $code=[int]$_.Exception.Response.StatusCode
 if($code -eq 404 -and $suffix -match '\?ref=main$'){return $null}
 throw "HTTP$code"
 }finally{if($res){$res.Close()}}
}
function Read-Advice($raw,$rid,$packages){
 if(!$raw){return 'Ожидаем рекомендации. Напишите в чате «Проверь телефон».'}
 if($raw.type -ne 'file' -or $raw.encoding -ne 'base64' -or $raw.size -gt 16384){throw 'PLAN'}
 $doc=[Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($raw.content))|ConvertFrom-Json
 if($doc.schema -ne 'poco.plan.v1' -or $doc.reportId -isnot [string]){throw 'PLAN'}
 if($doc.reportId -cne $rid){return 'Рекомендации для этой сводки ещё не поступили.'}
 $actions=@{keep='Оставить';review='Проверить';consider_disable='Рассмотреть отключение';restore='Рассмотреть возврат'}
 $lines=@()
 if($doc.items -isnot [array] -or $doc.items.Count -gt 9 -or !$doc.items.Count){throw 'PLAN'}
 foreach($i in $doc.items){
 if($i.package -isnot [string] -or $i.package -cnotin $packages -or $i.action -isnot [string] -or !$actions.ContainsKey($i.action) -or $i.reason -isnot [string] -or $i.reason.Length -gt 350 -or $i.reason -match '[\p{Cc}\p{Cf}]'){throw 'PLAN'}
 $lines+="$($i.package)  •  $($actions[$i.action])`n$($i.reason)"
 }
 return ($lines -join "`n`n")
}
function Sync-Private {
 if($config.repo -cnotmatch '^[a-zA-Z0-9-]+/[a-zA-Z0-9_.-]+$' -or $config.id -notmatch '^\d+$'){throw 'CONFIG'}
 if($secret -cnotmatch '^github_pat_[a-zA-Z0-9_]+$'){throw 'TOKEN'}
 $meta=Invoke-GitHub ''
 if(!$meta -or $meta.private -ne $true -or $meta.visibility -cne 'private' -or [string]$meta.id -ne [string]$config.id -or $meta.full_name -ine $config.repo -or $meta.default_branch -cne 'main'){throw 'PRIVATE'}
 if($job -eq 'check'){return 'Приватный репозиторий подтверждён. Доступ на чтение есть.'}
 if($reportId -cnotmatch '^[a-f0-9]{32}$'){throw 'ID'}
 if($job -eq 'send'){
 $old=Invoke-GitHub '/contents/exchange/latest.json?ref=main'
 $body=@{message='Update POCO summary';branch='main';content=[Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($payload))}
 if($old){$body.sha=$old.sha}
 $put=Invoke-GitHub '/contents/exchange/latest.json' $body
 if(!$put.content.sha){throw 'RESULT'}
 return 'Сводка отправлена. Напишите в чате «Проверь телефон».'
 }
 if($job -eq 'poll'){
 $raw=Invoke-GitHub '/contents/exchange/plan.json?ref=main'
 return Read-Advice $raw $reportId $allowed
 }
 throw 'JOB'
}
try{
 [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
 Sync-Private
}catch{
 $why=switch -Regex ($_.Exception.Message){
 '^HTTP401$|^TOKEN$' {'Нужен действующий fine-grained токен GitHub.';break}
 '^HTTP403$|^HTTP429$' {'Проверьте права Contents и лимиты GitHub.';break}
 '^HTTP404$|^PRIVATE$|^CONFIG$' {'Репозиторий недоступен, сменил настройки или не является приватным.';break}
 '^HTTP409$|^HTTP422$' {'Конфликт версий. Повторите отправку вручную.';break}
 '^PLAN$|^SIZE$' {'Формат или размер рекомендаций не поддерживается.';break}
 default {'Не удалось завершить обмен. Проверьте сеть, доступ и формат ответа.'}
 }
 return "Ошибка • $why"
}
