param($config,$secret,$job,$payload,$reportId,$allowed,$root=$PSScriptRoot)
$ErrorActionPreference='Stop'
. (Join-Path $root "github.ps1")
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
 Assert-Private
 if($job -eq 'check'){[void](Invoke-GitHub '/contents?ref=main');return 'Репозиторий приватный. Файлы доступны для чтения. Запись проверяется при отправке.'}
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
 return Explain $_.Exception.Message
}
