# ==========================================
# User Profile Inventory Script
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

$ReportPath = "$ReportFolder\UserProfiles_${ComputerName}_$Date.csv"


Write-Host "Collecting user profile information..." -ForegroundColor Cyan



# Find local user profiles

$Profiles = Get-CimInstance Win32_UserProfile |
Where-Object {
    $_.LocalPath -like "C:\Users\*" -and
    $_.Special -eq $false
}



$Report = foreach ($UserProfile in $Profiles) {

    $ProfileSize = 0


    if (Test-Path $UserProfile.LocalPath) {

        try {

            $ProfileSize = [math]::Round(
                ((Get-ChildItem $UserProfile.LocalPath `
                        -Recurse `
                        -Force `
                        -ErrorAction SilentlyContinue |
                    Measure-Object Length -Sum).Sum / 1GB), 2
            )

        }
        catch {
            $ProfileSize = 0
        }

    }



    [PSCustomObject]@{

        CaptureDate  = $Date

        ComputerName = $ComputerName

        Username     = Split-Path $UserProfile.LocalPath -Leaf

        ProfilePath  = $UserProfile.LocalPath

        SizeGB       = $ProfileSize

        Loaded       = $UserProfile.Loaded

        LastUseTime  = $UserProfile.LastUseTime

    }

}



if ($Report) {

    $Report |
    Export-Csv $ReportPath -NoTypeInformation -Encoding UTF8

}
else {

    [PSCustomObject]@{

        CaptureDate  = $Date

        ComputerName = $ComputerName

        Username     = ""

        ProfilePath  = ""

        SizeGB       = ""

        Loaded       = ""

        LastUseTime  = ""

        Status       = "No user profiles found"

    } |
    Export-Csv $ReportPath -NoTypeInformation -Encoding UTF8

}



Write-Host ""

Write-Host "User profile inventory complete." -ForegroundColor Green

Write-Host "Report saved to:"

Write-Host $ReportPath -ForegroundColor Yellow