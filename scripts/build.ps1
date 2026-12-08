param(
  [string]$DevEcoHome = 'D:\DevEco Studio',
  [string]$LogName = 'build.log'
)

$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$nodePath = Join-Path $DevEcoHome 'tools/node/node.exe'
$hvigorPath = Join-Path $DevEcoHome 'tools/hvigor/bin/hvigorw.js'
$javaPath = Join-Path $DevEcoHome 'jbr'
foreach ($requiredPath in @($nodePath, $hvigorPath, $javaPath)) {
  if (-not (Test-Path -LiteralPath $requiredPath)) {
    throw "Missing build tool: $requiredPath. Set -DevEcoHome to your DevEco Studio directory."
  }
}
if ([IO.Path]::GetFileName($LogName) -ne $LogName) {
  throw 'LogName must be a filename, without directory components.'
}
$logDirectory = Join-Path $projectRoot 'tmp'
New-Item -ItemType Directory -Path $logDirectory -Force | Out-Null
$logPath = Join-Path $logDirectory $LogName
$previousPath = $env:PATH
$previousJavaHome = $env:JAVA_HOME
$previousSdkHome = $env:DEVECO_SDK_HOME
Push-Location $projectRoot
try {
  $env:DEVECO_SDK_HOME = Join-Path $DevEcoHome 'sdk'
  $env:JAVA_HOME = $javaPath
  # PackageHap must use DevEco's JBR, including java spawned through PATH.
  $env:PATH = (Join-Path $javaPath 'bin') + ';' + $env:PATH
  & $nodePath $hvigorPath --mode module -p product=default -p module=entry@default assembleHap --no-daemon *> $logPath
  $buildExitCode = $LASTEXITCODE
  Get-Content -LiteralPath $logPath -Tail 45
  Write-Output "Full build log: $logPath"
  if ($buildExitCode -ne 0) { throw "HarmonyOS build failed with exit code $buildExitCode" }
} finally {
  $env:PATH = $previousPath
  $env:JAVA_HOME = $previousJavaHome
  $env:DEVECO_SDK_HOME = $previousSdkHome
  Pop-Location
}
