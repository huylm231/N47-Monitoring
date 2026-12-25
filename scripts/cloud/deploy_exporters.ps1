<#
Cài Node Exporter lên nhiều Cloud VM bằng một lệnh (chạy trên laptop, PowerShell).
Ví dụ:
  .\scripts\cloud\deploy_exporters.ps1 -KeyPath C:\keys\n47.pem -Vms ubuntu@203.0.113.11,ubuntu@203.0.113.12,ubuntu@198.51.100.21
Yêu cầu: OpenSSH client (ssh, scp, curl.exe), firewall mỗi VM đã mở cổng 22 và 9100 từ IP laptop.
Script chưa được chạy thử trên VM thật; chạy với 1 VM trước khi chạy cho cả nhóm.
#>
param(
  [Parameter(Mandatory=$true)][string]$KeyPath,
  [Parameter(Mandatory=$true)][string[]]$Vms,
  [string]$InstallScript = (Join-Path $PSScriptRoot "..\..\cloud\install_node_exporter.sh")
)
$remote = 'sed -i ''s/\r$//'' ~/install_node_exporter.sh && chmod +x ~/install_node_exporter.sh && sudo ~/install_node_exporter.sh'
foreach ($vm in $Vms) {
  $ip = $vm.Split('@')[-1]
  Write-Host "=== $vm ===" -ForegroundColor Cyan
  scp -i $KeyPath -o StrictHostKeyChecking=accept-new $InstallScript "${vm}:~/install_node_exporter.sh"
  if ($LASTEXITCODE -ne 0) { Write-Host "scp that bai: $vm" -ForegroundColor Red; continue }
  ssh -i $KeyPath $vm $remote
  if ($LASTEXITCODE -ne 0) { Write-Host "cai dat that bai: $vm" -ForegroundColor Red; continue }
  $code = curl.exe -s -m 8 -o NUL -w "%{http_code}" "http://${ip}:9100/metrics"
  if ($code -eq "200") { Write-Host "OK: http://${ip}:9100/metrics tra ve 200" -ForegroundColor Green }
  else { Write-Host "CHUA TRUYEN CAP DUOC cong 9100 tu laptop (ma: $code). Kiem tra firewall/Security group." -ForegroundColor Yellow }
}
