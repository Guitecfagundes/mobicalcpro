<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.text.NumberFormat" %>
<%@ page import="java.util.Locale" %>
<%
    // Configuração do formatador de moeda para o padrão brasileiro (R$)
    Locale localeBR = new Locale("pt", "BR");
    NumberFormat fmt = NumberFormat.getCurrencyInstance(localeBR);

    // Recuperação dos parâmetros enviados pelo formulário com os valores padrão
    double vVenda = request.getParameter("vVenda") != null ? Double.parseDouble(request.getParameter("vVenda")) : 1500000.0;
    double vEntrada = request.getParameter("vEntrada") != null ? Double.parseDouble(request.getParameter("vEntrada")) : 300000.0;
    
    int qMensais = request.getParameter("qMensais") != null ? Integer.parseInt(request.getParameter("qMensais")) : 30;
    double vMensal = request.getParameter("vMensal") != null ? Double.parseDouble(request.getParameter("vMensal")) : 6000.0;
    
    String tipoInter = request.getParameter("tipoInter") != null ? request.getParameter("tipoInter") : "Semestrais";
    int qInter = request.getParameter("qInter") != null ? Integer.parseInt(request.getParameter("qInter")) : 5;
    double vInter = request.getParameter("vInter") != null ? Double.parseDouble(request.getParameter("vInter")) : 30000.0;
    
    double vChaves = request.getParameter("vChaves") != null ? Double.parseDouble(request.getParameter("vChaves")) : 150000.0;
    
    // Novo parâmetro: Taxa do INCC Estimada Anual (Ex: 6.0 significa 6% ao ano)
    double inccAnual = request.getParameter("inccAnual") != null ? Double.parseDouble(request.getParameter("inccAnual")) : 6.0;

    // --- LÓGICA DE CÁLCULO COM ATUALIZAÇÃO MONETÁRIA (INCC) ---
    
    // 1. Valores nominais (sem correção) para fins de fluxo básico
    double subtotalMensaisNominal = qMensais * vMensal;
    double subtotalIntermediariasNominal = qInter * vInter;
    double totalObrasNominal = subtotalMensaisNominal + subtotalIntermediariasNominal;
    
    // 2. Cálculo da correção pelo INCC cobrado ao longo dos meses de obra
    // Taxa mensal equivalente a partir da taxa anual informada: i = (1 + I)^(1/12) - 1
    double inccMensal = Math.pow(1 + (inccAnual / 100.0), 1.0 / 12.0) - 1.0;
    
    double totalInccAcumulado = 0.0;
    double saldoDevedorObras = vVenda - vEntrada; // O INCC incide sobre o saldo devedor restante
    
    // Simulação mês a mês do período de obras para apurar o reajuste composto do INCC
    int mesesProporcionaisInter = qMensais / (qInter > 0 ? qInter : 1); 
    
    for (int mes = 1; mes <= qMensais; mes++) {
        // Aplica a correção mensal sobre o saldo devedor do mês correspondente
        double inccDoMes = saldoDevedorObras * inccMensal;
        totalInccAcumulado += inccDoMes;
        saldoDevedorObras += inccDoMes; // O saldo aumenta com a correção
        
        // Deduz a parcela mensal que foi paga pelo cliente
        saldoDevedorObras -= vMensal;
        
        // Deduz as parcelas periódicas/intermediárias conforme o cronograma
        if (qInter > 0 && mes % mesesProporcionaisInter == 0 && (mes / mesesProporcionaisInter) <= qInter) {
            saldoDevedorObras -= vInter;
        }
    }
    
    // 3. Fechamento das métricas pós-obra
    double totalObrasComIncc = totalObrasNominal + totalInccAcumulado;
    double totalAteChavesComIncc = vEntrada + totalObrasComIncc + vChaves;
    double saldoBancoFinal = (vVenda + totalInccAcumulado) - totalAteChavesComIncc;

    // Cálculos das Participações Percentuais baseadas no Valor Corrigido do Ativo
    double valorTotalAtivoCorrigido = vVenda + totalInccAcumulado;
    double pctEntrada = valorTotalAtivoCorrigido > 0 ? (vEntrada / valorTotalAtivoCorrigido) * 100 : 0;
    double pctMensal = valorTotalAtivoCorrigido > 0 ? (subtotalMensaisNominal / valorTotalAtivoCorrigido) * 100 : 0;
    double pctInter = valorTotalAtivoCorrigido > 0 ? (subtotalIntermediariasNominal / valorTotalAtivoCorrigido) * 100 : 0;
    double pctIncc = valorTotalAtivoCorrigido > 0 ? (totalInccAcumulado / valorTotalAtivoCorrigido) * 100 : 0;
    double pctChaves = valorTotalAtivoCorrigido > 0 ? (vChaves / valorTotalAtivoCorrigido) * 100 : 0;
    double pctBanco = valorTotalAtivoCorrigido > 0 ? (saldoBancoFinal / valorTotalAtivoCorrigido) * 100 : 0;
%>
<!DOCTYPE html>
<html lang="pt-BR">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>MobiCalc Pro - JSP INCC Engine</title>
    <style>
        /* --- DESIGN SYSTEM & VARIÁVEIS DE COR --- */
        :root {
            --primary: #D32F2F;         /* Vermelho Alerta / Destaque */
            --primary-dark: #B71C1C;    /* Vermelho para efeitos de foco */
            --bg-main: #121212;         /* Preto de fundo absoluto */
            --bg-card: #1E1E1E;         /* Preto elevado para os blocos */
            --border-color: #2D2D2D;    /* Cinza escuro para linhas de divisão */
            --text-white: #FFFFFF;      /* Branco para títulos e dados */
            --text-gray: #B0B0B0;       /* Cinza para descrições secundárias */
        }

        * {
            box-sizing: border-box;
            margin: 0;
            padding: 0;
            font-family: 'Segoe UI', Arial, sans-serif;
            -webkit-font-smoothing: antialiased;
        }

        body {
            background-color: var(--bg-main);
            color: var(--text-white);
            padding: 30px 20px;
            min-height: 100vh;
        }

        .wrapper {
            max-width: 1200px;
            margin: 0 auto;
        }

        /* --- TOPO DA APLICAÇÃO --- */
        header {
            display: block;
            border-bottom: 2px solid var(--primary);
            padding-bottom: 20px;
            margin-bottom: 30px;
        }

        .header-layout {
            display: table;
            width: 100%;
        }

        .header-text {
            display: table-cell;
            vertical-align: middle;
        }

        header h1 {
            font-size: 22pt;
            font-weight: 700;
            letter-spacing: 0.5px;
            text-transform: uppercase;
        }

        header h1 span {
            color: var(--primary);
        }

        header p {
            color: var(--text-gray);
            font-size: 10.5pt;
            margin-top: 4px;
        }

        .header-badge {
            display: table-cell;
            text-align: right;
            vertical-align: middle;
        }

        .badge {
            background-color: var(--primary);
            color: var(--text-white);
            padding: 6px 16px;
            font-size: 8.5pt;
            font-weight: bold;
            border-radius: 4px;
            text-transform: uppercase;
            letter-spacing: 1px;
        }

        /* --- ARQUITETURA DE DUAS COLUNAS --- */
        .app-grid {
            display: table;
            width: 100%;
            border-collapse: separate;
            border-spacing: 24px 0;
            margin-left: -24px;
        }

        .col-input, .col-output {
            display: table-cell;
            vertical-align: top;
            width: 50%;
        }

        /* --- ELEMENTOS DE CARDS --- */
        .panel {
            background-color: var(--bg-card);
            border: 1px solid var(--border-color);
            border-radius: 8px;
            padding: 24px;
            margin-bottom: 24px;
        }

        .panel-title {
            font-size: 12pt;
            font-weight: 600;
            color: var(--text-white);
            margin-bottom: 20px;
            border-left: 4px solid var(--primary);
            padding-left: 10px;
            text-transform: uppercase;
            letter-spacing: 0.5px;
        }

        /* --- FORMULÁRIOS --- */
        .form-row {
            display: table;
            width: 100%;
            margin-bottom: 16px;
        }

        .form-cell {
            display: table-cell;
            padding-right: 12px;
            vertical-align: top;
        }

        .form-cell:last-child {
            padding-right: 0;
        }

        .w-100 { width: 100%; }
        .w-50 { width: 50%; }
        .w-33 { width: 33.33%; }

        label {
            display: block;
            font-size: 9pt;
            font-weight: 600;
            color: var(--text-gray);
            margin-bottom: 6px;
            text-transform: uppercase;
        }

        .input-group {
            position: relative;
        }

        .input-addon {
            position: absolute;
            left: 12px;
            top: 50%;
            transform: translateY(-50%);
            color: var(--text-gray);
            font-size: 10pt;
            font-weight: bold;
        }

        input[type="number"], select {
            width: 100%;
            background-color: #2A2A2A;
            border: 1px solid var(--border-color);
            border-radius: 4px;
            color: var(--text-white);
            padding: 10px 12px 10px 38px;
            font-size: 10.5pt;
            font-weight: 600;
        }

        select {
            padding-left: 12px;
            cursor: pointer;
        }

        input:focus, select:focus {
            outline: none;
            border-color: var(--primary);
            background-color: #333333;
        }

        /* --- BOTÃO DE CÁLCULO --- */
        .action-button {
            width: 100%;
            background-color: var(--primary);
            color: var(--text-white);
            border: none;
            border-radius: 4px;
            padding: 15px;
            font-size: 11pt;
            font-weight: bold;
            text-transform: uppercase;
            letter-spacing: 1px;
            cursor: pointer;
            margin-top: 10px;
        }

        .action-button:hover {
            background-color: var(--primary-dark);
        }

        /* --- DASHBOARD DE RESULTADOS --- */
        .dashboard-row {
            display: table;
            width: 100%;
            margin-bottom: 20px;
        }

        .metric-box {
            display: table-cell;
            background-color: #242424;
            border: 1px solid var(--border-color);
            border-radius: 6px;
            padding: 16px;
            text-align: center;
            width: 50%;
        }

        .metric-box:first-child {
            border-right: 12px solid var(--bg-card);
        }

        .metric-box.featured {
            background-color: rgba(211, 47, 47, 0.08);
            border: 1px solid rgba(211, 47, 47, 0.3);
        }

        .metric-box.alert-white {
            background-color: var(--text-white);
            border: 1px solid var(--text-white);
        }

        .metric-box.alert-white .metric-label { color: #555555; }
        .metric-box.alert-white .metric-value { color: var(--bg-main); }

        .metric-label {
            font-size: 8.5pt;
            color: var(--text-gray);
            text-transform: uppercase;
            font-weight: 600;
            margin-bottom: 6px;
            letter-spacing: 0.5px;
        }

        .metric-value {
            font-size: 15pt;
            font-weight: 700;
            color: var(--text-white);
        }

        .metric-box.featured .metric-value {
            color: var(--primary);
        }

        /* --- TABELA DE DEMONSTRATIVO --- */
        .results-table {
            width: 100%;
            border-collapse: collapse;
            margin-top: 8px;
        }

        .results-table th {
            background-color: #242424;
            color: var(--text-white);
            text-align: left;
            padding: 12px;
            font-size: 9pt;
            font-weight: 600;
            text-transform: uppercase;
            border-bottom: 2px solid var(--border-color);
        }

        .results-table td {
            padding: 12px;
            font-size: 9.5pt;
            color: var(--text-white);
            border-bottom: 1px solid var(--border-color);
        }

        .results-table tr:nth-child(even) {
            background-color: rgba(255,255,255,0.01);
        }

        .results-table .highlight-row {
            font-weight: bold;
            background-color: rgba(211, 47, 47, 0.06) !important;
        }

        .results-table .highlight-row td {
            border-top: 2px solid var(--primary);
            color: var(--text-white);
        }

        .text-right { text-align: right; }

    </style>
</head>
<body>

    <div class="wrapper">
        
        <header>
            <div class="header-layout">
                <div class="header-text">
                    <h1>Mobi<span>Calc</span> Pro</h1>
                    <p>Módulo Operacional de Engenharia Financeira com Correção Estatística de INCC</p>
                </div>
                <div class="header-badge">
                    <span class="badge">Estratégico</span>
                </div>
            </div>
        </header>

        <form action="" method="POST">
            <div class="app-grid">
                
                <div class="col-input">
                    
                    <div class="panel">
                        <div class="panel-title">1. Ativo & Aporte de Entrada</div>
                        <div class="form-row">
                            <div class="form-cell w-100">
                                <label for="v-venda">Valor de Venda do Imóvel</label>
                                <div class="input-group">
                                    <span class="input-addon">R$</span>
                                    <input type="number" step="0.01" id="v-venda" name="vVenda" value="<%= (long)vVenda %>">
                                </div>
                            </div>
                        </div>
                        <div class="form-row">
                            <div class="form-cell w-100">
                                <label for="v-entrada">Valor de Entrada (Sinal Inicial)</label>
                                <div class="input-group">
                                    <span class="input-addon">R$</span>
                                    <input type="number" step="0.01" id="v-entrada" name="vEntrada" value="<%= (long)vEntrada %>">
                                </div>
                            </div>
                        </div>
                    </div>

                    <div class="panel" style="border-left: 4px solid #FFA000;">
                        <div class="panel-title" style="color: #FFA000;">Índice de Correção (Obras)</div>
                        <div class="form-row">
                            <div class="form-cell w-100">
                                <label for="incc-anual">INCC Estimado (% Anual)</label>
                                <div class="input-group">
                                    <span class="input-addon">%</span>
                                    <input type="number" step="0.01" id="incc-anual" name="inccAnual" value="<%= inccAnual %>" placeholder="Ex: 6.0">
                                </div>
                            </div>
                        </div>
                    </div>

                    <div class="panel">
                        <div class="panel-title">2. Fluxo Período de Obras</div>
                        
                        <div class="form-row">
                            <div class="form-cell w-50">
                                <label for="q-mensais">Nº de Mensais</label>
                                <div class="input-group">
                                    <span class="input-addon">Nº</span>
                                    <input type="number" id="q-mensais" name="qMensais" value="<%= qMensais %>">
                                </div>
                            </div>
                            <div class="form-cell w-50">
                                <label for="v-mensal">Valor da Mensal</label>
                                <div class="input-group">
                                    <span class="input-addon">R$</span>
                                    <input type="number" step="0.01" id="v-mensal" name="vMensal" value="<%= (long)vMensal %>">
                                </div>
                            </div>
                        </div>

                        <div class="form-row">
                            <div class="form-cell w-33">
                                <label for="tipo-inter">Modelo</label>
                                <select id="tipo-inter" name="tipoInter">
                                    <option value="Mensais" <%= tipoInter.equals("Semestrais") ? "selected" : "" %>>Mensais</option>
                                    <option value="Bimensais" <%= tipoInter.equals("Semestrais") ? "selected" : "" %>>Bimensais</option>
                                    <option value="Trimestrais" <%= tipoInter.equals("Trimestrais") ? "selected" : "" %>>Trimestral</option>
                                    <option value="Quadrimestrais" <%= tipoInter.equals("Quadrimestrais") ? "selected" : "" %>>Quadrimestral</option>
                                    <option value="Semestrais" <%= tipoInter.equals("Semestrais") ? "selected" : "" %>>Semestral</option>
                                </select>
                            </div>
                            <div class="form-cell w-33">
                                <label for="q-inter">Parcelas</label>
                                <div class="input-group">
                                    <span class="input-addon">Nº</span>
                                    <input type="number" id="q-inter" name="qInter" value="<%= qInter %>">
                                </div>
                            </div>
                            <div class="form-cell w-33">
                                <label for="v-inter">Valor</label>
                                <div class="input-group">
                                    <span class="input-addon">R$</span>
                                    <input type="number" step="0.01" id="v-inter" name="vInter" value="<%= (long)vInter %>">
                                </div>
                            </div>
                        </div>
                    </div>

                    <div class="panel">
                        <div class="panel-title">3. Ato de Entrega</div>
                        <div class="form-row">
                            <div class="form-cell w-100">
                                <label for="v-chaves">Aporte na Entrega das Chaves</label>
                                <div class="input-group">
                                    <span class="input-addon">R$</span>
                                    <input type="number" step="0.01" id="v-chaves" name="vChaves" value="<%= (long)vChaves %>">
                                </div>
                            </div>
                        </div>
                        <button type="submit" class="action-button">Simular Fluxos</button>
                    </div>
                </div>

                <div class="col-output">
                    
                    <div class="panel">
                        <div class="panel-title">Painel Geral de Distribuição (Com Reajuste)</div>
                        
                        <div class="dashboard-row">
                            <div class="metric-box featured">
                                <div class="metric-label">Total Pago até as Chaves</div>
                                <div class="metric-value"><%= fmt.format(totalAteChavesComIncc) %></div>
                            </div>
                            <div class="metric-box alert-white">
                                <div class="metric-label">Saldo Devedor para Banco</div>
                                <div class="metric-value"><%= fmt.format(saldoBancoFinal) %></div>
                            </div>
                        </div>

                        <div class="dashboard-row" style="margin-top: -8px;">
                            <div class="metric-box">
                                <div class="metric-label">Resíduo de INCC Obras</div>
                                <div class="metric-value" style="color: #FFA000;"><%= fmt.format(totalInccAcumulado) %></div>
                            </div>
                            <div class="metric-box">
                                <div class="metric-label">% Alavancagem Final</div>
                                <div class="metric-value" style="color: var(--primary);"><%= String.format("%.1f", pctBanco) %>%</div>
                            </div>
                        </div>
                    </div>

                    <div class="panel">
                        <div class="panel-title">Demonstrativo de Fluxo Líquido Real</div>
                        
                        <table class="results-table">
                            <thead>
                                <tr>
                                    <th>Rubrica de Recebimento</th>
                                    <th class="text-right">Qtd</th>
                                    <th class="text-right">Subtotal</th>
                                    <th class="text-right">% Part.</th>
                                </tr>
                            </thead>
                            <tbody>
                                <tr>
                                    <td>Entrada / Sinal Técnico</td>
                                    <td class="text-right">1</td>
                                    <td class="text-right"><%= fmt.format(vEntrada) %></td>
                                    <td class="text-right"><%= String.format("%.1f", pctEntrada) %>%</td>
                                </tr>
                                <tr>
                                    <td>Aportes Mensais (Obras)</td>
                                    <td class="text-right"><%= qMensais %></td>
                                    <td class="text-right"><%= fmt.format(subtotalMensaisNominal) %></td>
                                    <td class="text-right"><%= String.format("%.1f", pctMensal) %>%</td>
                                </tr>
                                <tr>
                                    <td>Parcelas <%= tipoInter %></td>
                                    <td class="text-right"><%= qInter %></td>
                                    <td class="text-right"><%= fmt.format(subtotalIntermediariasNominal) %></td>
                                    <td class="text-right"><%= String.format("%.1f", pctInter) %>%</td>
                                </tr>
                                <tr style="color: #FFA000; background-color: rgba(255, 160, 0, 0.04);">
                                    <td>Correção Monetária (INCC Acumulado)</td>
                                    <td class="text-right">--</td>
                                    <td class="text-right"><%= fmt.format(totalInccAcumulado) %></td>
                                    <td class="text-right"><%= String.format("%.1f", pctIncc) %>%</td>
                                </tr>
                                <tr>
                                    <td>Ato de Entrega (Chaves)</td>
                                    <td class="text-right">1</td>
                                    <td class="text-right"><%= fmt.format(vChaves) %></td>
                                    <td class="text-right"><%= String.format("%.1f", pctChaves) %>%</td>
                                </tr>
                                <tr class="highlight-row">
                                    <td>Saldo Restante (Repasse Bancário)</td>
                                    <td class="text-right">--</td>
                                    <td class="text-right"><%= fmt.format(saldoBancoFinal) %></td>
                                    <td class="text-right"><%= String.format("%.1f", pctBanco) %>%</td>
                                </tr>
                            </tbody>
                        </table>
                    </div>
                </div>
            </div>
        </form>
    </div>
</body>
</html>