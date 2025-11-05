# Script to create VS Code profiles with extensions
# Each profile includes common extensions + specific ones

param(
    [switch]$DryRun
)

$ErrorActionPreference = "Stop"

# Function to read extensions from a file
function Get-Extensions {
    param([string]$FilePath)
    
    if (Test-Path $FilePath) {
        $extensions = Get-Content $FilePath | Where-Object { $_ -match '\S' } | ForEach-Object { $_.Trim() }
        return $extensions
    }
    return @()
}

# Function to create a profile and install extensions
function Create-Profile {
    param(
        [string]$ProfileName,
        [string[]]$Extensions
    )
    
    Write-Host ""
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "Creating profile: $ProfileName" -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan
    
    if ($DryRun) {
        Write-Host "[DRY RUN] Would create profile '$ProfileName'" -ForegroundColor Yellow
        Write-Host "[DRY RUN] Extensions to install: $($Extensions.Count)" -ForegroundColor Yellow
        foreach ($ext in $Extensions) {
            Write-Host "  - $ext" -ForegroundColor Gray
        }
        return
    }
    
    # Create the profile
    Write-Host "Creating profile '$ProfileName'..." -ForegroundColor Green
    code --profile $ProfileName --new-window --wait
    Start-Sleep -Seconds 2
    
    # Install extensions
    Write-Host ""
    Write-Host "Installing $($Extensions.Count) extensions..." -ForegroundColor Green
    $installed = 0
    $failed = 0
    
    foreach ($extension in $Extensions) {
        Write-Host "  Installing: $extension" -ForegroundColor Gray
        try {
            $result = code --profile $ProfileName --install-extension $extension --force 2>&1
            if ($LASTEXITCODE -eq 0) {
                $installed++
                Write-Host "    OK Installed" -ForegroundColor Green
            } else {
                $failed++
                Write-Host "    X Error: $result" -ForegroundColor Red
            }
        } catch {
            $failed++
            Write-Host "    X Error: $_" -ForegroundColor Red
        }
    }
    
    Write-Host ""
    Write-Host "Summary for profile '$ProfileName':" -ForegroundColor Cyan
    Write-Host "  Installed: $installed" -ForegroundColor Green
    Write-Host "  Failed: $failed" -ForegroundColor $(if ($failed -gt 0) { "Red" } else { "Green" })
}

# Main Script
Write-Host "========================================" -ForegroundColor Magenta
Write-Host "VS Code Profiles Setup" -ForegroundColor Magenta
Write-Host "========================================" -ForegroundColor Magenta

# Read common extensions
$commonExtensions = Get-Extensions -FilePath ".\extensions-common.txt"
Write-Host ""
Write-Host "Common extensions: $($commonExtensions.Count)" -ForegroundColor Yellow

# Automatically discover all extension files (excluding common)
$extensionFiles = Get-ChildItem -Path ".\extensions-*.txt" | Where-Object { $_.Name -ne "extensions-common.txt" }

if ($extensionFiles.Count -eq 0) {
    Write-Host ""
    Write-Host "No profile extension files found!" -ForegroundColor Red
    Write-Host "Create files named 'extensions-<ProfileName>.txt' to define profiles." -ForegroundColor Yellow
    exit 1
}

Write-Host "Found $($extensionFiles.Count) profile(s) to create" -ForegroundColor Yellow
Write-Host ""

# Build profiles array from discovered files
$profiles = @()
foreach ($file in $extensionFiles) {
    # Extract profile name from filename (e.g., "extensions-python.txt" -> "python")
    $baseProfileName = $file.BaseName -replace '^extensions-', ''
    # Replace dashes/underscores with spaces and convert to lowercase first
    $normalizedName = $baseProfileName.Replace('-', ' ').Replace('_', ' ').ToLower()
    # Capitalize first letter of each word (TitleCase)
    $profileName = (Get-Culture).TextInfo.ToTitleCase($normalizedName)
    
    $profiles += @{
        Name = $profileName
        File = $file.FullName
    }
    
    Write-Host "  - $profileName" -ForegroundColor Gray
}

# Create each profile
foreach ($profile in $profiles) {
    # Read specific extensions
    $specificExtensions = Get-Extensions -FilePath $profile.File
    
    # Combine common + specific (remove duplicates)
    $allExtensions = ($commonExtensions + $specificExtensions) | Select-Object -Unique
    
    # Create the profile
    Create-Profile -ProfileName $profile.Name -Extensions $allExtensions
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Magenta
Write-Host "Setup completed!" -ForegroundColor Magenta
Write-Host "========================================" -ForegroundColor Magenta
Write-Host ""
Write-Host "To use a profile, run:" -ForegroundColor Cyan
Write-Host '  code --profile "Profile Name"' -ForegroundColor White
Write-Host ""
Write-Host "Example:" -ForegroundColor Cyan
Write-Host '  code --profile Python' -ForegroundColor White
Write-Host '  code --profile Java' -ForegroundColor White
