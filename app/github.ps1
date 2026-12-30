function Invoke-GitHub([string]$suffix,$body=$null){
 $script:stage=if(!$suffix){'репозиторий'}elseif($body){'запись'}elseif($suffix -match 'commits'){ 'срок запроса' }else{'чтение файла'}
 $url="https://api.github.com/repos/$($config.repo)$suffix"
 $req=[Net.HttpWebRequest]::Create($url)
 $req.AllowAutoRedirect=$false
 $req.UserAgent='POCO-Optimizer/5.0'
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
 $res=$_.Exception.Response
 if(!$res){throw 'NETWORK'}
 $code=[int]$res.StatusCode
 if($code -eq 404 -and $suffix -in '/contents/exchange/latest.json?ref=main','/contents/exchange/plan.json?ref=main'){return $null}
 $detail=''
 try{
 $reader=[IO.StreamReader]::new($res.GetResponseStream())
 $buf=New-Object char[] 4096
 $n=$reader.ReadBlock($buf,0,$buf.Length)
 $detail=[string]::new($buf,0,$n)
 $reader.Dispose()
 }catch{}
 if($code -in 403,429){
 $retry=$res.Headers['Retry-After']
 if($code -eq 429 -or $retry -or $res.Headers['X-RateLimit-Remaining'] -eq '0' -or $detail -match 'rate limit'){
 if($retry -match '^\d{1,6}$'){$script:backoff=[Math]::Max(60,[int]$retry)}
 throw "HTTP$code-LIMIT"
 }
 if($detail -match 'Resource not accessible|write access|permission'){throw 'HTTP403-PERM'}
 if($detail -match 'protected branch|ruleset'){throw 'HTTP403-BRANCH'}
 }
 throw "HTTP$code"
 }finally{if($res){$res.Close()}}
}

[Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
$script:backoff=60
function Assert-Private {
 if($config.repo -isnot [string] -or $config.repo -cnotmatch '^[a-zA-Z0-9-]+/[a-zA-Z0-9_.-]+$' -or $config.id -notmatch '^\d+$'){throw 'CONFIG'}
 if($secret -isnot [string] -or $secret -cnotmatch '^github_pat_[a-zA-Z0-9_]+$'){throw 'TOKEN'}
 $meta=Invoke-GitHub ''
 if(!$meta -or $meta.private -isnot [bool] -or $meta.private -ne $true -or $meta.visibility -cne 'private' -or [string]$meta.id -ne [string]$config.id -or $meta.full_name -ine $config.repo -or $meta.default_branch -cne 'main'){throw 'PRIVATE'}
}
function Explain($tag){
 $hint=switch -Regex ($tag){
 '^HTTP401$|^TOKEN$' {'Проверьте срок действия fine-grained токена.';break}
 'LIMIT$' {"Лимит GitHub. Пауза не менее $script:backoff с.";break}
 'PERM$' {'Токену нужен доступ к этому репозиторию и Contents • Read and write.';break}
 'BRANCH$' {'Запись ограничена правилами ветки.';break}
 '^HTTP403$' {'GitHub запретил доступ. Проверьте выбор репозитория и права Contents.';break}
 '^HTTP404$|^PRIVATE$|^CONFIG$' {'Проверьте приватность, ID, доступ к репозиторию, ветку и файл.';break}
 '^HTTP409$|^HTTP422$' {'Конфликт версий или отказ записи в ветку.';break}
 '^PLAN$|^SIZE$|^FORMAT$' {'Недопустимый формат, размер или параметры задания.';break}
 '^DEVICE$' {'Проверьте USB, доверие ADB и привязку телефона.';break}
 '^STALE$' {'Срок задания истёк. Нужен новый ID.';break}
 default {'Проверьте сеть, формат данных и доступ к локальной папке.'}
 }
 $num=if($tag -match '^HTTP(\d+)'){"HTTP $($Matches[1]) • "}else{''}
 return "Ошибка • $script:stage • $num$hint"
}
