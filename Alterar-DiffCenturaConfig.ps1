[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string] $dfsDiffCentura_Caminho,

    [Parameter(Mandatory = $true)]
    [AllowEmptyString()]
    [string] $dfsDiffCentura_Original,

    [Parameter(Mandatory = $true)]
    [AllowEmptyString()]
    [string] $dfsDiffCentura_Modificado
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $dfsDiffCentura_Caminho -PathType Leaf)) {
    throw "Arquivo config.json não encontrado: $dfsDiffCentura_Caminho"
}

$configPath = (Resolve-Path -LiteralPath $dfsDiffCentura_Caminho).Path
$originalText = [System.IO.File]::ReadAllText($configPath)

try {
    $config = ConvertFrom-Json -InputObject $originalText
}
catch {
    throw "O arquivo não contém JSON válido: $configPath. $($_.Exception.Message)"
}

if ($null -eq $config -or $config -is [System.Array] -or $config -is [string]) {
    throw "A raiz do JSON deve ser um objeto: $configPath"
}

foreach ($propertyName in @('dirModificado', 'dirOriginal')) {
    if ($null -eq $config.PSObject.Properties[$propertyName]) {
        throw "A propriedade '$propertyName' não existe em: $configPath"
    }
}

$config.dirModificado = $dfsDiffCentura_Modificado
$config.dirOriginal = $dfsDiffCentura_Original
$updatedJson = ConvertTo-Json -InputObject $config -Depth 100
$temporaryPath = Join-Path -Path (Split-Path -Parent $configPath) -ChildPath ('.' + [System.IO.Path]::GetRandomFileName() + '.tmp')

try {
    # Grava no mesmo diretório para que a substituição permaneça no mesmo volume.
    [System.IO.File]::WriteAllText($temporaryPath, $updatedJson + [Environment]::NewLine, (New-Object System.Text.UTF8Encoding($false)))
    Move-Item -LiteralPath $temporaryPath -Destination $configPath -Force
}
finally {
    if (Test-Path -LiteralPath $temporaryPath) {
        Remove-Item -LiteralPath $temporaryPath -Force
    }
}

Write-Output "Configuração diff centura atualizada: $configPath"
