$ErrorActionPreference='Stop'
Add-Type -AssemblyName PresentationFramework
try{
[xml]$xml=@'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" Title="POCO  •  Optimizer    5.0" Width="880" Height="840" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" MinWidth="730" MinHeight="560" WindowStartupLocation="CenterScreen" Background="#101318" Foreground="#F4F5F8" FontFamily="Segoe UI" FontSize="14">
<Window.Resources>
<Style TargetType="Button">
<Setter Property="Background" Value="#303741"/><Setter Property="Foreground" Value="White"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Padding" Value="17,11"/><Setter Property="FontWeight" Value="SemiBold"/>
<Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
<Border Background="{TemplateBinding Background}" CornerRadius="9" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="Center"/></Border>
<ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="Opacity" Value="0.8"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.38"/></Trigger></ControlTemplate.Triggers>
</ControlTemplate></Setter.Value></Setter></Style>
</Window.Resources>
<Grid Margin="18">
<Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
<StackPanel><TextBlock Foreground="#FFCF41" FontWeight="Bold">ANDROID    /    5.0       •       USB     +     DOT</TextBlock>
<TextBlock FontSize="29" FontWeight="SemiBold" Margin="0,6,0,16">Диагностика и оптимизация</TextBlock></StackPanel>
<Border Grid.Row="1" Background="#1D232C" CornerRadius="15" Padding="20">
<StackPanel><TextBlock Name="status" FontSize="18" FontWeight="SemiBold" TextWrapping="Wrap">Подключите один Android по USB</TextBlock>
<TextBlock Margin="0,6,0,16" Foreground="#B0BDD1" TextWrapping="Wrap">Проверка и аудит только читают данные. Изменения требуют отдельного подтверждения.</TextBlock>
<StackPanel Orientation="Horizontal">
<Button Name="check">Проверить USB и MSA</Button>
<Button Name="scan" Margin="10,0" Background="#FFCF41" Foreground="#13161C">Снимок и аудит</Button>
<Button Name="dotStop" Visibility="Collapsed" Background="#813938">Остановить Dot</Button><Button Name="cancel" IsEnabled="False">Стоп</Button></StackPanel></StackPanel></Border>
<StackPanel Grid.Row="2" Margin="0,18,0,12"><TextBlock Name="step" Foreground="#80DFCE">Проверьте USB, затем откройте «Dot и GitHub». Карточки ниже предназначены для POCO X7.</TextBlock>
<ProgressBar Height="5" Margin="0,10,0,0" Name="bar" Background="#303741" Foreground="#80DFCE" BorderThickness="0"/></StackPanel>
<DockPanel Grid.Row="3">
<StackPanel DockPanel.Dock="Top" Name="pendingPanel" Visibility="Collapsed" Margin="0,0,0,8">
<TextBlock Name="pendingTitle" TextWrapping="Wrap" Foreground="#FFCF41" Margin="0,0,0,7"/>
<StackPanel Orientation="Horizontal"><Button Name="dotNo" Margin="0,0,10,0">Отклонить</Button><Button Name="dotYes">Проверить изменение…</Button></StackPanel>
</StackPanel><Border DockPanel.Dock="Bottom" Height="96" Margin="0,6,0,0" CornerRadius="12" Background="#191E26" Padding="14"><TextBox Name="log" Background="Transparent" Foreground="#D0DAEA" BorderThickness="0" IsReadOnly="True" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto" FontSize="14">Здесь появятся результаты проверки.</TextBox></Border><ScrollViewer VerticalScrollBarVisibility="Auto"><StackPanel Name="cards"/></ScrollViewer></DockPanel>
<StackPanel Grid.Row="4"><TextBlock Name="banner" Margin="0,14,0,12" TextWrapping="Wrap" Foreground="#B0BDD1">Обмен выключен. Папки private и Recovery остаются на ПК.</TextBlock>
<StackPanel Orientation="Horizontal"><Button Name="openNet" Background="#80DFCE" Foreground="#101318" Margin="0,0,10,0">Dot и GitHub</Button><Button Name="folder">Папка отчётов</Button><Button Margin="10,0" Name="show" IsEnabled="False">Показать ChatGPT.json</Button></StackPanel></StackPanel>
</Grid></Window>
'@
$w=[Windows.Markup.XamlReader]::Load((New-Object Xml.XmlNodeReader $xml))
$w.Height=[Math]::Min([double]840,[double][Windows.SystemParameters]::WorkArea.Height)
foreach($n in 'status','step','log','bar','check','scan','cancel','folder','show','cards','openNet','banner','pendingPanel','pendingTitle','dotNo','dotYes','dotStop'){Set-Variable $n $w.FindName($n)}
$catalog=@'
com.miui.msa.global|Xiaomi MSA|Оставить при отказе Android|Пакет рекламы. Если доступ MSA уже отозван, повторно отключать пакет не требуется.|#FFCF41
com.miui.analytics|Xiaomi Analytics|По желанию|Служба OneTrack. Для ограничения аналитики, если готовы к возможным ошибкам зависимых служб.|#80DFCE
com.miui.bugreport|Xiaomi BugReport|Лучше оставить|Системный UID 1000. Можно потерять сбор отчётов об ошибках. Для блокировки рекламы не требуется.|#FFAA91
com.miui.miservice|MiService|Необязательно|Только если не используете поддержку Xiaomi. Могут пропасть функции обратной связи.|#FFCF41
com.google.android.adservices.api|Google AdServices|Лучше оставить|Предпочтительнее настройки конфиденциальности Android. Отключение может нарушить работу рекламных API.|#FFAA91
com.google.mainline.telemetry|Google Telemetry|Лучше оставить|Состав передаваемых данных неизвестен. Возможен сбой системной диагностики.|#FFAA91
com.miui.daemon|Xiaomi Daemon|Не рекомендую|Системный UID 1000. Связан с OneTrack. Возможны сбои системных служб и статистики устройства.|#FFAA91
com.xiaomi.joyose|Xiaomi Joyose|Не рекомендую|Системный UID 1000. Возможны изменения производительности в играх. Польза для блокировки рекламы не подтверждена.|#FFAA91
com.miui.mipicks|GetApps|Не требуется|Если установлен, отключение может остановить обновления приложений через GetApps.|#FFCF41
'@ -split '\r?\n'
$labels=@{}
$allowed=@()
foreach($row in $catalog){
 $v=$row.Split('|')
 $allowed+=$v[0]
 $card=[Windows.Controls.Border]::new()
 $card.Background='#1D232C';$card.CornerRadius=[Windows.CornerRadius]::new(10);$card.Padding=[Windows.Thickness]::new(14,10,14,10);$card.Margin=[Windows.Thickness]::new(0,0,8,7)
 $dock=[Windows.Controls.DockPanel]::new()
 $card.Child=$dock
 $side=[Windows.Controls.StackPanel]::new()
 $side.Width=132;$side.Margin=[Windows.Thickness]::new(12,0,0,0)
 [Windows.Controls.DockPanel]::SetDock($side,'Right')
 [void]$dock.Children.Add($side)
 $left=[Windows.Controls.StackPanel]::new()
 [void]$dock.Children.Add($left)
 foreach($j in 1,0,2,3){
 $t=[Windows.Controls.TextBlock]::new()
 $t.Text=$v[$j];$t.TextWrapping='Wrap'
 if($j -eq 1){$t.FontSize=17;$t.FontWeight='SemiBold'}
 if($j -eq 0){$t.Foreground='#A8B5C9';$t.FontSize=12}
 if($j -eq 2){$t.Foreground=$v[4];$t.FontWeight='Bold';$t.Margin=[Windows.Thickness]::new(0,4,0,2)}
 [void]$left.Children.Add($t)
 }
 $l=[Windows.Controls.TextBlock]::new();$l.Text='Нет проверки';$l.Foreground='#B0BDD1';$l.HorizontalAlignment='Center'
 $labels[$v[0]]=$l;[void]$side.Children.Add($l)
 foreach($action in 'Отключить','Вернуть'){
 $btn=[Windows.Controls.Button]::new();$btn.Content=$action;$btn.Tag=$row;$btn.Padding=[Windows.Thickness]::new(6);$btn.Margin=[Windows.Thickness]::new(0,5,0,0)
 if($action -eq 'Отключить'){$btn.Foreground=$v[4]}
 $btn.Add_Click({
 $parts=$this.Tag.Split('|')
 if(!$script:verified){[void][Windows.MessageBox]::Show('Нажмите «Проверить USB» перед управлением компонентами.');return}
 $off=$this.Content -eq 'Отключить'
 $mode=if($off){'off'}else{'undo'}
 $msg=if($off){"$($parts[2]). $($parts[3])`n`nСначала будет создан локальный снимок, включая журналы уведомлений. Затем пакет будет отключён для владельца. Возможны сбои. Откат требует работающего ADB."}else{'Вернуть исходный режим пакета по снимку с этого ПК?'}
 if([Windows.MessageBox]::Show($w,"$($this.Content) $($parts[1])?`n$($parts[0])`n`n$msg",'Подтверждение • POCO X7','YesNo','Warning','No') -eq 'Yes'){startAudit $off $mode $parts[0]}
 })
 [void]$side.Children.Add($btn)
 }
 [void]$cards.Children.Add($card)
}
$root=$PSScriptRoot
$base=Join-Path $env:LOCALAPPDATA 'POCO-X7\Reports'
$timer=New-Object Windows.Threading.DispatcherTimer
$timer.Interval=[TimeSpan]::FromMilliseconds(160)
[xml]$cloudXml=@'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" Title="POCO  /  Приватный обмен" Width="760" Height="690" MinWidth="665" MinHeight="510" WindowStartupLocation="CenterOwner" Background="#101318" Foreground="#F4F5F8" FontFamily="Segoe UI" FontSize="14">
<Window.Resources>
<Style TargetType="Button">
<Setter Property="Background" Value="#303741"/><Setter Property="Foreground" Value="White"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Padding" Value="17,11"/><Setter Property="FontWeight" Value="SemiBold"/>
<Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
<Border Background="{TemplateBinding Background}" CornerRadius="9" Padding="{TemplateBinding Padding}"><ContentPresenter HorizontalAlignment="Center"/></Border>
<ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="Opacity" Value="0.8"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.38"/></Trigger></ControlTemplate.Triggers>
</ControlTemplate></Setter.Value></Setter></Style>
</Window.Resources>
<Grid Margin="22">
<Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
<StackPanel>
<TextBlock Foreground="#FFCF41" FontSize="22" FontWeight="SemiBold">Обмен через GitHub</TextBlock>
<TextBlock Name="repoName" Margin="0,5,0,10" Foreground="#AABBD4" TextWrapping="Wrap"/>
<TextBlock TextWrapping="Wrap">Токен fine-grained с правом Contents · Read and write только для приватного репозитория. Хранится в памяти до закрытия программы.</TextBlock>
<DockPanel Margin="0,9,0,8">
<Button DockPanel.Dock="Right" Name="testNet" Margin="8,0,0,0">Проверить</Button>
<Button DockPanel.Dock="Right" Name="clearNet" Margin="8,0,0,0">Забыть</Button>
<PasswordBox Name="pat" Background="#242D3B" Foreground="White" BorderThickness="0" VerticalContentAlignment="Center" Padding="9" MaxLength="255"/>
</DockPanel>
<CheckBox Name="autoNet" Foreground="#F4F5F8" Margin="0,5">4.0 · Отправлять сводки после локального аудита и действий</CheckBox>
<CheckBox Name="pollNet" Foreground="#F4F5F8" Margin="0,5">4.0 · Проверять рекомендации каждые 30 секунд</CheckBox>
</StackPanel>
<TextBlock Grid.Row="1" Margin="0,9" Name="netStatus" Foreground="#80DFCE" TextWrapping="Wrap">После проверки USB нажмите «Запустить Dot». Для этого режима галочки выше не нужны.</TextBlock>
<Grid Grid.Row="2"><Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition/></Grid.ColumnDefinitions>
<DockPanel Margin="0,0,6,0"><TextBlock DockPanel.Dock="Top" Margin="0,0,0,6">Сводка для отправки</TextBlock>
<TextBox Name="preview" Padding="10" IsReadOnly="True" Background="#1D232C" BorderThickness="0" Foreground="#D7E2EF" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto">Запустите «Снимок и аудит».</TextBox></DockPanel>
<DockPanel Grid.Column="1" Margin="6,0,0,0"><TextBlock DockPanel.Dock="Top" Margin="0,0,0,6">Рекомендации · только чтение</TextBlock>
<TextBox Name="advice" Padding="10" IsReadOnly="True" Background="#1D232C" BorderThickness="0" Foreground="#D7E2EF" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto">Полученные рекомендации не применяются автоматически.</TextBox></DockPanel></Grid>
<StackPanel Grid.Row="3"><TextBlock Margin="0,9" TextWrapping="Wrap" Foreground="#B0BDD1">В режиме Dot отправляются только выбранные показатели. Панели выше относятся к ручному обмену 4.0.</TextBlock>
<WrapPanel><Button Name="startDot" Margin="0,0,8,0" Background="#80DFCE" Foreground="#111720">Запустить Dot</Button><Button Name="sendNet" Background="#FFCF41" Foreground="#111720">Отправить 4.0</Button><Button Name="getNet" Margin="8,0">Рекомендации</Button><Button Name="closeNet">Назад</Button></WrapPanel></StackPanel>
</Grid></Window>
'@
$cloud=[Windows.Markup.XamlReader]::Load((New-Object Xml.XmlNodeReader $cloudXml))

$cloud.Height=[Math]::Min([double]690,[double][Windows.SystemParameters]::WorkArea.Height)
foreach($n in 'repoName','testNet','clearNet','pat','autoNet','pollNet','netStatus','preview','advice','sendNet','getNet','closeNet','startDot'){Set-Variable $n $cloud.FindName($n)}
$script:netBusy=$false
$script:pendingUpload=$false
$script:shutdown=$false
$config=$null
if([IO.File]::Exists("$root\connect.json")){$config=[IO.File]::ReadAllText("$root\connect.json")|ConvertFrom-Json}
$repoName.Text=if($config){"Получатель  /  $($config.repo)   •   main"}else{'Обмен не настроен. См. README.txt рядом с программой.'}
$script:lastId=''
$idPath=Join-Path $base 'last-report-id.txt'
if([IO.File]::Exists($idPath)){
 $last=[IO.File]::ReadAllText($idPath).Trim()
 if($last -cmatch '^[a-f0-9]{32}$'){$script:lastId=$last}
}
function netMessage($msg){
 $netStatus.Text=$msg
 $banner.Text=$msg
}
function goNet($job){
 if($script:netBusy){if($job -eq 'send'){$script:pendingUpload=$true};return}
 if(!$config -or !$pat.Password){netMessage 'Для обмена настройте connect.json и введите токен.';return}
 if($job -eq 'send' -and !$script:payload){netMessage 'Сначала выполните «Снимок и аудит».';return}
 if($job -eq 'poll' -and $script:payload -and ($script:payload|ConvertFrom-Json).reportId -ne $script:lastId){netMessage 'Для нового снимка сначала отправьте сводку.';return}
 if($job -eq 'poll' -and !$script:lastId){netMessage 'Сначала отправьте сводку.';return}
 $script:netJob=$job
 $script:netId=if($job -eq 'send'){($script:payload|ConvertFrom-Json).reportId}else{$script:lastId}
 try{
 $script:netRun=[powershell]::Create()
 [void]$netRun.AddScript([IO.File]::ReadAllText("$root\exchange.ps1")).AddArgument($config).AddArgument($pat.Password.Trim()).AddArgument($job).AddArgument($script:payload).AddArgument($script:netId).AddArgument($allowed).AddArgument($root)
 $script:netTask=$netRun.BeginInvoke()
 $script:netBusy=$true
 $testNet.IsEnabled=$getNet.IsEnabled=$sendNet.IsEnabled=$pat.IsEnabled=$clearNet.IsEnabled=$false
 netMessage 'Связь с GitHub…'
 $netTimer.Start()
 }catch{netMessage 'Не удалось запустить обмен.'}
}
$netTimer=[Windows.Threading.DispatcherTimer]::new()
$netTimer.Interval=[TimeSpan]::FromMilliseconds(250)
$netTimer.Add_Tick({
 if(!$script:netTask.IsCompleted){return}
 $netTimer.Stop()
 try{
 $res=$netRun.EndInvoke($netTask)
 $answer=[string]$res[0]
 if(!$answer -or $answer.StartsWith('Ошибка')){
 $pollNet.IsChecked=$false
 if($netJob -eq 'send'){$autoNet.IsChecked=$false}
 if(!$answer){$answer='Ошибка связи. Повторите вручную.'}
 netMessage $answer
 }elseif($netJob -eq 'send'){
 $script:lastId=$netId
 $advice.Text='Ожидаем рекомендации для отправленной сводки.'
 netMessage $answer
 [void][IO.Directory]::CreateDirectory($base)
 [IO.File]::WriteAllText($idPath,$netId)
 }elseif($netJob -eq 'poll'){
 if($script:payload -and ($script:payload|ConvertFrom-Json).reportId -ne $netId){netMessage "Есть новая локальная сводка.";return}
 $advice.Text=$answer
 if($answer -like 'com.*'){netMessage 'Есть рекомендации. Откройте «Обмен GitHub».'}else{netMessage $answer}
 }else{netMessage $answer}
 }catch{netMessage 'Проверьте обмен и доступ к папке отчётов.'}
 finally{
 $netRun.Dispose()
 $script:netBusy=$false
 $testNet.IsEnabled=$getNet.IsEnabled=$sendNet.IsEnabled=$pat.IsEnabled=$clearNet.IsEnabled=$true
 }
 if($script:pendingUpload){$script:pendingUpload=$false;if($autoNet.IsChecked){goNet send}}
})
$pollTimer=[Windows.Threading.DispatcherTimer]::new()
$pollTimer.Interval=[TimeSpan]::FromSeconds(30)
$pollTimer.Add_Tick({if($pollNet.IsChecked -and $script:lastId -and !$script:netBusy -and !$timer.IsEnabled){goNet poll}})
$pollTimer.Start()
$autoNet.Add_Checked({
 if(!$pat.Password -or !$config){$autoNet.IsChecked=$false;netMessage 'Сначала подключите GitHub.';return}
 if([Windows.MessageBox]::Show($cloud,"Отправлять в $($config.repo) состояния девяти пакетов, активные службы из списка, показатели батареи и результаты действий? История сохранится на GitHub.",'Автоотправка до выхода','YesNo','Question','No') -ne 'Yes'){$autoNet.IsChecked=$false}
})
$testNet.Add_Click({goNet check})
$sendNet.Add_Click({goNet send})
$getNet.Add_Click({goNet poll})
$clearNet.Add_Click({$pat.Clear();$autoNet.IsChecked=$pollNet.IsChecked=$false;netMessage 'Токен убран. Обмен остановлен.'})
$cloud.Add_Closing({if(!$script:shutdown){$_.Cancel=$true;$cloud.Hide()}})
$closeNet.Add_Click({$cloud.Hide()})
$openNet.Add_Click({if(!$cloud.Owner){$cloud.Owner=$w};[void]$cloud.ShowDialog()})
$w.Add_Closed({$script:shutdown=$true;$pollTimer.Stop();$netTimer.Stop();$pat.Clear();$cloud.Close();if($script:netBusy){$netRun.Dispose()}})

$script:dotOn=$false
$dotTimer=[Windows.Threading.DispatcherTimer]::new()
$dotTimer.Interval=[TimeSpan]::FromMilliseconds(250)
function dotStatus([string]$msg){
 $banner.Text=$msg
 $log.AppendText("$(Get-Date -Format HH:mm:ss)   $msg`r`n")
 $log.ScrollToEnd()
}
function lockDot($value){
 $script:dotOn=$value
 $check.IsEnabled=$scan.IsEnabled=$cards.IsEnabled=$openNet.IsEnabled=(!$value)
 $cancel.IsEnabled=$false
 $dotStop.Visibility=if($value){'Visible'}else{'Collapsed'}
 $dotStop.IsEnabled=$value
 $pendingPanel.Visibility='Collapsed'
 $status.Text=if($value){'Dot   /   проверка подключения'}else{'Сеанс Dot завершён'}
 $step.Text=if($value){'Проверка запросов раз в 10 секунд • USB привязан • можно свернуть окно'}else{'Для нового сеанса проверьте USB.'}
}
function stopDot {
 $dotFlag.stop=$true
 $dotStop.IsEnabled=$false
 $pendingPanel.Visibility='Collapsed'
 $status.Text='Завершаем сеанс…'
}
$dotStop.Add_Click({stopDot})
$startDot.Add_Click({
 if(!$script:verified){[void][Windows.MessageBox]::Show($cloud,'Сначала нажмите «Проверить USB и MSA» в основном окне.');return}
 if(!$config -or !$pat.Password){netMessage 'Введите токен для приватного репозитория.';return}
 if($script:netBusy){netMessage 'Дождитесь завершения обмена.';return}
 $msg="Связать этот USB-телефон с $($config.repo) до остановки сеанса?`n`nЛюбой с правом записи в этот репозиторий сможет запросить сводку. Доступны версия Android, батарея, RAM, CPU, место, счётчики трафика и девять компонентов. GitHub хранит историю. Данные отправляются автоматически в приватную ветку dot-results-v5.`n`nКаждое изменение потребует вашего подтверждения на этом ПК. Сеанс можно остановить в основном окне."
 if([Windows.MessageBox]::Show($cloud,$msg,'Проверка по запросу Dot','YesNo','Question','No') -ne 'Yes'){return}
 try{
 $script:dotEvents=New-Object 'System.Collections.Concurrent.ConcurrentQueue[string]'
 $script:dotFlag=[hashtable]::Synchronized(@{stop=$false;decision='';verified=$script:verified;allowed=$allowed;root=$root;base=$base})
 $script:dotRun=[powershell]::Create()
 [void]$dotRun.AddScript([IO.File]::ReadAllText("$root\dot.ps1")).AddArgument($root).AddArgument($config).AddArgument($pat.Password.Trim()).AddArgument($dotFlag).AddArgument($dotEvents).AddArgument($allowed).AddArgument($base).AddArgument($script:verified)
 $script:dotJob=$dotRun.BeginInvoke()
 $pollNet.IsChecked=$autoNet.IsChecked=$false
 $cloud.Hide()
 lockDot $true
 $dotTimer.Start()
 }catch{netMessage 'Не удалось запустить Dot. Проверьте файлы сборки.'}
})
$dotNo.Add_Click({$dotFlag.decision='no';$pendingPanel.Visibility='Collapsed'})
$dotYes.Add_Click({
 $row=$script:dotPending
 if(!$row -or $dotFlag.decision -ne 'wait'){return}
 $message=$pendingTitle.Text+"`n`n"
 if($row[1] -in 'disable','restore'){
 $desc=($catalog|Where-Object {$_.Split('|')[0] -ceq $row[2]}).Split('|')
 $message+="$($desc[2]). $($desc[3])`n`nОтключение создаёт локальный снимок, включая журналы уведомлений. Для возврата нужен работающий ADB."
 }else{$message+='Изменится только масштаб анимации окон Android. Исходное значение хранится локально. Если значение уже изменено вручную, автоматического возврата не будет.'}
 $message+="`n`nПодтвердите только если сами запросили это действие в Dot. Результат будет отправлен в GitHub."
 $yes=[Windows.MessageBox]::Show($w,$message,'Подтверждение одного изменения','YesNo','Warning','No') -eq 'Yes'
 if($dotFlag.decision -eq 'wait' -and $script:dotPending[3] -ceq $row[3]){
 $dotFlag.decision=if($yes){"yes-$($row[3])"}else{'no'}
 $pendingPanel.Visibility='Collapsed'
 }
})
$dotTimer.Add_Tick({
 $completed=$dotJob.IsCompleted
 $ev=''
 while($dotEvents.TryDequeue([ref]$ev)){
 if($ev.StartsWith('CONFIRM|')){
 $script:dotPending=$ev.Split('|')
 $verbs=@{disable='Отключить пакет';restore='Вернуть пакет';window_half='Масштаб анимации окон 0,5×';window_restore='Вернуть прежний масштаб анимации окон'}
 $pendingTitle.Text="$($verbs[$dotPending[1]])  $($dotPending[2])  •  $($dotPending[3])"
 $pendingPanel.Visibility='Visible'
 $status.Text='Ожидается подтверждение на ПК'
 }else{
 if($ev -like 'Dot подключён*'){$status.Text='Dot   /   подключено'}
 if($ev -like 'Ошибка*'){$status.Text='Dot   /   проверьте сообщение в журнале'}
 if($ev -like 'Результат отправлен*'){$status.Text='Dot   /   ожидание следующего задания';$pendingPanel.Visibility='Collapsed'}
 dotStatus $ev
 }
 }
 if($completed){
 $dotTimer.Stop()
 try{[void]$dotRun.EndInvoke($dotJob);if($dotRun.Streams.Error.Count){dotStatus 'Ошибка сценария Dot. Проверьте комплект файлов.'}}catch{dotStatus 'Сеанс прерван. Проверьте USB и доступ GitHub.'}
 $dotRun.Dispose()
 $script:verified=$null
 lockDot $false
 $pat.Clear()
 if($script:exitAfterDot){$w.Close()}
 }
})

function startAudit($full,$mode="audit",$target=""){
try{
$script:dir=if($full){Join-Path $base (Get-Date -Format 'yyyyMMdd-HHmmss-fff')}else{''}
$script:q=New-Object 'System.Collections.Concurrent.ConcurrentQueue[string]'
$script:flag=[hashtable]::Synchronized(@{stop=$false;mode=$mode;target=$target;base=$base;allowed=$allowed;verified=$script:verified;root=$root})
$script:psjob=[powershell]::Create()
[void]$psjob.AddScript([IO.File]::ReadAllText("$root\audit.ps1")).AddArgument("$root\platform-tools\adb.exe").AddArgument($dir).AddArgument($q).AddArgument($flag)
$script:task=$psjob.BeginInvoke()
$check.IsEnabled=$scan.IsEnabled=$show.IsEnabled=$false
$openNet.IsEnabled=$false
if($mode -ne 'list'){$script:payload=$null;$advice.Text='Рекомендации относятся к последней отправленной сводке.';$preview.Text='Сбор данных…'}
$cards.IsEnabled=$false;$cancel.IsEnabled=$true
$bar.Value=0
$status.Text='Проверяем подключение…'
$step.Text='ADB   /   USB'
$log.Clear()
$timer.Start()
}catch{$status.Text=$_.Exception.Message}
}
$timer.Add_Tick({
$done=$task.IsCompleted
$line=''
while($q.TryDequeue([ref]$line)){
 $a=$line.Split('|')
 if($a[0] -eq 'DEVICE'){$script:verified=$a[1];continue}
 if($a[0] -eq 'STATE'){$labels[$a[1]].Text=$a[2];continue}
 if($line -eq 'LOCK'){$cancel.IsEnabled=$false;$status.Text='Проверяем изменение…';continue}
 if($a[0] -eq 'STEP'){$bar.Maximum=[int]$a[2];$bar.Value=[int]$a[1]-1;$step.Text="$($a[1]) / $($a[2])     $($a[3])";$status.Text='Сохраняем данные на компьютере';continue}
 if($a[0] -in 'OK','ERR'){$status.Text=$a[1];$line=$a[1];$step.Text='Операция завершена';if($a[0] -eq 'OK'){$bar.Value=$bar.Maximum}}
 $log.AppendText("$line`r`n");$log.ScrollToEnd()
}
if($done){
 $timer.Stop()
 try{[void]$psjob.EndInvoke($task);if($psjob.Streams.Error.Count){$status.Text=$psjob.Streams.Error[0].ToString()}}catch{$status.Text=$_.Exception.Message}
 $psjob.Dispose()
 $openNet.IsEnabled=$true
 if($flag.mode -ne 'list'){
 $script:payload=$flag.report
 if($script:payload){
 $preview.Text=$script:payload
 if($autoNet.IsChecked){goNet send}else{netMessage 'Готова новая сводка. Отправка доступна в «Обмен GitHub».'}
 }else{$preview.Text='Новая сводка недоступна.'}
 }
 $check.IsEnabled=$scan.IsEnabled=$true
 $cards.IsEnabled=$true;$cancel.IsEnabled=$false
 $show.IsEnabled=($dir -and [IO.File]::Exists("$dir\ChatGPT.json"))
}
})
$check.Add_Click({ $script:verified=$null;startAudit $false list})
$scan.Add_Click({startAudit $true})
$cancel.Add_Click({$flag.stop=$true})
$w.Add_Closing({if($script:dotOn){$script:exitAfterDot=$true;stopDot;$_.Cancel=$true;return};if($timer.IsEnabled){if($cancel.IsEnabled){$flag.stop=$true};$_.Cancel=$true}})
$folder.Add_Click({[void][IO.Directory]::CreateDirectory($base);Start-Process explorer.exe -ArgumentList ('"'+$base+'"')})
$show.Add_Click({Start-Process explorer.exe -ArgumentList ('/select,"'+$dir+'\ChatGPT.json"')})
[void]$w.ShowDialog()
}catch{[void][Windows.MessageBox]::Show($_.Exception.Message)}
