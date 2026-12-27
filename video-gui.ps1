Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

[System.Windows.Forms.Application]::EnableVisualStyles()

$scriptDir = [System.AppDomain]::CurrentDomain.BaseDirectory
if ([string]::IsNullOrWhiteSpace($scriptDir)) { $scriptDir = $PSScriptRoot }
if ([string]::IsNullOrWhiteSpace($scriptDir)) { $scriptDir = (Get-Location).Path }

$templatePath = Join-Path $scriptDir "BIO221-video-blackboard.html"
$iconPath = Join-Path $scriptDir "app.ico"
$desktopPath = [Environment]::GetFolderPath("Desktop")
$outputPath = Join-Path $desktopPath "Badeeavideo.html"

$state = @{
    VideoPath = ""
}

$form = New-Object System.Windows.Forms.Form
$form.Text = "Badeeavideo Converter"
$form.Icon = New-Object System.Drawing.Icon($iconPath)
$form.ShowInTaskbar = $true
$form.Size = New-Object System.Drawing.Size(680, 270)
$form.StartPosition = "CenterScreen"
$form.FormBorderStyle = "FixedDialog"
$form.MaximizeBox = $false
$form.Font = New-Object System.Drawing.Font("Segoe UI", 10)

$lblHeader = New-Object System.Windows.Forms.Label
$lblHeader.Text = "Convert Video to Base64 HTML Template | تحويل ملف الفيديو إلى كود"
$lblHeader.Location = New-Object System.Drawing.Point(20, 15)
$lblHeader.Size = New-Object System.Drawing.Size(625, 28)
$lblHeader.Font = New-Object System.Drawing.Font("Segoe UI", 12, [System.Drawing.FontStyle]::Bold)

$lblVideo = New-Object System.Windows.Forms.Label
$lblVideo.Text = "MP4 only, max 300 MB | بحد أقصى 300 ميجابايت MP4 فقط"
$lblVideo.Location = New-Object System.Drawing.Point(20, 55)
$lblVideo.Size = New-Object System.Drawing.Size(625, 22)

$txtVideo = New-Object System.Windows.Forms.TextBox
$txtVideo.Location = New-Object System.Drawing.Point(20, 81)
$txtVideo.Size = New-Object System.Drawing.Size(525, 28)
$txtVideo.ReadOnly = $true

$btnBrowse = New-Object System.Windows.Forms.Button
$btnBrowse.Text = "Browse..."
$btnBrowse.Location = New-Object System.Drawing.Point(555, 80)
$btnBrowse.Size = New-Object System.Drawing.Size(90, 30)

$progressBar = New-Object System.Windows.Forms.ProgressBar
$progressBar.Location = New-Object System.Drawing.Point(20, 120)
$progressBar.Size = New-Object System.Drawing.Size(625, 22)
$progressBar.Style = "Continuous"

$btnConvert = New-Object System.Windows.Forms.Button
$btnConvert.Text = "Start Conversion | بدء التحويل"
$btnConvert.Location = New-Object System.Drawing.Point(20, 152)
$btnConvert.Size = New-Object System.Drawing.Size(625, 38)
$btnConvert.BackColor = [System.Drawing.Color]::FromArgb(24, 119, 92)
$btnConvert.ForeColor = [System.Drawing.Color]::White
$btnConvert.FlatStyle = "Flat"

$lblStatus = New-Object System.Windows.Forms.Label
$lblStatus.Text = "Ready الجاهزية"
$lblStatus.Location = New-Object System.Drawing.Point(20, 200)
$lblStatus.Size = New-Object System.Drawing.Size(625, 24)

$btnBrowse.Add_Click({
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Filter = "Video Files (*.mp4;*.mov;*.webm;*.m4v)" + [char]124 + "*.mp4;*.mov;*.webm;*.m4v" + [char]124 + "All Files (*.*)" + [char]124 + "*.*"
    if ($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $state.VideoPath = $dlg.FileName
        $txtVideo.Text = $dlg.FileName
        $fileInfo = Get-Item -LiteralPath $dlg.FileName
        $sizeMB = [math]::Round($fileInfo.Length / 1MB, 1)
        if ($sizeMB -gt 65) {
            $lblStatus.Text = "Warning: Video is $sizeMB MB (may exceed 90MB output limit)."
        } else {
            $lblStatus.Text = "Ready. Selected video size: $sizeMB MB."
        }
    }
})

$btnConvert.Add_Click({
    try {
        if ([string]::IsNullOrWhiteSpace($state.VideoPath) -or -not (Test-Path -LiteralPath $state.VideoPath)) {
            $lblStatus.Text = "Please select a video file first."
            return
        }
        if (-not (Test-Path -LiteralPath $templatePath)) {
            $lblStatus.Text = "Template BIO221-video-blackboard.html not found."
            return
        }

        $btnConvert.Enabled = $false
        $btnBrowse.Enabled = $false
        $progressBar.Value = 25
        $lblStatus.Text = "Reading template..."
        $form.Refresh()

        $templateContent = [System.IO.File]::ReadAllText($templatePath, [System.Text.Encoding]::UTF8)
$marker = "base64,"
$markerIndex = $templateContent.IndexOf($marker)
if ($markerIndex -lt 0) {
    throw "Could not find base64, inside template."
}

$dataStartIndex = $markerIndex + $marker.Length
$closeQuoteIndex = $templateContent.IndexOf('"', $dataStartIndex)
if ($closeQuoteIndex -lt 0) {
    throw "Could not find closing quote after base64 data."
}

$progressBar.Value = 60
$lblStatus.Text = "Encoding video to Base64..."
$form.Refresh()

$videoBytes = [System.IO.File]::ReadAllBytes($state.VideoPath)
$base64Video = [Convert]::ToBase64String($videoBytes)

$progressBar.Value = 85
$lblStatus.Text = "Writing Badeeavideo.html to Desktop..."
$form.Refresh()

$prefixPart = $templateContent.Substring(0, $dataStartIndex)
$suffixPart = $templateContent.Substring($closeQuoteIndex)
$finalHtml = $prefixPart + $base64Video + $suffixPart

        $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
        [System.IO.File]::WriteAllText($outputPath, $finalHtml, $utf8NoBom)

        $progressBar.Value = 100
        $lblStatus.Text = "Done! Saved to Desktop: Badeeavideo.html"
        [System.Windows.Forms.MessageBox]::Show("Saved Badeeavideo.html to Desktop.", "Success", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information) | Out-Null
    }
    catch {
        $progressBar.Value = 0
        $lblStatus.Text = "Error: $($_.Exception.Message)"
        [System.Windows.Forms.MessageBox]::Show("Error: $($_.Exception.Message)", "Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error) | Out-Null
    }
    finally {
        $btnConvert.Enabled = $true
        $btnBrowse.Enabled = $true
    }
})
$form.Controls.AddRange(@(
    $lblHeader,
    $lblVideo,
    $txtVideo,
    $btnBrowse,
    $progressBar,
    $btnConvert,
    $lblStatus
))
[void]$form.ShowDialog()
