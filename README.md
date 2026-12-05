# Windows Migration Toolkit

PowerShell scripts for moving user data from an old Windows PC to its replacement.

## Workflow
Start → Capture → Package (optional) → Restore → Verify

Run from the toolkit folder. It can be on any drive letter.
Review the scripts before running them.

### Old PC
You can double-click `Run-Migration.cmd` instead of typing the command in step 1.
It runs `Start-Migration.ps1` from the same folder.

1. Create the job, collect inventory and select users:
   `powershell.exe -ExecutionPolicy Bypass -File .\Start-Migration.ps1`
2. Capture the user data:
   `powershell.exe -ExecutionPolicy Bypass -File .\Scripts\Capture-Migration.ps1`
3. Check the reports and captured files.
4. Optional: create a portable package:
   `powershell.exe -ExecutionPolicy Bypass -File .\Scripts\Prepare-RestorePackage.ps1`

### Replacement PC
5. From the toolkit or restore package folder, run:
   `powershell.exe -ExecutionPolicy Bypass -File .\Scripts\Restore-Migration.ps1`
6. Select the user and folders to restore.
7. Check the results and log, then confirm the user can open their files.

Do not run `Start-Migration.ps1` on the replacement PC.

## Features
- Restore by folder: Desktop, Documents, Downloads, Pictures, Favourites, SSH, AppData
- Packaging can be resumed; Robocopy skips files already copied
- Reports successful, failed and skipped items

## Testing
Restore package workflow tested between two lab machines:
871 files (6.124 GB) copied, 0 failed, 0 mismatched.

## Data safety
Captured data can include private files, SSH keys and application data.
Never upload job folders or restore packages to GitHub.
Keep the source data until the migration is signed off.
