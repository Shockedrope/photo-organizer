# Photo Organizer

A PowerShell script that automatically organizes photos and videos from SD cards or folders into a structured `YYYY/MM/DD` directory format based on EXIF metadata, with built-in verification and optional cleanup.

## Features

- 📸 **EXIF Data Processing** - Reads photo metadata to determine actual date taken
- 📁 **Smart Organization** - Creates `YYYY/MM/DD` folder structure automatically  
- ✅ **File Verification** - Uses MD5 hashing to verify successful transfers
- 🗑️ **Safe Cleanup** - Optional deletion of source files after verification
- 🔄 **Duplicate Handling** - Automatically renames duplicates with counters
- 💾 **Disk Space Check** - Validates available space before operations
- 🛡️ **Error Handling** - Robust error handling and recovery
- 📊 **Progress Reporting** - Real-time status updates and summary statistics

## Supported File Types

- **Photos**: JPG, JPEG, PNG, CR2, CR3, RAW, NEF, ARW, DNG
- **Videos**: MP4, MOV, AVI, MKV

## Requirements

- Windows PowerShell 5.1 or later
- Appropriate permissions to read source and write to destination folders

## Installation

1. Clone or download the script to your local machine
2. Ensure PowerShell execution policy allows script execution:
   ```powershell
   Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
   ```

## Usage

### Basic Syntax
```powershell
.\PhotoOrganizer.ps1 -SourcePath "SOURCE_FOLDER" -DestinationPath "DESTINATION_FOLDER" [-SkipDelete]
```

### Parameters

| Parameter | Required | Description |
|-----------|----------|-------------|
| `-SourcePath` | ✅ Yes | Path to SD card or folder containing photos/videos |
| `-DestinationPath` | ✅ Yes | Destination folder for organized files |
| `-SkipDelete` | ❌ No | Keep files on source after copying (recommended for testing) |

### Examples

#### Test Run (Recommended First)
```powershell
# Test without deleting source files
.\PhotoOrganizer.ps1 -SourcePath "E:\DCIM" -DestinationPath "C:\Photos\Test" -SkipDelete
```

#### Production Run
```powershell
# Full run with cleanup (will prompt before deleting)
.\PhotoOrganizer.ps1 -SourcePath "E:\DCIM\100CANON" -DestinationPath "C:\Users\John\Pictures\Organized"
```

#### Real-world Examples
```powershell
# Canon camera SD card
.\PhotoOrganizer.ps1 -SourcePath "F:\DCIM\100CANON" -DestinationPath "C:\Photos\2024_Vacation"

# iPhone backup folder
.\PhotoOrganizer.ps1 -SourcePath "C:\Users\Jane\Desktop\iPhone_Photos" -DestinationPath "D:\Pictures\iPhone" -SkipDelete

# Nikon camera with cleanup
.\PhotoOrganizer.ps1 -SourcePath "G:\DCIM\100NIKON" -DestinationPath "C:\Photography\Wildlife_2024"
```

## How It Works

1. **Validation** - Checks source exists, validates paths aren't identical
2. **Disk Space** - Calculates total file size and verifies available space
3. **File Discovery** - Scans for supported photo/video file types
4. **EXIF Processing** - Reads metadata to determine date taken (falls back to creation date)
5. **Organization** - Creates `YYYY/MM/DD` folder structure
6. **Transfer** - Copies files to organized destinations
7. **Verification** - Uses MD5 hash comparison to ensure integrity
8. **Cleanup** - Optionally deletes verified source files (with confirmation)

## Output Structure

```
Destination Folder/
├── 2024/
│   ├── 01/
│   │   ├── 15/
│   │   │   ├── IMG_001.jpg
│   │   │   └── VID_002.mp4
│   │   └── 28/
│   │       └── IMG_003.cr3
│   └── 12/
│       └── 25/
│           ├── Christmas_001.jpg
│           └── Christmas_002.jpg
└── 2025/
    └── 01/
        └── 01/
            └── NewYear_001.mov
```

## Safety Features

- **Path Validation** - Prevents accidental overwriting of source
- **File Verification** - MD5 hash checking ensures data integrity
- **Confirmation Prompts** - User must confirm deletion operations
- **Duplicate Handling** - Automatic renaming prevents overwrites
- **Error Recovery** - Failed transfers don't trigger deletions
- **Disk Space Monitoring** - Pre-flight space validation

## Troubleshooting

### Execution Policy Error
```powershell
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
```

### Permission Denied
- Run PowerShell as Administrator
- Check folder permissions on source and destination

### EXIF Reading Issues
- Script falls back to file creation date if EXIF unavailable
- Ensure files aren't corrupted or locked by other applications

### COM Object Errors
- Script includes automatic COM object cleanup
- Restart PowerShell session if issues persist

## Script Output

The script provides detailed progress information:

```
========================================
Photo Organizer with Auto-Cleanup
========================================

Source: E:\DCIM\100CANON
Destination: C:\Photos\Vacation2024

Found 127 files to process

Processing: IMG_0001.jpg
  Created folder: C:\Photos\Vacation2024\2024\07\15
  ✓ Verified: IMG_0001.jpg -> 2024/07/15

Processing: VID_0002.mp4
  ✓ Verified: VID_0002.mp4 -> 2024/07/15

========================================
Transfer Summary
========================================
Successfully transferred: 127 files
Failed transfers: 0 files
Total size transferred: 2.34 GB

All files verified successfully!

Delete all 127 files from SD card? (yes/no): yes

Deleting verified files from source...
  Deleted: IMG_0001.jpg
  Deleted: VID_0002.mp4

✓ Cleanup complete!

Done!
```

## License

This project is provided as-is for personal and educational use.

## Contributing

Feel free to submit issues, suggestions, or improvements via pull requests.