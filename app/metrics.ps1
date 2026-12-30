# Only literal host-side commands. Never pass a field from a job to readPhone.
function Metric([string]$name){
 switch -CaseSensitive ($name){
 'system' {
  $sdk=(readPhone 'getprop ro.build.version.sdk').Trim()
  $rel=(readPhone 'getprop ro.build.version.release').Trim()
  $patch=(readPhone 'getprop ro.build.version.security_patch').Trim()
  if($sdk -notmatch '^\d{1,3}$'){throw 'sdk'}
  $r=[ordered]@{sdk=[int]$sdk}
  if($rel -match '^[0-9.]{1,10}$'){$r.release=$rel}
  if($patch -match '^\d{4}-\d{2}-\d{2}$'){$r.patch=$patch}
  return $r
 }
 'battery' {
  $b=readPhone 'dumpsys battery'
  $r=[ordered]@{}
  foreach($m in [regex]::Matches($b,'(?m)^\s*(level|scale|temperature|voltage|health|status):\s*(-?\d+)')){
   $r[$m.Groups[1].Value]=[int]$m.Groups[2].Value
  }
  if(!$r.Contains('level')){throw 'level'}
  return $r
 }
 'memory' {
  $r=[ordered]@{}
  foreach($m in [regex]::Matches((readPhone 'cat /proc/meminfo'),'(?m)^(MemTotal|MemAvailable|MemFree|SwapTotal|SwapFree):\s*(\d+) kB')){
   $r[$m.Groups[1].Value]=[long]$m.Groups[2].Value
  }
  if(!$r.MemTotal){throw 'memory'}
  return $r
 }
 'storage' {
  $df=readPhone 'df -k /data'
  if($df -notmatch '(?m)^\S+\s+(\d+)\s+(\d+)\s+(\d+)\s+\d+%\s+/data\s*$'){throw 'storage'}
  return @{totalKiB=[long]$Matches[1];usedKiB=[long]$Matches[2];availableKiB=[long]$Matches[3]}
 }
 'cpu' {
  $cpu=readPhone 'dumpsys cpuinfo'
  if($cpu -notmatch '(?im)^\s*(\d{1,3})([.,]\d+)?%\s+TOTAL:'){throw 'cpu'}
  return @{totalPercent=[double](($Matches[1]+$Matches[2]).Replace(',','.'))}
 }
 'network' {
  $n=readPhone 'cat /proc/net/dev'
  $count=0;$rx=0L;$tx=0L
  foreach($m in [regex]::Matches($n,'(?m)^\s*(?:wlan|rmnet_data|ccmni)\d+:\s*(\d+)(?:\s+\d+){7}\s+(\d+)')){
   $count++;$rx+=[long]$m.Groups[1].Value;$tx+=[long]$m.Groups[2].Value
  }
  if(!$count){throw 'counters'}
  return @{rxBytes=$rx;txBytes=$tx;interfaces=$count}
 }
 'packages' {
  $yes=(readPhone 'pm list packages -e --user 0') -split '\r?\n'
  $no=(readPhone 'pm list packages -d --user 0') -split '\r?\n'
  if($yes[0] -notlike 'package:*'){throw 'packages'}
  $r=[ordered]@{}
  foreach($p in $allowed){
   $r[$p]=if($yes -contains "package:$p"){'enabled'}elseif($no -contains "package:$p"){'disabled'}else{'unknown'}
  }
  return $r
 }
 'services' {
  $active=readPhone 'dumpsys activity services'
  if($active -notmatch 'ACTIVITY MANAGER|ServiceRecord'){throw 'services'}
  $names=@(foreach($p in $allowed){if($active -match ('(?m)^\s*\* ServiceRecord[^\r\n]*\bu0 '+[regex]::Escape($p)+'/')){$p}})
  return @{observed=$names}
 }
 default {throw 'FORMAT'}
 }
}
