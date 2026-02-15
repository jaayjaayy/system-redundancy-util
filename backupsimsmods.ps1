function Show-Notification {
    param (
        [string]$title,
        [string]$message,
        [string]$folderPath
    )

    [Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime] > $null
    [Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime] > $null

    $template = [Windows.UI.Notifications.ToastNotificationManager]::GetTemplateContent([Windows.UI.Notifications.ToastTemplateType]::ToastText02)
    $toastXml = $template
    $stringElements = $toastXml.GetElementsByTagName("text")
    $stringElements.Item(0).AppendChild($toastXml.CreateTextNode($title)) > $null
    $stringElements.Item(1).AppendChild($toastXml.CreateTextNode($message)) > $null

    $launchAttr = $toastXml.CreateAttribute("launch")
    $launchAttr.Value = "explorer.exe $folderPath"
    $toastXml.DocumentElement.SetAttributeNode($launchAttr) > $null

    $toast = [Windows.UI.Notifications.ToastNotification]::new($toastXml)
    $notifier = [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier("Sims 4 Backup Script")
    $notifier.Show($toast)
}

# 1. Sims 4 root folder — not just Mods
$simsFolder = "$env:USERPROFILE\Documents\Electronic Arts\The Sims 4"

# 2. Backup destination folder
$backupFolder = "D:\Sims4_Backups"
if (-not (Test-Path $backupFolder)) {
    New-Item -ItemType Directory -Path $backupFolder | Out-Null
}

# 3. Confirm Sims 4 folder exists
if (-not (Test-Path $simsFolder)) {
    Show-Notification -title "Sims Backup Failed" -message "Sims 4 folder not found at $simsFolder" -folderPath $backupFolder
    exit
}

# 4. Timestamped backup folder (MM-dd-yyyy_hh-mmtt format)
$date = Get-Date -Format "MM-dd-yyyy_hh-mmtt"
$backupPath = Join-Path $backupFolder "Sims4Backup_$date"
$logPath = "$backupFolder\backup_log_$date.txt"

# 5. Copy Sims 4 folder (full) using Robocopy
robocopy $simsFolder $backupPath /MIR /R:2 /W:5 /LOG:"$logPath"

# 6. Verify backup folder exists
if (-not (Test-Path $backupPath)) {
    Show-Notification -title "Sims Backup Failed" -message "Robocopy did not create backup folder." -folderPath $backupFolder
    exit
}

# 7. Measure backup size
$sizeBytes = (Get-ChildItem $backupPath -Recurse -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
$sizeGB = [math]::Round($sizeBytes / 1GB, 2)

# 8. Keep only the 3 most recent backups
$backups = Get-ChildItem $backupFolder -Directory -Filter "Sims4Backup_*" | Sort-Object LastWriteTime -Descending
if ($backups.Count -gt 3) {
    $oldOnes = $backups | Select-Object -Skip 3
    $oldOnes | ForEach-Object {
        Remove-Item $_.FullName -Recurse -Force
    }
}

# 9. Final notification
$finalMsg = "Backup complete: Sims4Backup_$date ($sizeGB GB). Log: $logPath"
Show-Notification -title "Sims Backup Finished" -message $finalMsg -folderPath $backupFolder
