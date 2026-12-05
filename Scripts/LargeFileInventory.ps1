# ==========================================
# Large File Inventory Script
# GaryTech Migration Toolkit
# ==========================================


# Load migration configuration

. "$PSScriptRoot\..\Config\Config.ps1"


# Check migration job exists

if (-not $Global:MigrationJob) {
    Write-Error "Migration job not defined. Run Start-Migration.ps1 first."
    exit
}


# Reports folder

$ReportFolder = Join-Path $Global:MigrationJob "Reports"


if (!(Test-Path $ReportFolder)) {
    New-Item -Path $ReportFolder -ItemType Directory -Force | Out-Null
}


# Report filename

$ComputerName = $env:COMPUTERNAME

$Date = Get-Date -Format "yyyy-MM-dd_HHmm"

$ReportPath = "$ReportFolder\LargeFiles_${ComputerName}_$Date.csv"



Write-Host "Scanning for large files..." -ForegroundColor Cyan



# Size threshold

# 500MB

$Threshold = 500MB



# Scan user data only

$UserPath = "C:\Users"



$Files = Get-ChildItem $UserPath `
    -File `
    -Recurse `
    -Force `
    -ErrorAction SilentlyContinue |
Where-Object {
    $_.Length -ge $Threshold
}



$Report = foreach ($File in $Files) {

    [PSCustomObject]@{

        CaptureDate  = $Date

        ComputerName = $ComputerName

        FileName     = $File.Name

        Extension    = $File.Extension

        SizeGB       = [math]::Round(($File.Length / 1GB), 2)

        FullPath     = $File.FullName

        LastModified = $File.LastWriteTime

    }

}



if ($Report) {

    $Report |
    Sort-Object SizeGB -Descending |
    Export-Csv $ReportPath -NoTypeInformation -Encoding UTF8

}
else {

    [PSCustomObject]@{
        CaptureDate  = $Date
        ComputerName = $ComputerName
        FileName     = ""
        Extension    = ""
        SizeGB       = ""
        FullPath     = ""
        LastModified = ""
        Status       = "No files larger than 500 MB found"
    } |
    Export-Csv $ReportPath -NoTypeInformation -Encoding UTF8

}



Write-Host ""

Write-Host "Large file inventory complete." -ForegroundColor Green

Write-Host "Report saved to:"

Write-Host $ReportPath -ForegroundColor Yellow