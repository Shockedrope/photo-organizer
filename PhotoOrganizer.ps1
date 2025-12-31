# Photo Organizer Script with Verification and Cleanup
# Reads EXIF data from photos and organizes them into YYYY/MM/DD folder structure
# Verifies transfer and deletes source files after confirmation

param(
    [Parameter(Mandatory=$true)]
    [string]$SourcePath,
    
    [Parameter(Mandatory=$true)]
    [string]$DestinationPath,
    
    [switch]$SkipDelete  # Use -SkipDelete to keep files on SD card (for testing)
)

# Function to get the date taken from EXIF data
function Get-DateTaken {
    param([string]$FilePath)
    
    $shell = $null
    try {
        $shell = New-Object -ComObject Shell.Application
        $folder = $shell.Namespace((Get-Item $FilePath).DirectoryName)
        $file = $folder.ParseName((Get-Item $FilePath).Name)
        
        # Property 12 is "Date taken" in Windows
        $dateTaken = $folder.GetDetailsOf($file, 12)
        
        if ($dateTaken) {
            # Parse the date string (format may vary by locale)
            $parsedDate = $null
            if ([DateTime]::TryParse($dateTaken, [ref]$parsedDate)) {
                return $parsedDate
            }
        }
    }
    catch {
        Write-Warning "Could not read EXIF data from $FilePath"
    }
    finally {
        if ($shell) {
            [System.Runtime.Interopservices.Marshal]::ReleaseComObject($shell) | Out-Null
        }
    }
    
    # Fallback to file creation date if EXIF not available
    return (Get-Item $FilePath).CreationTime
}

# Function to verify file integrity
function Test-FileTransfer {
    param(
        [string]$SourceFile,
        [string]$DestFile
    )
    
    if (-not (Test-Path $DestFile)) {
        return $false
    }
    
    $sourceHash = Get-FileHash -Path $SourceFile -Algorithm MD5
    $destHash = Get-FileHash -Path $DestFile -Algorithm MD5
    
    return ($sourceHash.Hash -eq $destHash.Hash)
}

# Main script execution
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Photo Organizer with Auto-Cleanup" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Source: $SourcePath" -ForegroundColor Yellow
Write-Host "Destination: $DestinationPath" -ForegroundColor Yellow
Write-Host ""

# Verify source exists
if (-not (Test-Path $SourcePath)) {
    Write-Error "Source path does not exist: $SourcePath"
    exit 1
}

# Validate that source and destination are different
try {
    $resolvedSource = Resolve-Path $SourcePath -ErrorAction Stop
    $resolvedDest = if (Test-Path $DestinationPath) { Resolve-Path $DestinationPath } else { $DestinationPath }
    
    if ($resolvedSource.Path -eq $resolvedDest) {
        Write-Error "Source and destination cannot be the same path"
        exit 1
    }
}
catch {
    Write-Warning "Could not validate path uniqueness: $($_.Exception.Message)"
}

# Create destination if it doesn't exist
if (-not (Test-Path $DestinationPath)) {
    New-Item -ItemType Directory -Path $DestinationPath -Force | Out-Null
    Write-Host "Created destination folder: $DestinationPath" -ForegroundColor Green
}

# Get all image and video files
$fileExtensions = @('*.jpg', '*.jpeg', '*.png', '*.cr2', '*.cr3', '*.raw', '*.nef', '*.arw', '*.dng', '*.mp4', '*.mov', '*.avi', '*.mkv')
$files = Get-ChildItem -Path $SourcePath -Recurse -Include $fileExtensions

if ($files.Count -eq 0) {
    Write-Host "No photo or video files found in source path." -ForegroundColor Yellow
    exit 0
}

Write-Host "Found $($files.Count) files to process" -ForegroundColor Green

# Check available disk space
$totalFileSize = ($files | Measure-Object -Property Length -Sum).Sum
$destinationDrive = Split-Path $DestinationPath -Qualifier

try {
    $drive = Get-WmiObject -Class Win32_LogicalDisk | Where-Object { $_.DeviceID -eq $destinationDrive }
    if ($drive -and $drive.FreeSpace -lt ($totalFileSize * 1.1)) {  # Add 10% buffer
        Write-Warning "Insufficient disk space. Required: $([math]::Round($totalFileSize / 1GB, 2)) GB, Available: $([math]::Round($drive.FreeSpace / 1GB, 2)) GB"
        $continue = Read-Host "Continue anyway? (yes/no)"
        if ($continue -ne "yes") {
            Write-Host "Operation cancelled by user" -ForegroundColor Yellow
            exit 0
        }
    }
}
catch {
    Write-Warning "Could not check disk space: $($_.Exception.Message)"
}

Write-Host ""

# Track results
$transferred = @()
$failed = @()
$totalSize = 0

# Process each file
foreach ($file in $files) {
    Write-Host "Processing: $($file.Name)" -ForegroundColor Cyan
    
    # Get the date taken
    $dateTaken = Get-DateTaken -FilePath $file.FullName
    
    # Create folder structure YYYY/MM/DD
    $year = $dateTaken.ToString("yyyy")
    $month = $dateTaken.ToString("MM")
    $day = $dateTaken.ToString("dd")
    
    $targetFolder = Join-Path -Path $DestinationPath -ChildPath "$year\$month\$day"
    
    # Create target folder if it doesn't exist
    if (-not (Test-Path $targetFolder)) {
        New-Item -ItemType Directory -Path $targetFolder -Force | Out-Null
        Write-Host "  Created folder: $targetFolder" -ForegroundColor Gray
    }
    
    # Build target file path
    $targetFile = Join-Path -Path $targetFolder -ChildPath $file.Name
    
    # Handle duplicate filenames
    $counter = 1
    while (Test-Path $targetFile) {
        $baseName = [System.IO.Path]::GetFileNameWithoutExtension($file.Name)
        $extension = [System.IO.Path]::GetExtension($file.Name)
        $targetFile = Join-Path -Path $targetFolder -ChildPath "${baseName}_${counter}${extension}"
        $counter++
    }
    
    try {
        # Copy the file
        Copy-Item -Path $file.FullName -Destination $targetFile -Force
        
        # Verify the transfer
        if (Test-FileTransfer -SourceFile $file.FullName -DestFile $targetFile) {
            Write-Host "  [OK] Verified: $($file.Name) -> $year/$month/$day" -ForegroundColor Green
            $transferred += $file
            $totalSize += $file.Length
        }
        else {
            Write-Host "  [X] Verification FAILED: $($file.Name)" -ForegroundColor Red
            $failed += $file
            # Remove the potentially corrupted destination file
            Remove-Item -Path $targetFile -Force -ErrorAction SilentlyContinue
        }
    }
    catch {
        Write-Host "  [X] Transfer FAILED: $($file.Name) - $($_.Exception.Message)" -ForegroundColor Red
        $failed += $file
    }
}

# Summary
Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "Transfer Summary" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Successfully transferred: $($transferred.Count) files" -ForegroundColor Green
Write-Host "Failed transfers: $($failed.Count) files" -ForegroundColor $(if ($failed.Count -gt 0) { "Red" } else { "Green" })
Write-Host "Total size transferred: $([math]::Round($totalSize / 1MB, 2)) MB" -ForegroundColor Yellow

# Delete source files if verification passed and not in skip mode
if (-not $SkipDelete) {
    if ($failed.Count -eq 0 -and $transferred.Count -gt 0) {
        Write-Host "`nAll files verified successfully!" -ForegroundColor Green
        
        $confirmation = Read-Host "`nDelete all $($transferred.Count) files from SD card? (yes/no)"
        
        if ($confirmation -eq "yes") {
            Write-Host "`nDeleting verified files from source..." -ForegroundColor Yellow
            
            foreach ($file in $transferred) {
                try {
                    Remove-Item -Path $file.FullName -Force
                    Write-Host "  Deleted: $($file.Name)" -ForegroundColor Gray
                }
                catch {
                    Write-Host "  Failed to delete: $($file.Name) - $($_.Exception.Message)" -ForegroundColor Red
                }
            }
            
            Write-Host "`n[OK] Cleanup complete!" -ForegroundColor Green
        }
        else {
            Write-Host "`nSkipped deletion - files remain on SD card" -ForegroundColor Yellow
        }
    }
    elseif ($failed.Count -gt 0) {
        Write-Host "`n[WARNING] Some files failed to transfer!" -ForegroundColor Red
        Write-Host "Source files will NOT be deleted to prevent data loss." -ForegroundColor Red
        Write-Host "`nFailed files:" -ForegroundColor Yellow
        foreach ($file in $failed) {
            Write-Host "  - $($file.Name)" -ForegroundColor Red
        }
    }
}
else {
    Write-Host "`n-SkipDelete flag used - files remain on SD card" -ForegroundColor Yellow
}

Write-Host "`nDone!" -ForegroundColor Cyan