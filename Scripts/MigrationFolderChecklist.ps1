# Migration Folder Checklist
# PC Migration Toolkit

$ReportFolder = "E:\Migration\Reports"

$ComputerName = $env:COMPUTERNAME
$Date = Get-Date -Format "yyyy-MM-dd_HHmm"

$ReportPath = "$ReportFolder\MigrationFolders_${ComputerName}_$Date.csv"


$UserProfiles = Get-ChildItem "C:\Users" -Directory |
Where-Object {
    $_.Name -notin @(
        "Public",
        "Default",
        "Default User",
        "All Users"
    )
}


$Folders = @(
    "Desktop",
    "Documents",
    "Downloads",
    "Pictures",
    "Music",
    "Videos",
    "OneDrive",
    ".ssh",
    ".vscode",
    "source"
)


$Report = foreach ($User in $UserProfiles) {

    foreach ($Folder in $Folders) {

        $Path = Join-Path $User.FullName $Folder

        if (Test-Path $Path) {

            $Size = Get-ChildItem $Path -File -Recurse -Force `
                -ErrorAction SilentlyContinue |
            Measure-Object Length -Sum


            [PSCustomObject]@{

                ComputerName = $ComputerName
                Username     = $User.Name
                Folder       = $Folder
                Path         = $Path
                Exists       = "Yes"
                SizeGB       = [math]::Round(($Size.Sum / 1GB), 2)

            }

        }
        else {

            [PSCustomObject]@{

                ComputerName = $ComputerName
                Username     = $User.Name
                Folder       = $Folder
                Path         = $Path
                Exists       = "No"
                SizeGB       = 0

            }

        }

    }

}


$Report |
Export-Csv $ReportPath -NoTypeInformation -Encoding UTF8


Write-Host ""
Write-Host "Migration folder checklist complete" -ForegroundColor Green
Write-Host $ReportPath -ForegroundColor Yellow