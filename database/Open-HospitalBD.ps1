param([switch]$ResolveOnly)
$ErrorActionPreference = 'Stop'
$utilityPath = Join-Path $env:ProgramFiles 'Microsoft SQL Server/170/Tools/Binn/SqlLocalDB.exe'
if (-not (Test-Path -LiteralPath $utilityPath)) {
    $utilityPath = Get-ChildItem (Join-Path $env:ProgramFiles 'Microsoft SQL Server') -Filter SqlLocalDB.exe -Recurse -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -First 1 -ExpandProperty FullName
}
if (-not $utilityPath) {throw 'SqlLocalDB.exe not found. Install the existing project prerequisites.'}
$info = & $utilityPath info MSSQLLocalDB 2>&1 | Out-String
if ($LASTEXITCODE -ne 0) {throw $info}
$started = & $utilityPath start MSSQLLocalDB 2>&1 | Out-String
if ($LASTEXITCODE -ne 0) {throw $started}
$info = & $utilityPath info MSSQLLocalDB 2>&1 | Out-String
if ($LASTEXITCODE -ne 0) {throw $info}
$pipeMatch = [regex]::Match(($started + $info), 'np:\\\\\.\\pipe\\LOCALDB#[A-Za-z0-9]+\\tsql\\query', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
if (-not $pipeMatch.Success) {throw 'The running LocalDB instance did not return its pipe name.'}
$pipe = $pipeMatch.Value
if ($ResolveOnly) {Write-Output $pipe; return}
$ssmsPath = Join-Path $env:ProgramFiles 'Microsoft SQL Server Management Studio 22/Release/Common7/IDE/Ssms.exe'
if (-not (Test-Path -LiteralPath $ssmsPath)) {
    $ssmsPath = Get-ChildItem $env:ProgramFiles -Directory -Filter 'Microsoft SQL Server Management Studio*' | ForEach-Object {Get-ChildItem $_.FullName -Filter Ssms.exe -Recurse -ErrorAction SilentlyContinue} | Sort-Object FullName -Descending | Select-Object -First 1 -ExpandProperty FullName
}
if (-not $ssmsPath) {throw 'SQL Server Management Studio not found.'}
# No SQL password is stored. SSMS uses the existing instance owner's Windows account.
# This launcher never creates, deletes, restores or alters databases, logins or permissions.
Start-Process -FilePath $ssmsPath -ArgumentList @('-S', ('"' + $pipe + '"'), '-d', 'HospitalBD', '-C', '-nosplash') -WindowStyle Normal
