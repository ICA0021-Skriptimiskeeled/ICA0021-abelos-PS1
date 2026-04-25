#Requires -Modules @{ ModuleName = 'Pester'; ModuleVersion = '5.0.0' }

BeforeAll {
    $script:scriptPath = Resolve-Path "$PSScriptRoot\..\LocalAdminAudit.ps1"
    . $script:scriptPath
}

Describe "Get-AllowedList" {

    Context "Tuhi tee" {
        It "tagastab sisseehitatud nimekirja" {
            Get-AllowedList -Path "" | Should -Not -BeNullOrEmpty
        }
        It "sisaldab Administrator" {
            Get-AllowedList -Path "" | Should -Contain "Administrator"
        }
        It "sisaldab Domain Admins" {
            Get-AllowedList -Path "" | Should -Contain "Domain Admins"
        }
        It "sisaldab IT-Support" {
            Get-AllowedList -Path "" | Should -Contain "IT-Support"
        }
        It "tagastab 3 elementi" {
            (Get-AllowedList -Path "").Count | Should -Be 3
        }
    }

    Context "Puuduv fail" {
        It "viskab erindi" {
            { Get-AllowedList -Path "C:\PUUDUB_$(Get-Random).txt" } | Should -Throw
        }
        It "veateade sisaldab VIGA" {
            { Get-AllowedList -Path "C:\PUUDUB_$(Get-Random).txt" } |
                Should -Throw -ExpectedMessage "*VIGA*"
        }
    }

    Context ".txt fail" {
        BeforeAll {
            $script:tmpTxt = [System.IO.Path]::GetTempFileName() -replace '\.tmp$', '.txt'
            Set-Content $script:tmpTxt -Value @("Administrator", "Domain Admins", "  IT-Support  ", "", "   ", "test.user")
        }
        AfterAll { Remove-Item $script:tmpTxt -ErrorAction SilentlyContinue }

        It "tagastab 4 elementi" {
            (Get-AllowedList -Path $script:tmpTxt).Count | Should -Be 4
        }
        It "sisaldab Administrator" {
            Get-AllowedList -Path $script:tmpTxt | Should -Contain "Administrator"
        }
        It "sisaldab test.user" {
            Get-AllowedList -Path $script:tmpTxt | Should -Contain "test.user"
        }
        It "filtreerib tyhjad read" {
            Get-AllowedList -Path $script:tmpTxt | Should -Not -Contain ""
        }
        It "trimib tyhikud" {
            $r = Get-AllowedList -Path $script:tmpTxt
            $r | Should -Contain "IT-Support"
            $r | Should -Not -Contain "  IT-Support  "
        }
    }

    Context ".csv Name veerg" {
        BeforeAll {
            $script:tmpCsvName = [System.IO.Path]::GetTempFileName() -replace '\.tmp$', '.csv'
            Set-Content $script:tmpCsvName -Value "Name`r`nAdministrator`r`nDomain Admins`r`nIT-Support"
        }
        AfterAll { Remove-Item $script:tmpCsvName -ErrorAction SilentlyContinue }

        It "tagastab 3 elementi" {
            (Get-AllowedList -Path $script:tmpCsvName).Count | Should -Be 3
        }
        It "sisaldab Administrator" {
            Get-AllowedList -Path $script:tmpCsvName | Should -Contain "Administrator"
        }
        It "sisaldab Domain Admins" {
            Get-AllowedList -Path $script:tmpCsvName | Should -Contain "Domain Admins"
        }
    }

    Context ".csv Username veerg" {
        BeforeAll {
            $script:tmpCsvUser = [System.IO.Path]::GetTempFileName() -replace '\.tmp$', '.csv'
            Set-Content $script:tmpCsvUser -Value "Username`r`nAdministrator`r`ntest.user"
        }
        AfterAll { Remove-Item $script:tmpCsvUser -ErrorAction SilentlyContinue }

        It "loeb Username veeru" {
            $r = Get-AllowedList -Path $script:tmpCsvUser
            $r | Should -Contain "Administrator"
            $r | Should -Contain "test.user"
        }
        It "tagastab 2 elementi" {
            (Get-AllowedList -Path $script:tmpCsvUser).Count | Should -Be 2
        }
    }

    Context ".csv Account veerg" {
        BeforeAll {
            $script:tmpCsvAcc = [System.IO.Path]::GetTempFileName() -replace '\.tmp$', '.csv'
            Set-Content $script:tmpCsvAcc -Value "Account`r`nAdministrator`r`nDomain Admins"
        }
        AfterAll { Remove-Item $script:tmpCsvAcc -ErrorAction SilentlyContinue }

        It "loeb Account veeru" {
            Get-AllowedList -Path $script:tmpCsvAcc | Should -Contain "Administrator"
        }
    }

    Context ".json string massiiv" {
        BeforeAll {
            $script:tmpJsonArr = [System.IO.Path]::GetTempFileName() -replace '\.tmp$', '.json'
            Set-Content $script:tmpJsonArr -Value '["Administrator","Domain Admins","IT-Support"]'
        }
        AfterAll { Remove-Item $script:tmpJsonArr -ErrorAction SilentlyContinue }

        It "tagastab 3 elementi" {
            (Get-AllowedList -Path $script:tmpJsonArr).Count | Should -Be 3
        }
        It "sisaldab Administrator" {
            Get-AllowedList -Path $script:tmpJsonArr | Should -Contain "Administrator"
        }
        It "sisaldab IT-Support" {
            Get-AllowedList -Path $script:tmpJsonArr | Should -Contain "IT-Support"
        }
    }

    Context ".json objektid Name" {
        BeforeAll {
            $script:tmpJsonObj = [System.IO.Path]::GetTempFileName() -replace '\.tmp$', '.json'
            Set-Content $script:tmpJsonObj -Value '[{"Name":"Administrator"},{"Name":"Domain Admins"}]'
        }
        AfterAll { Remove-Item $script:tmpJsonObj -ErrorAction SilentlyContinue }

        It "loeb Name omaduse" {
            $r = Get-AllowedList -Path $script:tmpJsonObj
            $r | Should -Contain "Administrator"
            $r | Should -Contain "Domain Admins"
        }
    }

    Context ".json objektid Username" {
        BeforeAll {
            $script:tmpJsonUsr = [System.IO.Path]::GetTempFileName() -replace '\.tmp$', '.json'
            Set-Content $script:tmpJsonUsr -Value '[{"Username":"Administrator"},{"Username":"test.user"}]'
        }
        AfterAll { Remove-Item $script:tmpJsonUsr -ErrorAction SilentlyContinue }

        It "loeb Username omaduse" {
            $r = Get-AllowedList -Path $script:tmpJsonUsr
            $r | Should -Contain "Administrator"
            $r | Should -Contain "test.user"
        }
    }

    Context ".json vale vorming" {
        BeforeAll {
            $script:tmpJsonBad = [System.IO.Path]::GetTempFileName() -replace '\.tmp$', '.json'
            Set-Content $script:tmpJsonBad -Value '{"Name":"Administrator"}'
        }
        AfterAll { Remove-Item $script:tmpJsonBad -ErrorAction SilentlyContinue }

        It "viskab erindi" {
            { Get-AllowedList -Path $script:tmpJsonBad } | Should -Throw
        }
    }

    Context "Toetamata laiend" {
        BeforeAll {
            $script:tmpXml = [System.IO.Path]::GetTempFileName() -replace '\.tmp$', '.xml'
            Set-Content $script:tmpXml -Value "<root/>"
        }
        AfterAll { Remove-Item $script:tmpXml -ErrorAction SilentlyContinue }

        It "viskab erindi" {
            { Get-AllowedList -Path $script:tmpXml } | Should -Throw
        }
        It "mainib toetatavaid formaate" {
            { Get-AllowedList -Path $script:tmpXml } | Should -Throw -ExpectedMessage "*.txt*"
        }
    }

    Context "Ainult tyhikud" {
        It "tagastab sisseehitatud nimekirja" {
            Get-AllowedList -Path "   " | Should -Contain "Administrator"
        }
    }
}

Describe "Ensure-LogDir" {

    Context "Kataloog puudub" {
        BeforeAll {
            $script:newDir  = Join-Path $env:TEMP "PesterLogDir_$(Get-Random)"
            $script:newFile = Join-Path $script:newDir "audit.csv"
        }
        AfterAll { Remove-Item $script:newDir -Recurse -ErrorAction SilentlyContinue }

        It "loob kataloogi" {
            Ensure-LogDir -FilePath $script:newFile
            Test-Path $script:newDir | Should -Be $true
        }
    }

    Context "Kataloog olemas" {
        BeforeAll {
            $script:existDir  = Join-Path $env:TEMP "PesterLogDirExist_$(Get-Random)"
            New-Item -ItemType Directory -Path $script:existDir | Out-Null
            $script:existFile = Join-Path $script:existDir "audit.csv"
        }
        AfterAll { Remove-Item $script:existDir -Recurse -ErrorAction SilentlyContinue }

        It "ei viska erindi" {
            { Ensure-LogDir -FilePath $script:existFile } | Should -Not -Throw
        }
    }

    Context "Tuhi tee" {
        It "ei viska erindi" {
            { Ensure-LogDir -FilePath "" } | Should -Not -Throw
        }
    }

    Context "Ainult failinimi" {
        It "ei viska erindi" {
            { Ensure-LogDir -FilePath "audit.csv" } | Should -Not -Throw
        }
    }
}

Describe "Invoke-LocalAdminAudit" {

    BeforeAll {
        $script:allowedTxt = [System.IO.Path]::GetTempFileName() -replace '\.tmp$', '.txt'
        Set-Content $script:allowedTxt -Value @("Administrator", "Domain Admins")
    }
    AfterAll { Remove-Item $script:allowedTxt -ErrorAction SilentlyContinue }

    Context "DryRun - kõik lubatud" {
        BeforeAll {
            Mock Get-AdminGroupMembers {
                @(
                    [PSCustomObject]@{ Name = "Administrator"; ADsPath = "WinNT://PC/Administrator" },
                    [PSCustomObject]@{ Name = "Domain Admins";  ADsPath = "WinNT://PC/Domain Admins" }
                )
            }
        }
        It "ei loo CSV" {
            $log = Join-Path $env:TEMP "DryNoLog_$(Get-Random).csv"
            Invoke-LocalAdminAudit -AllowedListPath $script:allowedTxt -LogPath $log -DryRun
            Test-Path $log | Should -Be $false
        }
        It "ei kutsu Remove-AdminMember" {
            Mock Remove-AdminMember { $true }
            Invoke-LocalAdminAudit -AllowedListPath $script:allowedTxt -LogPath "unused.csv" -DryRun
            Should -Invoke Remove-AdminMember -Times 0 -Exactly
        }
    }

    Context "Kõik lubatud + RemoveUnknown" {
        BeforeAll {
            Mock Get-AdminGroupMembers {
                @(
                    [PSCustomObject]@{ Name = "Administrator"; ADsPath = "WinNT://PC/Administrator" },
                    [PSCustomObject]@{ Name = "Domain Admins";  ADsPath = "WinNT://PC/Domain Admins" }
                )
            }
            Mock Remove-AdminMember { $true }
            Mock Ensure-LogDir {}
            Mock Write-AuditReport {}
        }
        It "ei kutsu Remove-AdminMember" {
            Invoke-LocalAdminAudit -AllowedListPath $script:allowedTxt -LogPath "unused.csv" -RemoveUnknown
            Should -Invoke Remove-AdminMember -Times 0 -Exactly
        }
        It "kutsub Write-AuditReport 1x" {
            Invoke-LocalAdminAudit -AllowedListPath $script:allowedTxt -LogPath "unused.csv"
            Should -Invoke Write-AuditReport -Times 1 -Exactly -Scope It
        }
    }

    Context "Tundmatu ilma RemoveUnknown" {
        BeforeAll {
            Mock Get-AdminGroupMembers {
                @(
                    [PSCustomObject]@{ Name = "Administrator"; ADsPath = "WinNT://PC/Administrator" },
                    [PSCustomObject]@{ Name = "test.user";     ADsPath = "WinNT://PC/test.user" }
                )
            }
            Mock Remove-AdminMember { $true }
            Mock Ensure-LogDir {}
            Mock Write-AuditReport {}
        }
        It "ei kutsu Remove-AdminMember" {
            Invoke-LocalAdminAudit -AllowedListPath $script:allowedTxt -LogPath "unused.csv"
            Should -Invoke Remove-AdminMember -Times 0 -Exactly
        }
    }

    Context "Tundmatu + RemoveUnknown + DryRun" {
        BeforeAll {
            Mock Get-AdminGroupMembers {
                @(
                    [PSCustomObject]@{ Name = "Administrator"; ADsPath = "WinNT://PC/Administrator" },
                    [PSCustomObject]@{ Name = "test.user";     ADsPath = "WinNT://PC/test.user" }
                )
            }
            Mock Remove-AdminMember { $true }
        }
        It "ei kutsu Remove-AdminMember" {
            Invoke-LocalAdminAudit -AllowedListPath $script:allowedTxt -LogPath "unused.csv" -RemoveUnknown -DryRun
            Should -Invoke Remove-AdminMember -Times 0 -Exactly
        }
        It "ei loo CSV" {
            $log = Join-Path $env:TEMP "DryRmLog_$(Get-Random).csv"
            Invoke-LocalAdminAudit -AllowedListPath $script:allowedTxt -LogPath $log -RemoveUnknown -DryRun
            Test-Path $log | Should -Be $false
        }
    }

    Context "Tundmatu + RemoveUnknown" {
        BeforeEach {
            Mock Get-AdminGroupMembers {
                @(
                    [PSCustomObject]@{ Name = "Administrator"; ADsPath = "WinNT://PC/Administrator" },
                    [PSCustomObject]@{ Name = "test.user";     ADsPath = "WinNT://PC/test.user" }
                )
            }
            Mock Remove-AdminMember { $true }
            Mock Ensure-LogDir {}
            Mock Write-AuditReport {}
        }
        It "kutsub Remove-AdminMember 1x test.user" {
            Invoke-LocalAdminAudit -AllowedListPath $script:allowedTxt -LogPath "unused.csv" -RemoveUnknown
            Should -Invoke Remove-AdminMember -Times 1 -Exactly -ParameterFilter { $MemberName -eq "test.user" }
        }
        It "kutsub Write-AuditReport 1x" {
            Invoke-LocalAdminAudit -AllowedListPath $script:allowedTxt -LogPath "unused.csv" -RemoveUnknown
            Should -Invoke Write-AuditReport -Times 1 -Exactly -Scope It
        }
    }

    Context "Mitu tundmatut + RemoveUnknown" {
        BeforeAll {
            Mock Get-AdminGroupMembers {
                @(
                    [PSCustomObject]@{ Name = "Administrator"; ADsPath = "WinNT://PC/Administrator" },
                    [PSCustomObject]@{ Name = "rogue1"; ADsPath = "WinNT://PC/rogue1" },
                    [PSCustomObject]@{ Name = "rogue2"; ADsPath = "WinNT://PC/rogue2" },
                    [PSCustomObject]@{ Name = "rogue3"; ADsPath = "WinNT://PC/rogue3" }
                )
            }
            Mock Remove-AdminMember { $true }
            Mock Ensure-LogDir {}
            Mock Write-AuditReport {}
        }
        It "kutsub Remove-AdminMember 3x" {
            Invoke-LocalAdminAudit -AllowedListPath $script:allowedTxt -LogPath "unused.csv" -RemoveUnknown
            Should -Invoke Remove-AdminMember -Times 3 -Exactly
        }
    }

    Context "Remove-AdminMember ebaonnestub" {
        BeforeAll {
            Mock Get-AdminGroupMembers {
                @([PSCustomObject]@{ Name = "bad.user"; ADsPath = "WinNT://PC/bad.user" })
            }
            Mock Remove-AdminMember { $false }
            Mock Ensure-LogDir {}
            Mock Write-AuditReport {}
        }
        It "ei viska erindi" {
            { Invoke-LocalAdminAudit -AllowedListPath $script:allowedTxt -LogPath "unused.csv" -RemoveUnknown } |
                Should -Not -Throw
        }
        It "kutsub Write-AuditReport" {
            Invoke-LocalAdminAudit -AllowedListPath $script:allowedTxt -LogPath "unused.csv" -RemoveUnknown
            Should -Invoke Write-AuditReport -Times 1 -Exactly -Scope It
        }
    }

    Context "CSV sisu" {
        BeforeAll {
            Mock Get-AdminGroupMembers {
                @([PSCustomObject]@{ Name = "Administrator"; ADsPath = "WinNT://PC/Administrator" })
            }
            $script:csvLog = Join-Path $env:TEMP "CsvContent_$(Get-Random).csv"
        }
        AfterAll { Remove-Item $script:csvLog -ErrorAction SilentlyContinue }

        It "loob CSV" {
            Invoke-LocalAdminAudit -AllowedListPath $script:allowedTxt -LogPath $script:csvLog
            Test-Path $script:csvLog | Should -Be $true
        }
        It "sisaldab veergu Member" {
            (Import-Csv $script:csvLog)[0].PSObject.Properties.Name | Should -Contain "Member"
        }
        It "sisaldab veergu Status" {
            (Import-Csv $script:csvLog)[0].PSObject.Properties.Name | Should -Contain "Status"
        }
        It "sisaldab veergu ComputerName" {
            (Import-Csv $script:csvLog)[0].PSObject.Properties.Name | Should -Contain "ComputerName"
        }
        It "sisaldab veergu Timestamp" {
            (Import-Csv $script:csvLog)[0].PSObject.Properties.Name | Should -Contain "Timestamp"
        }
        It "Administrator staatus on Allowed" {
            (Import-Csv $script:csvLog | Where-Object Member -eq "Administrator").Status | Should -Be "Allowed"
        }
    }

    Context "Case-insensitive" {
        BeforeAll {
            Mock Get-AdminGroupMembers {
                @([PSCustomObject]@{ Name = "ADMINISTRATOR"; ADsPath = "WinNT://PC/ADMINISTRATOR" })
            }
            Mock Ensure-LogDir {}
            Mock Write-AuditReport {}
            Mock Remove-AdminMember { $true }
        }
        It "ADMINISTRATOR loetakse Allowed" {
            Invoke-LocalAdminAudit -AllowedListPath $script:allowedTxt -LogPath "unused.csv" -RemoveUnknown
            Should -Invoke Remove-AdminMember -Times 0 -Exactly
        }
    }

    Context "Puuduv AllowedListPath" {
        BeforeAll {
            Mock Get-AdminGroupMembers {
                @([PSCustomObject]@{ Name = "Administrator"; ADsPath = "WinNT://PC/Administrator" })
            }
        }
        It "viskab erindi" {
            { Invoke-LocalAdminAudit -AllowedListPath "C:\PUUDUB_$(Get-Random).txt" -LogPath "unused.csv" } |
                Should -Throw
        }
    }

    Context "Tuhi grupp" {
        BeforeAll {
            Mock Get-AdminGroupMembers { @() }
            Mock Ensure-LogDir {}
            Mock Write-AuditReport {}
            Mock Remove-AdminMember { $true }
        }
        It "ei viska erindi" {
            { Invoke-LocalAdminAudit -AllowedListPath $script:allowedTxt -LogPath "unused.csv" } |
                Should -Not -Throw
        }
        It "ei kutsu Remove-AdminMember" {
            Invoke-LocalAdminAudit -AllowedListPath $script:allowedTxt -LogPath "unused.csv"
            Should -Invoke Remove-AdminMember -Times 0 -Exactly
        }
    }

    Context "DryRun + RemoveUnknown + mitu tundmatut" {
        BeforeAll {
            Mock Get-AdminGroupMembers {
                @(
                    [PSCustomObject]@{ Name = "Administrator"; ADsPath = "WinNT://PC/Administrator" },
                    [PSCustomObject]@{ Name = "hacker1"; ADsPath = "WinNT://PC/hacker1" },
                    [PSCustomObject]@{ Name = "hacker2"; ADsPath = "WinNT://PC/hacker2" }
                )
            }
            Mock Remove-AdminMember { $true }
        }
        It "ei kutsu Remove-AdminMember" {
            Invoke-LocalAdminAudit -AllowedListPath $script:allowedTxt -LogPath "unused.csv" -RemoveUnknown -DryRun
            Should -Invoke Remove-AdminMember -Times 0 -Exactly
        }
        It "ei loo CSV" {
            $log = Join-Path $env:TEMP "MultiDryLog_$(Get-Random).csv"
            Invoke-LocalAdminAudit -AllowedListPath $script:allowedTxt -LogPath $log -RemoveUnknown -DryRun
            Test-Path $log | Should -Be $false
        }
    }
}
