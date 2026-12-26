[CmdletBinding()]
param(
    [string]$AntlrJar,
    [switch]$Download
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$expectedHash = 'bc13a9c57a8dd7d5196888211e5ede657cb64a3ce968608697e4f668251a8487'
if ($Download) {
    if ($AntlrJar) { throw 'Select either -Download or -AntlrJar.' }
    $tools = Join-Path $root 'artifacts/tools'
    New-Item -ItemType Directory -Path $tools -Force | Out-Null
    $AntlrJar = Join-Path $tools 'antlr-4.13.1-complete.jar'
    if (-not (Test-Path -LiteralPath $AntlrJar)) {
        Invoke-WebRequest -Uri 'https://www.antlr.org/download/antlr-4.13.1-complete.jar' -OutFile $AntlrJar
    }
}
if (-not $AntlrJar) { throw 'Supply an existing -AntlrJar or explicitly select -Download.' }
$AntlrJar = (Resolve-Path -LiteralPath $AntlrJar).Path
if ((Get-FileHash -LiteralPath $AntlrJar -Algorithm SHA256).Hash -ne $expectedHash) {
    throw 'ANTLR 4.13.1 SHA256 mismatch; the jar will not be executed.'
}
$java = Get-Command java -ErrorAction Stop
$output = Join-Path $root ('artifacts/regeneration/' + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $output -Force | Out-Null
$project = Join-Path $root 'src/SQLineage.Grammar.PlSql'
Push-Location $project
try {
    & $java.Source -jar $AntlrJar -Dlanguage=CSharp -visitor -no-listener -Xexact-output-dir -o $output Grammar/PlSqlLexer.g4 Grammar/PlSqlParser.g4
    if ($LASTEXITCODE -ne 0) { throw 'ANTLR generation failed.' }
} finally { Pop-Location }
$files = @('PlSqlLexer.cs', 'PlSqlParser.cs', 'PlSqlParserBaseVisitor.cs', 'PlSqlParserVisitor.cs')
if (@(Get-ChildItem -LiteralPath $output -Filter '*.cs').Count -ne $files.Count) {
    throw 'Unexpected generated C# file inventory.'
}
foreach ($file in $files) {
    $expected = [System.IO.File]::ReadAllText((Join-Path $project "Generated/$file")).Replace("`r`n", "`n")
    $actual = [System.IO.File]::ReadAllText((Join-Path $output $file)).Replace("`r`n", "`n")
    if ($expected -cne $actual) { throw "Generated source differs from committed source: $file" }
}
Write-Output 'ANTLR 4.13.1 reproduces all four committed C# files (platform line endings normalized for comparison only).'
Write-Output "Review artifacts: $output"
