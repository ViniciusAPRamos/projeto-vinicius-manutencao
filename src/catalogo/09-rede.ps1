# Catálogo: Rede
# DNS fica em Ferramentas > Rede, porque é uma escolha (Cloudflare, Google...) e não liga/desliga.
$cat = 'Rede'

@(
    @{
        Id        = 'rede.energia-placa'
        Categoria = $cat
        Nome      = 'Placa de rede sem economia de energia'
        Resumo    = 'Evita quedas de conexão quando o PC fica parado (comum no Wi-Fi e no acesso remoto).'
        Detalhe   = 'Em cada placa de rede física: desmarca "Permitir que o computador desligue este dispositivo", desliga a suspensão seletiva e o Ethernet com Eficiência Energética (EEE), quando o driver permite.'
        Indicado  = 'PCs acessados remotamente, Wi-Fi que "cai do nada" e quem usa equipamentos em rede local.'
        Atencao   = 'Em notebooks, a bateria dura um pouco menos com o Wi-Fi sempre ativo. Pode piscar a conexão por 1 segundo ao aplicar.'
        Risco     = 'seguro'
        Reinicio  = 'reiniciar'
        Perfis    = @('trabalho', 'gamer')
        Tecnico   = "Set-NetAdapterPowerManagement -AllowComputerToTurnOffDevice Disabled -SelectiveSuspend Disabled`nSet-NetAdapterAdvancedProperty -RegistryKeyword *EEE -RegistryValue 0"
        Detectar  = {
            $ads = @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue)
            if ($ads.Count -eq 0) { return @{ Estado = 'na'; Texto = 'Nenhuma placa de rede física encontrada.' } }
            $ligadas = 0; $suportam = 0
            foreach ($a in $ads) {
                $pm = Get-NetAdapterPowerManagement -Name $a.Name -ErrorAction SilentlyContinue
                if ($pm -and [string]$pm.AllowComputerToTurnOffDevice -ne 'Unsupported') {
                    $suportam++
                    if ([string]$pm.AllowComputerToTurnOffDevice -eq 'Enabled') { $ligadas++ }
                }
            }
            if ($suportam -eq 0) { return @{ Estado = 'na'; Texto = 'Os drivers das placas não permitem esse ajuste.' } }
            if ($ligadas -eq 0) { return @{ Estado = 'aplicado'; Texto = '' } }
            return @{ Estado = 'nao'; Texto = "$ligadas de $suportam placa(s) com economia ligada." }
        }
        Simular   = {
            foreach ($a in @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue)) {
                $pm = Get-NetAdapterPowerManagement -Name $a.Name -ErrorAction SilentlyContinue
                "→ $($a.Name): desligar dispositivo = $($pm.AllowComputerToTurnOffDevice)  →  Disabled"
            }
        }
        Aplicar   = {
            $ads = @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue)
            if ($ads.Count -eq 0) { return @{ Status = 'ignorado'; Mensagem = 'Nenhuma placa de rede física.' } }
            if (-not (Get-Original 'rede.energia-placa')) {
                $orig = @(foreach ($a in $ads) {
                    $pm  = Get-NetAdapterPowerManagement -Name $a.Name -ErrorAction SilentlyContinue
                    $eee = Get-NetAdapterAdvancedProperty -Name $a.Name -RegistryKeyword '*EEE' -ErrorAction SilentlyContinue
                    $valorEee = $null
                    if ($eee) { $valorEee = [string]@($eee.RegistryValue)[0] }
                    @{ Nome = $a.Name; Desligar = [string]$pm.AllowComputerToTurnOffDevice; Seletiva = [string]$pm.SelectiveSuspend; Eee = $valorEee }
                })
                Set-Original 'rede.energia-placa' @{ Data = (Get-Date).ToString('s'); Placas = $orig }
            }
            $feitos = New-Object System.Collections.Generic.List[string]
            foreach ($a in $ads) {
                try {
                    Set-NetAdapterPowerManagement -Name $a.Name -AllowComputerToTurnOffDevice Disabled -NoRestart -ErrorAction Stop
                    $feitos.Add($a.Name)
                } catch { Write-Log "  $($a.Name): driver não permite alterar o desligamento." }
                try { Set-NetAdapterPowerManagement -Name $a.Name -SelectiveSuspend Disabled -NoRestart -ErrorAction Stop } catch { }
                if (Get-NetAdapterAdvancedProperty -Name $a.Name -RegistryKeyword '*EEE' -ErrorAction SilentlyContinue) {
                    try { Set-NetAdapterAdvancedProperty -Name $a.Name -RegistryKeyword '*EEE' -RegistryValue 0 -NoRestart -ErrorAction Stop } catch { }
                }
            }
            if ($feitos.Count -eq 0) { return @{ Status = 'aviso'; Mensagem = 'Nenhum driver de placa permitiu a alteração.' } }
            return @{ Status = 'ok'; Mensagem = "Ajustado em: $($feitos -join ', ')." }
        }
        Desfazer  = {
            param($orig)
            if (-not $orig) { return @{ Status = 'aviso'; Mensagem = 'Não há configuração anterior guardada.' } }
            foreach ($p in @($orig.Placas)) {
                if ($p.Desligar -in 'Enabled', 'Disabled') {
                    try { Set-NetAdapterPowerManagement -Name $p.Nome -AllowComputerToTurnOffDevice $p.Desligar -NoRestart -ErrorAction Stop } catch { }
                }
                if ($p.Seletiva -in 'Enabled', 'Disabled') {
                    try { Set-NetAdapterPowerManagement -Name $p.Nome -SelectiveSuspend $p.Seletiva -NoRestart -ErrorAction Stop } catch { }
                }
                if ($null -ne $p.Eee) {
                    try { Set-NetAdapterAdvancedProperty -Name $p.Nome -RegistryKeyword '*EEE' -RegistryValue $p.Eee -NoRestart -ErrorAction Stop } catch { }
                }
            }
            return @{ Status = 'ok'; Mensagem = 'Configuração das placas restaurada.' }
        }
    }
    @{
        Id        = 'rede.tcp-autoajuste'
        Categoria = $cat
        Nome      = 'Ajuste automático da conexão (TCP) no padrão'
        Resumo    = 'Garante que o Windows aumente sozinho o "fôlego" dos downloads. Desligado, a internet rápida fica presa em velocidade baixa.'
        Detalhe   = 'Coloca o ajuste automático da janela de recepção TCP em "normal", o padrão do Windows. Alguns "otimizadores" e tutoriais antigos desligam esse ajuste, o que limita downloads em conexões acima de ~100 Mbps.'
        Indicado  = 'Quem tem internet rápida e o download não passa de um certo limite, ou usou outros otimizadores.'
        Risco     = 'seguro'
        Perfis    = @('trabalho', 'gamer')
        Tecnico   = "Get-NetTCPSetting -SettingName Internet  (AutoTuningLevelLocal)`nnetsh int tcp set global autotuninglevel=normal"
        Detectar  = {
            $n = [string](Get-NetTCPSetting -SettingName Internet -ErrorAction SilentlyContinue).AutoTuningLevelLocal
            if (-not $n) { return @{ Estado = 'na'; Texto = 'Não foi possível ler a configuração TCP.' } }
            if ($n -eq 'Normal') { return @{ Estado = 'aplicado'; Texto = '' } }
            return @{ Estado = 'nao'; Texto = "Hoje está em '$n'." }
        }
        Simular   = { "→ Ajuste automático: $([string](Get-NetTCPSetting -SettingName Internet -ErrorAction SilentlyContinue).AutoTuningLevelLocal)  →  Normal" }
        Aplicar   = {
            $atual = [string](Get-NetTCPSetting -SettingName Internet -ErrorAction SilentlyContinue).AutoTuningLevelLocal
            if ($atual -eq 'Normal') { return @{ Status = 'ok'; Mensagem = 'Já estava no padrão (normal).' } }
            if (-not (Get-Original 'rede.tcp-autoajuste')) { Set-Original 'rede.tcp-autoajuste' @{ Data = (Get-Date).ToString('s'); Nivel = $atual } }
            $saida = @(netsh.exe int tcp set global autotuninglevel=normal 2>&1)
            if ($LASTEXITCODE -ne 0) { return @{ Status = 'erro'; Mensagem = "netsh: $($saida -join ' ')" } }
            return @{ Status = 'ok'; Mensagem = "Ajuste automático: $atual → normal." }
        }
        Desfazer  = {
            param($orig)
            if (-not $orig -or -not $orig.Nivel) { return @{ Status = 'aviso'; Mensagem = 'Não há configuração anterior guardada.' } }
            $nivel = ([string]$orig.Nivel).ToLowerInvariant()
            if ($nivel -notin 'disabled', 'highlyrestricted', 'restricted', 'normal', 'experimental') { return @{ Status = 'erro'; Mensagem = "Nível guardado desconhecido: $nivel" } }
            $saida = @(netsh.exe int tcp set global "autotuninglevel=$nivel" 2>&1)
            if ($LASTEXITCODE -ne 0) { return @{ Status = 'erro'; Mensagem = "netsh: $($saida -join ' ')" } }
            return @{ Status = 'ok'; Mensagem = "Voltou para $nivel." }
        }
    }
    @{
        Id           = 'rede.reparar'
        Categoria    = $cat
        Tipo         = 'acao'
        Nome         = 'Reparar a conexão de internet (redefinir a rede)'
        Resumo       = 'Resolve internet que conecta mas não navega, quedas sem motivo e erros depois de VPN ou programas de rede.'
        Detalhe      = 'Faz os três reparos clássicos da Microsoft: redefine o catálogo Winsock, redefine o TCP/IP e limpa o cache de DNS. Programas que se "penduram" na rede (VPNs, filtros antigos) deixam de interferir.'
        Indicado     = 'Só quando a internet está com problema. Não deixa uma conexão boa mais rápida.'
        Atencao      = 'Precisa reiniciar. IP fixo, proxy e alguns VPNs podem precisar ser configurados de novo depois.'
        Confirmar    = 'As configurações de rede do Windows voltam ao padrão. IP fixo, proxy e alguns VPNs precisarão ser configurados de novo, e o PC precisa reiniciar.'
        Risco        = 'moderado'
        Reinicio     = 'reiniciar'
        Perfis       = @()
        ComoDesfazer = 'Ação única. Para voltar um IP fixo, configure-o de novo nas propriedades da placa de rede.'
        Tecnico      = "netsh winsock reset`nnetsh int ip reset`nipconfig /flushdns"
        Detectar     = { return @{ Estado = 'acao'; Texto = '' } }
        Aplicar      = {
            $erros = New-Object System.Collections.Generic.List[string]
            $s1 = @(netsh.exe winsock reset 2>&1); if ($LASTEXITCODE -ne 0) { $erros.Add("winsock: $($s1 -join ' ')") }
            $s2 = @(netsh.exe int ip reset 2>&1); if ($LASTEXITCODE -ne 0) { $erros.Add("ip: $($s2 -join ' ')") }
            try { Clear-DnsClientCache -ErrorAction Stop } catch { $erros.Add("DNS: $($_.Exception.Message)") }
            if ($erros.Count) { return @{ Status = 'erro'; Mensagem = ($erros -join ' | ') } }
            return @{ Status = 'ok'; Mensagem = 'Rede redefinida. Reinicie o PC para terminar.' }
        }
    }
    @{
        Id        = 'rede.firewall-jogos'
        Categoria = $cat
        Nome      = 'Liberar jogos online no Firewall do Windows'
        Resumo    = 'Libera no firewall o Ubisoft Connect e os jogos dele, Steam, Epic Games (e jogos), EA app, Battle.net e Riot, para multiplayer, chat e convites.'
        Detalhe   = 'Cria uma regra de entrada "permitir" para cada programa de jogo encontrado no PC, no grupo "TechPulse - Jogos online". É o que o suporte da Ubisoft orienta: liberar o programa no firewall. As regras são por programa, não por porta: o Windows já libera toda conexão de saída, e as portas das listas de cada jogo são configuradas no roteador (UPnP ou redirecionamento de portas).'
        Indicado  = 'Quem joga online e tem NAT restrito, não recebe convites ou não entra em partidas.'
        Atencao   = 'Se o problema for NAT estrito, ative o UPnP no roteador (ou redirecione as portas do jogo lá). Antivírus com firewall próprio (Kaspersky, Norton etc.) precisam da liberação no próprio antivírus. Jogos instalados depois: aplique de novo.'
        Risco     = 'seguro'
        Perfis    = @('gamer')
        Tecnico   = "New-NetFirewallRule -Group 'TechPulse - Jogos online' -Direction Inbound -Action Allow -Program <jogo.exe>`n(um por programa encontrado; desfazer: Remove-NetFirewallRule -Group 'TechPulse - Jogos online')"
        DesfazerSemOriginal = $true
        Detectar  = {
            $progs = @(Get-ProgramasJogos)
            if ($progs.Count -eq 0) { return @{ Estado = 'na'; Texto = 'Nenhum launcher de jogos (Ubisoft, Steam, Epic, EA, Battle.net, Riot) encontrado.' } }
            $regras = Get-RegrasJogosTechPulse
            $faltam = @($progs | Where-Object { -not $regras.ContainsKey($_.Caminho.ToLowerInvariant()) })
            $bloq = @(Get-BloqueiosJogos $progs)
            $extra = if ($bloq.Count) { " ⚠ $($bloq.Count) regra(s) do firewall bloqueiam jogos." } else { '' }
            if ($faltam.Count -eq 0) { return @{ Estado = 'aplicado'; Texto = "$($progs.Count) programa(s) liberado(s).$extra" } }
            return @{ Estado = 'nao'; Texto = "$($faltam.Count) de $($progs.Count) programa(s) sem liberação.$extra" }
        }
        Simular   = {
            $progs = @(Get-ProgramasJogos)
            if ($progs.Count -eq 0) { '= Nenhum launcher de jogos encontrado.'; return }
            $regras = Get-RegrasJogosTechPulse
            foreach ($p in $progs) {
                if ($regras.ContainsKey($p.Caminho.ToLowerInvariant())) { "= $($p.Plataforma): $($p.Nome) já liberado" }
                else { "→ $($p.Plataforma): liberar $($p.Nome)  ($($p.Caminho))" }
            }
            foreach ($b in @(Get-BloqueiosJogos $progs)) { "⚠ Bloqueio encontrado (não é removido automaticamente): $b" }
        }
        Aplicar   = {
            $progs = @(Get-ProgramasJogos)
            if ($progs.Count -eq 0) { return @{ Status = 'ignorado'; Mensagem = 'Nenhum launcher de jogos encontrado.' } }
            $regras = Get-RegrasJogosTechPulse
            $novos = New-Object System.Collections.Generic.List[string]
            $falhas = New-Object System.Collections.Generic.List[string]
            foreach ($p in $progs) {
                if ($regras.ContainsKey($p.Caminho.ToLowerInvariant())) { continue }
                try {
                    New-NetFirewallRule -DisplayName "TechPulse - $($p.Nome)" -Group 'TechPulse - Jogos online' -Direction Inbound -Action Allow `
                        -Program $p.Caminho -Profile Any -Description "Criada pelo TechPulse para jogos online ($($p.Plataforma))." -ErrorAction Stop | Out-Null
                    Write-Log "  Firewall: liberado $($p.Caminho)"
                    $novos.Add($p.Nome)
                } catch { $falhas.Add("$($p.Nome): $($_.Exception.Message)") }
            }
            $bloq = @(Get-BloqueiosJogos $progs)
            $aviso = if ($bloq.Count) { " Atenção: há regra(s) bloqueando: $($bloq -join '; '). Remova em 'Firewall do Windows com Segurança Avançada' se não foi você que criou." } else { '' }
            if ($falhas.Count) { return @{ Status = 'erro'; Mensagem = "Falhou em: $($falhas -join ' | ')" } }
            if ($novos.Count -eq 0) { return @{ Status = 'ok'; Mensagem = "Todos os $($progs.Count) programas já estavam liberados.$aviso" } }
            $st = if ($bloq.Count) { 'aviso' } else { 'ok' }
            return @{ Status = $st; Mensagem = "Liberados $($novos.Count): $($novos -join ', ').$aviso" }
        }
        Desfazer  = {
            param($orig)
            $regras = @(Get-NetFirewallRule -Group 'TechPulse - Jogos online' -ErrorAction SilentlyContinue)
            if ($regras.Count -eq 0) { return @{ Status = 'aviso'; Mensagem = 'Não há regras do TechPulse no firewall.' } }
            $regras | Remove-NetFirewallRule -ErrorAction Stop
            return @{ Status = 'ok'; Mensagem = "$($regras.Count) regra(s) do TechPulse removida(s) do firewall." }
        }
    }
)
