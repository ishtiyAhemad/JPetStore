
param(
    [string]$Workspace,
    [string]$DumpDir
)

Write-Host "Waiting for JMeter JVM..."

$deadline = (Get-Date).AddMinutes(3)
$jmeter = $null

while ((Get-Date) -lt $deadline) {

    $jmeter = Get-CimInstance Win32_Process |
        Where-Object {
            $_.Name -eq "java.exe" -and
            $_.CommandLine -match "ApacheJMeter.jar|org.apache.jmeter.NewDriver" -and
            $_.CommandLine -like "*$Workspace*"
        } |
        Select-Object -First 1

    if ($jmeter) { break }

    Start-Sleep -Seconds 2
}

if (-not $jmeter) {
    Write-Host "JMeter process not found"
    exit 1
}

$pidValue = $jmeter.ProcessId

Write-Host "JMeter PID: $pidValue"
Write-Host "Waiting 30 seconds before capturing dump..."

Start-Sleep -Seconds 30

$process = Get-Process -Id $pidValue -ErrorAction SilentlyContinue

if (-not $process) {
    Write-Host "JMeter process already stopped"
    exit 1
}

$jstack = Join-Path $env:JAVA_HOME "bin\jstack.exe"

if (-not (Test-Path $jstack)) {
    Write-Host "jstack.exe not found. Check JAVA_HOME."
    exit 1
}

$dumpFile = Join-Path $DumpDir "JMeter_ThreadDump.txt"

& $jstack -l $pidValue 2>&1 |
    Out-File -FilePath $dumpFile -Encoding utf8

Write-Host "Thread dump saved: $dumpFile"
