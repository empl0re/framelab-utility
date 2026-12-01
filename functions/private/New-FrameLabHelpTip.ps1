function New-FrameLabHelpTip {
    <#
    .SYNOPSIS
        Builds the hover tooltip for a (?) marker: what the tweak does, with a note that clicking opens the docs.
    #>
    param(
        [string]$Description,
        [string]$Link
    )

    $tip = New-Object System.Windows.Controls.TextBlock
    $tip.TextWrapping = [System.Windows.TextWrapping]::Wrap
    $tip.MaxWidth = 380

    $heading = New-Object System.Windows.Documents.Run("What it does to your PC")
    $heading.FontWeight = [System.Windows.FontWeights]::Bold
    $tip.Inlines.Add($heading)
    $tip.Inlines.Add((New-Object System.Windows.Documents.LineBreak))

    $body = if ([string]::IsNullOrWhiteSpace($Description)) { "No description is available for this tweak yet." } else { $Description.Trim() }
    $tip.Inlines.Add((New-Object System.Windows.Documents.Run($body)))

    if ($Link) {
        $tip.Inlines.Add((New-Object System.Windows.Documents.LineBreak))
        $tip.Inlines.Add((New-Object System.Windows.Documents.LineBreak))
        $note = New-Object System.Windows.Documents.Run("Click (?) to open the full documentation.")
        $note.FontStyle = [System.Windows.FontStyles]::Italic
        $tip.Inlines.Add($note)
    }

    return $tip
}
