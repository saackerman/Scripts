#requires -Version 7.0
#requires -PSEdition Core

if (-not $IsWindows) {
    throw 'File Hash Verification requires Windows.'
}

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

[System.Windows.Forms.Application]::EnableVisualStyles()

$script:darkPalette = @{
    Background      = [System.Drawing.Color]::FromArgb(31, 31, 31)
    InputBackground = [System.Drawing.Color]::FromArgb(49, 49, 49)
    Foreground      = [System.Drawing.Color]::FromArgb(204, 204, 204)
    Muted           = [System.Drawing.Color]::FromArgb(157, 157, 157)
    Border          = [System.Drawing.Color]::FromArgb(60, 60, 60)
    Accent          = [System.Drawing.Color]::FromArgb(0, 120, 212)
    ButtonForeground = [System.Drawing.Color]::White
    Success         = [System.Drawing.Color]::FromArgb(115, 201, 145)
    Error           = [System.Drawing.Color]::FromArgb(241, 76, 76)
}

$script:lightPalette = @{
    Background      = [System.Drawing.Color]::FromArgb(255, 255, 255)
    InputBackground = [System.Drawing.Color]::FromArgb(255, 255, 255)
    Foreground      = [System.Drawing.Color]::FromArgb(59, 59, 59)
    Muted           = [System.Drawing.Color]::FromArgb(97, 97, 97)
    Border          = [System.Drawing.Color]::FromArgb(206, 206, 206)
    Accent          = [System.Drawing.Color]::FromArgb(0, 120, 212)
    ButtonForeground = [System.Drawing.Color]::White
    Success         = [System.Drawing.Color]::FromArgb(56, 138, 52)
    Error           = [System.Drawing.Color]::FromArgb(161, 38, 13)
}

$hashLengths = @{
    MD5    = 32
    SHA1   = 40
    SHA256 = 64
    SHA384 = 96
    SHA512 = 128
}

$algorithmNames = @{
    'MD5 (legacy)'         = 'MD5'
    'SHA1 (legacy)'        = 'SHA1'
    'SHA256 (recommended)' = 'SHA256'
    SHA384                 = 'SHA384'
    SHA512                 = 'SHA512'
}

function Set-VerificationStatus {
    param(
        [Parameter(Mandatory)]
        [string]$Text,

        [Parameter(Mandatory)]
        [ValidateSet('Muted', 'Success', 'Error')]
        [string]$Kind
    )

    $script:themeState.StatusKind = $Kind
    $script:statusLabel.Text = $Text
    $script:statusLabel.ForeColor = $script:themeState.Palette[$Kind]
}

function Set-FormTheme {
    $palette = if ($script:appearanceComboBox.SelectedItem -eq 'Light Mode') {
        $script:lightPalette
    } else {
        $script:darkPalette
    }

    $script:themeState.Palette = $palette
    $script:form.BackColor = $palette.Background
    $script:layoutPanel.BackColor = $palette.Background
    $script:form.ForeColor = $palette.Foreground

    foreach ($control in @(
        $script:pathLabel,
        $script:expectedLabel,
        $script:algorithmLabel,
        $script:appearanceLabel,
        $script:calculatedLabel
    )) {
        $control.ForeColor = $palette.Foreground
    }

    foreach ($textBox in @(
        $script:pathTextBox,
        $script:expectedTextBox,
        $script:calculatedTextBox
    )) {
        $textBox.BackColor = $palette.InputBackground
        $textBox.ForeColor = $palette.Foreground
    }

    foreach ($comboBox in @($script:algorithmComboBox, $script:appearanceComboBox)) {
        $comboBox.BackColor = $palette.InputBackground
        $comboBox.ForeColor = $palette.Foreground
    }

    $script:browseButton.BackColor = $palette.InputBackground
    $script:browseButton.ForeColor = $palette.Foreground
    $script:browseButton.FlatAppearance.BorderColor = $palette.Border
    $script:verifyButton.BackColor = $palette.Accent
    $script:verifyButton.ForeColor = $palette.ButtonForeground
    $script:verifyButton.FlatAppearance.BorderColor = $palette.Accent
    $script:guidanceLabel.ForeColor = $palette.Muted
    $script:statusLabel.ForeColor = $palette[$script:themeState.StatusKind]
}

$form = [System.Windows.Forms.Form]::new()
$form.Text = 'File Hash Verification'
$form.StartPosition = 'CenterScreen'
$form.AutoScaleDimensions = [System.Drawing.SizeF]::new(96, 96)
$form.AutoScaleMode = [System.Windows.Forms.AutoScaleMode]::Dpi
$form.ClientSize = [System.Drawing.Size]::new(760, 470)
$form.MinimumSize = [System.Drawing.Size]::new(700, 500)
$form.FormBorderStyle = 'Sizable'
$form.MaximizeBox = $true

$layoutPanel = [System.Windows.Forms.TableLayoutPanel]::new()
$layoutPanel.Dock = 'Fill'
$layoutPanel.Padding = [System.Windows.Forms.Padding]::new(18)
$layoutPanel.ColumnCount = 3
$layoutPanel.RowCount = 10
[void]$layoutPanel.ColumnStyles.Add(
    [System.Windows.Forms.ColumnStyle]::new([System.Windows.Forms.SizeType]::Percent, 50)
)
[void]$layoutPanel.ColumnStyles.Add(
    [System.Windows.Forms.ColumnStyle]::new([System.Windows.Forms.SizeType]::Percent, 25)
)
[void]$layoutPanel.ColumnStyles.Add(
    [System.Windows.Forms.ColumnStyle]::new([System.Windows.Forms.SizeType]::Percent, 25)
)
for ($row = 0; $row -lt $layoutPanel.RowCount; $row++) {
    [void]$layoutPanel.RowStyles.Add(
        [System.Windows.Forms.RowStyle]::new([System.Windows.Forms.SizeType]::AutoSize)
    )
}
$form.Controls.Add($layoutPanel)

$pathLabel = [System.Windows.Forms.Label]::new()
$pathLabel.Text = 'File to verify'
$pathLabel.AutoSize = $true
$pathLabel.Margin = [System.Windows.Forms.Padding]::new(0, 4, 0, 6)
$layoutPanel.Controls.Add($pathLabel, 0, 0)
$layoutPanel.SetColumnSpan($pathLabel, 3)

$pathTextBox = [System.Windows.Forms.TextBox]::new()
$pathTextBox.Dock = 'Fill'
$pathTextBox.Margin = [System.Windows.Forms.Padding]::new(0, 0, 8, 12)
$layoutPanel.Controls.Add($pathTextBox, 0, 1)
$layoutPanel.SetColumnSpan($pathTextBox, 2)

$browseButton = [System.Windows.Forms.Button]::new()
$browseButton.Text = 'Browse...'
$browseButton.Size = [System.Drawing.Size]::new(120, 30)
$browseButton.Anchor = 'Top, Right'
$browseButton.Margin = [System.Windows.Forms.Padding]::new(0, 0, 0, 12)
$browseButton.FlatStyle = 'Flat'
$layoutPanel.Controls.Add($browseButton, 2, 1)

$expectedLabel = [System.Windows.Forms.Label]::new()
$expectedLabel.Text = 'Expected hash'
$expectedLabel.AutoSize = $true
$expectedLabel.Margin = [System.Windows.Forms.Padding]::new(0, 2, 0, 6)
$layoutPanel.Controls.Add($expectedLabel, 0, 2)
$layoutPanel.SetColumnSpan($expectedLabel, 3)

$expectedTextBox = [System.Windows.Forms.TextBox]::new()
$expectedTextBox.Dock = 'Fill'
$expectedTextBox.Margin = [System.Windows.Forms.Padding]::new(0, 0, 0, 14)
$layoutPanel.Controls.Add($expectedTextBox, 0, 3)
$layoutPanel.SetColumnSpan($expectedTextBox, 3)

$algorithmLabel = [System.Windows.Forms.Label]::new()
$algorithmLabel.Text = 'Hash algorithm'
$algorithmLabel.AutoSize = $true
$algorithmLabel.Margin = [System.Windows.Forms.Padding]::new(0, 2, 0, 6)
$layoutPanel.Controls.Add($algorithmLabel, 0, 4)

$appearanceLabel = [System.Windows.Forms.Label]::new()
$appearanceLabel.Text = 'Appearance'
$appearanceLabel.AutoSize = $true
$appearanceLabel.Margin = [System.Windows.Forms.Padding]::new(0, 2, 0, 6)
$layoutPanel.Controls.Add($appearanceLabel, 1, 4)

$algorithmComboBox = [System.Windows.Forms.ComboBox]::new()
$algorithmComboBox.DropDownStyle = 'DropDownList'
$algorithmComboBox.FlatStyle = 'Flat'
$algorithmComboBox.Size = [System.Drawing.Size]::new(230, 28)
$algorithmComboBox.Anchor = 'Top, Left'
foreach ($algorithm in @(
    'MD5 (legacy)',
    'SHA1 (legacy)',
    'SHA256 (recommended)',
    'SHA384',
    'SHA512'
)) {
    [void]$algorithmComboBox.Items.Add($algorithm)
}
$algorithmComboBox.SelectedItem = 'SHA256 (recommended)'
$layoutPanel.Controls.Add($algorithmComboBox, 0, 5)

$appearanceComboBox = [System.Windows.Forms.ComboBox]::new()
$appearanceComboBox.DropDownStyle = 'DropDownList'
$appearanceComboBox.FlatStyle = 'Flat'
$appearanceComboBox.Size = [System.Drawing.Size]::new(170, 28)
$appearanceComboBox.Anchor = 'Top, Left'
[void]$appearanceComboBox.Items.AddRange(@('Dark Modern', 'Light Mode'))
$appearanceComboBox.SelectedItem = 'Dark Modern'
$layoutPanel.Controls.Add($appearanceComboBox, 1, 5)

$verifyButton = [System.Windows.Forms.Button]::new()
$verifyButton.Text = 'Verify file'
$verifyButton.Size = [System.Drawing.Size]::new(125, 32)
$verifyButton.Anchor = 'Top, Right'
$verifyButton.FlatStyle = 'Flat'
$layoutPanel.Controls.Add($verifyButton, 2, 5)
$form.AcceptButton = $verifyButton

$statusLabel = [System.Windows.Forms.Label]::new()
$statusLabel.Text = 'Choose a file and enter the expected hash.'
$statusLabel.AutoSize = $false
$statusLabel.Dock = 'Fill'
$statusLabel.Margin = [System.Windows.Forms.Padding]::new(0, 14, 0, 8)
$statusLabel.Font = [System.Drawing.Font]::new($form.Font, [System.Drawing.FontStyle]::Bold)
$layoutPanel.Controls.Add($statusLabel, 0, 6)
$layoutPanel.SetColumnSpan($statusLabel, 3)
$script:statusLabel = $statusLabel
$script:themeState = @{
    Palette    = $script:darkPalette
    StatusKind = 'Muted'
}

$calculatedLabel = [System.Windows.Forms.Label]::new()
$calculatedLabel.Text = 'Calculated hash'
$calculatedLabel.AutoSize = $true
$calculatedLabel.Margin = [System.Windows.Forms.Padding]::new(0, 4, 0, 6)
$layoutPanel.Controls.Add($calculatedLabel, 0, 7)
$layoutPanel.SetColumnSpan($calculatedLabel, 3)

$calculatedTextBox = [System.Windows.Forms.TextBox]::new()
$calculatedTextBox.ReadOnly = $true
$calculatedTextBox.Dock = 'Fill'
$calculatedTextBox.Margin = [System.Windows.Forms.Padding]::new(0, 0, 0, 12)
$layoutPanel.Controls.Add($calculatedTextBox, 0, 8)
$layoutPanel.SetColumnSpan($calculatedTextBox, 3)

$guidanceLabel = [System.Windows.Forms.Label]::new()
$guidanceLabel.Text = 'Use an expected hash from a trusted source. MD5 and SHA1 are legacy; prefer SHA256 or stronger.'
$guidanceLabel.AutoSize = $true
$guidanceLabel.Margin = [System.Windows.Forms.Padding]::new(0, 4, 0, 0)
$layoutPanel.Controls.Add($guidanceLabel, 0, 9)
$layoutPanel.SetColumnSpan($guidanceLabel, 3)

$script:form = $form
$script:layoutPanel = $layoutPanel
$script:pathLabel = $pathLabel
$script:pathTextBox = $pathTextBox
$script:browseButton = $browseButton
$script:expectedLabel = $expectedLabel
$script:expectedTextBox = $expectedTextBox
$script:algorithmLabel = $algorithmLabel
$script:algorithmComboBox = $algorithmComboBox
$script:appearanceLabel = $appearanceLabel
$script:appearanceComboBox = $appearanceComboBox
$script:verifyButton = $verifyButton
$script:calculatedLabel = $calculatedLabel
$script:calculatedTextBox = $calculatedTextBox
$script:guidanceLabel = $guidanceLabel

$fileDialog = [System.Windows.Forms.OpenFileDialog]::new()
$fileDialog.Title = 'Select the file to verify'
$fileDialog.CheckFileExists = $true
$fileDialog.Multiselect = $false

$browseButton.Add_Click({
    if ($fileDialog.ShowDialog($form) -eq [System.Windows.Forms.DialogResult]::OK) {
        $pathTextBox.Text = $fileDialog.FileName
    }
})

$appearanceComboBox.Add_SelectedIndexChanged({
    Set-FormTheme
})
Set-FormTheme

$verification = @{ Current = $null }
$hashTimer = [System.Windows.Forms.Timer]::new()
$hashTimer.Interval = 100
$hashTimer.Add_Tick({
    if ($null -eq $verification.Current -or -not $verification.Current.AsyncResult.IsCompleted) {
        return
    }

    $hashTimer.Stop()
    $currentVerification = $verification.Current
    $verification.Current = $null

    try {
        $hashes = $currentVerification.Pipeline.EndInvoke($currentVerification.AsyncResult)
        if ($currentVerification.Pipeline.HadErrors) {
            throw $currentVerification.Pipeline.Streams.Error[0].Exception
        }
        if ($hashes.Count -ne 1) {
            throw 'The hashing command did not return exactly one result.'
        }

        $actualHash = $hashes[0].Hash
        $calculatedTextBox.Text = $actualHash
        if ($actualHash.Equals($currentVerification.Expected, [System.StringComparison]::OrdinalIgnoreCase)) {
            Set-VerificationStatus -Text 'MATCH: The file hash matches.' -Kind Success
        } else {
            Set-VerificationStatus -Text 'MISMATCH: Do not trust this file.' -Kind Error
        }
    } catch {
        $errorMessage = $_.Exception.Message
        Set-VerificationStatus -Text 'Unable to calculate the file hash.' -Kind Error
        [void][System.Windows.Forms.MessageBox]::Show(
            $form,
            "The file could not be read or hashed.`r`n`r`n$errorMessage",
            'Hashing error',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        )
    } finally {
        $currentVerification.Pipeline.Dispose()
        $verifyButton.Enabled = $true
        $form.UseWaitCursor = $false
    }
})

$verifyButton.Add_Click({
    $filePath = $pathTextBox.Text.Trim()
    if ([string]::IsNullOrWhiteSpace($filePath)) {
        Set-VerificationStatus -Text 'Select a file or enter its full path.' -Kind Error
        return
    }

    if (-not (Test-Path -LiteralPath $filePath -PathType Leaf)) {
        Set-VerificationStatus -Text 'The selected path is not an existing file.' -Kind Error
        return
    }

    $algorithmLabel = [string]$algorithmComboBox.SelectedItem
    $algorithm = $algorithmNames[$algorithmLabel]
    $expectedHash = $expectedTextBox.Text.Trim()
    if ($expectedHash -notmatch '\A[0-9a-fA-F]+\z') {
        Set-VerificationStatus -Text 'Enter the expected hash using hexadecimal characters only.' -Kind Error
        return
    }

    $expectedLength = $hashLengths[$algorithm]
    if ($expectedHash.Length -ne $expectedLength) {
        Set-VerificationStatus -Text "$algorithm hashes must be $expectedLength hexadecimal characters." -Kind Error
        return
    }

    $calculatedTextBox.Clear()
    Set-VerificationStatus -Text "Calculating $algorithm hash..." -Kind Muted
    $verifyButton.Enabled = $false
    $form.UseWaitCursor = $true

    $pipeline = [System.Management.Automation.PowerShell]::Create()
    try {
        $null = $pipeline.AddCommand('Get-FileHash').
            AddParameter('LiteralPath', $filePath).
            AddParameter('Algorithm', $algorithm).
            AddParameter('ErrorAction', [System.Management.Automation.ActionPreference]::Stop)
        $verification.Current = [pscustomobject]@{
            Pipeline    = $pipeline
            AsyncResult = $pipeline.BeginInvoke()
            Expected    = $expectedHash
        }
        $hashTimer.Start()
    } catch {
        $pipeline.Dispose()
        $verifyButton.Enabled = $true
        $form.UseWaitCursor = $false
        Set-VerificationStatus -Text 'Unable to start file hashing.' -Kind Error
        [void][System.Windows.Forms.MessageBox]::Show(
            $form,
            "Hashing could not be started.`r`n`r`n$($_.Exception.Message)",
            'Hashing error',
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        )
    }
})

[void]$form.ShowDialog()
$hashTimer.Stop()
if ($null -ne $verification.Current) {
    $verification.Current.Pipeline.Stop()
    $verification.Current.Pipeline.Dispose()
    $verification.Current = $null
}
$hashTimer.Dispose()
$fileDialog.Dispose()
$form.Dispose()
