param([Parameter(Mandatory=$true)][string]$OutputDir,[string]$Rojo="rojo")
$ErrorActionPreference="Stop"
$release=Split-Path -Parent $PSScriptRoot
$OutputDir=(New-Item $OutputDir -ItemType Directory).FullName
foreach($version in "A","B"){
    $dest=(New-Item (Join-Path $OutputDir "revision-$version") -ItemType Directory).FullName
    Copy-Item "$release\src","$release\demo","$release\default.project.json" $dest -Recurse
    Copy-Item "$PSScriptRoot\MapRevisionCapture.luau" "$dest\src\client\PairedLab.client.luau" -Force
    $scene="$dest\demo\Scene.server.luau"
    $text=[IO.File]::ReadAllText($scene)
    $density=if($version -eq "A"){420}else{1300}
    $label='scene:SetAttribute("QAExampleBuild", "qa-layout-'+$version+'")'
    $ready='scene:SetAttribute("Ready",true)'
    [IO.File]::WriteAllText($scene,$text.Replace('for i=1,1300 do',"for i=1,$density do").Replace($ready,($label+[char]10+$ready)))
    Push-Location $dest
    try {
        $asset=Join-Path $OutputDir "QA-Revision-$version.rbxl"
        & $Rojo build -o $asset
        if($LASTEXITCODE){throw "Rojo failed ($LASTEXITCODE)"}
        Get-FileHash $asset
    } finally { Pop-Location }
}
