# ==========================================
# MSP PC Replacement Toolkit Configuration
# ==========================================

$MigrationRoot = Split-Path $PSScriptRoot -Parent

$Paths = @{

    Root    = $MigrationRoot

    Jobs    = Join-Path $MigrationRoot "Jobs"

    Scripts = Join-Path $MigrationRoot "Scripts"

    USMT    = Join-Path $MigrationRoot "USMT\amd64"
}