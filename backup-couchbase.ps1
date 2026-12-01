# ==============================================================================
# Couchbase Enterprise Edition Interactive Full Cluster & RBAC Backup Script
# ==============================================================================

# --- Configuration Variables ---
$CbBackupMgrPath = "C:\Program Files\Couchbase\Server\bin\cbbackupmgr.exe"
$ArchiveDir      = "C:\couchbase_backups"
$RepoName        = "cluster_full_backup"
$ClusterHost     = "couchbase://127.0.0.1" # Use couchbases:// for TLS/SSL
$Threads         = 4

# --- Pre-flight Checks ---
if (-Not (Test-Path -Path $CbBackupMgrPath)) {
    Write-Error "cbbackupmgr.exe not found at $CbBackupMgrPath. Verify your Couchbase installation path."
    exit 1
}

# --- Interactive Credential Prompt ---
Write-Host "Please enter your Couchbase Administrator or Backup User credentials." -ForegroundColor Cyan
$Credential = Get-Credential -UserName "Administrator" -Message "Enter Couchbase Cluster Credentials"

if ($null -eq $Credential) {
    Write-Warning "Operation cancelled by user. No credentials provided."
    exit 1
}

# Extract plaintext username and password from PSCredential object
$Username = $Credential.UserName
$BSTR     = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($Credential.Password)
$Password = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($BSTR)
[System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($BSTR)

if (-Not (Test-Path -Path $ArchiveDir)) {
    New-Item -ItemType Directory -Path $ArchiveDir -Force | Out-Null
    Write-Host "Created archive directory: $ArchiveDir"
}

# Pass credentials via environment variables to avoid exposing passwords in process lists
$env:CB_USERNAME = $Username
$env:CB_PASSWORD = $Password

try {
    # 1. Initialize the backup repository if it does not already exist
    # --enable-users captures local/external users, hashed passwords, groups, and permissions
    $RepoPath = Join-Path -Path $ArchiveDir -ChildPath $RepoName
    if (-Not (Test-Path -Path $RepoPath)) {
        Write-Host "Initializing new backup repository '$RepoName' with user/RBAC backup enabled..."
        & $CbBackupMgrPath config `
            --archive $ArchiveDir `
            --repo $RepoName `
            --enable-users

        if ($LASTEXITCODE -ne 0) {
            throw "Failed to configure backup repository (Exit Code: $LASTEXITCODE)."
        }
    }

    # 2. Execute the backup (First run is full; subsequent runs are incremental)
    Write-Host "Starting Couchbase cluster backup to $RepoPath as '$Username'..."
    & $CbBackupMgrPath backup `
        --archive $ArchiveDir `
        --repo $RepoName `
        --cluster $ClusterHost `
        --threads $Threads

    if ($LASTEXITCODE -ne 0) {
        throw "Backup failed (Exit Code: $LASTEXITCODE). If interrupted, run with --resume or --purge."
    }

    # 3. Verify the backup contents
    Write-Host "`nBackup completed successfully. Verifying archive summary..." -ForegroundColor Green
    & $CbBackupMgrPath info --archive $ArchiveDir --repo $RepoName

}
catch {
    Write-Error $_
    exit 1
}
finally {
    # Clear sensitive variables and environment variables from memory
    $Password = $null
    Remove-Item Env:\CB_USERNAME -ErrorAction SilentlyContinue
    Remove-Item Env:\CB_PASSWORD -ErrorAction SilentlyContinue
}
