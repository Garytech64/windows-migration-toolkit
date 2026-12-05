# ==========================================
# Printer Inventory Script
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

$ReportPath = "$ReportFolder\Printers_${ComputerName}_$Date.csv"


Write-Host "Collecting printer information..." -ForegroundColor Cyan



# Get default printer

$DefaultPrinter = (
    Get-CimInstance Win32_Printer |
    Where-Object { $_.Default -eq $true }
).Name



# Get printers

$Printers = Get-CimInstance Win32_Printer |
Where-Object {
    $_.Name -notmatch "Microsoft Print|OneNote|XPS|Fax"
}



if ($Printers) {

    $Report = foreach ($Printer in $Printers) {

        [PSCustomObject]@{

            ComputerName   = $ComputerName

            PrinterName    = $Printer.Name

            DriverName     = $Printer.DriverName

            PortName       = $Printer.PortName

            DefaultPrinter = if ($Printer.Name -eq $DefaultPrinter) {
                "Yes"
            }
            else {
                "No"
            }

            NetworkPrinter = if ($Printer.Network) {
                "Yes"
            }
            else {
                "No"
            }

            Status         = $Printer.Status

        }

    }

}
else {

    $Report = [PSCustomObject]@{

        ComputerName   = $ComputerName

        PrinterName    = ""

        DriverName     = ""

        PortName       = ""

        DefaultPrinter = ""

        NetworkPrinter = ""

        Status         = "No printers found"

    }

}



# Export CSV

$Report | Export-Csv $ReportPath -NoTypeInformation -Encoding UTF8



Write-Host ""

Write-Host "Printer inventory complete" -ForegroundColor Green

Write-Host $ReportPath