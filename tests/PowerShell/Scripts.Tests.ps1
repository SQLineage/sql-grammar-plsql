BeforeAll {
    $root = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '../..'))
}
Describe 'Sonar destination and identity guards' {
    It 'rejects unsafe configuration and HTTP responses without networking' {
        & "$root/scripts/Test-SonarConfiguration.ps1"
    }
}
Describe 'Preserved grammar and package evidence' {
    It 'checks every original source hash' { & "$root/scripts/Verify-Sources.ps1" }
    It 'checks the actual locally built package licenses and notices' { & "$root/scripts/Verify-PackageLicense.ps1" }
    It 'reproduces the committed generated C# with the pinned ANTLR jar' {
        & "$root/scripts/Test-Regeneration.ps1" -Download
    }
    It 'rejects an unspecified or conflicting generator input' {
        { & "$root/scripts/Test-Regeneration.ps1" } | Should -Throw '*Supply an existing*'
        { & "$root/scripts/Test-Regeneration.ps1" -Download -AntlrJar 'conflicting.jar' } | Should -Throw '*either*'
    }
}
