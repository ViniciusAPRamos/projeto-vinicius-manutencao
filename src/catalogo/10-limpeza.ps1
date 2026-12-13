# Catálogo: Limpeza (ações únicas: não têm "desfazer")
$cat = 'Limpeza'
$semDesfazer = 'Ação única, não tem desfazer. São arquivos que os programas recriam quando precisam.'

@(
    @{
        Id           = 'limpeza.temp'
        Categoria    = $cat
        Tipo         = 'acao'
        Nome         = 'Apagar arquivos temporários'
        Resumo       = 'Remove sobras de instalações e programas nas pastas Temp.'
        Detalhe      = 'Apaga o conteúdo da sua pasta Temp e de C:\Windows\Temp. Arquivos em uso por programas abertos são pulados automaticamente, sem risco.'
        Indicado     = 'Todo mundo, de vez em quando.'
        Risco        = 'seguro'
        Perfis       = @('basico', 'trabalho', 'gamer', 'leve')
        ComoDesfazer = $semDesfazer
        Tecnico      = "Remove-Item `"$env:TEMP\*`" -Recurse -Force`nRemove-Item `"$env:SystemRoot\Temp\*`" -Recurse -Force"
        Detectar     = {
            $t = Get-TamanhoPastas @($env:TEMP, "$env:SystemRoot\Temp")
            return @{ Estado = 'acao'; Texto = "cerca de $(Format-Tamanho $t) para liberar" }
        }
        Simular      = {
            $t = Get-TamanhoPastas @($env:TEMP, "$env:SystemRoot\Temp")
            "→ Apagaria até $(Format-Tamanho $t) em $env:TEMP e $env:SystemRoot\Temp"
        }
        Aplicar      = {
            $pastas = @($env:TEMP, "$env:SystemRoot\Temp")
            $antes = Get-TamanhoPastas $pastas
            foreach ($p in $pastas) {
                if (Test-Path $p) {
                    Get-ChildItem $p -Force -ErrorAction SilentlyContinue | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
                }
            }
            $depois = Get-TamanhoPastas $pastas
            return @{ Status = 'ok'; Mensagem = "Liberados $(Format-Tamanho ([math]::Max(0, $antes - $depois))). Arquivos em uso foram mantidos." }
        }
    }
    @{
        Id           = 'limpeza.dns'
        Categoria    = $cat
        Tipo         = 'acao'
        Nome         = 'Limpar cache de DNS'
        Resumo       = 'Resolve sites que "não abrem" depois de mudanças de servidor ou de rede.'
        Detalhe      = 'Esvazia a memória de endereços de sites que o Windows guarda. Na próxima visita, o endereço é consultado de novo.'
        Indicado     = 'Quando um site ou servidor mudou de IP e o PC insiste no antigo.'
        Risco        = 'seguro'
        Perfis       = @('basico', 'trabalho', 'gamer', 'leve')
        ComoDesfazer = 'Ação única. O cache se reconstrói sozinho enquanto você navega.'
        Tecnico      = 'Clear-DnsClientCache  (igual a ipconfig /flushdns)'
        Aplicar      = {
            Clear-DnsClientCache -ErrorAction Stop
            return @{ Status = 'ok'; Mensagem = 'Cache de DNS limpo.' }
        }
    }
    @{
        Id           = 'limpeza.lixeira'
        Categoria    = $cat
        Tipo         = 'acao'
        Nome         = 'Esvaziar a Lixeira'
        Resumo       = 'Apaga para sempre o que está na Lixeira de todos os discos.'
        Detalhe      = 'Esvazia a Lixeira. Depois disso, os arquivos só voltam com programas de recuperação, e nem sempre.'
        Indicado     = 'Quando você já conferiu que não precisa de nada que está lá.'
        Confirmar    = 'Tudo o que está na Lixeira será apagado para sempre.'
        Risco        = 'moderado'
        Perfis       = @()
        ComoDesfazer = 'Não tem como desfazer. Confira a Lixeira antes.'
        Tecnico      = 'Clear-RecycleBin -Force'
        Detectar     = {
            $t = Get-TamanhoLixeira
            if ($null -eq $t) { return @{ Estado = 'acao'; Texto = '' } }
            if ($t -eq 0) { return @{ Estado = 'acao'; Texto = 'Lixeira já está vazia' } }
            return @{ Estado = 'acao'; Texto = "$(Format-Tamanho $t) na Lixeira" }
        }
        Aplicar      = {
            Clear-RecycleBin -Force -ErrorAction SilentlyContinue
            return @{ Status = 'ok'; Mensagem = 'Lixeira esvaziada.' }
        }
    }
    @{
        Id           = 'limpeza.navegadores'
        Categoria    = $cat
        Tipo         = 'acao'
        Nome         = 'Limpar cache dos navegadores'
        Resumo       = 'Apaga os arquivos temporários de sites do Chrome, Edge e Firefox. Senhas, favoritos e histórico ficam.'
        Detalhe      = 'Remove só as pastas de cache (cópias de imagens e scripts de sites já visitados). Não mexe em senhas, favoritos, histórico, extensões nem em contas logadas.'
        Indicado     = 'Quando o disco está cheio ou um site insiste em mostrar uma versão antiga.'
        Atencao      = 'Feche os navegadores antes: com eles abertos, parte do cache fica em uso e é pulada. Na primeira visita, os sites podem abrir um pouco mais devagar.'
        Risco        = 'seguro'
        Perfis       = @()
        ComoDesfazer = 'Ação única. O navegador recria o cache sozinho enquanto você navega.'
        Tecnico      = "Apaga o conteúdo de:`n%LOCALAPPDATA%\Google\Chrome\User Data\*\Cache e Code Cache`n%LOCALAPPDATA%\Microsoft\Edge\User Data\*\Cache e Code Cache`n%LOCALAPPDATA%\Mozilla\Firefox\Profiles\*\cache2"
        Detectar     = {
            $t = Get-TamanhoPastas (Get-PastasCacheNavegador)
            return @{ Estado = 'acao'; Texto = "cerca de $(Format-Tamanho $t) em cache" }
        }
        Simular      = {
            $abertos = Get-NavegadoresAbertos
            "→ Apagaria até $(Format-Tamanho (Get-TamanhoPastas (Get-PastasCacheNavegador))) de cache"
            if ($abertos) { "⚠ Abertos agora: $($abertos -join ', '). Feche antes para limpar tudo." }
        }
        Aplicar      = { return (Clear-CacheNavegadores) }
    }
    @{
        Id           = 'limpeza.windows-update'
        Categoria    = $cat
        Tipo         = 'acao'
        Nome         = 'Apagar atualizações do Windows já baixadas'
        Resumo       = 'Remove os instaladores de atualizações que o Windows já baixou. Costuma liberar alguns GB.'
        Detalhe      = 'Para o Windows Update por alguns segundos, apaga o conteúdo de C:\Windows\SoftwareDistribution\Download e liga o serviço de novo. Se ainda faltar alguma atualização, o Windows baixa de novo.'
        Indicado     = 'Disco cheio, ou atualização que fica "presa" baixando.'
        Atencao      = 'Não use enquanto uma atualização estiver instalando (tela "Trabalhando nas atualizações" ou reinício pendente).'
        Risco        = 'seguro'
        Perfis       = @()
        ComoDesfazer = 'Ação única. O Windows baixa de novo o que precisar.'
        Tecnico      = "Stop-Service wuauserv, bits`nRemove-Item C:\Windows\SoftwareDistribution\Download\*`nStart-Service wuauserv, bits"
        Detectar     = {
            $t = Get-TamanhoPastas @("$env:SystemRoot\SoftwareDistribution\Download")
            return @{ Estado = 'acao'; Texto = "cerca de $(Format-Tamanho $t) baixados" }
        }
        Aplicar      = { return (Clear-CacheWindowsUpdate) }
    }
    @{
        Id           = 'limpeza.componentes'
        Categoria    = $cat
        Tipo         = 'acao'
        Nome         = 'Limpar versões antigas de componentes do Windows (WinSxS)'
        Resumo       = 'Remove cópias antigas de arquivos do Windows que as atualizações já substituíram. Costuma liberar de 1 a 5 GB.'
        Detalhe      = 'Executa a limpeza oficial do repositório de componentes (DISM). O Windows já faz isso sozinho de tempos em tempos, com atraso de 30 dias; aqui é imediato. Não usa a opção /ResetBase: as atualizações instaladas continuam podendo ser desinstaladas.'
        Indicado     = 'Disco do sistema cheio, ou depois de uma atualização grande do Windows.'
        Atencao      = 'Demora de 5 a 20 minutos e usa bastante o disco. Não desligue o PC no meio. Use "Simular" para ver antes quanto dá para liberar (leva cerca de 1 minuto).'
        Risco        = 'seguro'
        Perfis       = @()
        ComoDesfazer = 'Ação única. São versões antigas que o Windows não usa mais.'
        Tecnico      = "Dism.exe /Online /Cleanup-Image /AnalyzeComponentStore   (simular)`nDism.exe /Online /Cleanup-Image /StartComponentCleanup   (aplicar)"
        Detectar     = { return @{ Estado = 'acao'; Texto = 'use Simular para medir' } }
        Simular      = {
            $saida = @(Dism.exe /English /Online /Cleanup-Image /AnalyzeComponentStore 2>&1)
            if ($LASTEXITCODE -ne 0) { "⚠ O DISM não conseguiu analisar (código $LASTEXITCODE). Precisa de administrador."; return }
            $tam = ($saida | Where-Object { $_ -match 'Actual Size of Component Store\s*:\s*(.+)' } | Select-Object -First 1) -replace '.*:\s*', ''
            $recl = ($saida | Where-Object { $_ -match 'Number of Reclaimable Packages\s*:\s*(\d+)' } | Select-Object -First 1) -replace '.*:\s*', ''
            $rec = ($saida | Where-Object { $_ -match 'Component Store Cleanup Recommended\s*:\s*(\w+)' } | Select-Object -First 1) -replace '.*:\s*', ''
            "→ Tamanho real da pasta WinSxS: $tam"
            "→ Pacotes antigos que podem sair: $recl"
            if ($rec -eq 'Yes') { '→ O Windows RECOMENDA a limpeza agora.' } else { '= O Windows diz que a limpeza não é necessária agora.' }
        }
        Aplicar      = {
            $vol = Get-Volume -DriveLetter $env:SystemDrive.Substring(0, 1)
            $antes = [double]$vol.SizeRemaining
            $saida = @(Dism.exe /Online /Cleanup-Image /StartComponentCleanup 2>&1)
            if ($LASTEXITCODE -ne 0) { return @{ Status = 'erro'; Mensagem = "DISM terminou com código $($LASTEXITCODE): $(($saida | Select-Object -Last 2) -join ' ')" } }
            $depois = [double](Get-Volume -DriveLetter $env:SystemDrive.Substring(0, 1)).SizeRemaining
            return @{ Status = 'ok'; Mensagem = "Limpeza concluída. Liberados cerca de $(Format-Tamanho ([math]::Max(0, $depois - $antes)))." }
        }
    }
    @{
        Id           = 'limpeza.disco-windows'
        Categoria    = $cat
        Tipo         = 'acao'
        Nome         = 'Limpeza de Disco do Windows (arquivos do sistema)'
        Resumo       = 'Roda a Limpeza de Disco oficial com as opções seguras: miniaturas, cache de sombreadores, relatórios de erro, logs e restos de atualizações.'
        Detalhe      = 'Usa a própria Limpeza de Disco do Windows (cleanmgr), marcando só estas opções, quando existem no seu Windows: arquivos temporários de instalação, miniaturas, cache de sombreador DirectX, arquivos de Otimização de Entrega, relatórios de erro do Windows, logs de instalação e de atualização, arquivos antigos do Chkdsk, limpeza de atualizações, logs do Hub de Comentários, programas baixados (ActiveX antigos) e arquivos temporários com mais de 7 dias. NÃO marca: Downloads, Lixeira, instalações anteriores do Windows, pacotes de driver, idiomas nem os arquivos de instalação usados para "Restaurar o PC".'
        Indicado     = 'Todo mundo, uma vez por mês ou quando o disco estiver cheio.'
        Atencao      = 'Pode levar de 1 a 15 minutos (a "limpeza de atualizações" é a parte mais lenta). A janela da Limpeza de Disco aparece mostrando o progresso.'
        Risco        = 'seguro'
        Perfis       = @()
        ComoDesfazer = 'Ação única. São arquivos que o Windows recria quando precisa.'
        Tecnico      = "HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\VolumeCaches\<opção>\StateFlags4719 = 2`ncleanmgr.exe /sagerun:4719`n(os valores StateFlags4719 são apagados no final)"
        Detectar     = {
            $t = Get-TamanhoLimpezaWindows
            return @{ Estado = 'acao'; Texto = "pelo menos $(Format-Tamanho $t) para liberar" }
        }
        Simular      = {
            "→ Marcaria na Limpeza de Disco: $((Get-ModulosLimpezaWindows 'seguro') -join ', ')"
            "→ Pelo menos $(Format-Tamanho (Get-TamanhoLimpezaWindows)) (miniaturas, sombreadores, relatórios de erro e Otimização de Entrega; o resto só a Limpeza de Disco mede)"
        }
        Aplicar      = { return (Invoke-LimpezaWindows 'seguro') }
    }
    @{
        Id           = 'limpeza.despejos'
        Categoria    = $cat
        Tipo         = 'acao'
        Nome         = 'Apagar despejos de memória (telas azuis)'
        Resumo       = 'Remove os arquivos que o Windows grava quando dá tela azul. Podem ocupar vários GB.'
        Detalhe      = 'Apaga C:\Windows\MEMORY.DMP e a pasta C:\Windows\Minidump pela Limpeza de Disco do Windows. Esses arquivos só servem para um técnico investigar a causa de uma tela azul.'
        Indicado     = 'Quando o PC já não dá tela azul ou o problema já foi resolvido.'
        Atencao      = 'Se o PC ainda dá tela azul, guarde os arquivos para o técnico antes. O registro do erro continua em Diagnóstico > Estabilidade.'
        Confirmar    = 'Os arquivos de tela azul serão apagados. Um técnico não poderá mais analisá-los.'
        Risco        = 'moderado'
        Perfis       = @()
        ComoDesfazer = 'Não tem como desfazer. Uma nova tela azul grava arquivos novos.'
        Tecnico      = "cleanmgr.exe /sagerun:4719 com as opções:`nSystem error memory dump files`nSystem error minidump files"
        Detectar     = {
            $t = Get-TamanhoDespejos
            if ($t -eq 0) { return @{ Estado = 'acao'; Texto = 'nenhum despejo de memória' } }
            return @{ Estado = 'acao'; Texto = "$(Format-Tamanho $t) em despejos" }
        }
        Simular      = { "→ Apagaria $(Format-Tamanho (Get-TamanhoDespejos)) em MEMORY.DMP e Minidump" }
        Aplicar      = {
            if ((Get-TamanhoDespejos) -eq 0) { return @{ Status = 'ignorado'; Mensagem = 'Não há despejos de memória.' } }
            return (Invoke-LimpezaWindows 'despejos')
        }
    }
    @{
        Id           = 'limpeza.windows-old'
        Categoria    = $cat
        Tipo         = 'acao'
        Nome         = 'Apagar o Windows anterior (Windows.old)'
        Resumo       = 'Remove a cópia do Windows antigo que fica depois de uma atualização grande. Costuma liberar de 10 a 30 GB.'
        Detalhe      = 'Usa a Limpeza de Disco do Windows com as opções "Instalações anteriores do Windows" e "Arquivos descartados da atualização". O Windows apaga essa pasta sozinho depois de cerca de 10 dias.'
        Indicado     = 'Quando a atualização do Windows já está funcionando bem há alguns dias.'
        Atencao      = 'Depois disso não dá mais para "Voltar para a versão anterior" em Configurações > Sistema > Recuperação.'
        Confirmar    = 'Você não poderá mais voltar para a versão anterior do Windows.'
        Risco        = 'moderado'
        Perfis       = @()
        Requisito    = { if (-not (Test-Path (Join-Path $env:SystemDrive 'Windows.old'))) { 'Não há Windows anterior (Windows.old) neste PC.' } }
        ComoDesfazer = 'Não tem como desfazer.'
        Tecnico      = "cleanmgr.exe /sagerun:4719 com as opções:`nPrevious Installations`nUpgrade Discarded Files"
        Detectar     = {
            $t = Get-TamanhoPastas @((Join-Path $env:SystemDrive 'Windows.old'))
            return @{ Estado = 'acao'; Texto = "cerca de $(Format-Tamanho $t)" }
        }
        Simular      = { "→ Apagaria cerca de $(Format-Tamanho (Get-TamanhoPastas @((Join-Path $env:SystemDrive 'Windows.old')))) em $env:SystemDrive\Windows.old" }
        Aplicar      = { return (Invoke-LimpezaWindows 'windowsold') }
    }
    @{
        Id           = 'limpeza.prefetch'
        Categoria    = $cat
        Tipo         = 'acao'
        Nome         = 'Limpar o Prefetch'
        Resumo       = 'Apaga o histórico que o Windows usa para abrir programas mais rápido. Raramente ajuda: use só com um motivo.'
        Detalhe      = 'Apaga os arquivos .pf de C:\Windows\Prefetch. O Windows anota quais arquivos cada programa usa ao abrir e lê tudo de uma vez na próxima vez. Apagar NÃO deixa o PC mais rápido: na primeira vez, o Windows e os programas abrem mais devagar, até ele aprender de novo.'
        Indicado     = 'Depois de desinstalar muitos programas, ou quando um técnico pedir.'
        Atencao      = 'O próximo início do Windows e a primeira abertura de cada programa ficam um pouco mais lentos.'
        Risco        = 'avancado'
        Perfis       = @()
        ComoDesfazer = 'Ação única. O Windows recria os arquivos sozinho conforme você usa os programas.'
        Tecnico      = 'Remove-Item C:\Windows\Prefetch\*.pf'
        Detectar     = {
            $t = [double]((Get-ChildItem "$env:SystemRoot\Prefetch" -Filter *.pf -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum)
            return @{ Estado = 'acao'; Texto = "$(Format-Tamanho $t) no Prefetch" }
        }
        Aplicar      = {
            $arqs = @(Get-ChildItem "$env:SystemRoot\Prefetch" -Filter *.pf -Force -ErrorAction Stop)
            $antes = [double](($arqs | Measure-Object Length -Sum).Sum)
            $arqs | Remove-Item -Force -ErrorAction SilentlyContinue
            $sobra = [double]((Get-ChildItem "$env:SystemRoot\Prefetch" -Filter *.pf -Force -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum)
            return @{ Status = 'ok'; Mensagem = "Liberados $(Format-Tamanho ([math]::Max(0, $antes - $sobra))). O Windows recria o necessário com o uso." }
        }
    }
    @{
        Id           = 'limpeza.retrim'
        Categoria    = $cat
        Tipo         = 'acao'
        Nome         = 'Otimizar os SSDs agora (TRIM)'
        Resumo       = 'Avisa o SSD de todo o espaço livre de uma vez. Útil depois de apagar muitos arquivos.'
        Detalhe      = 'Executa a mesma otimização que o Windows faz uma vez por semana em "Otimizar unidades", só nos SSDs. Não é desfragmentação: não desgasta o SSD.'
        Indicado     = 'Depois de uma limpeza grande, ou se a otimização semanal estava desligada.'
        Risco        = 'seguro'
        Perfis       = @()
        Requisito    = { if (-not @(Get-PhysicalDisk -ErrorAction SilentlyContinue | Where-Object { [string]$_.MediaType -eq 'SSD' -or [string]$_.BusType -eq 'NVMe' }).Count) { 'Este PC não tem SSD.' } }
        ComoDesfazer = 'Ação única, sem nada a desfazer.'
        Tecnico      = 'Optimize-Volume -DriveLetter <letra> -ReTrim   (para cada volume em SSD)'
        Detectar     = { return @{ Estado = 'acao'; Texto = '' } }
        Aplicar      = {
            $ssd = @{}
            foreach ($d in @(Get-PhysicalDisk -ErrorAction SilentlyContinue)) { if ([string]$d.MediaType -eq 'SSD' -or [string]$d.BusType -eq 'NVMe') { $ssd[[string]$d.DeviceId] = $true } }
            $feitos = @(); $falhas = @()
            foreach ($v in @(Get-Volume -ErrorAction SilentlyContinue | Where-Object { $_.DriveLetter -and $_.DriveType -eq 'Fixed' -and $_.FileSystem -eq 'NTFS' })) {
                $num = (Get-Partition -DriveLetter $v.DriveLetter -ErrorAction SilentlyContinue).DiskNumber
                if (-not $ssd.ContainsKey([string]$num)) { continue }
                try { Optimize-Volume -DriveLetter $v.DriveLetter -ReTrim -ErrorAction Stop; $feitos += "$($v.DriveLetter):" } catch { $falhas += "$($v.DriveLetter): $($_.Exception.Message)" }
            }
            if ($falhas.Count) { return @{ Status = 'erro'; Mensagem = "Falhou em $($falhas -join '; ')" } }
            if (-not $feitos.Count) { return @{ Status = 'aviso'; Mensagem = 'Nenhum volume NTFS em SSD encontrado.' } }
            return @{ Status = 'ok'; Mensagem = "TRIM enviado em $($feitos -join ', ')." }
        }
    }
)
