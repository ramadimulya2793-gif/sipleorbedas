# PowerShell script to download and install Supabase CLI binary on Windows

$version = "1.68.0"  # Replace with the latest version if needed
$url = "https://github.com/supabase/cli/releases/download/v$version/supabase_windows_amd64.zip"
$zipPath = "$env:TEMP\supabase_cli.zip"
$installPath = "$env:USERPROFILE\supabase-cli"

Write-Host "Downloading Supabase CLI v$version..."
Invoke-WebRequest -Uri $url -OutFile $zipPath

Write-Host "Extracting Supabase CLI..."
Expand-Archive -Path $zipPath -DestinationPath $installPath -Force

Write-Host "Adding Supabase CLI to PATH..."
$envPath = [System.Environment]::GetEnvironmentVariable("Path", [System.EnvironmentVariableTarget]::User)
if (-not $envPath.Contains($installPath)) {
    [System.Environment]::SetEnvironmentVariable("Path", "$envPath;$installPath", [System.EnvironmentVariableTarget]::User)
    Write-Host "Path updated. Please restart your terminal or IDE to use supabase CLI."
} else {
    Write-Host "Supabase CLI path already exists in PATH."
}

Write-Host "Cleaning up..."
Remove-Item $zipPath

Write-Host "Supabase CLI installation completed."
