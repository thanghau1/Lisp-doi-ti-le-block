# Tu dong commit + push khi file .lsp trong repo thay doi.
# Dung: mo PowerShell trong thu muc repo da clone, chay:  powershell -ExecutionPolicy Bypass -File tools\autocommit.ps1
$repo = (Resolve-Path "$PSScriptRoot\..").Path
Set-Location $repo
$w = New-Object System.IO.FileSystemWatcher $repo, "*.lsp"
$w.IncludeSubdirectories = $true
$w.NotifyFilter = [System.IO.NotifyFilters]::LastWrite -bor [System.IO.NotifyFilters]::FileName
$w.EnableRaisingEvents = $true
$script:last = Get-Date
$action = {
  if (((Get-Date) - $script:last).TotalSeconds -lt 3) { return }   # gop nhieu su kien luu lien tiep
  $script:last = Get-Date
  Start-Sleep -Seconds 2
  Set-Location $using:repo
  git add -A
  if (git status --porcelain) {
    git commit -m ("Cap nhat lisp " + $Event.SourceEventArgs.Name + " " + (Get-Date -Format "yyyy-MM-dd HH:mm"))
    git push
  }
}
Register-ObjectEvent $w Changed -Action $action | Out-Null
Register-ObjectEvent $w Created -Action $action | Out-Null
Write-Host "Dang theo doi *.lsp trong $repo (Ctrl+C de dung)"
while ($true) { Start-Sleep -Seconds 1 }
