#Include "Protheus.ch"
#INCLUDE "FWMVCDEF.CH"
#INCLUDE "TOPCONN.CH"

/*
 * Ajuste Patini - 22/01/2026 - Chamado 517:
 * - Passagem de ZI0_ID para u_xResZI0 no menu
 *
 * Chamado 001021 (ID213 FEBA) - 25/11/2026 - Wanderley M Silva:
 * - Sintese Job: filtro corrigido (default hoje a hoje, so pendentes,
 *   ocorrencia, motivo), consulta por ZI1_IDARQ = FI0_IDARQ (ultima
 *   sequencia da FI0), totalizadores por comparacao exata de codigo,
 *   legenda 7, colunas novas, reconciliacao (U_FEBARECO) antes de montar,
 *   botoes Historico Z20 / Totais por Ocorrencia / Francesinha /
 *   Atualizar Situacao.
 * - Abrir Arquivo e Francesinha localizam o arquivo pelas pastas da SEE
 *   (EE_BKPREC / EE_INCREC), porque a FINA205 move o arquivo.
 * - Removido o menu Browse Arquivos (u_xBrwArq nao existe).
 *
 * Chamado 001021 (ID213 FEBA) - 01/12/2026 - Wanderley M Silva:
 * - xCadZI0 abre direto a visao sintetica/analitica (ultimos 7 dias, sem
 *   pergunta); filtro, Resumo por Banco e Encerra Massa MEMO viram botoes.
 * - Visao sintetica (grid de jobs) conforme o prototipo FEBA V02 do Eder:
 *   legenda (situacao do arquivo), filial, arquivo, banco, agencia, conta,
 *   carteiras CAOA, data/hora de recebimento e de processamento, tipo,
 *   quantidades (titulos, sucesso, erros, pendencias) e valores (liquidado,
 *   baixado). Lidas da ZI0 (U_FEBAZI0T / F200VAR); sem os campos novos,
 *   calculadas dos titulos carregados.
 * - Visao analitica (grid de titulos) na ordem do prototipo V02:
 *   sequencia, processamento, status operacional e financeiro, carteira
 *   bancaria e CAOA, titulo, ID CNAB, nosso numero, ocorrencia, datas,
 *   valores (nominal, recebido, baixado, pendente) e mensagem; demais
 *   colunas no fim. Exportar: visao sintetica ou analitica.
 *
 * Chamado 001021 (ID213 FEBA) - 03/12/2026 - Wanderley M Silva - Onda 1 do
 * plano da V03 do Eder (FEBA_Ajustes_e_Melhorias_V03 / prototipo V06):
 * - Tres quadrantes: sai a grid Arquivos Importados; Titulos Importados vira
 *   Ocorrencias Bancarias. Filtros no topo (data, carteira, legenda, arquivo).
 * - Visao sintetica com marcacao (checkbox) e 23 colunas do V06; a analitica
 *   e os totais passam a ser dos arquivos marcados e visiveis.
 * - Visao analitica com 39 colunas do V06 (SE1, SA1 e Z20 por um unico
 *   vinculo) e legenda S/P/E/D calculada dos codigos atuais (sem migrar dados).
 * - Botoes na ordem do V06; Exportar ZI0 / ZI1; Consultar Titulo / Mensagem;
 *   Abrir Arquivo Retorno com detalhes e conteudo; Francesinha dos marcados.
 * - Coluna ID Integracao (pedido do Eder 03/12/2026) depois do ID CNAB: ZI1_XINTEG
 *   (copia do E1_XINTEG, preenchido no titulo da integracao DealerNet); sem ela,
 *   o E1_XINTEG do titulo. Filtro Origem (DealerNet / Protheus) na analitica.
 *
 * Chamado 001021 (ID213 FEBA) - 03/12/2026 - Wanderley M Silva - Ondas 2 e 4 do
 * plano da V03 do Eder (servicos nos fontes F0121308 e F0121309):
 * - Sintetica: arquivo no RECEBIDO ainda nao processado como linha virtual
 *   (cinza) ou em processamento (azul), sem gravar ZI0/ZI1.
 * - Acoes e Totais: Executar Schedule, Mover para Recebido / Reprocessar e as
 *   linhas de ultima execucao do retorno (FINA205) e do decurso (U_F0121307).
 * - Analitica: selecao das ocorrencias, Gerar RA, Estornar RA, Nova Remessa e
 *   Historico de Tratativas; Valor RA Gerado pelo RA vinculado (ZI1_IDRA).
 * - Classe inicial da ocorrencia pela SEB (EB_XCLASS S/P/E, matriz da V03
 *   aprovada pelo Eder em 03/12/2026); a legenda final considera tambem o
 *   processamento e as tratativas. Sem parametrizacao, a regra anterior. So
 *   leitura: nao interfere no processamento padrao do retorno.
 *
 * Chamado 001021 (ID213 FEBA) - 04/12/2026 - Wanderley M Silva - V04 do Eder
 * (FEBA_Ajustes_e_Melhorias_V04 / prototipo V07):
 * - Filtros Filial e Banco no topo; Atualizar Situacao no fim da linha de filtros.
 * - Acoes na ordem da V04 (Abrir Arquivo Retorno, Exportar ZI0, Francesinha,
 *   Decurso de Prazo, Mover / Reprocessar, Executar Schedule); Executar
 *   Schedule escolhe FINA205 ou U_F0121307; linhas dos Schedules com a
 *   situacao do agendamento (XX1) e "Ultima execucao: dd/mm/aaaa - hh:mm:ss".
 * - Totais com rotulo e valor separados; Valor Baixado positivo em verde e
 *   Valor Pendente positivo em vermelho.
 * - Abrir Arquivo Retorno copia o original para a estacao e abre no programa
 *   associado; duplo clique no arquivo mostra os detalhes e as tentativas.
 * - Francesinha somente com exatamente um arquivo marcado.
 * - Analitica: coluna 41 Arquivo de Retorno; Origem "Nao identificada";
 *   botoes Gestao de Creditos (Gerar RA, Estornar RA, Creditos Gerados),
 *   Nova Remessa, Detalhes do Titulo (seis abas, com Historico Z20 e Historico
 *   de Tratativas), Exportar ZI1 e Limpar selecao.
 * - Exportacoes em .xlsx (U_C68XLSX - F0121308).
 */

// Posicoes da linha de titulo (aJobs[n][6][m][12][x])
#DEFINE T_NUMTIT    1
#DEFINE T_OCORR     5
#DEFINE T_DESCOC    6
#DEFINE T_VALREC    8
#DEFINE T_QTDCOL   25   // colunas exibidas
#DEFINE T_XCODST   26
#DEFINE T_XTRAT    27
#DEFINE T_RECZI1   28
// Chamado 001021 - colunas da visao analitica (prototipo V02), preenchidas pela fDerTit
#DEFINE T_SEQ      29
#DEFINE T_CLASSE   30   // Chamado 001021 - classe S/P/E/D da ocorrencia (antes: texto Processamento)
#DEFINE T_OPER     31
#DEFINE T_FIN      32
#DEFINE T_CARBCO   33
#DEFINE T_CARCAO   34
#DEFINE T_OCODES   35
#DEFINE T_VLNOM    36
#DEFINE T_VLBX     37
#DEFINE T_VLPEN    38
// Chamado 001021 - colunas do V06 (SE1, SA1, Z20) e vinculo com o arquivo, preenchidas pela fCpoV06
#DEFINE T_FILTIT   39
#DEFINE T_FIL4     40
#DEFINE T_FILORI   41
#DEFINE T_TPCAOA   42
#DEFINE T_NATUR    43
#DEFINE T_ATRIB    44
#DEFINE T_REFER    45
#DEFINE T_FORMA    46
#DEFINE T_RAZAO    47
#DEFINE T_CGC      48
#DEFINE T_NUMBOR   49
#DEFINE T_DTREM    50
#DEFINE T_INSTR    51
#DEFINE T_VLRA     52
#DEFINE T_MSG      53
#DEFINE T_ARQ      54
#DEFINE T_IDJOB    55
#DEFINE T_CHVTIT   56
#DEFINE T_INTEG    57   // Chamado 001021 - ID Integracao (ZI1_XINTEG / E1_XINTEG)
#DEFINE T_IDRA     58   // Chamado 001021 - chave do RA gerado pela FEBA (ZI1_IDRA)
#DEFINE T_CLSINI   59   // Chamado 001021 - classe inicial da ocorrencia pela SEB (EB_XCLASS)
#DEFINE T_BUSCA    60   // Chamado 001021 - V04 Ajuste 05: chave oculta do campo Buscar (fChvBus)

// Posicoes da linha de arquivo (aJobs[n][6][m][x])
#DEFINE A_BCO       3
#DEFINE A_AGE       4
#DEFINE A_CTA       5
#DEFINE A_ARQ       6
#DEFINE A_IDARQ     7
#DEFINE A_QTDTIT   10
#DEFINE A_QTDPEN   11
#DEFINE A_TITS     12
#DEFINE A_NARQZI0  13

// Chamado 001021 - posicoes da linha do job (aJobs[n][x])
#DEFINE M_ARQS      6
#DEFINE M_NARQ      7
#DEFINE M_QTDTIT    8
#DEFINE M_QTDPEN    9
#DEFINE M_BANCO    10
#DEFINE M_CART     11
#DEFINE M_QTDSUC   12
#DEFINE M_QTDERR   13
#DEFINE M_VLLIQ    14
#DEFINE M_VLBX     15
#DEFINE M_FILPRC   16
#DEFINE M_AGE      17
#DEFINE M_CTA      18
#DEFINE M_DHREC    19
#DEFINE M_DHPRC    20
#DEFINE M_TPPROC   21
#DEFINE M_STATUS   22
#DEFINE M_CARBCO   23
#DEFINE M_EXEC     24
// Chamado 001021 - colunas do V06 na visao sintetica (fTotJob)
#DEFINE M_QTDOCO   25
#DEFINE M_QTDDUP   26
#DEFINE M_VLRA     27
#DEFINE M_VLPEN    28
#DEFINE M_DIR      29
#DEFINE M_FIL4     30
#DEFINE T_CART     22

/*/{Protheus.doc} xCadZI0
Browse da tabela ZI0 (Importacao CNAB - Retorno / FEBA).
@type    User Function
@author  Nao identificado (fonte original sem cabecalho)
@history 22/01/2026; Patini; Chamado 517 - passagem de ZI0_ID para u_xResZI0.
@history 25/11/2026; Wanderley M Silva; Chamado 001021 (ID213 FEBA) - etapa 1 da FEBA (ver cabecalho do fonte).
@history 01/12/2026; Wanderley M Silva; Chamado 001021 - abre direto a tela de analise (U_xVisZI0), sem o browse da ZI0 e sem pergunta.
/*/
User Function xCadZI0()

Private cTitulo	:= "Importação CNAB - Retorno"
Private nErros		:= 0 	// Contador de Erros
// Chamado 001021 - abre direto a analise dos ultimos 7 dias (o browse da ZI0
// exigia clicar em Sintese Job e informar o filtro)
U_xVisZI0(.T.)

Return Nil


// Definição de Menu
Static Function MenuDef()
Local aRot := {}

//Adicionando opções
ADD OPTION aRot TITLE 'Visualizar'	          ACTION 'VIEWDEF.xCADZI0'	OPERATION MODEL_OPERATION_VIEW ACCESS 0 //OPERATION 1
// Chamado 001021 - removido 'Browse Arquivos' (u_xBrwArq nao existe no projeto)
ADD OPTION aRot TITLE 'Sintese Job'           ACTION 'u_xVisZI0'		OPERATION MODEL_OPERATION_UPDATE ACCESS 0 //OPERATION 3
// Ajuste Patini - 22/01/2026 - Chamado 517: Passa ZI0_ID do registro posicionado
ADD OPTION aRot TITLE 'Resumo Por Banco'      ACTION 'u_xResZI0(ZI0->ZI0_ID)'		OPERATION MODEL_OPERATION_UPDATE ACCESS 0 //OPERATION 3
// Chamado 001021 - com parenteses: sem eles o browse passa (alias, recno, opcao) para os parametros cIdArq/cNArqZI0
ADD OPTION aRot TITLE 'Impressão Francesinha' ACTION 'u_xFraZIO()'		OPERATION MODEL_OPERATION_UPDATE ACCESS 0 //OPERATION 3
ADD OPTION aRot TITLE 'Encerra Massa MEMO'    ACTION 'u_F0121304()'     OPERATION MODEL_OPERATION_UPDATE ACCESS 0


Return aRot

//ModelDef
Static Function ModelDef()

Local oModel := Nil
Local oStZI0 := FWFormStruct(1, "ZI0")

oModel := MPFormModel():New("xCADZI0M",/*bPre*/, /*bPos*/,/*bCommit*/,/*bCancel*/)
oModel:AddFields("FORMZI0",/*cOwner*/,oStZI0)

// Ajuste Patini: Configura chave primaria do modelo (necessario para ativacao)
oModel:SetPrimaryKey({'ZI0_ID'})

oModel:SetDescription(cTitulo)
oModel:GetModel("FORMZI0"):SetDescription(cTitulo)

Return oModel

//ViewDef
Static Function ViewDef()

Local oModel	:= Nil
Local oStZI0	:= FWFormStruct(2, "ZI0")
Local oView		:= Nil

// Ajuste Patini: Carrega ou cria o modelo (corrige erro ao clicar em Visualizar)
oModel := FWLoadModel("xCADZI0M")
If oModel == Nil
	oModel := ModelDef()
EndIf

oView := FWFormView():New()
oView:SetModel(oModel)
oView:AddField("VIEW_ZI0", oStZI0, "FORMZI0")
oView:CreateHorizontalBox("TELA",100)
oView:EnableTitleView('VIEW_ZI0', cTitulo )
oView:SetOwnerView("VIEW_ZI0","TELA")

Return oView

/*/{Protheus.doc} xVisZI0
Tela de visualizacao dos retornos processados (FEBA - visao sintetica e
analitica): jobs/cabecalhos (ZI0), arquivos (FI0) e titulos (ZI1).
@type    User Function
@author  Nao identificado (fonte original sem cabecalho)
@history 25/11/2026; Wanderley M Silva; Chamado 001021 (ID213 FEBA) - totalizadores declarados aqui (antes eram Private da MontaDados e deixavam de existir ao retornar), reconciliacao antes de montar, legenda 7, botoes novos.
@history 01/12/2026; Wanderley M Silva; Chamado 001021 - abertura direta (xCadZI0) com os ultimos 7 dias, botoes Filtrar / Resumo por Banco / Encerra Massa MEMO.
@history 02/12/2026; Wanderley M Silva; Chamado 001021 - botao Filtrar Titulos (pedido do Eder): grid de titulos mostra aTitVis (todos ou filtrados).
@history 02/12/2026; Wanderley M Silva; Chamado 001021 - ajustes V01 do Eder: titulo Monitor de Ocorrencias Bancarias [FEBA] (AJ01), Status de Processamento (AJ02), totais com titulos distintos, ocorrencias e duplicados em separado (item 8).
@history 02/12/2026; Wanderley M Silva; Chamado 001021 - legendas antes das colunas (pedido do Eder): cor sempre na primeira coluna das grids.
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - Onda 1 da V03 do Eder (prototipo V06): tres quadrantes, filtros no topo, marcacao de arquivos, 23/39 colunas, botoes na ordem do V06; abre mesmo sem dados no periodo.
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - decisao do Eder: saem os botoes Resumo por Banco e Encerra Massa MEMO.
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - botao Titulos Excluidos por Decurso de Prazo (U_C68DECON).
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - Ondas 2 e 4 da V03: legendas cinza/azul, Executar Schedule, Mover para Recebido, ultima execucao, selecao na analitica, Gerar/Estornar RA, Nova Remessa e Historico de Tratativas.
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - Eder: botao "Decurso de Prazo" (nome curto) na coluna de botoes; Schedules fixos no rodape do painel Acoes e Totais (V06) e botoes/totais com rolagem; faixa de cima com 40% da altura.
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - V04/V07: filtros Filial e Banco, Atualizar Situacao no topo, botoes na ordem da V04, situacao dos Schedules (XX1), totais com cores, duplo clique no arquivo abre os detalhes.
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - Acoes e Totais sem rolagem (68%/32%, totais alinhados pelo painel com fLinTot); Detalhes do Titulo em campos (V07).
@history 21/12/2026; Wanderley M Silva; Chamado 001078 - Acoes e Totais inteiro em tela baixa: valores ao lado das quantidades, altura e largura pela tela e rolagem so se faltar espaco.
@history 23/12/2026; Wanderley M Silva; Chamado 001078 - selecao das grids com um clique (fUmClique), no lugar do duplo clique.
@param   xDireto, Undefined, mantido por compatibilidade (pelo menu do browse vem o alias); a tela sempre abre com os ultimos 7 dias
/*/
User Function xVisZI0(xDireto)
Local oDlg
Local aCoors    := FwGetDialogSize()
Local cLegJob   := ""
Local cLegTit   := ""
Local oPnlFil
Local oPnlMain
Local oPnlBarM
Local oPnlGrdM
Local oPnlBarT
Local oPnlGrdT
Local oHeader_E
Local oHeader_D
Local oPnlSch	// Chamado 001021 - rodape do painel Acoes e Totais (Schedules)
Local oScrAco	// Chamado 001078 - botoes e totais (rolagem so quando nao cabe)
Local nPctCab := 0	// Chamado 001078 - altura (%) da faixa de cima
Local nPctDir := 0	// Chamado 001078 - largura (%) do Acoes e Totais
Local oFntSch
Local oFntVl	// Chamado 001021 - V04: numeros dos totais em negrito
Local oBottom_E
Local oFwLayer

Private aJobs    := {}	// arquivos (ZI0) do periodo
Private aJobVis  := {}	// Chamado 001021 - arquivos exibidos (filtros do topo)
Private aMarca   := {}	// Chamado 001021 - ZI0_ID dos arquivos marcados (chave do arquivo, nao posicao)
Private aTitAll  := {}	// Chamado 001021 - ocorrencias dos arquivos marcados e visiveis
Private aTitVis  := {}	// Chamado 001021 - ocorrencias exibidas (filtro da analitica)
Private aColJobs := {}
Private aColTits := {}
Private aSays    := {}
Private oFwBrwMaster
Private oFwBrwTits
// Chamado 001021 - filtros do topo (sintetica) e da barra da analitica
Private dFilDe   := Date() - 6
Private dFilAte  := Date()
Private dCarDe   := CtoD("")	// periodo lido da base (troca de periodo le de novo)
Private dCarAte  := CtoD("")
Private cFilCart := "Todas"
Private cFilLeg  := "Todas"
Private cLegOco  := "Todas"
Private cBusca   := Space(60)
Private cOriOco  := "Todas"	// Chamado 001021 - origem do titulo: Todas / DealerNet / Protheus
Private cOpeOco  := "Todas"	// Chamado 001021 - V04 Ajuste 07: Status Operacional (coluna T_OPER)
Private aCartOpc := {"Todas"}
Private oCmbCart
Private aCtlFil  := {}	// controles do filtro do topo (Refresh no Limpar)
Private aCtlOco  := {}	// controles do filtro da analitica
Private oSayMarc
Private oSayOco
Private aMarcaT  := {}	// Chamado 001021 - RECNO (ZI1) das ocorrencias marcadas na analitica
Private cUltF205 := ""	// Chamado 001021 - ultima execucao do retorno (FINA205)
Private cUltDec  := ""	// Chamado 001021 - ultima execucao do decurso (U_F0121307)
// Chamado 001021 - V04: filtros Filial e Banco, situacao dos Schedules (XX1) e cores dos totais
Private cFilFil  := "Todas"
Private cFilBco  := "Todos"
Private aFilOpc  := {"Todas"}
Private aBcoOpc  := {"Todos"}
Private oCmbFil
Private oCmbBco
Private oBmpF205
Private oBmpDec
Private oSayVBx
Private oSayVPen
Private aUltF205 := {}	// Chamado 001021 - retorno da U_C68ULTEX (situacao XX1)
Private aUltDec  := {}

// Chamado 001021 - totalizadores dos arquivos marcados e visiveis (fTotSel)
Private nTotArq      := 0
Private nTotTit      := 0
Private nTotOco      := 0
Private nTotSucesso  := 0
Private nTotErro     := 0
Private nTotPendente := 0
Private nTotDup      := 0
Private nTotValRec   := 0
Private nTotValBx    := 0
Private nTotValRA    := 0
Private nTotValPend  := 0

// MIT044/GAP019 (ID213) - 3.10: reativado o filtro de parametros.
// Chamado 001021 - reconcilia o periodo antes de montar (confirma baixas,
// classifica registros sem situacao); o F200FIM ja faz isso no Schedule.
// Abre com os ultimos 7 dias, todos marcados; sem dados, abre vazia (filtro no topo)
MsAguarde({|| fCarrega(.T.)}, "Filtrando Dados", "Aguarde...")
If Empty(aJobs)
	FWAlertInfo("Nenhum retorno bancário processado nos últimos 7 dias. Informe outro período no filtro do topo da tela.", "FEBA")
EndIf

oDlg := TDialog():New(aCoors[1],aCoors[2],aCoors[3],aCoors[4],"Monitor de Ocorrências Bancárias [FEBA]",,,,,,,,,.T.)

// Chamado 001021 - filtros no topo (V06) em faixa de altura fixa; os quadrantes ocupam o resto
oPnlFil := TPanel():New(0, 0, "", oDlg, , , , , , 0, 20, .F., .F.)
oPnlFil:Align := CONTROL_ALIGN_TOP
oPnlMain := TPanel():New(0, 0, "", oDlg, , , , , , 0, 0, .F., .F.)
oPnlMain:Align := CONTROL_ALIGN_ALLCLIENT
fBarFil(oPnlFil)

oFwLayer := FwLayer():New()
oFwLayer:init(oPnlMain,.F.)

// Chamado 001021 - V06: em cima Status de Processamento e Acoes e Totais
// Chamado 001078 - a faixa de cima precisa de 222 pixels (botoes, totais e Schedules); 70 = titulo da janela e filtros.
// Fica com 42% na tela alta e cresce ate 55% na tela baixa. O Acoes e Totais precisa de 496 pixels de largura: 32% na
// tela larga e ate 45% na estreita
nPctCab := Min(55, Max(42, Int(22200 / Max(aCoors[3] - aCoors[1] - 70, 1)) + 1))
nPctDir := Min(45, Max(32, Int(49600 / Max(aCoors[4] - aCoors[2], 1)) + 1))
oFWLayer:addLine("HEADER", nPctCab, .F.)
oFWLayer:addCollumn("ESQUERDA", 100 - nPctDir, .T., "HEADER")
oFWLayer:addCollumn("DIREITA", nPctDir, .T., "HEADER")

oFWLayer:addWindow("ESQUERDA", "WINH01", "Status de Processamento", 100, .F., .T., {||},"HEADER",)
oFWLayer:addWindow("DIREITA", "WINH02", "Ações e Totais", 100, .F., .T., {||},"HEADER",)
oHeader_E := oFWLayer:getWinPanel("ESQUERDA", "WINH01", "HEADER")
oHeader_D  := oFWLayer:getWinPanel("DIREITA", "WINH02", "HEADER")

// Chamado 001021 - V06: acompanhamento dos Schedules fixo no rodape do painel (sempre visivel)
// Chamado 001078 - botoes, quantidades e valores lado a lado; a barra de rolagem so aparece se a tela for menor que isso
oPnlSch := TPanel():New(0, 0, "", oHeader_D, , , , , , 0, 20, .F., .F.)
oPnlSch:Align := CONTROL_ALIGN_BOTTOM
oScrAco := TScrollBox():New(oHeader_D, 0, 0, 10, 10, .T., .T., .F.)
oScrAco:Align := CONTROL_ALIGN_ALLCLIENT
oFntSch := TFont():New("Arial", , -11)
oFntVl  := TFont():New("Arial", , -11, , .T.)
// Chamado 001021 - V04 secao 3: bolinha da situacao do agendamento (XX1) antes do nome, alinhamento pelo maior nome
oBmpF205 := TBitmap():New(002, 004, 008, 008, "BR_CINZA", , .T., oPnlSch, , , .F., .T., , , , , .T.)
oBmpDec  := TBitmap():New(011, 004, 008, 008, "BR_CINZA", , .T., oPnlSch, , , .F., .T., , , , , .T.)
TSay():New(001, 014, {|| "Schedule FINA205"}   , oPnlSch,, oFntSch,,,, .T.,,, 080, 09)
TSay():New(010, 014, {|| "Schedule U_F0121307"}, oPnlSch,, oFntSch,,,, .T.,,, 080, 09)
aAdd(aSays, TSay():New(001, 090, {|| "| " + cUltF205}, oPnlSch,, oFntSch,,,, .T.,,, 220, 09))
aAdd(aSays, TSay():New(010, 090, {|| "| " + cUltDec} , oPnlSch,, oFntSch,,,, .T.,,, 220, 09))

// Chamado 001021 - V04 secao 3: botoes na ordem da V04 (Atualizar Situacao foi para a linha de filtros)
TButton():New( 001, 002, "Abrir Arquivo Retorno", oScrAco, {|| OpenTxt()}           , 62, 10,,,.F.,.T.,.F.,,.F.,,,.F. )
TButton():New( 012, 002, "Exportar ZI0"         , oScrAco, {|| fExpZI0()}           , 62, 10,,,.F.,.T.,.F.,,.F.,,,.F. )
TButton():New( 023, 002, "Francesinha"          , oScrAco, {|| fFranc()}            , 62, 10,,,.F.,.T.,.F.,,.F.,,,.F. )
// Chamado 001021 - consulta do decurso de prazo (Excluido / Pendente). Eder 03/12/2026: nome curto "Decurso de Prazo"
TButton():New( 034, 002, "Decurso de Prazo"     , oScrAco, ;
	{|| IIf(FindFunction("U_C68DECON"), U_C68DECON(), FWAlertWarning("Rotina U_C68DECON (fonte F0121307.prw) não compilada.", "FEBA"))}, 62, 10,,,.F.,.T.,.F.,,.F.,,,.F. )
// Chamado 001021 - Onda 2 da V03: Mover para Recebido / Reprocessar
TButton():New( 045, 002, "Mover / Reprocessar"  , oScrAco, {|| fMover()}            , 62, 10,,,.F.,.T.,.F.,,.F.,,,.F. )
// Chamado 001021 - V04: Executar Schedule escolhe a rotina (FINA205 ou U_F0121307)
TButton():New( 056, 002, "Executar Schedule"    , oScrAco, {|| fExecSch()}          , 62, 10,,,.F.,.T.,.F.,,.F.,,,.F. )
// Chamado 001021 - Eder 03/12/2026: Resumo por Banco e Encerra Massa MEMO saem da tela (U_xResZI0 e
// U_F0121304 continuam no RPO ate a homologacao; a exclusao passa ao Schedule U_F0121307)

// MIT044/GAP019 (ID213) - 3.10: totalizadores da visao sintetica.
// Chamado 001021 - V03 secao 4: totais dos arquivos marcados e visiveis; S/E/P/D exclusivos (somam as ocorrencias)
// Chamado 001021 - V04 secao 3: rotulo normal, numero em negrito a direita, divisor entre quantidades e valores
// Chamado 001078 - quantidades na primeira coluna e valores na segunda, com o divisor no meio
aAdd(aSays, fLinTot(oScrAco, 001, 069, "Qtd. Arquivos:"         , {|| cValToChar(nTotArq)}     , oFntVl))
aAdd(aSays, fLinTot(oScrAco, 010, 069, "Qtd. Títulos distintos:", {|| cValToChar(nTotTit)}     , oFntVl))
aAdd(aSays, fLinTot(oScrAco, 019, 069, "Qtd. Ocorrências:"      , {|| cValToChar(nTotOco)}     , oFntVl))
aAdd(aSays, fLinTot(oScrAco, 028, 069, "Qtd. Sucesso:"          , {|| cValToChar(nTotSucesso)} , oFntVl))
aAdd(aSays, fLinTot(oScrAco, 037, 069, "Qtd. Erros:"            , {|| cValToChar(nTotErro)}    , oFntVl))
aAdd(aSays, fLinTot(oScrAco, 046, 069, "Qtd. Pendências:"       , {|| cValToChar(nTotPendente)}, oFntVl))
aAdd(aSays, fLinTot(oScrAco, 055, 069, "Qtd. Duplicados:"       , {|| cValToChar(nTotDup)}     , oFntVl))
TPanel():New(001, 143, "", oScrAco, , , , , RGB(160, 160, 160), 001, 062, .F., .F.)	// divisor
aAdd(aSays, fLinTot(oScrAco, 001, 147, "Valor Recebido:" , {|| Transform(nTotValRec , "@E 999,999,999.99")}, oFntVl))
oSayVBx := fLinTot(oScrAco, 010, 147, "Valor Baixado:"   , {|| Transform(nTotValBx  , "@E 999,999,999.99")}, oFntVl)
aAdd(aSays, oSayVBx)
aAdd(aSays, fLinTot(oScrAco, 019, 147, "Valor RA Gerado:", {|| Transform(nTotValRA  , "@E 999,999,999.99")}, oFntVl))
oSayVPen := fLinTot(oScrAco, 028, 147, "Valor Pendente:" , {|| Transform(nTotValPend, "@E 999,999,999.99")}, oFntVl)
aAdd(aSays, oSayVPen)
fCorTot()
fCorSch()

//--------------------------------------------------------------------------------------
// Chamado 001021 - V06: sai a grid Arquivos Importados (FI0 fica no Abrir Arquivo Retorno);
// embaixo, Ocorrencias Bancarias com a largura toda
oFWLayer:addLine("RODAPE", 100 - nPctCab, .F.)
oFWLayer:addCollumn("ALL",100, .T., "RODAPE")

oFWLayer:addWindow("ALL", "WINR01", "Ocorrências Bancárias", 100, .F., .T., {||},"RODAPE",)
oBottom_E := oFWLayer:getWinPanel("ALL", "WINR01", "RODAPE")
//--------------------------------------------------------------------------------------

// Chamado 001021 - barra de cada grid (altura fixa) e a grid no resto do quadrante
oPnlBarM := TPanel():New(0, 0, "", oHeader_E, , , , , , 0, 14, .F., .F.)
oPnlBarM:Align := CONTROL_ALIGN_TOP
oPnlGrdM := TPanel():New(0, 0, "", oHeader_E, , , , , , 0, 0, .F., .F.)
oPnlGrdM:Align := CONTROL_ALIGN_ALLCLIENT
oPnlBarT := TPanel():New(0, 0, "", oBottom_E, , , , , , 0, 28, .F., .F.)	// Chamado 001021 - duas linhas: acoes e filtro
oPnlBarT:Align := CONTROL_ALIGN_TOP
oPnlGrdT := TPanel():New(0, 0, "", oBottom_E, , , , , , 0, 0, .F., .F.)
oPnlGrdT:Align := CONTROL_ALIGN_ALLCLIENT
fBarMas(oPnlBarM)
fBarTit(oPnlBarT)

oFwBrwMaster := FWBrowse():New(oPnlGrdM)
oFwBrwMaster:DisableFilter()
oFwBrwMaster:DisableConfig()
oFwBrwMaster:DisableReport()
oFwBrwMaster:DisableSeek()
oFwBrwMaster:DisableSaveConfig()

oFwBrwMaster:SetDataArrayoBrowse()  //Define utilização de array

oFwBrwMaster:SetArray(aJobVis)

// Chamado 001021 - V06: Selecao (checkbox) na primeira coluna; duplo clique no cabecalho marca os visiveis
oFwBrwMaster:AddMarkColumns({|| IIf(fMarcado(), "LBOK", "LBNO")}, {|| Nil}, {|| fMarcaTod()})	// Chamado 001078 - marca com um clique (fUmClique)

// Chamado 001021 - legenda da visao sintetica: situacao do arquivo (ZI0_STATUS / fTotJob)
cLegJob := "oFwBrwMaster:nAt > 0 .And. oFwBrwMaster:nAt <= Len(aJobVis) .And. aJobVis[oFwBrwMaster:nAt][" + cValToChar(M_STATUS) + "]"
// Chamado 001021 - AJ03 dos ajustes V01: rejeicao/nao localizado e ressalva; erro so falha do arquivo
// Chamado 001021 - Onda 2 da V03: arquivo no RECEBIDO ainda nao processado (linha virtual) e em processamento
oFwBrwMaster:AddLegend(cLegJob + " == '0'", "BR_CINZA"   , "Pendente de processamento")
oFwBrwMaster:AddLegend(cLegJob + " == '1'", "BR_AZUL"    , "Em processamento")
oFwBrwMaster:AddLegend(cLegJob + " == 'S'", "BR_VERDE"   , "Processado com sucesso")
oFwBrwMaster:AddLegend(cLegJob + " == 'R'", "BR_AMARELO" , "Processado com ressalvas")
oFwBrwMaster:AddLegend(cLegJob + " == 'E'", "BR_VERMELHO", "Erro de processamento")
oFwBrwMaster:AddLegend(cLegJob + " == 'D'", "BR_VIOLETA" , "Arquivo duplicado")
// Chamado 001021 - colunas depois da selecao e das legendas
aColJobs := fMontaHead("MASTER")
// Chamado 001021 - V04: selecao e legenda estreitas (o simbolo de check do prototipo nao existe no CP1252)
If ValType(oFwBrwMaster:aColumns) == "A" .And. Len(oFwBrwMaster:aColumns) > 1
	oFwBrwMaster:aColumns[1]:SetTitle("Sel.")
	oFwBrwMaster:aColumns[2]:SetTitle("Leg.")
EndIf
// Chamado 001021 - V04 secao 1: duplo clique no arquivo abre os detalhes (a marcacao fica na coluna Sel.)
oFwBrwMaster:SetDoubleClick({|| fDetArq()})

oFwBrwTits := FWBrowse():New(oPnlGrdT)
oFwBrwTits:DisableFilter()
oFwBrwTits:DisableConfig()
oFwBrwTits:DisableReport()
oFwBrwTits:DisableSeek()
oFwBrwTits:DisableSaveConfig()

oFwBrwTits:SetDataArrayoBrowse()  //Define utilização de array

oFwBrwTits:SetArray(aTitVis)

// Chamado 001021 - Onda 4 da V03: selecao das ocorrencias (Gerar RA, Nova Remessa); duplo clique no cabecalho marca as
// exibidas. O FWBrowse nao junta checkbox e legenda na mesma coluna: a selecao fica antes da legenda
oFwBrwTits:AddMarkColumns({|| IIf(fMarcadoT(), "LBOK", "LBNO")}, {|| Nil}, {|| fMarcaTodT()})	// Chamado 001078 - marca com um clique (fUmClique)

// MIT044/GAP019 (ID213) - 3.10: legendas operacionais da visao analitica.
// Chamado 001021 - V03 secao 12: quatro classes S/P/E/D, calculadas dos codigos
// atuais (ZI1_XCODST / ZI1_XTRAT) pela fClasse. A expressao e avaliada por macro
// dentro do FWBrowse: usa somente as variaveis Private da tela.
cLegTit := "oFwBrwTits:nAt > 0 .And. oFwBrwTits:nAt <= Len(aTitVis) .And. aTitVis[oFwBrwTits:nAt][" + cValToChar(T_CLASSE) + "]"
oFwBrwTits:AddLegend(cLegTit + " == 'S'", "BR_VERDE"   , "Sucesso: tratamento esperado concluído")
oFwBrwTits:AddLegend(cLegTit + " == 'P'", "BR_AMARELO" , "Pendente: regularização ou análise necessária")
oFwBrwTits:AddLegend(cLegTit + " == 'E'", "BR_VERMELHO", "Erro: rejeição bancária ou falha impeditiva")
oFwBrwTits:AddLegend(cLegTit + " == 'D'", "BR_VIOLETA" , "Duplicado: evento repetido, sem novo efeito")
// Chamado 001021 - colunas depois das legendas: legenda sempre na primeira coluna
aColTits := fMontaHead("TITULOS")
If ValType(oFwBrwTits:aColumns) == "A" .And. Len(oFwBrwTits:aColumns) > 1
	oFwBrwTits:aColumns[1]:SetTitle("Sel.")
	oFwBrwTits:aColumns[2]:SetTitle("Leg.")
EndIf
// Chamado 001021 - V04 secao 8: duplo clique na ocorrencia abre os Detalhes do Titulo
oFwBrwTits:SetDoubleClick({|| fDetTit()})

oFwBrwMaster:Activate()
oFwBrwTits:Activate()
fUmClique(oFwBrwMaster, {|| fMarca()})	// Chamado 001078
fUmClique(oFwBrwTits, {|| fMarcaT()})
oDlg:Activate(,,,.T.)

Return

/*/{Protheus.doc} fJobAtu
Chamado 001021 - arquivo em foco na visao sintetica (clique de foco nao e
marcacao).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Array, linha do arquivo (vazio se nao houver)
/*/
Static Function fJobAtu()
	Local nAt := IIf(Type("oFwBrwMaster") == "O", oFwBrwMaster:nAt, 0)

	If nAt < 1 .Or. nAt > Len(aJobVis)
		Return {}
	EndIf

Return aJobVis[nAt]

/*/{Protheus.doc} fTitAtu
Chamado 001021 - ocorrencia em foco na visao analitica.
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@return  Array, linha da ocorrencia (vazio se nao houver)
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - a grid mostra as ocorrencias dos arquivos marcados (aTitVis), sem depender do arquivo em foco.
/*/
Static Function fTitAtu()
	Local nAt := IIf(Type("oFwBrwTits") == "O", oFwBrwTits:nAt, 0)

	If nAt < 1 .Or. nAt > Len(aTitVis)
		Return {}
	EndIf

Return aTitVis[nAt]

/*/{Protheus.doc} fCarrega
Chamado 001021 - le o periodo do filtro (reconcilia e monta os arquivos),
refaz as marcacoes e as listas exibidas. Nao mexe nos objetos da tela (roda
no MsAguarde, inclusive antes de a tela existir).
- lMarcaTod .T. (abertura e troca de periodo): marca todos os arquivos, como
  o prototipo V06.
- lMarcaTod .F. (Atualizar Situacao): mantem as marcacoes pela chave
  (ZI0_ID); arquivo que entrou no periodo agora ja vem marcado.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   lMarcaTod, Logical, .T. marca todos os arquivos
@return  Nil
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - opcoes do filtro Filial com 4 digitos (mesmo padrao da coluna Filial).
/*/
Static Function fCarrega(lMarcaTod)
	Local aIdAnt := {}
	Local aNova  := {}
	Local nX     := 0

	AEval(aJobs, {|x| AAdd(aIdAnt, x[1])})

	fReconcilia(dFilDe, dFilAte)
	aJobs   := MontaDados(dFilDe, dFilAte)
	// Chamado 001021 - Onda 2 da V03: arquivos no RECEBIDO ainda nao processados (linhas virtuais, cinza ou azul)
	AEval(fPendRec(), {|x| AAdd(aJobs, x)})
	fUltExec()
	dCarDe  := dFilDe
	dCarAte := dFilAte

	For nX := 1 To Len(aJobs)
		If lMarcaTod .Or. AScan(aIdAnt, {|x| x == aJobs[nX][1]}) == 0 .Or. AScan(aMarca, {|x| x == aJobs[nX][1]}) > 0
			AAdd(aNova, aJobs[nX][1])
		EndIf
	Next nX
	aMarca := aNova

	// Carteiras do periodo para o filtro do topo
	aCartOpc := {"Todas"}
	For nX := 1 To Len(aJobs)
		If !Empty(aJobs[nX][M_CART]) .And. AScan(aCartOpc, {|x| x == aJobs[nX][M_CART]}) == 0
			AAdd(aCartOpc, aJobs[nX][M_CART])
		EndIf
	Next nX
	ASort(aCartOpc, 2)
	If AScan(aCartOpc, {|x| x == cFilCart}) == 0
		cFilCart := "Todas"
	EndIf

	// Chamado 001021 - V04 secao 1: filiais e bancos do periodo para os filtros do topo
	aFilOpc := {"Todas"}
	aBcoOpc := {"Todos"}
	For nX := 1 To Len(aJobs)
		// Chamado 001021 - filial em 4 digitos, como na coluna Filial da visao sintetica
		If !Empty(aJobs[nX][M_FIL4]) .And. AScan(aFilOpc, {|x| x == AllTrim(aJobs[nX][M_FIL4])}) == 0
			AAdd(aFilOpc, AllTrim(aJobs[nX][M_FIL4]))
		EndIf
		If !Empty(aJobs[nX][M_BANCO]) .And. AScan(aBcoOpc, {|x| x == AllTrim(aJobs[nX][M_BANCO])}) == 0
			AAdd(aBcoOpc, AllTrim(aJobs[nX][M_BANCO]))
		EndIf
	Next nX
	ASort(aFilOpc, 2)
	ASort(aBcoOpc, 2)
	If AScan(aFilOpc, {|x| x == cFilFil}) == 0
		cFilFil := "Todas"
	EndIf
	If AScan(aBcoOpc, {|x| x == cFilBco}) == 0
		cFilBco := "Todos"
	EndIf

	fAplJob()

Return Nil

/*/{Protheus.doc} fAplJob
Chamado 001021 - arquivos exibidos na visao sintetica (filtros do topo:
filial, banco, carteira e legenda) e refaz a visao analitica e os totais.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Nil
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - V04 secao 1: filtros Filial e Banco.
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - filtro Filial pelos 4 digitos (M_FIL4).
@history 18/12/2026; Wanderley M Silva; Chamado 001078 - sai o filtro pelo nome do arquivo.
/*/
Static Function fAplJob()
	Local cSit := fSitLeg(cFilLeg)
	Local nX   := 0

	aJobVis := {}
	For nX := 1 To Len(aJobs)
		If (cFilCart == "Todas" .Or. aJobs[nX][M_CART] == cFilCart) .And. ;
		   (cFilFil == "Todas" .Or. AllTrim(aJobs[nX][M_FIL4]) == cFilFil) .And. ;
		   (cFilBco == "Todos" .Or. AllTrim(aJobs[nX][M_BANCO]) == cFilBco) .And. ;
		   (Empty(cSit) .Or. aJobs[nX][M_STATUS] == cSit)
			AAdd(aJobVis, aJobs[nX])
		EndIf
	Next nX

	fMontaTit()

Return Nil

/*/{Protheus.doc} fMontaTit
Chamado 001021 - ocorrencias dos arquivos marcados e visiveis (V03 secao 4:
marcacao oculta por filtro nao entra), filtro da analitica e totais.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Nil
/*/
Static Function fMontaTit()
	Local nJ := 0
	Local nA := 0

	aTitAll := {}
	For nJ := 1 To Len(aJobVis)
		If fMarcado(aJobVis[nJ][1])
			For nA := 1 To Len(aJobVis[nJ][M_ARQS])
				AEval(aJobVis[nJ][M_ARQS][nA][A_TITS], {|x| AAdd(aTitAll, x)})
			Next nA
		EndIf
	Next nJ

	fAplOco()
	fTotSel()

Return Nil

/*/{Protheus.doc} fAplOco
Chamado 001021 - filtro da visao analitica: legenda (S/P/E/D), origem do
titulo (DealerNet / Protheus / Nao identificada) e texto contido em qualquer
coluna exibida (titulo, cliente, CPF/CNPJ, mensagem, ocorrencia, ID CNAB, ID
Integracao, nosso numero e demais). Nao altera os totais (V03 secao 4).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Nil
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - V04: origem "Nao identificada" (titulo nao localizado na SE1).
@history 08/12/2026; Wanderley M Silva; Chamado 001021 - V04 Ajuste 05: Buscar tambem na chave oculta da linha (fChvBus).
@history 08/12/2026; Wanderley M Silva; Chamado 001021 - V04 Ajuste 07: filtro Status Operacional (mesmo texto da coluna).
/*/
Static Function fAplOco()
	Local cCls := IIf(cLegOco == "Todas", "", Left(cLegOco, 1))
	Local cOri := Left(cOriOco, 1)	// T = todas; D = DealerNet (ID Integracao preenchido); P = Protheus; N = nao identificada
	Local cTxt := Upper(AllTrim(cBusca))
	Local lOk  := .T.
	Local nC   := 0
	Local nX   := 0

	aTitVis := {}
	For nX := 1 To Len(aTitAll)
		lOk := Empty(cCls) .Or. aTitAll[nX][T_CLASSE] == cCls
		// Chamado 001021 - V04 Ajuste 07: Status Operacional pelo texto da coluna (ZI1_XTRAT e situacao da ocorrencia)
		lOk := lOk .And. (cOpeOco == "Todas" .Or. aTitAll[nX][T_OPER] == cOpeOco)
		// Chamado 001021 - origem pelo ID Integracao (preenchido = DealerNet); V04: sem titulo na SE1 = nao identificada
		If lOk .And. !(cOri == "T")
			Do Case
				Case !Empty(aTitAll[nX][T_INTEG])
					lOk := cOri == "D"
				Case Empty(aTitAll[nX][T_CHVTIT])
					lOk := cOri == "N"
				Otherwise
					lOk := cOri == "P"
			EndCase
		EndIf
		If lOk .And. !Empty(cTxt)
			// Chamado 001021 - V04 Ajuste 05: chave oculta (E1_NUM, ZI1_NUM, atribuicao, referencia, IDs, nosso numero, cliente)
			lOk := cTxt $ aTitAll[nX][T_BUSCA]
			For nC := 1 To IIf(lOk, 0, Len(aColTits))
				If cTxt $ Upper(fTxtCel(aTitAll[nX][aColTits[nC][7]], aColTits[nC][6]))
					lOk := .T.
					Exit
				EndIf
			Next nC
		EndIf
		If lOk
			AAdd(aTitVis, aTitAll[nX])
		EndIf
	Next nX

	// Chamado 001021 - V03 secao 4: marcacao de ocorrencia fora do filtro e descartada
	fLimpMarT(.T.)

Return Nil

/*/{Protheus.doc} fTotSel
Chamado 001021 - totais do painel Acoes e Totais (V03 secao 4) a partir das
ocorrencias dos arquivos marcados e visiveis: S/E/P/D exclusivos (a soma e a
quantidade de ocorrencias); titulos distintos pela chave da SE1 (titulo nao
identificado nao conta); duplicado fora dos valores.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Nil
/*/
Static Function fTotSel()
	Local aChv := {}
	Local aTit := {}
	Local nJ   := 0
	Local nX   := 0

	nTotArq      := 0
	nTotTit      := 0
	nTotOco      := 0
	nTotSucesso  := 0
	nTotErro     := 0
	nTotPendente := 0
	nTotDup      := 0
	nTotValRec   := 0
	nTotValBx    := 0
	nTotValRA    := 0
	nTotValPend  := 0

	For nJ := 1 To Len(aJobVis)
		If fMarcado(aJobVis[nJ][1])
			nTotArq++
		EndIf
	Next nJ

	For nX := 1 To Len(aTitAll)
		aTit := aTitAll[nX]
		nTotOco++
		If aTit[T_CLASSE] == "D"
			nTotDup++
			Loop
		EndIf
		Do Case
			Case aTit[T_CLASSE] == "E"
				nTotErro++
			Case aTit[T_CLASSE] == "P"
				nTotPendente++
			Otherwise
				nTotSucesso++
		EndCase
		If !Empty(aTit[T_CHVTIT])
			AAdd(aChv, aTit[T_CHVTIT])
		EndIf
		nTotValRec  += fVlRec(aTit)
		nTotValBx   += aTit[T_VLBX]
		nTotValRA   += aTit[T_VLRA]
		nTotValPend += aTit[T_VLPEN]
	Next nX
	nTotTit := fQtdDis(aChv)

Return Nil

/*/{Protheus.doc} fQtdDis
Chamado 001021 - quantidade de chaves distintas (ordena e conta as trocas).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   aChv, Array, chaves (alterado: fica ordenado)
@return  Numeric, quantidade de chaves distintas
/*/
Static Function fQtdDis(aChv)
	Local nQtd := 0
	Local nX   := 0

	ASort(aChv)
	For nX := 1 To Len(aChv)
		If nX == 1 .Or. !(aChv[nX] == aChv[nX - 1])
			nQtd++
		EndIf
	Next nX

Return nQtd

/*/{Protheus.doc} fRefTela
Chamado 001021 - atualiza as grids, os totais e os contadores das barras.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   lJobs, Logical, .T. a lista de arquivos mudou (recarga ou filtro do topo); .F. so a marcacao mudou
@return  Nil
/*/
Static Function fRefTela(lJobs, lLinha)
	Local nX := 0

	Default lLinha := .F.

	If lJobs
		oFwBrwMaster:SetArray(aJobVis)
		oFwBrwMaster:Refresh(.T.)
	ElseIf lLinha
		oFwBrwMaster:LineRefresh()	// Chamado 001078 - o Refresh leva a linha para o topo da grid
	Else
		oFwBrwMaster:Refresh()
	EndIf
	oFwBrwTits:SetArray(aTitVis)
	oFwBrwTits:Refresh(.T.)

	fCorTot()	// Chamado 001021 - V04: cor dos valores Baixado / Pendente e situacao dos Schedules
	fCorSch()
	For nX := 1 To Len(aSays)
		aSays[nX]:Refresh()
	Next nX
	oSayMarc:Refresh()
	oSayOco:Refresh()

Return Nil

/*/{Protheus.doc} fLinTot
Chamado 001021 - linha de um total do painel Acoes e Totais: rotulo a
esquerda e valor em negrito alinhado a direita da coluna.
@type    Static Function
@author  Wanderley M Silva
@since   04/12/2026
@param   oPai, Object   , painel dos totais
@param   nLin, Numeric  , linha
@param   nCol, Numeric  , coluna do rotulo
@param   cRot, Character, rotulo
@param   bVal, Block    , valor exibido
@param   oFnt, Object   , fonte do valor
@return  Object, TSay do valor
@history 21/12/2026; Wanderley M Silva; Chamado 001078 - linha e coluna fixas (quantidades e valores lado a lado).
/*/
Static Function fLinTot(oPai, nLin, nCol, cRot, bVal, oFnt)
	Local lQtd := Left(cRot, 4) == "Qtd."
	Local nRot := IIf(lQtd, 054, 044)
	Local nVal := IIf(lQtd, 016, 040)

	TSay():New(nLin, nCol, {|| cRot}, oPai,,,,,,.T.,,, nRot, 08)

Return TSay():New(nLin, nCol + nRot, bVal, oPai,, oFnt,, .T.,, .T.,,, nVal, 08)

/*/{Protheus.doc} fBarFil
Chamado 001021 - filtros do topo da tela (V06): periodo, filial, banco,
carteira e legenda. O periodo usa a data de processamento (ZI0_DATA): a data de
recebimento pela VAN ainda nao tem fonte confiavel (AJ05).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   oPnl, Object, painel da faixa de filtros
@return  Nil
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - V04 secao 1: filtros Filial e Banco; Atualizar Situacao no fim da linha (alinhado a direita).
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - Filtrar, Limpar e Atualizar juntos no painel da direita (Atualizar sobrepunha o Limpar); campos mais estreitos.
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - barra compacta (Eder 04/12 16:35): campos no tamanho do conteudo, Filtrar/Limpar logo apos o Arquivo, so o Atualizar a direita.
@history 18/12/2026; Wanderley M Silva; Chamado 001078 - sai o campo Arquivo (pedido do Eder); Filtrar e Limpar logo apos a Legenda.
/*/
Static Function fBarFil(oPnl)
	Local aLeg := {"Todas", fDescSit("0"), fDescSit("1"), fDescSit("S"), fDescSit("R"), fDescSit("E"), fDescSit("D")}
	Local oPnlAtu

	// Chamado 001021 - V04: Atualizar (antes Atualizar Situacao) isolado no fim da linha, sempre a direita
	oPnlAtu := TPanel():New(0, 0, "", oPnl, , , , , , 051, 0, .F., .F.)
	oPnlAtu:Align := CONTROL_ALIGN_RIGHT
	TButton():New( 004, 002, "Atualizar", oPnlAtu, {|| fAtualiza()}, 45, 11,,,.F.,.T.,.F.,,.F.,,,.F. )

	// Chamado 001021 - barra compacta (larguras da sugestao do Eder 04/12, em pixel de tela = 2x). Chamado 001078 - sem o campo Arquivo: Filtrar e Limpar logo apos a Legenda
	TSay():New(006, 004, {|| "Processado de"}, oPnl,,,,,,.T.,,,042,08)
	AAdd(aCtlFil, TGet():New( 004, 046, {|u| If( PCount() > 0, dFilDe := u, dFilDe ) }, oPnl, 050, 010, "@D",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F.,, "dFilDe" ))
	TSay():New(006, 100, {|| "até"}, oPnl,,,,,,.T.,,,012,08)
	AAdd(aCtlFil, TGet():New( 004, 112, {|u| If( PCount() > 0, dFilAte := u, dFilAte ) }, oPnl, 050, 010, "@D",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F.,, "dFilAte" ))
	// Chamado 001021 - V04 secao 1: Filial (4 digitos) e Banco com as opcoes do periodo carregado
	TSay():New(006, 168, {|| "Filial"}, oPnl,,,,,,.T.,,,018,08)
	oCmbFil := TComboBox():New(004, 186, {|u| IIf(PCount() > 0, cFilFil := u, cFilFil)}, aFilOpc, 033, 012, oPnl,,,,,, .T.)
	AAdd(aCtlFil, oCmbFil)
	TSay():New(006, 225, {|| "Banco"}, oPnl,,,,,,.T.,,,022,08)
	oCmbBco := TComboBox():New(004, 247, {|u| IIf(PCount() > 0, cFilBco := u, cFilBco)}, aBcoOpc, 033, 012, oPnl,,,,,, .T.)
	AAdd(aCtlFil, oCmbBco)
	TSay():New(006, 286, {|| "Carteira"}, oPnl,,,,,,.T.,,,028,08)
	oCmbCart := TComboBox():New(004, 314, {|u| IIf(PCount() > 0, cFilCart := u, cFilCart)}, aCartOpc, 050, 012, oPnl,,,,,, .T.)
	AAdd(aCtlFil, oCmbCart)
	TSay():New(006, 370, {|| "Legenda"}, oPnl,,,,,,.T.,,,028,08)
	AAdd(aCtlFil, TComboBox():New(004, 398, {|u| IIf(PCount() > 0, cFilLeg := u, cFilLeg)}, aLeg, 068, 012, oPnl,,,,,, .T.))
	TButton():New( 004, 472, "Filtrar", oPnl, {|| fFiltrar()}, 40, 11,,,.F.,.T.,.F.,,.F.,,,.F. )
	TButton():New( 004, 516, "Limpar" , oPnl, {|| fLimpar()} , 40, 11,,,.F.,.T.,.F.,,.F.,,,.F. )

Return Nil

/*/{Protheus.doc} fBarMas
Chamado 001021 - barra da visao sintetica: Limpar selecao e contagem.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   oPnl, Object, painel da barra
@return  Nil
/*/
Static Function fBarMas(oPnl)

	TButton():New( 002, 002, "Limpar seleção", oPnl, {|| fLimpMarc()}, 60, 10,,,.F.,.T.,.F.,,.F.,,,.F. )
	oSayMarc := TSay():New(003, 068, {|| cValToChar(nTotArq) + " de " + cValToChar(Len(aJobVis)) + " arquivo(s) marcado(s) | Duplo clique no cabeçalho Sel.: marcar todos; no arquivo: detalhes"}, oPnl,,,,,,.T.,,,400,08)

Return Nil

/*/{Protheus.doc} fBarTit
Chamado 001021 - barra da visao analitica (V06): acoes sobre a ocorrencia em
foco, exportacao e filtro (legenda, origem DealerNet/Protheus e busca).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   oPnl, Object, painel da barra
@return  Nil
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - Onda 4 da V03: Gerar RA, Estornar RA, Nova Remessa, Historico de Tratativas e Limpar selecao; filtro na segunda linha.
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - V04 secao 8: Gestao de Creditos, Nova Remessa, Detalhes do Titulo, Exportar ZI1 e Limpar selecao; Historico Z20 e de Tratativas dentro dos Detalhes; origem Nao identificada.
@history 08/12/2026; Wanderley M Silva; Chamado 001021 - V04 Ajuste 07: filtro Status Op. antes da Origem; Origem, Buscar, Filtrar e Limpar deslocados.
@history 10/12/2026; Wanderley M Silva; Chamado 001021 - Ajuste 09: Gestao de Creditos com Baixar Boletos Avulsos, Estornar Baixa Avulsa e Baixas Avulsas Realizadas (F0121310); Status Op. de boleto avulso.
@history 18/12/2026; Wanderley M Silva; Chamado 001078 - Ajuste 09 (boletos avulsos) reincorporado ao fonte do pacote oficial.
/*/
Static Function fBarTit(oPnl)
	Local aLeg := {"Todas", "S - Sucesso", "P - Pendente", "E - Erro", "D - Duplicado"}
	Local aOri := {"Todas", "DealerNet", "Protheus", "Não identificada"}	// Chamado 001021 - V04
	// Chamado 001021 - V04 Ajuste 07: textos possiveis da coluna Status Operacional (fDescOper)
	Local aOpe := {"Todas", "Pendente de análise", "Pendente de identificação", "Pendente de compensação", "Pendente de regularização", ;
	               "Pendente de geração de RA", "Pendente de nova remessa", "Aguardando confirmação bancária", "Regularizado", ;
	               "Desconsiderado", "Sem necessidade de tratativa", ;
	               "Pendente de conciliação bancária", "Pendente de baixa avulsa", "Regularizado por baixa avulsa"}	// Chamado 001021 - Ajuste 09

	// Chamado 001021 - V04 secao 8: Gerar RA / Estornar RA / Creditos Gerados no menu Gestao de Creditos
	TButton():New( 002, 002, "Gestão de Créditos"         , oPnl, {|| fGesCred()}    , 70, 10,,,.F.,.T.,.F.,,.F.,,,.F. )
	TButton():New( 002, 075, "Nova Remessa"               , oPnl, {|| fAcaoFin("NR")}, 55, 10,,,.F.,.T.,.F.,,.F.,,,.F. )
	TButton():New( 002, 133, "Detalhes do Título"         , oPnl, {|| fDetTit()}     , 65, 10,,,.F.,.T.,.F.,,.F.,,,.F. )
	TButton():New( 002, 201, "Exportar ZI1"               , oPnl, {|| fExpZI1()}     , 55, 10,,,.F.,.T.,.F.,,.F.,,,.F. )
	TButton():New( 002, 259, "Limpar seleção"             , oPnl, {|| fLimpMarT(.F.), oFwBrwTits:Refresh(), oSayOco:Refresh()}, 60, 10,,,.F.,.T.,.F.,,.F.,,,.F. )
	TSay():New(017, 002, {|| "Legenda"}, oPnl,,,,,,.T.,,,030,08)
	AAdd(aCtlOco, TComboBox():New(015, 032, {|u| IIf(PCount() > 0, cLegOco := u, cLegOco)}, aLeg, 070, 012, oPnl,,,,,, .T.))
	// Chamado 001021 - V04 Ajuste 07: Status Operacional antes da Origem
	TSay():New(017, 108, {|| "Status Op."}, oPnl,,,,,,.T.,,,032,08)
	AAdd(aCtlOco, TComboBox():New(015, 140, {|u| IIf(PCount() > 0, cOpeOco := u, cOpeOco)}, aOpe, 110, 012, oPnl,,,,,, .T.))
	// Chamado 001021 - origem do titulo pelo ID Integracao (preenchido = DealerNet)
	TSay():New(017, 256, {|| "Origem"}, oPnl,,,,,,.T.,,,028,08)
	AAdd(aCtlOco, TComboBox():New(015, 284, {|u| IIf(PCount() > 0, cOriOco := u, cOriOco)}, aOri, 065, 012, oPnl,,,,,, .T.))
	TSay():New(017, 355, {|| "Buscar"}, oPnl,,,,,,.T.,,,025,08)
	AAdd(aCtlOco, TGet():New( 015, 381, {|u| If( PCount() > 0, cBusca := u, cBusca ) }, oPnl, 100, 010, "",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F.,, "cBusca" ))
	TButton():New( 015, 485, "Filtrar", oPnl, {|| fFilOco()}, 40, 10,,,.F.,.T.,.F.,,.F.,,,.F. )
	TButton():New( 015, 528, "Limpar" , oPnl, {|| fLimOco()}, 40, 10,,,.F.,.T.,.F.,,.F.,,,.F. )
	oSayOco := TSay():New(017, 573, {|| cValToChar(Len(aTitVis)) + " de " + cValToChar(Len(aTitAll)) + " ocorrência(s) | " + cValToChar(Len(aMarcaT)) + " marcada(s)"}, oPnl,,,,,,.T.,,,220,08)

Return Nil

/*/{Protheus.doc} fFiltrar
Chamado 001021 - botao Filtrar do topo: periodo novo le de novo a base (todos
marcados); filial, banco, carteira e legenda filtram o que ja foi lido.
@type    Static Function
@author  Wanderley M Silva
@since   01/12/2026
@return  Nil
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - filtros do topo (V06) no lugar da pergunta.
/*/
Static Function fFiltrar()

	If Empty(dFilDe) .Or. Empty(dFilAte) .Or. dFilDe > dFilAte
		FWAlertWarning("Informe o período: data inicial e final preenchidas, com a inicial menor ou igual à final.", "FEBA")
		Return Nil
	EndIf

	If dFilDe <> dCarDe .Or. dFilAte <> dCarAte
		MsAguarde({|| fCarrega(.T.)}, "Filtrando Dados", "Aguarde...")
		oCmbCart:SetItems(aCartOpc)
		oCmbFil:SetItems(aFilOpc)	// Chamado 001021 - V04
		oCmbBco:SetItems(aBcoOpc)
	Else
		fAplJob()
	EndIf
	AEval(aCtlFil, {|x| x:Refresh()})
	fRefTela(.T.)

Return Nil

/*/{Protheus.doc} fLimpar
Chamado 001021 - botao Limpar do topo: ultimos 7 dias e sem filtro de
filial, banco, carteira, legenda e da analitica.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Nil
@history 08/12/2026; Wanderley M Silva; Chamado 001021 - V04 Ajuste 07: limpa o filtro Status Operacional.
/*/
Static Function fLimpar()

	dFilDe   := Date() - 6
	dFilAte  := Date()
	cFilCart := "Todas"
	cFilFil  := "Todas"	// Chamado 001021 - V04
	cFilBco  := "Todos"
	cFilLeg  := "Todas"
	cLegOco  := "Todas"
	cBusca   := Space(60)
	cOriOco  := "Todas"
	cOpeOco  := "Todas"	// Chamado 001021 - V04 Ajuste 07
	AEval(aCtlOco, {|x| x:Refresh()})
	fFiltrar()

Return Nil

/*/{Protheus.doc} fFilOco
Chamado 001021 - botao Filtrar da visao analitica (nao altera os totais).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Nil
/*/
Static Function fFilOco()

	fAplOco()
	oFwBrwTits:SetArray(aTitVis)
	oFwBrwTits:Refresh(.T.)
	oSayOco:Refresh()

Return Nil

/*/{Protheus.doc} fLimOco
Chamado 001021 - botao Limpar da visao analitica: tira legenda e busca.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Nil
@history 08/12/2026; Wanderley M Silva; Chamado 001021 - V04 Ajuste 07: limpa o filtro Status Operacional.
/*/
Static Function fLimOco()

	cLegOco := "Todas"
	cBusca  := Space(60)
	cOriOco := "Todas"
	cOpeOco := "Todas"	// Chamado 001021 - V04 Ajuste 07
	AEval(aCtlOco, {|x| x:Refresh()})
	fFilOco()

Return Nil

/*/{Protheus.doc} fMarcado
Chamado 001021 - arquivo marcado (pela chave ZI0_ID).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cId, Character, ZI0_ID (sem ele, o da linha da grid sintetica sendo desenhada/em foco)
@return  Logical, .T. marcado
/*/
Static Function fMarcado(cId)
	Local nAt := 0

	If cId == Nil
		nAt := IIf(Type("oFwBrwMaster") == "O", oFwBrwMaster:nAt, 0)
		If nAt < 1 .Or. nAt > Len(aJobVis)
			Return .F.
		EndIf
		cId := aJobVis[nAt][1]
	EndIf

Return AScan(aMarca, {|x| x == cId}) > 0

/*/{Protheus.doc} fMarca
Chamado 001021 - marca/desmarca o arquivo em foco (clique na Selecao).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Nil
/*/
Static Function fMarca()
	Local aJob := fJobAtu()
	Local nPos := 0

	If Empty(aJob)
		Return Nil
	EndIf

	nPos := AScan(aMarca, {|x| x == aJob[1]})
	If nPos > 0
		ADel(aMarca, nPos)
		ASize(aMarca, Len(aMarca) - 1)
	Else
		AAdd(aMarca, aJob[1])
	EndIf

	fMontaTit()
	fRefTela(.F., .T.)	// Chamado 001078 - so a linha marcada

Return Nil

/*/{Protheus.doc} fMarcaTod
Chamado 001021 - cabecalho Selecao: marca todos os arquivos exibidos; se ja
estavam todos marcados, desmarca os exibidos.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Nil
/*/
Static Function fMarcaTod()
	Local lTodos := .T.
	Local nPos   := 0
	Local nX     := 0

	AEval(aJobVis, {|x| lTodos := lTodos .And. fMarcado(x[1])})

	For nX := 1 To Len(aJobVis)
		nPos := AScan(aMarca, {|x| x == aJobVis[nX][1]})
		If lTodos .And. nPos > 0
			ADel(aMarca, nPos)
			ASize(aMarca, Len(aMarca) - 1)
		ElseIf !lTodos .And. nPos == 0
			AAdd(aMarca, aJobVis[nX][1])
		EndIf
	Next nX

	fMontaTit()
	fRefTela(.F.)

Return Nil

/*/{Protheus.doc} fLimpMarc
Chamado 001021 - Limpar selecao: desmarca todos os arquivos (inclusive os
ocultos pelo filtro).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Nil
/*/
Static Function fLimpMarc()

	aMarca := {}
	fMontaTit()
	fRefTela(.F.)

Return Nil

/*/{Protheus.doc} fBlkCel
Chamado 001021 - bloco de dado da coluna (um por coluna, com a posicao fixa).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cGrid, Character, M = sintetica; T = analitica
@param   nPos , Numeric  , posicao na linha da grid
@return  Block, bloco do SetData
/*/
Static Function fBlkCel(cGrid, nPos)
Return {|| fCel(cGrid, nPos)}

/*/{Protheus.doc} fCel
Chamado 001021 - valor da celula, protegido para grid vazia (nenhum arquivo
marcado ou filtro sem resultado).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cGrid, Character, M = sintetica; T = analitica
@param   nPos , Numeric  , posicao na linha da grid
@return  Undefined, valor da celula ("" fora da lista)
/*/
Static Function fCel(cGrid, nPos)
	Local aLst := IIf(cGrid == "M", aJobVis, aTitVis)
	Local nAt  := IIf(cGrid == "M", oFwBrwMaster:nAt, oFwBrwTits:nAt)

	If nAt < 1 .Or. nAt > Len(aLst)
		Return ""
	EndIf

Return aLst[nAt][nPos]

/*/{Protheus.doc} fSitLeg
Chamado 001021 - codigo da situacao do arquivo pela descricao da legenda
(filtro do topo).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cDesc, Character, descricao escolhida ("Todas" = sem filtro)
@return  Character, S / R / E / D ou vazio
/*/
Static Function fSitLeg(cDesc)
	Local aCod := {"0", "1", "S", "R", "E", "D"}
	Local nX   := 0

	For nX := 1 To Len(aCod)
		If AllTrim(cDesc) == fDescSit(aCod[nX])
			Return aCod[nX]
		EndIf
	Next nX

Return ""

/*/{Protheus.doc} fTxtCel
Chamado 001021 - texto da celula para o filtro de titulos. Numero vai com a
mascara da coluna e sem mascara (aceita 1.234,56 ou 1234.56).
@type    Static Function
@author  Wanderley M Silva
@since   02/12/2026
@param   xVal , Undefined, valor da celula
@param   cPict, Character, mascara da coluna
@return  Character, texto para comparacao
/*/
Static Function fTxtCel(xVal, cPict)
	Do Case
		Case ValType(xVal) == "D"
			Return DtoC(xVal)
		Case ValType(xVal) == "N"
			Return AllTrim(IIf(Empty(cPict), "", Transform(xVal, cPict))) + "|" + cValToChar(xVal)
		Case ValType(xVal) == "L"
			Return IIf(xVal, "Sim", "Não")
	EndCase
Return AllTrim(cValToChar(xVal))

/*/{Protheus.doc} fTxtExi
Chamado 001021 - texto da celula para exibir (Consultar Titulo / Mensagem).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   xVal , Undefined, valor da celula
@param   cPict, Character, mascara da coluna
@return  Character, texto
/*/
Static Function fTxtExi(xVal, cPict)
	Do Case
		Case ValType(xVal) == "D"
			Return DtoC(xVal)
		Case ValType(xVal) == "N"
			Return AllTrim(IIf(Empty(cPict), cValToChar(xVal), Transform(xVal, cPict)))
	EndCase
Return AllTrim(cValToChar(xVal))

/*/{Protheus.doc} fReconcilia
Chamado 001021 - reconciliacao do periodo filtrado (U_FEBARECO).
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@param   dDe , Date, data inicial
@param   dAte, Date, data final
@return  Nil
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - recebe o periodo do filtro do topo.
/*/
Static Function fReconcilia(dDe, dAte)
	If FindFunction("U_FEBARECO") .And. !Empty(dDe) .And. !Empty(dAte)
		MsProcTxt("Atualizando a situação dos retornos...")
		U_FEBARECO("", dDe, dAte)
	EndIf
Return Nil

/*/{Protheus.doc} MontaDados
Monta os dados da tela (ZI0 -> FI0 -> ZI1).
@type    Static Function
@author  Nao identificado (fonte original sem cabecalho)
@param   dDataDe , Date, data de processamento inicial (ZI0_DATA)
@param   dDataAte, Date, data de processamento final
@return  Array, aJobs
@history 25/11/2026; Wanderley M Silva; Chamado 001021 - ZI1 ligada a FI0 por ZI1_IDARQ = FI0_IDARQ (ultima FI0_SEQ), funciona para a ZI0 criada pelo xFina200 e pelo F200VAR; filtros novos; D_E_L_E_T_ = ' '; totalizadores por comparacao exata (B2: "" $ "1|2" e verdadeiro).
@history 01/12/2026; Wanderley M Silva; Chamado 001021 - linha do job com arquivo, quantidades, banco e carteira (fTotJob).
@history 02/12/2026; Wanderley M Silva; Chamado 001021 - uma FI0 por arquivo no JOIN (a FINA205 em 7 filiais gravou uma FI0 por filial com o mesmo IDARQ e cada ZI1 aparecia em dobro - item 8 dos ajustes V01); duplicado (4) fora de titulos, ocorrencias, categorias e valores; filial pela FI0 quando ZI0_FILPRC vazio (AJ04); executor (AJ06); recebimento nao informado (AJ05).
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - Onda 1 da V03: filtro so por periodo (os demais ficam na tela); SE1, SA1 e Z20 por um unico vinculo (RECNO apurado na consulta interna) com as colunas do V06; recebimento em branco; totais calculados na fTotJob / fTotSel.
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - ID Integracao: ZI1_XINTEG e, sem ele, E1_XINTEG do titulo.
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - Onda 4 da V03: RA vinculado (ZI1_IDRA) e o valor dele.
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - classe inicial pela SEB (EB_XCLASS) na legenda (Eder 03/12/2026).
@history 07/12/2026; Wanderley M Silva; Chamado 001021 - V04 Ajuste 02: descricao dos motivos lida da SEB a cada carga (fSEBMot), sem reprocessar o retorno.
@history 08/12/2026; Wanderley M Silva; Chamado 001021 - V04 Ajuste 05: chave de busca da ocorrencia (T_BUSCA).
/*/
Static Function MontaDados(dDataDe, dDataAte)
Local aRet      := {}
Local cQuery    := ""
Local cId       := ""
Local cIdArq    := ""
Local cAliasQry := GetNextAlias()
Local lTemTrat  := ZI1->(FieldPos("ZI1_XTRAT")) > 0
Local lTemVenc  := ZI1->(FieldPos("ZI1_DTVENC")) > 0
Local lTemTot   := ZI0->(FieldPos("ZI0_QTDTIT")) > 0    // Chamado 001021 - totais gravados na ZI0
Local lTemInt   := ZI1->(FieldPos("ZI1_XINTEG")) > 0    // Chamado 001021 - ID Integracao guardado na ZI1
Local lTemRA    := ZI1->(FieldPos("ZI1_IDRA")) > 0      // Chamado 001021 - RA gerado pela FEBA (Onda 4)
Local lTemAv    := ZI1->(FieldPos("ZI1_XAVCHV")) > 0    // Chamado 001021 - Ajuste 09: titulo do boleto avulso
Local nTamF     := GetSX3Cache("E1_FILIAL" , "X3_TAMANHO")
Local nTamP     := GetSX3Cache("E1_PREFIXO", "X3_TAMANHO")
Local nTamN     := GetSX3Cache("E1_NUM"    , "X3_TAMANHO")
Local nTamC     := GetSX3Cache("E1_PARCELA", "X3_TAMANHO")
Local nTamT     := GetSX3Cache("E1_TIPO"   , "X3_TAMANHO")
Local nTamIdC   := GetSX3Cache("E1_IDCNAB", "X3_TAMANHO")
Local nTamIdZ   := GetSX3Cache("Z20_IDCNAB", "X3_TAMANHO")
Local cCod      := ""
Local cTrat     := ""
Local aArq      := {}
Local cTpProc   := ""
Local lBrad     := .F.
Local oSEB      := Nil	// Chamado 001021 - classes da SEB (EB_XCLASS) por banco|ocorrencia|motivo
Local oMot      := Nil	// Chamado 001021 - V04 Ajuste 02: descricao dos motivos (EB_DESCMOT) por banco|ocorrencia|motivo
Local cIni      := ""

// Chamado 001021 - V06: dados do titulo (SE1), do cliente (SA1) e da ultima remessa (Z20).
// Uma linha de cada pelo RECNO apurado na consulta interna (Q): sem JOIN multiplicador.
cQuery := "SELECT Q.*, "
cQuery += "       NVL(SE1.E1_FILIAL, ' ') E1_FILIAL, NVL(SE1.E1_FILORIG, ' ') E1_FILORIG, NVL(SE1.E1_PREFIXO, ' ') E1_PREFIXO, "
cQuery += "       NVL(SE1.E1_NUM, ' ') E1_NUM, NVL(SE1.E1_PARCELA, ' ') E1_PARCELA, NVL(SE1.E1_TIPO, ' ') E1_TIPO, "
cQuery += "       NVL(SE1.E1_NATUREZ, ' ') E1_NATUREZ, NVL(SE1.E1_XTPSAP, ' ') E1_XTPSAP, NVL(SE1.E1_XNUMATR, ' ') E1_XNUMATR, "
cQuery += "       NVL(SE1.E1_XREFER, ' ') E1_XREFER, NVL(SE1.E1_XFORMA, ' ') E1_XFORMA, NVL(SE1.E1_XCODRAZ, ' ') E1_XCODRAZ, "
cQuery += "       NVL(SE1.E1_NUMBOR, ' ') E1_NUMBOR, NVL(SE1.E1_CLIENTE, ' ') E1_CLIENTE, NVL(SE1.E1_LOJA, ' ') E1_LOJA, "
cQuery += "       NVL(SE1.E1_XCONVEN, ' ') E1_XCONVEN, NVL(SE1.E1_VALOR, 0) E1_VALOR, NVL(SE1.E1_XINTEG, ' ') E1_XINTEG, "
cQuery += "       NVL(Z20.Z20_DTGERA, ' ') Z20_DTGERA, NVL(Z20.Z20_ARQCNA, ' ') Z20_ARQCNA, NVL(Z20.Z20_INSTR1, ' ') Z20_INSTR1, "
cQuery += "       NVL((SELECT MAX(SA1.A1_NOME) FROM " + RetSqlName("SA1") + " SA1 "
cQuery += "             WHERE SA1.A1_COD = SE1.E1_CLIENTE AND SA1.A1_LOJA = SE1.E1_LOJA AND SA1.D_E_L_E_T_ = ' '), ' ') NOMECLI, "
cQuery += "       NVL((SELECT MAX(SA1.A1_CGC) FROM " + RetSqlName("SA1") + " SA1 "
cQuery += "             WHERE SA1.A1_COD = SE1.E1_CLIENTE AND SA1.A1_LOJA = SE1.E1_LOJA AND SA1.D_E_L_E_T_ = ' '), ' ') CGC "
cQuery += "  FROM ( "
cQuery += "SELECT ZI0.ZI0_ID, ZI0.ZI0_DATA, ZI0.ZI0_HORA, ZI0.ZI0_QTDARQ, ZI0.ZI0_TEMPO, ZI0.ZI0_NARQ, "
// Chamado 001021 - visao sintetica gravada no cabecalho (U_FEBAZI0T / F200VAR)
cQuery += "       ZI0.ZI0_CART, ZI0.ZI0_DCART, "
If lTemTot
	cQuery += "       ZI0.ZI0_BCO, ZI0.ZI0_AGE, ZI0.ZI0_CTA, ZI0.ZI0_CARBCO, ZI0.ZI0_FILPRC, ZI0.ZI0_TPPROC, "
	cQuery += "       ZI0.ZI0_CARTS, ZI0.ZI0_STATUS, "
Else
	cQuery += "       ' ' ZI0_BCO, ' ' ZI0_AGE, ' ' ZI0_CTA, ' ' ZI0_CARBCO, ' ' ZI0_FILPRC, ' ' ZI0_TPPROC, "
	cQuery += "       ' ' ZI0_CARTS, ' ' ZI0_STATUS, "
EndIf
cQuery += "       FI0.FI0_DTPRC, FI0.FI0_HRPRC, FI0.FI0_BCO, FI0.FI0_AGE, FI0.FI0_CTA, FI0.FI0_ARQ, FI0.FI0_IDARQ, FI0.FI0_USU, FI0.FI0_SEQ, FI0.FI0_FILIAL, "
cQuery += "       ZI1.ZI1_NUMTIT, ZI1.ZI1_NSNUM, ZI1.ZI1_DTBX, " + IIf(lTemVenc, "ZI1.ZI1_DTVENC, ", "' ' ZI1_DTVENC, ")
cQuery += "       ZI1.ZI1_OCORR, ZI1.ZI1_MOTBX, ZI1.ZI1_VALREC, ZI1.ZI1_VALCRE, ZI1.ZI1_DESPES, ZI1.ZI1_JUROS, ZI1.ZI1_MULTA, "
cQuery += "       ZI1.ZI1_DESCON, ZI1.ZI1_ABATIM, ZI1.ZI1_DTCRED, ZI1.ZI1_PREFIX, ZI1.ZI1_NUM, ZI1.ZI1_PARCEL, ZI1.ZI1_TPTIT, "
cQuery += "       ZI1.ZI1_XCODST, " + IIf(lTemTrat, "ZI1.ZI1_XTRAT, ", "' ' ZI1_XTRAT, ") + "ZI1.ZI1_STATUS, ZI1.R_E_C_N_O_ RECZI1, "
cQuery += "       " + IIf(lTemInt, "ZI1.ZI1_XINTEG, ", "' ' ZI1_XINTEG, ")
// Chamado 001021 - Onda 4 da V03: RA vinculado (ZI1_IDRA = filial + prefixo + numero + parcela + tipo) e o valor dele, se ainda existir
If lTemRA
	cQuery += "       ZI1.ZI1_IDRA, "
	cQuery += "       NVL((SELECT MAX(RA.E1_VALOR) FROM " + RetSqlName("SE1") + " RA WHERE RA.D_E_L_E_T_ = ' ' AND ZI1.ZI1_IDRA <> ' ' "
	cQuery += "             AND RA.E1_FILIAL  = SUBSTR(ZI1.ZI1_IDRA, 1, " + cValToChar(nTamF) + ") "
	cQuery += "             AND RA.E1_PREFIXO = SUBSTR(ZI1.ZI1_IDRA, " + cValToChar(nTamF + 1) + ", " + cValToChar(nTamP) + ") "
	cQuery += "             AND RA.E1_NUM     = SUBSTR(ZI1.ZI1_IDRA, " + cValToChar(nTamF + nTamP + 1) + ", " + cValToChar(nTamN) + ") "
	cQuery += "             AND RA.E1_PARCELA = SUBSTR(ZI1.ZI1_IDRA, " + cValToChar(nTamF + nTamP + nTamN + 1) + ", " + cValToChar(nTamC) + ") "
	cQuery += "             AND RA.E1_TIPO    = SUBSTR(ZI1.ZI1_IDRA, " + cValToChar(nTamF + nTamP + nTamN + nTamC + 1) + ", " + cValToChar(nTamT) + ")), 0) VLRA, "
Else
	cQuery += "       ' ' ZI1_IDRA, 0 VLRA, "
EndIf
// Descricao da ocorrencia (SEB do banco do arquivo)
cQuery += "       (SELECT MAX(SEB.EB_DESCRI) FROM " + RetSqlName("SEB") + " SEB "
cQuery += "         WHERE SEB.EB_FILIAL = '" + xFilial("SEB") + "' AND SEB.EB_BANCO = FI0.FI0_BCO "
cQuery += "           AND TRIM(SEB.EB_REFBAN) = TRIM(ZI1.ZI1_OCORR) AND SEB.EB_TIPO = 'R' AND SEB.D_E_L_E_T_ = ' ') DESCOCOR, "
// Chamado 001021 - titulo pelo IDCNAB (unico) e ultimo controle da Z20 do mesmo IDCNAB
cQuery += "       " + IIf(lTemAv, "NVL(", "") + "(SELECT MAX(SE1.R_E_C_N_O_) FROM " + RetSqlName("SE1") + " SE1 "
cQuery += "         WHERE SE1.E1_IDCNAB = SUBSTR(ZI1.ZI1_NUMTIT, 1, " + cValToChar(nTamIdC) + ") AND SE1.E1_IDCNAB <> ' ' AND SE1.D_E_L_E_T_ = ' ')"
// Chamado 001021 - Ajuste 09: sem ID CNAB, o titulo vinculado ao boleto avulso (ZI1_XAVCHV = filial + prefixo + numero + parcela + tipo)
If lTemAv
	cQuery += ", (SELECT MAX(AV.R_E_C_N_O_) FROM " + RetSqlName("SE1") + " AV WHERE AV.D_E_L_E_T_ = ' ' AND ZI1.ZI1_XAVCHV <> ' ' "
	cQuery += "             AND AV.E1_FILIAL  = SUBSTR(ZI1.ZI1_XAVCHV, 1, " + cValToChar(nTamF) + ") "
	cQuery += "             AND AV.E1_PREFIXO = SUBSTR(ZI1.ZI1_XAVCHV, " + cValToChar(nTamF + 1) + ", " + cValToChar(nTamP) + ") "
	cQuery += "             AND AV.E1_NUM     = SUBSTR(ZI1.ZI1_XAVCHV, " + cValToChar(nTamF + nTamP + 1) + ", " + cValToChar(nTamN) + ") "
	cQuery += "             AND AV.E1_PARCELA = SUBSTR(ZI1.ZI1_XAVCHV, " + cValToChar(nTamF + nTamP + nTamN + 1) + ", " + cValToChar(nTamC) + ") "
	cQuery += "             AND AV.E1_TIPO    = SUBSTR(ZI1.ZI1_XAVCHV, " + cValToChar(nTamF + nTamP + nTamN + nTamC + 1) + ", " + cValToChar(nTamT) + ")))"
EndIf
cQuery += " RECSE1, "
cQuery += "       (SELECT MAX(Z20.R_E_C_N_O_) FROM " + RetSqlName("Z20") + " Z20 "
cQuery += "         WHERE Z20.Z20_IDCNAB = SUBSTR(ZI1.ZI1_NUMTIT, 1, " + cValToChar(nTamIdZ) + ") AND Z20.Z20_IDCNAB <> ' ' AND Z20.D_E_L_E_T_ = ' ') RECZ20 "
cQuery += "  FROM " + RetSqlName("ZI1") + " ZI1 "
cQuery += " INNER JOIN " + RetSqlName("ZI0") + " ZI0 "
cQuery += "    ON ZI0.ZI0_ID = ZI1.ZI1_ZI0ID AND ZI0.D_E_L_E_T_ = ' ' "
cQuery += " INNER JOIN " + RetSqlName("FI0") + " FI0 "
cQuery += "    ON FI0.FI0_IDARQ = ZI1.ZI1_IDARQ AND FI0.D_E_L_E_T_ = ' ' "
// Chamado 001021 - uma FI0 por arquivo (o mesmo IDARQ processado em varias filiais duplicava as linhas)
cQuery += "   AND FI0.R_E_C_N_O_ = (SELECT MAX(F2.R_E_C_N_O_) FROM " + RetSqlName("FI0") + " F2 "
cQuery += "                          WHERE F2.FI0_IDARQ = FI0.FI0_IDARQ AND F2.D_E_L_E_T_ = ' ') "
cQuery += " WHERE ZI1.D_E_L_E_T_ = ' ' "
If !Empty(dDataDe)
	cQuery += "   AND ZI0.ZI0_DATA >= '" + DtoS(dDataDe) + "' "
EndIf
If !Empty(dDataAte)
	cQuery += "   AND ZI0.ZI0_DATA <= '" + DtoS(dDataAte) + "' "
EndIf
cQuery += " ) Q "
cQuery += "  LEFT JOIN " + RetSqlName("SE1") + " SE1 ON SE1.R_E_C_N_O_ = Q.RECSE1 "
cQuery += "  LEFT JOIN " + RetSqlName("Z20") + " Z20 ON Z20.R_E_C_N_O_ = Q.RECZ20 "
cQuery += " ORDER BY Q.ZI0_ID, Q.FI0_IDARQ, Q.RECZI1 "

MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)

// Chamado 001021 - classe inicial pela SEB: lida uma vez (sem N+1)
oSEB := fSEBCls()
// Chamado 001021 - V04 Ajuste 02: descricao dos motivos pela SEB vigente (Atualizar reflete a SEB)
oMot := fSEBMot()

While (cAliasQry)->(!EOF())
    IF cId <> (cAliasQry)->ZI0_ID
        // Chamado 001021 - tipo pelo ZI0_TPPROC ou, sem ele, pelo usuario da FI0 (AJ06)
        cTpProc := fTpOrig((cAliasQry)->ZI0_TPPROC, (cAliasQry)->FI0_USU)
        // Chamado 001021 - colunas da visao sintetica; quantidades e valores calculados na fTotJob.
        // V03 secao 2: recebimento em branco enquanto nao houver a entrega pela VAN comprovada (AJ05).
        AADD(aRet,{(cAliasQry)->ZI0_ID, fData((cAliasQry)->ZI0_DATA), (cAliasQry)->ZI0_HORA, (cAliasQry)->ZI0_QTDARQ, (cAliasQry)->ZI0_TEMPO, {}, ;
                   AllTrim((cAliasQry)->ZI0_NARQ), 0, 0, ;
                   AllTrim((cAliasQry)->ZI0_BCO), AllTrim((cAliasQry)->ZI0_CARTS), ;
                   0, 0, 0, 0, ;
                   AllTrim(IIf(Empty((cAliasQry)->ZI0_FILPRC), (cAliasQry)->FI0_FILIAL, (cAliasQry)->ZI0_FILPRC)), AllTrim((cAliasQry)->ZI0_AGE), AllTrim((cAliasQry)->ZI0_CTA), ;
                   "", fDtHr((cAliasQry)->ZI0_DATA, (cAliasQry)->ZI0_HORA), ;
                   fTpProc(cTpProc), AllTrim((cAliasQry)->ZI0_STATUS), AllTrim((cAliasQry)->ZI0_CARBCO), ;
                   fExecutor(cTpProc, (cAliasQry)->FI0_USU), ;
                   0, 0, 0, 0, "", ""})
        // Chamado 001021 - filial resumida em 4 digitos so na tela (V03 secao 2)
        aRet[Len(aRet)][M_FIL4] := Left(aRet[Len(aRet)][M_FILPRC], 4)
        cId    := (cAliasQry)->ZI0_ID
        cIdArq := ""
    ENDIF

    IF cIdArq <> (cAliasQry)->FI0_IDARQ
        AADD(aRet[Len(aRet)][6], {fData((cAliasQry)->FI0_DTPRC), (cAliasQry)->FI0_HRPRC, (cAliasQry)->FI0_BCO, (cAliasQry)->FI0_AGE, ;
                                  (cAliasQry)->FI0_CTA, (cAliasQry)->FI0_ARQ, (cAliasQry)->FI0_IDARQ, (cAliasQry)->FI0_USU, (cAliasQry)->FI0_SEQ, ;
                                  0, 0, {}, (cAliasQry)->ZI0_NARQ})
        cIdArq := (cAliasQry)->FI0_IDARQ
    ENDIF

    aArq  := aRet[Len(aRet)][6][Len(aRet[Len(aRet)][6])]
    cCod  := AllTrim((cAliasQry)->ZI1_XCODST)
    cTrat := AllTrim((cAliasQry)->ZI1_XTRAT)
    lBrad := AllTrim((cAliasQry)->FI0_BCO) == "237"

    AADD(aArq[A_TITS], { ;
        (cAliasQry)->ZI1_NUMTIT, (cAliasQry)->ZI1_NSNUM, fData((cAliasQry)->ZI1_DTBX), fData((cAliasQry)->ZI1_DTVENC), ;
        (cAliasQry)->ZI1_OCORR, AllTrim(cValToChar((cAliasQry)->DESCOCOR)), (cAliasQry)->ZI1_MOTBX, ;
        (cAliasQry)->ZI1_VALREC, (cAliasQry)->ZI1_VALCRE, (cAliasQry)->ZI1_DESPES, (cAliasQry)->ZI1_JUROS, (cAliasQry)->ZI1_MULTA, ;
        (cAliasQry)->ZI1_DESCON, (cAliasQry)->ZI1_ABATIM, fData((cAliasQry)->ZI1_DTCRED), ;
        (cAliasQry)->ZI1_PREFIX, (cAliasQry)->ZI1_NUM, (cAliasQry)->ZI1_PARCEL, (cAliasQry)->ZI1_TPTIT, ;
        IIf(Empty((cAliasQry)->E1_CLIENTE), "", AllTrim((cAliasQry)->E1_CLIENTE) + "/" + AllTrim((cAliasQry)->E1_LOJA)), ;
        AllTrim(cValToChar((cAliasQry)->NOMECLI)), fCarteira(cValToChar((cAliasQry)->E1_XCONVEN)), ;
        fDescSt(cCod), fDescTrat(cTrat), AllTrim((cAliasQry)->ZI1_STATUS), ;
        cCod, cTrat, Val(cValToChar((cAliasQry)->RECZI1)) })

    // Chamado 001021 - classe inicial da ocorrencia pela SEB (banco do arquivo, ocorrencia e motivos)
    cIni := fClsSEB(oSEB, (cAliasQry)->FI0_BCO, (cAliasQry)->ZI1_OCORR, (cAliasQry)->ZI1_MOTBX, lBrad)
    // Chamado 001021 - colunas da visao analitica (classe, status, carteiras, valores)
    fDerTit(aArq[A_TITS][Len(aArq[A_TITS])], Len(aArq[A_TITS]), lBrad, ;
            cValToChar((cAliasQry)->E1_XCONVEN), Val(cValToChar((cAliasQry)->E1_VALOR)), cIni)
    // Chamado 001021 - colunas do V06 (SE1, SA1, Z20) e vinculo com o arquivo
    fCpoV06(aArq[A_TITS][Len(aArq[A_TITS])], cAliasQry, AllTrim((cAliasQry)->FI0_ARQ), (cAliasQry)->ZI0_ID, lBrad, oMot)
    AAdd(aArq[A_TITS][Len(aArq[A_TITS])], cIni)	// T_CLSINI
    // Chamado 001021 - V04 Ajuste 05: numero, atribuicao, referencia, ID CNAB, ID Integracao, nosso numero e cliente
    AAdd(aArq[A_TITS][Len(aArq[A_TITS])], fChvBus(cAliasQry))	// T_BUSCA

    (cAliasQry)->(DbSkip())
EndDo

(cAliasQry)->(DbCloseArea())
If ValType(oSEB) == "J"
	FreeObj(oSEB)
EndIf
If ValType(oMot) == "J"
	FreeObj(oMot)
EndIf

// Chamado 001021 - quantidades, valores, carteiras, situacao e diretorio de cada arquivo
fTotJob(aRet)

Return aRet

/*/{Protheus.doc} fCpoV06
Chamado 001021 - completa a linha da ocorrencia com as colunas do V06 vindas
da SE1 (filial, filial origem, tipo CAOA, natureza, atribuicao, referencia,
forma de recebimento, razao especial, bordero), da SA1 (CPF/CNPJ) e da Z20
(data e instrucao da ultima remessa), mais a mensagem com os motivos e o
vinculo com o arquivo. Titulo nao localizado fica com esses campos vazios.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   aTit     , Array    , linha da ocorrencia (alterada no proprio array)
@param   cAliasQry, Character, alias da consulta posicionado na linha
@param   cArq     , Character, nome do arquivo de retorno (FI0_ARQ)
@param   cIdJob   , Character, ZI0_ID
@param   lBrad    , Logical  , .T. = arquivo do banco 237 (motivos em pares)
@param   oMot     , Object   , descricao dos motivos da fSEBMot (Nil = sem EB_DESCMOT)
@return  Nil
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - ID Integracao (T_INTEG), pedido do Eder.
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - Onda 4 da V03: Valor RA Gerado, chave do RA (T_IDRA) e status financeiro RA gerado.
@history 07/12/2026; Wanderley M Silva; Chamado 001021 - V04 Ajuste 02: repassa a descricao dos motivos para a mensagem.
/*/
Static Function fCpoV06(aTit, cAliasQry, cArq, cIdJob, lBrad, oMot)
	Local cFil := AllTrim((cAliasQry)->E1_FILIAL)
	Local cCgc := AllTrim(cValToChar((cAliasQry)->CGC))
	Local lRem := !Empty((cAliasQry)->Z20_ARQCNA)

	// Titulo sem prefixo/numero na ZI1 (gravada antes da identificacao): usa os da SE1 localizada
	If Empty(aTit[16]) .And. Empty(aTit[17]) .And. !Empty(cFil)
		aTit[16] := (cAliasQry)->E1_PREFIXO
		aTit[17] := (cAliasQry)->E1_NUM
		aTit[18] := (cAliasQry)->E1_PARCELA
		aTit[19] := (cAliasQry)->E1_TIPO
	EndIf

	AAdd(aTit, cFil)                                    // T_FILTIT
	AAdd(aTit, Left(cFil, 4))                           // T_FIL4
	AAdd(aTit, AllTrim((cAliasQry)->E1_FILORIG))        // T_FILORI
	AAdd(aTit, AllTrim((cAliasQry)->E1_XTPSAP))         // T_TPCAOA
	AAdd(aTit, AllTrim((cAliasQry)->E1_NATUREZ))        // T_NATUR
	AAdd(aTit, AllTrim((cAliasQry)->E1_XNUMATR))        // T_ATRIB
	AAdd(aTit, AllTrim((cAliasQry)->E1_XREFER))         // T_REFER
	AAdd(aTit, AllTrim((cAliasQry)->E1_XFORMA))         // T_FORMA
	AAdd(aTit, AllTrim((cAliasQry)->E1_XCODRAZ))        // T_RAZAO
	AAdd(aTit, IIf(Len(cCgc) == 14, Transform(cCgc, "@R 99.999.999/9999-99"), ;
	           IIf(Len(cCgc) == 11, Transform(cCgc, "@R 999.999.999-99"), cCgc)))    // T_CGC
	AAdd(aTit, AllTrim((cAliasQry)->E1_NUMBOR))         // T_NUMBOR
	AAdd(aTit, IIf(lRem, fData((cAliasQry)->Z20_DTGERA), CtoD("")))                  // T_DTREM
	AAdd(aTit, fDescInst(AllTrim((cAliasQry)->Z20_INSTR1)))                          // T_INSTR
	AAdd(aTit, Val(cValToChar((cAliasQry)->VLRA)))      // T_VLRA - Chamado 001021: valor do RA vinculado, se ainda existir
	AAdd(aTit, fMsgOco(aTit, lBrad, oMot, (cAliasQry)->FI0_BCO))	// T_MSG - Chamado 001021: motivos com a descricao da SEB
	AAdd(aTit, cArq)                                    // T_ARQ
	AAdd(aTit, cIdJob)                                  // T_IDJOB
	// T_CHVTIT - chave do titulo para os titulos distintos (V03: filial completa, prefixo,
	// numero, parcela, tipo, cliente/loja); titulo nao localizado nao conta
	AAdd(aTit, IIf(Empty(cFil), "", cFil + "|" + AllTrim(aTit[16]) + "|" + AllTrim(aTit[17]) + "|" + ;
	           AllTrim(aTit[18]) + "|" + AllTrim(aTit[19]) + "|" + aTit[20]))
	// T_INTEG - ID Integracao: o guardado na ZI1 (vale apos a exclusao do titulo) ou o do titulo
	AAdd(aTit, AllTrim(IIf(Empty((cAliasQry)->ZI1_XINTEG), (cAliasQry)->E1_XINTEG, (cAliasQry)->ZI1_XINTEG)))
	// T_IDRA - Chamado 001021 - chave do RA gerado pela FEBA (Estornar RA)
	AAdd(aTit, AllTrim(cValToChar((cAliasQry)->ZI1_IDRA)))
	// Chamado 001021 - Onda 4 da V03 (secao 16): recebimento regularizado por RA - baixado 0, pendente = recebido - RA
	If aTit[T_VLRA] > 0
		aTit[T_FIN]   := "RA gerado"
		aTit[T_VLBX]  := 0
		aTit[T_VLPEN] := Max(0, aTit[T_VALREC] - aTit[T_VLRA])
	EndIf

Return Nil

/*/{Protheus.doc} fChvBus
Chamado 001021 - V04 Ajuste 05: chave oculta do campo Buscar da visao
analitica, em maiusculas e separada por "|": numero do titulo (ZI1_NUM e
E1_NUM, sozinho e com o prefixo), atribuicao (E1_XNUMATR), referencia
(E1_XREFER), ID CNAB (ZI1_NUMTIT), ID Integracao (ZI1_XINTEG e E1_XINTEG),
nosso numero (ZI1_NSNUM), cliente (E1_CLIENTE), nome (A1_NOME) e CPF/CNPJ
sem mascara (A1_CGC). As colunas exibidas continuam na busca.
@type    Static Function
@author  Wanderley M Silva
@since   08/12/2026
@param   cAliasQry, Character, alias da consulta posicionado na linha
@return  Character, chave de busca
/*/
Static Function fChvBus(cAliasQry)
	Local aChv := {}
	Local cChv := ""

	AAdd(aChv, AllTrim((cAliasQry)->ZI1_NUM))
	AAdd(aChv, AllTrim((cAliasQry)->ZI1_PREFIX) + AllTrim((cAliasQry)->ZI1_NUM))
	AAdd(aChv, AllTrim((cAliasQry)->E1_NUM))
	AAdd(aChv, AllTrim((cAliasQry)->E1_PREFIXO) + AllTrim((cAliasQry)->E1_NUM))
	AAdd(aChv, AllTrim((cAliasQry)->E1_XNUMATR))
	AAdd(aChv, AllTrim((cAliasQry)->E1_XREFER))
	AAdd(aChv, AllTrim((cAliasQry)->ZI1_NUMTIT))
	AAdd(aChv, AllTrim(cValToChar((cAliasQry)->ZI1_XINTEG)))
	AAdd(aChv, AllTrim((cAliasQry)->E1_XINTEG))
	AAdd(aChv, AllTrim((cAliasQry)->ZI1_NSNUM))
	AAdd(aChv, AllTrim((cAliasQry)->E1_CLIENTE))
	AAdd(aChv, AllTrim(cValToChar((cAliasQry)->NOMECLI)))
	AAdd(aChv, AllTrim(cValToChar((cAliasQry)->CGC)))
	AEval(aChv, {|x| cChv += "|" + x})

Return Upper(cChv)

/*/{Protheus.doc} fMsgOco
Chamado 001021 - mensagem da ocorrencia: situacao gravada (ZI1_STATUS) e os
motivos do banco. No Bradesco 400 (posicoes 319-328) sao ate cinco motivos
de dois caracteres, na ordem; "00" e brancos ficam fora. Demais bancos: o
conteudo do campo. Cada motivo sai com a descricao da SEB (banco, ocorrencia,
tipo R e motivo); sem cadastro, "Motivo nao cadastrado na SEB".
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   aTit , Array    , linha da ocorrencia
@param   lBrad, Logical  , .T. = banco 237
@param   oMot , Object   , descricao dos motivos da fSEBMot (Nil = so os codigos)
@param   cBco , Character, banco do arquivo (FI0_BCO)
@return  Character, mensagem
@history 07/12/2026; Wanderley M Silva; Chamado 001021 - V04 Ajuste 02: codigo e descricao de cada motivo pela SEB (EB_DESCMOT); nao cadastrado avisa.
/*/
Static Function fMsgOco(aTit, lBrad, oMot, cBco)
	Local cMsg  := AllTrim(aTit[25])
	Local cMot  := AllTrim(aTit[7])
	Local cLst  := ""
	Local aMot  := {}
	Local cBase := AllTrim(cValToChar(cBco)) + "|" + AllTrim(cValToChar(aTit[5])) + "|"
	Local nX    := 0

	If lBrad
		For nX := 1 To Len(cMot) Step 2
			If !Empty(SubStr(cMot, nX, 2)) .And. !(SubStr(cMot, nX, 2) == "00")
				AAdd(aMot, SubStr(cMot, nX, 2))
			EndIf
		Next nX
	ElseIf !Empty(cMot) .And. !(cMot == Replicate("0", Len(cMot)))
		AAdd(aMot, cMot)
	EndIf

	// Chamado 001021 - V04 Ajuste 02: descricao de cada motivo na SEB vigente
	For nX := 1 To Len(aMot)
		If ValType(oMot) == "J"
			If ValType(oMot[cBase + aMot[nX]]) == "C" .And. !Empty(oMot[cBase + aMot[nX]])
				cLst += IIf(Empty(cLst), "", "; ") + aMot[nX] + " - " + oMot[cBase + aMot[nX]]
			Else
				cLst += IIf(Empty(cLst), "", "; ") + aMot[nX] + " - Motivo não cadastrado na SEB"
			EndIf
		Else
			cLst += IIf(Empty(cLst), "", ", ") + aMot[nX]
		EndIf
	Next nX

Return cMsg + IIf(Empty(cLst), "", IIf(Empty(cMsg), "", " | ") + "Motivos retornados pelo banco: " + cLst)

/*/{Protheus.doc} fDescInst
Chamado 001021 - codigo e descricao da instrucao da ultima remessa (Z20_INSTR1).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cInstr, Character, Z20_INSTR1
@return  Character, "codigo - descricao" (so o codigo se nao conhecido)
/*/
Static Function fDescInst(cInstr)
	Do Case
		Case cInstr == "01"
			Return "01 - Remessa (entrada)"
		Case cInstr == "02"
			Return "02 - Pedido de baixa"
		Case cInstr == "06"
			Return "06 - Alteração de vencimento"
		Case cInstr == "12"
			Return "12 - Cancelamento manual (02 ao banco)"
	EndCase
Return cInstr

/*/{Protheus.doc} fClasse
Chamado 001021 - classe da ocorrencia (V03 secao 12), calculada dos codigos
atuais sem migrar dados (pergunta 4 do PLANO_V03):
D = duplicada (4); S = regularizada ou desconsiderada (tratativa R/D);
P = tratativa em andamento (G pendente de RA, A pendente de nova remessa,
C aguardando confirmacao bancaria - PLANO_V03 secao 9);
E = rejeitada (3) nao regularizada; P = tratativa pendente ou sem
classificacao fora de 0/1/2 (nao encontrado, compensacao, pago nao baixado);
S = demais (entrada, baixa, cancelamento esperado).
Classe inicial pela SEB (EB_XCLASS, Eder 03/12/2026): e a condicao inicial
da ocorrencia. Duplicidade e tratativa (R/D, G/A/C) prevalecem sobre ela;
sem tratativa, fica a pior entre a classe da SEB e a do processamento
(E > P > S). Sem parametrizacao, so a regra do processamento.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cCod , Character, ZI1_XCODST
@param   cTrat, Character, ZI1_XTRAT
@param   cIni , Character, classe inicial pela SEB (S/P/E ou vazio)
@return  Character, S / P / E / D
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - classe inicial pela SEB (EB_XCLASS).
/*/
Static Function fClasse(cCod, cTrat, cIni)
	Local cRes := ""

	Default cIni := ""

	Do Case
		Case cCod == "4"
			Return "D"
		Case cTrat == "R" .Or. cTrat == "D" .Or. cTrat == "V"	// Chamado 001021 - Ajuste 09: V regularizado por baixa avulsa
			Return "S"
		// Chamado 001021 - tratativas G/A/C (Eder 03/12/2026): em andamento, amarela
		Case cTrat == "G" .Or. cTrat == "A" .Or. cTrat == "C" .Or. cTrat == "B"	// Chamado 001021 - Ajuste 09: B pendente de baixa avulsa
			Return "P"
		Case cCod == "3"
			cRes := "E"
		Case cTrat == "P" .Or. (Empty(cTrat) .And. !(cCod == "0" .Or. cCod == "1" .Or. cCod == "2"))
			cRes := "P"
		Otherwise
			cRes := "S"
	EndCase

// Chamado 001021 - condicao inicial pela SEB: o resultado do processamento so piora a classe
Return fPior(cIni, cRes)

/*/{Protheus.doc} fDescCls
Chamado 001021 - descricao da classe da ocorrencia (exportacao e consulta).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cCls, Character, S / P / E / D
@return  Character, descricao
/*/
Static Function fDescCls(cCls)
Return IIf(cCls == "S", "Sucesso", IIf(cCls == "P", "Pendente", IIf(cCls == "E", "Erro", IIf(cCls == "D", "Duplicado", ""))))

/*/{Protheus.doc} fVlRec
Chamado 001021 - valor recebido que entra nos totais (V03 secao 4): sem
duplicado, sem entrada (0) e sem rejeicao (3).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   aTit, Array, linha da ocorrencia
@return  Numeric, valor
/*/
Static Function fVlRec(aTit)
	Local cCod := AllTrim(aTit[T_XCODST])

	If aTit[T_CLASSE] == "D" .Or. cCod == "0" .Or. cCod == "3"
		Return 0
	EndIf

Return aTit[T_VALREC]

/*/{Protheus.doc} fTotJob
Chamado 001021 - quantidades, valores, carteiras e situacao de cada arquivo,
a partir das ocorrencias carregadas (V03 secoes 2 e 4): titulos distintos
pela chave da SE1; ocorrencias (inclui duplicadas); sucesso, erro, pendencia
e duplicado exclusivos; liquidado (recebido unico), baixado, RA e pendente
sem as duplicadas. A situacao E (falha do arquivo) gravada na ZI0 e mantida;
as demais sao recalculadas pela mesma regra da U_FEBAZI0T.
@type    Static Function
@author  Wanderley M Silva
@since   01/12/2026
@param   aRet, Array, aJobs montado pela MontaDados (alterado no proprio array)
@return  Nil
@history 02/12/2026; Wanderley M Silva; Chamado 001021 - duplicado (4) com contador proprio, fora de titulos e categorias; carteiras no banco pelos titulos (AJ07).
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - Onda 1 da V03: calcula para todos os arquivos, pelas classes S/P/E/D; ocorrencias, duplicados, RA, pendente e diretorio.
@history 17/12/2026; Wanderley M Silva; Chamado 001078 - situacao E com o retorno em execucao (U_C68EMEXE) aparece como em processamento: o F200VAR grava E no inicio da leitura e so o F200FIM recalcula.
/*/
Static Function fTotJob(aRet)
	Local nJ      := 0
	Local lEmExe  := FindFunction("U_C68EMEXE") .And. U_C68EMEXE()  // Chamado 001078
	Local nA      := 0
	Local nT      := 0
	Local nOco    := 0
	Local nDup    := 0
	Local aArq    := {}
	Local aTit    := {}
	Local aChv    := {}
	Local aCarts  := {}
	Local aCarBco := {}
	Local cChave  := ""

	For nJ := 1 To Len(aRet)
		aChv    := {}
		aCarts  := {}
		aCarBco := {}
		nOco    := 0
		nDup    := 0
		aRet[nJ][M_QTDSUC] := 0
		aRet[nJ][M_QTDERR] := 0
		aRet[nJ][M_QTDPEN] := 0
		aRet[nJ][M_VLLIQ]  := 0
		aRet[nJ][M_VLBX]   := 0
		aRet[nJ][M_VLRA]   := 0
		aRet[nJ][M_VLPEN]  := 0

		For nA := 1 To Len(aRet[nJ][M_ARQS])
			aArq := aRet[nJ][M_ARQS][nA]

			If nA == 1 .And. Empty(aRet[nJ][M_BANCO])
				aRet[nJ][M_BANCO] := AllTrim(aArq[A_BCO])
				aRet[nJ][M_AGE]   := AllTrim(aArq[A_AGE])
				aRet[nJ][M_CTA]   := AllTrim(aArq[A_CTA])
			EndIf

			For nT := 1 To Len(aArq[A_TITS])
				aTit := aArq[A_TITS][nT]
				nOco++
				// Chamado 001021 - duplicado: contador proprio, fora de titulos, categorias e valores
				If aTit[T_CLASSE] == "D"
					nDup++
					Loop
				EndIf
				Do Case
					Case aTit[T_CLASSE] == "E"
						aRet[nJ][M_QTDERR]++
					Case aTit[T_CLASSE] == "P"
						aRet[nJ][M_QTDPEN]++
					Otherwise
						aRet[nJ][M_QTDSUC]++
				EndCase

				If !Empty(aTit[T_CHVTIT])
					AAdd(aChv, aTit[T_CHVTIT])
				EndIf
				aRet[nJ][M_VLLIQ] += fVlRec(aTit)
				aRet[nJ][M_VLBX]  += aTit[T_VLBX]
				aRet[nJ][M_VLRA]  += aTit[T_VLRA]
				aRet[nJ][M_VLPEN] += aTit[T_VLPEN]

				// Coluna Carteira da grid de titulos: "codigo - descricao"
				cChave := AllTrim(StrTokArr(aTit[T_CART] + " ", "-")[1])
				If !Empty(cChave) .And. AScan(aCarts, {|x| x == cChave}) == 0
					AAdd(aCarts, cChave)
				EndIf
				// Chamado 001021 - carteira no banco (linha do arquivo, so 237)
				cChave := AllTrim(aTit[T_CARBCO])
				If !Empty(cChave) .And. AScan(aCarBco, {|x| x == cChave}) == 0
					AAdd(aCarBco, cChave)
				EndIf
			Next nT
		Next nA

		aRet[nJ][M_QTDTIT] := fQtdDis(aChv)
		aRet[nJ][M_QTDOCO] := nOco
		aRet[nJ][M_QTDDUP] := nDup
		If Empty(aRet[nJ][M_CART])
			ASort(aCarts)
			For nT := 1 To Len(aCarts)
				aRet[nJ][M_CART] += IIf(Empty(aRet[nJ][M_CART]), "", " / ") + aCarts[nT]
			Next nT
		EndIf
		If Empty(aRet[nJ][M_CARBCO])
			ASort(aCarBco)
			For nT := 1 To Len(aCarBco)
				aRet[nJ][M_CARBCO] += IIf(Empty(aRet[nJ][M_CARBCO]), "", " / ") + aCarBco[nT]
			Next nT
		EndIf

		// Chamado 001021 - AJ03: ocorrencia rejeitada/nao localizada e ressalva (E fica para falha do arquivo)
		If !(aRet[nJ][M_STATUS] == "E")
			Do Case
				Case nOco > 0 .And. nDup == nOco
					aRet[nJ][M_STATUS] := "D"
				Case aRet[nJ][M_QTDERR] > 0 .Or. aRet[nJ][M_QTDPEN] > 0
					aRet[nJ][M_STATUS] := "R"
				Otherwise
					aRet[nJ][M_STATUS] := "S"
			EndCase
		EndIf
		// Chamado 001078 - E vale ate o F200FIM: com o retorno em execucao o arquivo pode estar em leitura
		If aRet[nJ][M_STATUS] == "E" .And. lEmExe
			aRet[nJ][M_STATUS] := "1"
		EndIf

		aRet[nJ][M_DIR] := fDirArq(aRet[nJ])
	Next nJ

Return Nil

/*/{Protheus.doc} fDirArq
Chamado 001021 - pasta onde o arquivo de retorno esta hoje (V06: Diretorio do
arquivo): backup (processado), inconsistencias (erro) ou entrada (recebido)
da SEE, na mesma ordem de busca do Abrir Arquivo (fArqRet).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   aJob, Array, linha do arquivo na visao sintetica
@return  Character, pasta no servidor ou "Não localizado"
/*/
Static Function fDirArq(aJob)
	Local aArq := {}
	Local cArq := ""

	If Empty(aJob[M_ARQS])
		Return ""
	EndIf
	aArq := aJob[M_ARQS][1]
	cArq := fArqRet(aArq[A_BCO], aArq[A_AGE], aArq[A_CTA], aArq[A_ARQ], aArq[A_NARQZI0])

Return IIf(Empty(cArq), "Não localizado", Left(cArq, Max(Rat("/", cArq), Rat("\", cArq))))

/*/{Protheus.doc} fDerTit
Chamado 001021 - completa a linha da ocorrencia com as colunas da visao
analitica (posicoes T_SEQ a T_VLPEN):
- Classe S/P/E/D (fClasse), na posicao do antigo texto Processamento.
- Status operacional: nomes da V03 secao 12 a partir da tratativa
  (ZI1_XTRAT N/P/R/D, dominio mantido) e do codigo.
- Status financeiro: pelo codigo (ZI1_XCODST).
- Carteira bancaria: linha do arquivo, pos. 22-24 (CNAB 400 Bradesco, so
  banco 237); carteira CAOA: E1_XCONVEN do titulo.
- Valores: nominal (E1_VALOR); baixado no ERP (1/2); pendente = recebido
  ainda nao regularizado (nao encontrado, compensacao, pago nao baixado,
  baixa anterior aguardando RA - tratativa G).
@type    Static Function
@author  Wanderley M Silva
@since   01/12/2026
@param   aTit  , Array    , linha do titulo (alterada no proprio array)
@param   nSeq  , Numeric  , sequencia da ocorrencia no arquivo
@param   lBrad , Logical  , .T. = arquivo do banco 237 (le a carteira na linha)
@param   cCart , Character, E1_XCONVEN do titulo
@param   nVlNom, Numeric  , E1_VALOR do titulo
@param   cIni  , Character, classe inicial pela SEB (S/P/E ou vazio)
@return  Nil
@history 02/12/2026; Wanderley M Silva; Chamado 001021 - ocorrencia duplicada (4) aparece como Duplicado no processamento.
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - Onda 1 da V03: classe S/P/E/D, status operacional e financeiro com os nomes da V03, pendente pela regra da secao 16.
/*/
Static Function fDerTit(aTit, nSeq, lBrad, cCart, nVlNom, cIni)
	Local cCod   := AllTrim(aTit[T_XCODST])
	Local cTrat  := AllTrim(aTit[T_XTRAT])
	Local cCls   := fClasse(cCod, cTrat, cIni)	// Chamado 001021 - com a classe inicial da SEB
	Local lSemPd := (cCod == "0" .Or. cCod == "1" .Or. cCod == "2" .Or. cCod == "3" .Or. cCod == "4" .Or. cTrat == "R" .Or. cTrat == "D" .Or. cTrat == "V") .And. !(cTrat == "G")
	Local cLinha := ""
	// Chamado 001021 - Ajuste 09: liquidacao do Bradesco sem ID CNAB nao localizada (boleto avulso), ainda sem vinculo
	Local lAvul  := lBrad .And. Empty(StrTran(AllTrim(aTit[T_NUMTIT]), "0", "")) .And. aTit[T_VALREC] > 0 .And. ;
		(cCod == "5" .Or. cCod == "7") .And. (cTrat == "P" .Or. Empty(cTrat))

	If lBrad .And. aTit[T_RECZI1] > 0
		ZI1->(DbGoTo(aTit[T_RECZI1]))
		If !ZI1->(Eof())
			cLinha := ZI1->ZI1_LINHA
		EndIf
	EndIf

	AAdd(aTit, nSeq)
	AAdd(aTit, cCls)	// Chamado 001021 - T_CLASSE
	AAdd(aTit, fDescOper(cCod, cTrat, cCls, lAvul))
	AAdd(aTit, fDescFin(cCod, cTrat, aTit[T_VALREC]))
	AAdd(aTit, AllTrim(SubStr(cLinha, 22, 3)))
	AAdd(aTit, AllTrim(cCart))
	AAdd(aTit, AllTrim(aTit[T_OCORR]) + IIf(Empty(aTit[T_DESCOC]), "", " - " + aTit[T_DESCOC]))
	AAdd(aTit, nVlNom)
	// Chamado 001021 - G: a baixa foi anterior ao retorno (V03 secao 16: baixado 0, pendente = recebido)
	AAdd(aTit, IIf(((cCod == "1" .Or. cCod == "2") .And. !(cTrat == "G")) .Or. cTrat == "V", aTit[T_VALREC], 0))	// Chamado 001021 - Ajuste 09: V baixado
	AAdd(aTit, IIf(lSemPd, 0, aTit[T_VALREC]))

Return Nil

/*/{Protheus.doc} fDescOper
Chamado 001021 - status operacional da ocorrencia com os nomes da V03 (secao
12), sem mudar o dominio gravado do ZI1_XTRAT (N/P/R/D).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cCod , Character, ZI1_XCODST
@param   cTrat, Character, ZI1_XTRAT
@param   cCls , Character, classe S/P/E/D
@param   lAvul, Logical  , boleto avulso pendente de conciliacao bancaria
@return  Character, descricao
@history 10/12/2026; Wanderley M Silva; Chamado 001021 - Ajuste 09: boleto avulso (lAvul, B e V).
/*/
Static Function fDescOper(cCod, cTrat, cCls, lAvul)
	Default lAvul := .F.

	Do Case
		Case cTrat == "R"
			Return "Regularizado"
		Case cTrat == "D"
			Return "Desconsiderado"
		Case cTrat == "G"
			Return "Pendente de geração de RA"
		Case cTrat == "A"
			Return "Pendente de nova remessa"
		Case cTrat == "C"
			Return "Aguardando confirmação bancária"
		// Chamado 001021 - Ajuste 09: boleto avulso
		Case cTrat == "B"
			Return "Pendente de baixa avulsa"
		Case cTrat == "V"
			Return "Regularizado por baixa avulsa"
		Case lAvul
			Return "Pendente de conciliação bancária"
		Case cCls == "S" .Or. cCls == "D"
			Return "Sem necessidade de tratativa"
		Case cCod == "5"
			Return "Pendente de identificação"
		Case cCod == "6"
			Return "Pendente de compensação"
		Case cCod == "7"
			Return "Pendente de regularização"
	EndCase
Return "Pendente de análise"

/*/{Protheus.doc} fDescFin
Chamado 001021 - status financeiro da ocorrencia com os nomes da V03 (secao
12), pelo codigo gravado (ZI1_XCODST).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cCod  , Character, ZI1_XCODST
@param   cTrat , Character, ZI1_XTRAT
@param   nVlRec, Numeric  , ZI1_VALREC
@return  Character, descricao
/*/
Static Function fDescFin(cCod, cTrat, nVlRec)
	Do Case
		Case cCod == "4"
			Return "Sem novo efeito financeiro (duplicado)"
		Case cTrat == "G"
			Return "Baixado anteriormente"
		Case cTrat == "V"	// Chamado 001021 - Ajuste 09
			Return "Baixado (boleto avulso)"
		Case cCod == "1"
			Return "Baixado com crédito gerado"
		Case cCod == "2"
			Return "Baixado"
		Case cCod == "6"
			Return "Aguardando compensação"
		Case cCod == "7" .Or. (cCod == "5" .And. nVlRec > 0)
			Return "Não efetivado"
	EndCase
Return "Sem efeito financeiro"

/*/{Protheus.doc} fDtHr
Chamado 001021 - data e hora em uma coluna (dd/mm/aaaa hh:mm:ss).
@type    Static Function
@author  Wanderley M Silva
@since   01/12/2026
@param   xData, Undefined, data (texto AAAAMMDD ou data)
@param   cHora, Character, hora
@return  Character, data e hora, ou vazio
/*/
Static Function fDtHr(xData, cHora)
	Local dData := fData(xData)
Return IIf(Empty(dData), "", DtoC(dData) + " " + AllTrim(cValToChar(cHora)))

/*/{Protheus.doc} fTpProc
Chamado 001021 - descricao do tipo de processamento (ZI0_TPPROC).
@type    Static Function
@author  Wanderley M Silva
@since   01/12/2026
@param   cTipo, Character, A = automatico (Schedule); M = manual
@return  Character, descricao
/*/
Static Function fTpProc(cTipo)
	cTipo := AllTrim(cValToChar(cTipo))
Return IIf(cTipo == "A", "Automático", IIf(cTipo == "M", "Manual", ""))

/*/{Protheus.doc} fTpOrig
Chamado 001021 (AJ06) - tipo do processamento: ZI0_TPPROC ou, no cabecalho
gravado antes do campo, pelo usuario da FI0 (FI0_USU = RetCodUsr(), vazio
na execucao pelo Schedule - padrao:FINA200.PRX:3742).
@type    Static Function
@author  Wanderley M Silva
@since   02/12/2026
@param   cTipo, Character, ZI0_TPPROC
@param   cUsu , Character, FI0_USU
@return  Character, A = automatico; M = manual
/*/
Static Function fTpOrig(cTipo, cUsu)
	cTipo := AllTrim(cValToChar(cTipo))
	If Empty(cTipo)
		cTipo := IIf(Empty(AllTrim(cValToChar(cUsu))), "A", "M")
	EndIf
Return cTipo

/*/{Protheus.doc} fExecutor
Chamado 001021 (AJ06) - quem executou: auto.job (FINA205) no automatico ou
o nome do usuario da FI0 no manual. O tipo continua em coluna propria.
@type    Static Function
@author  Wanderley M Silva
@since   02/12/2026
@param   cTipo, Character, A = automatico; M = manual
@param   cUsu , Character, FI0_USU (codigo do usuario)
@return  Character, executor
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - automatico como "auto.job (FINA205)" (V03 secao 5; antes job.auto).
/*/
Static Function fExecutor(cTipo, cUsu)
	Local cNome := ""

	cUsu := AllTrim(cValToChar(cUsu))
	If cTipo == "A" .Or. Empty(cUsu)
		Return "auto.job (FINA205)"	// Chamado 001021 - identificador do V03 (secao 5)
	EndIf
	cNome := AllTrim(UsrRetName(cUsu))

Return IIf(Empty(cNome), cUsu, cNome)

/*/{Protheus.doc} fData
Chamado 001021 - data vinda da consulta (texto AAAAMMDD ou data).
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@param   xVal, Undefined, valor da coluna
@return  Date, data (vazia se nao informada)
/*/
Static Function fData(xVal)
	If ValType(xVal) == "D"
		Return xVal
	EndIf
Return STOD(AllTrim(cValToChar(xVal)))

/*/{Protheus.doc} fDescSt
Chamado 001021 - descricao do ZI1_XCODST.
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@param   cCod, Character, ZI1_XCODST
@return  Character, descricao
/*/
Static Function fDescSt(cCod)
	Local aDesc := {"Entrada confirmada / sem efeito", "Baixado com crédito (NCC)", "Baixado sem crédito", ;
		"Rejeitado", "Duplicado", "Não encontrado", "Aguardando compensação", ;
		"Pago no banco, não baixado"}
	Local nPos  := 0

	If Len(AllTrim(cCod)) == 1 .And. IsDigit(cCod)
		nPos := Val(cCod) + 1
	EndIf

Return IIf(nPos >= 1 .And. nPos <= Len(aDesc), aDesc[nPos], IIf(Empty(cCod), "Sem classificação", cCod))

/*/{Protheus.doc} fDescTrat
Chamado 001021 - descricao do ZI1_XTRAT.
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@param   cTrat, Character, ZI1_XTRAT
@return  Character, descricao
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - G, A e C (dominio complementado, aprovado pelo Eder).
/*/
Static Function fDescTrat(cTrat)
	Do Case
		Case cTrat == "N"
			Return "Não exige"
		Case cTrat == "P"
			Return "Pendente"
		Case cTrat == "R"
			Return "Regularizado"
		Case cTrat == "D"
			Return "Desconsiderado"
		// Chamado 001021 - dominio complementado (Eder 03/12/2026)
		Case cTrat == "G"
			Return "Pendente de geração de RA"
		Case cTrat == "A"
			Return "Pendente de nova remessa"
		Case cTrat == "C"
			Return "Aguardando confirmação bancária"
		// Chamado 001021 - Ajuste 09: boleto avulso
		Case cTrat == "B"
			Return "Pendente de baixa avulsa"
		Case cTrat == "V"
			Return "Regularizado por baixa avulsa"
	EndCase
Return ""

/*/{Protheus.doc} fCarteira
Chamado 001021 - carteira com a descricao da SX5 XQ (MIT: carteiras de
cobranca na SX5 XQ; a PZ e a tabela de bloqueio).
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@param   cCart, Character, E1_XCONVEN
@return  Character, "codigo - descricao"
/*/
Static Function fCarteira(cCart)
	Local cDesc := ""

	cCart := AllTrim(cCart)
	If Empty(cCart)
		Return ""
	EndIf

	cDesc := AllTrim(Posicione("SX5", 1, xFilial("SX5") + "XQ" + cCart, "X5_DESCRI"))

Return cCart + IIf(Empty(cDesc), "", " - " + cDesc)

/*/{Protheus.doc} fMontaHead
Monta as colunas das grids.
@type    Static Function
@author  Nao identificado (fonte original sem cabecalho)
@param   cOption, Character, MASTER / TITULOS
@return  Array, cabecalho das colunas
@history 25/11/2026; Wanderley M Silva; Chamado 001021 - GetSX3Cache no lugar de TamSX3; colunas novas na grid de titulos.
@history 01/12/2026; Wanderley M Silva; Chamado 001021 - grid de jobs com arquivo, banco, carteira e quantidades.
@history 01/12/2026; Wanderley M Silva; Chamado 001021 - visao analitica na ordem do prototipo V02; [7] = posicao da coluna no array (usada tambem no Exportar).
@history 02/12/2026; Wanderley M Silva; Chamado 001021 - carteiras CAOA e no banco lado a lado (AJ07) e coluna Executado por (AJ06).
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - coluna ID Integracao depois do ID CNAB (pedido do Eder; 40 colunas na analitica).
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - Onda 1 da V03: ordem exata do V06 (sintetica 23 colunas com selecao e legenda; analitica 39 com a legenda); sai a grid de arquivos (DETAIL); dado pela fCel (grid vazia).
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - V04 secao 7: campo 41 Arquivo de Retorno (ultima coluna da analitica; entra na busca e no Exportar ZI1).
/*/
Static Function fMontaHead(cOption)
Local nAtual
Local aHeadAux := {}
Local oColumn
// Chamado 001021 - coluna x posicao na linha do arquivo (visao sintetica, V06 colunas 03 a 23)
Local aPosMas  := {M_FIL4, M_NARQ, M_BANCO, M_AGE, M_CTA, M_CART, M_DHREC, M_DHPRC, M_TPPROC, M_EXEC, ;
                   M_QTDTIT, M_QTDOCO, M_QTDSUC, M_QTDERR, M_QTDPEN, M_QTDDUP, M_VLLIQ, M_VLBX, M_VLRA, M_VLPEN, M_DIR}
// Chamado 001021 - coluna x posicao na linha da ocorrencia (visao analitica, V06 colunas 02 a 39 e ID Integracao depois do ID CNAB)
Local aPosTit  := {T_SEQ, T_OPER, T_FIN, T_CARCAO, T_CARBCO, T_FIL4, T_FILORI, 16, 17, 18, 19, ;
                   T_TPCAOA, T_NATUR, T_ATRIB, T_REFER, T_FORMA, T_RAZAO, 20, 21, T_CGC, 2, T_NUMBOR, T_DTREM, ;
                   T_NUMTIT, T_INTEG, T_INSTR, T_OCODES, 3, 15, T_VLNOM, T_VALREC, T_VLBX, T_VLRA, T_VLPEN, 10, 11, 12, 14, T_MSG, T_ARQ}
Local nPosCol  := 0

//[1] - Campo
//[2] - Titulo
//[3] - Tipo
//[4] - Tamanho
//[5] - Decimais
//[6] - Mascara
//[7] - Posicao no array da grid (Chamado 001021)

IF cOption = "MASTER"
    // Chamado 001021 - visao sintetica (V06): selecao e legenda sao as duas primeiras colunas
    aAdd(aHeadAux, {"M_FIL4"  , "Filial"                 , "C",  4, 0, ""})
    aAdd(aHeadAux, {"M_NARQ"  , "Arquivo de Retorno"     , "C", 30, 0, ""})
    aAdd(aHeadAux, {"M_BANCO" , "Banco"                  , "C",  3, 0, ""})
    aAdd(aHeadAux, {"M_AGE"   , "Agência"                , "C",  5, 0, ""})
    aAdd(aHeadAux, {"M_CTA"   , "Conta"                  , "C", 12, 0, ""})
    aAdd(aHeadAux, {"M_CART"  , "Carteira CAOA"          , "C", 20, 0, ""})
    aAdd(aHeadAux, {"M_DHREC" , "Data/Hora Recebimento"  , "C", 19, 0, ""})
    aAdd(aHeadAux, {"M_DHPRC" , "Data/Hora Processamento", "C", 19, 0, ""})
    aAdd(aHeadAux, {"M_TPPROC", "Tipo Processamento"     , "C", 10, 0, ""})
    aAdd(aHeadAux, {"M_EXEC"  , "Executado por"          , "C", 25, 0, ""})
    aAdd(aHeadAux, {"M_QTDTIT", "Qtd. Títulos"           , "N",  6, 0, "@E 999999"})
    aAdd(aHeadAux, {"M_QTDOCO", "Qtd. Ocorrências"       , "N",  6, 0, "@E 999999"})
    aAdd(aHeadAux, {"M_QTDSUC", "Sucesso"                , "N",  6, 0, "@E 999999"})
    aAdd(aHeadAux, {"M_QTDERR", "Erros"                  , "N",  6, 0, "@E 999999"})
    aAdd(aHeadAux, {"M_QTDPEN", "Pendências"             , "N",  6, 0, "@E 999999"})
    aAdd(aHeadAux, {"M_QTDDUP", "Duplicados"             , "N",  6, 0, "@E 999999"})
    aAdd(aHeadAux, {"M_VLLIQ" , "Valor Liquidado"        , "N", 14, 2, "@E 999,999,999.99"})
    aAdd(aHeadAux, {"M_VLBX"  , "Valor Baixado"          , "N", 14, 2, "@E 999,999,999.99"})
    aAdd(aHeadAux, {"M_VLRA"  , "Valor RA"               , "N", 14, 2, "@E 999,999,999.99"})
    aAdd(aHeadAux, {"M_VLPEN" , "Valor Pendente"         , "N", 14, 2, "@E 999,999,999.99"})
    aAdd(aHeadAux, {"M_DIR"   , "Diretório do arquivo"   , "C", 60, 0, ""})
ELSEIF cOption = "TITULOS"
    // Chamado 001021 - visao analitica na ordem do V06 (a legenda e a primeira coluna); campos da SE1 com tamanho e mascara do SX3
    aAdd(aHeadAux, {"T_SEQ"    , "Sequencial"           , "N",  5, 0, "@E 99999"})
    aAdd(aHeadAux, {"T_OPER"   , "Status Operacional"   , "C", 30, 0, ""})
    aAdd(aHeadAux, {"T_FIN"    , "Status Financeiro"    , "C", 30, 0, ""})
    aAdd(aHeadAux, {"T_CARCAO" , "Carteira CAOA"        , "C",  3, 0, ""})
    aAdd(aHeadAux, {"T_CARBCO" , "Carteira Bancária"    , "C",  3, 0, ""})
    aAdd(aHeadAux, {"T_FIL4"   , "Filial"               , "C",  4, 0, ""})
    aAdd(aHeadAux, fColTit("E1_FILORIG", "Filial Origem"))
    aAdd(aHeadAux, fColTit("ZI1_PREFIX", "Prefixo"))
    aAdd(aHeadAux, fColTit("ZI1_NUM"   , "Número"))
    aAdd(aHeadAux, fColTit("ZI1_PARCEL", "Parcela"))
    aAdd(aHeadAux, fColTit("ZI1_TPTIT" , "Tipo Título"))
    aAdd(aHeadAux, fColTit("E1_XTPSAP" , "Tipo CAOA"))
    aAdd(aHeadAux, fColTit("E1_NATUREZ", "Natureza"))
    aAdd(aHeadAux, fColTit("E1_XNUMATR", "Atribuição"))
    aAdd(aHeadAux, fColTit("E1_XREFER" , "Referência"))
    aAdd(aHeadAux, fColTit("E1_XFORMA" , "Forma de Recebimento"))
    aAdd(aHeadAux, fColTit("E1_XCODRAZ", "Razão Especial"))
    aAdd(aHeadAux, {"T_CLILOJA", "Cliente/Loja"         , "C", 15, 0, "@!"})
    aAdd(aHeadAux, {"T_NOMECLI", "Nome Cliente"         , "C", 40, 0, "@!"})
    aAdd(aHeadAux, {"T_CGC"    , "CPF/CNPJ"             , "C", 18, 0, ""})
    aAdd(aHeadAux, {"T_NSNUM"  , "Nosso Número"         , "C", 20, 0, ""})
    aAdd(aHeadAux, fColTit("E1_NUMBOR" , "Número Borderô"))
    aAdd(aHeadAux, {"T_DTREM"  , "Data Últ. Remessa"    , "D",  8, 0, ""})
    aAdd(aHeadAux, {"T_IDCNAB" , "ID CNAB"              , "C", 20, 0, ""})
    aAdd(aHeadAux, fColTit("E1_XINTEG" , "ID Integração"))	// Chamado 001021 - pedido do Eder 03/12/2026
    aAdd(aHeadAux, {"T_INSTR"  , "Últ. Instr. Remessa"  , "C", 30, 0, ""})
    aAdd(aHeadAux, {"T_OCODES" , "Ocorrência"           , "C", 45, 0, ""})
    aAdd(aHeadAux, {"T_DTOCO"  , "Data Ocorrência"      , "D",  8, 0, ""})
    aAdd(aHeadAux, {"T_DTCRED" , "Data Crédito"         , "D",  8, 0, ""})
    aAdd(aHeadAux, {"T_VLNOM"  , "Valor Nominal"        , "N", 14, 2, "@E 999,999,999.99"})
    aAdd(aHeadAux, {"T_VLREC"  , "Valor Recebido"       , "N", 14, 2, "@E 999,999,999.99"})
    aAdd(aHeadAux, {"T_VLBX"   , "Valor Baixado"        , "N", 14, 2, "@E 999,999,999.99"})
    aAdd(aHeadAux, {"T_VLRA"   , "Valor RA Gerado"      , "N", 14, 2, "@E 999,999,999.99"})
    aAdd(aHeadAux, {"T_VLPEN"  , "Valor Pendente"       , "N", 14, 2, "@E 999,999,999.99"})
    aAdd(aHeadAux, fColTit("ZI1_DESPES", "Despesa"))
    aAdd(aHeadAux, fColTit("ZI1_JUROS" , "Juros"))
    aAdd(aHeadAux, fColTit("ZI1_MULTA" , "Multa"))
    aAdd(aHeadAux, fColTit("ZI1_ABATIM", "Abatimento"))
    aAdd(aHeadAux, {"T_MSG"    , "Mensagem"             , "C", 80, 0, ""})
    aAdd(aHeadAux, {"T_ARQ"    , "Arquivo de Retorno"   , "C", 30, 0, ""})	// Chamado 001021 - V04 secao 7: campo 41
ENDIF

For nAtual := 1 To Len(aHeadAux)
    // Chamado 001021 - posicao da coluna no array da grid
    nPosCol := IIf(cOption = "MASTER", aPosMas[nAtual], aPosTit[nAtual])
    aAdd(aHeadAux[nAtual], nPosCol)

    oColumn := FWBrwColumn():New()
    oColumn:SetTitle(aHeadAux[nAtual][2])
    oColumn:SetType(aHeadAux[nAtual][3])
    oColumn:SetSize(aHeadAux[nAtual][4])
    oColumn:SetDecimal(aHeadAux[nAtual][5])
    oColumn:SetPicture(aHeadAux[nAtual][6])
    // Chamado 001021 - dado pela fCel: protege a grid vazia (nenhum arquivo marcado ou filtro sem resultado)
    oColumn:SetData(fBlkCel(IIf(cOption = "MASTER", "M", "T"), nPosCol))

    IF cOption = "MASTER"
        oFwBrwMaster:SetColumns({oColumn})
    ELSE
        oFwBrwTits:SetColumns({oColumn})
    ENDIF
Next

Return aHeadAux

/*/{Protheus.doc} fColTit
Chamado 001021 - coluna do dicionario (tamanho e mascara do SX3) com o titulo
do prototipo V06.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cCampo , Character, campo
@param   cTitulo, Character, titulo da coluna
@return  Array, {campo, titulo, tipo, tamanho, decimais, picture}
/*/
Static Function fColTit(cCampo, cTitulo)
	Local aCol := fColSX3(cCampo)

	aCol[2] := cTitulo

Return aCol

/*/{Protheus.doc} fColSX3
Chamado 001021 - coluna a partir do dicionario (GetSX3Cache).
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@param   cCampo, Character, campo
@return  Array, {campo, titulo, tipo, tamanho, decimais, picture}
/*/
Static Function fColSX3(cCampo)
	Local cAlias := Left(cCampo, At("_", cCampo) - 1)

	If Len(cAlias) == 2
		cAlias := "S" + cAlias
	EndIf

Return {cCampo, AllTrim(GetSX3Cache(cCampo, "X3_TITULO")), GetSX3Cache(cCampo, "X3_TIPO"), ;
        GetSX3Cache(cCampo, "X3_TAMANHO"), GetSX3Cache(cCampo, "X3_DECIMAL"), PesqPict(cAlias, cCampo)}

/*/{Protheus.doc} OpenTxt
Abrir Arquivo Retorno do arquivo em foco (V03 secao 5): dados do arquivo
(nome, caminho, banco, agencia, conta, subconta, IDs, processamento, usuario,
duracao), tentativas de processamento (FI0) e o conteudo original em modo
leitura, lido no servidor.
@type    Static Function
@author  Nao identificado (fonte original sem cabecalho)
@history 25/11/2026; Wanderley M Silva; Chamado 001021 - localiza o arquivo pelas pastas da SEE (EE_BKPREC/EE_INCREC; a FINA205 move o arquivo), em vez da pasta fixa /cnabs/ (o backup do xFina200 era /cnab/).
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - Onda 1 da V03: detalhes, tentativas (FI0) e conteudo em modo leitura (FWFileReader no servidor), no lugar da copia para a estacao.
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - V04 secao 3: copia o original para a estacao e abre no programa associado (U_C68ENTRG); sem copia, mostra os detalhes (fDetArq), que tambem abrem no duplo clique.
/*/
Static Function OpenTxt()
Local aJob      := fJobAtu()
Local cArqSrv   := ""
Local cFalha    := ""
Local nA        := 0
Local nOk       := 0

If Empty(aJob)
    FWAlertWarning("Posicione um arquivo na visão sintética.", "FEBA")
    Return
EndIf
// Chamado 001021 - Onda 2 da V03: arquivo no RECEBIDO ainda nao processado (linha virtual)
If Empty(aJob[M_ARQS]) .Or. !FindFunction("U_C68ENTRG")
    fDetArq()
    Return
EndIf

// Chamado 001021 - V04: o original vai para a estacao (somente copia; o arquivo do servidor nao muda)
For nA := 1 To Len(aJob[M_ARQS])
    cArqSrv := fArqRet(aJob[M_ARQS][nA][A_BCO], aJob[M_ARQS][nA][A_AGE], aJob[M_ARQS][nA][A_CTA], aJob[M_ARQS][nA][A_ARQ], aJob[M_ARQS][nA][A_NARQZI0])
    If !Empty(cArqSrv) .And. U_C68ENTRG(cArqSrv, .T.)
        nOk++
    Else
        cFalha += AllTrim(aJob[M_ARQS][nA][A_ARQ]) + IIf(Empty(cArqSrv), " (não localizado no servidor)", " (falha na cópia)") + CRLF
    EndIf
Next nA

If !Empty(cFalha)
    FWAlertWarning("Não foi possível abrir na estação:" + CRLF + cFalha + CRLF + "Os detalhes do arquivo serão exibidos.", "FEBA")
    fDetArq()
EndIf

Return

/*/{Protheus.doc} fDetArq
Detalhes do arquivo em foco (V03 secao 5): dados do arquivo (nome, caminho,
banco, agencia, conta, subconta, IDs, processamento, usuario, duracao),
tentativas de processamento (FI0) e o conteudo original em modo leitura.
Chamado 001021 - V04: duplo clique no arquivo da visao sintetica.
@type    Static Function
@author  Wanderley M Silva
@since   04/12/2026
@return  Nil
/*/
Static Function fDetArq()
Local aJob      := fJobAtu()
Local aArq      := {}
Local aSEE      := {}
Local cArqSrv   := ""
Local cTxt      := ""
Local cAliasQry := ""
Local cQuery    := ""
Local nA        := 0
Local oFileRd

If Empty(aJob)
    FWAlertWarning("Posicione um arquivo na visão sintética.", "FEBA")
    Return
EndIf
// Chamado 001021 - Onda 2 da V03: arquivo no RECEBIDO ainda nao processado (linha virtual)
If Empty(aJob[M_ARQS])
    fArqPend(aJob)
    Return
EndIf

cTxt := "Cabeçalho FEBA (ZI0_ID): " + AllTrim(aJob[1]) + "   Situação: " + fDescSit(aJob[M_STATUS]) + CRLF
cTxt += "Processamento: " + aJob[M_DHPRC] + "   Tipo: " + aJob[M_TPPROC] + "   Executado por: " + aJob[M_EXEC] + ;
        "   Duração: " + AllTrim(cValToChar(aJob[5])) + CRLF

For nA := 1 To Len(aJob[M_ARQS])
    aArq    := aJob[M_ARQS][nA]
    aSEE    := fSEE(aArq[A_BCO], aArq[A_AGE], aArq[A_CTA])
    cArqSrv := fArqRet(aArq[A_BCO], aArq[A_AGE], aArq[A_CTA], aArq[A_ARQ], aArq[A_NARQZI0])

    cTxt += CRLF + Replicate("=", 80) + CRLF
    cTxt += "Arquivo: " + AllTrim(aArq[A_ARQ]) + "   ID do arquivo (FI0_IDARQ): " + AllTrim(aArq[A_IDARQ]) + CRLF
    cTxt += "Caminho: " + IIf(Empty(cArqSrv), "não localizado nas pastas da conta (entrada, backup, inconsistências) nem em /cnab/", cArqSrv) + CRLF
    cTxt += "Banco / Agência / Conta / Subconta: " + AllTrim(aArq[A_BCO]) + " / " + AllTrim(aArq[A_AGE]) + " / " + ;
            AllTrim(aArq[A_CTA]) + " / " + IIf(Empty(aSEE), "-", AllTrim(aSEE[4])) + CRLF

    // Tentativas de processamento do arquivo (uma FI0 por filial/sequencia)
    cTxt += "Tentativas de processamento (FI0):" + CRLF
    cQuery := "SELECT FI0_FILIAL, FI0_SEQ, FI0_DTPRC, FI0_HRPRC, FI0_USU FROM " + RetSqlName("FI0") + " "
    cQuery += " WHERE FI0_IDARQ = '" + aArq[A_IDARQ] + "' AND D_E_L_E_T_ = ' ' "
    cQuery += " ORDER BY R_E_C_N_O_ "
    cAliasQry := GetNextAlias()
    MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
    While (cAliasQry)->(!EoF())
        cTxt += "  Filial " + AllTrim((cAliasQry)->FI0_FILIAL) + "  Seq. " + AllTrim((cAliasQry)->FI0_SEQ) + "  " + ;
                DtoC(fData((cAliasQry)->FI0_DTPRC)) + " " + AllTrim((cAliasQry)->FI0_HRPRC) + "  " + ;
                fExecutor(fTpOrig("", (cAliasQry)->FI0_USU), (cAliasQry)->FI0_USU) + CRLF
        (cAliasQry)->(DbSkip())
    EndDo
    (cAliasQry)->(DbCloseArea())

    If !Empty(cArqSrv)
        oFileRd := FWFileReader():New(cArqSrv)
        If oFileRd:Open()
            cTxt += CRLF + "Conteúdo do arquivo (somente leitura):" + CRLF + oFileRd:FullRead() + CRLF
            oFileRd:Close()
        Else
            cTxt += CRLF + "Não foi possível abrir o arquivo " + cArqSrv + "." + CRLF
        EndIf
    EndIf
Next nA

fMostraTxt("Arquivo de Retorno - " + AllTrim(aJob[M_NARQ]), cTxt)

Return

/*/{Protheus.doc} fSEE
Chamado 001021 - parametros de banco (SEE) da conta do arquivo.
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@param   cBco, Character, banco
@param   cAge, Character, agencia
@param   cCta, Character, conta
@return  Array, {EE_CODIGO, EE_AGENCIA, EE_CONTA, EE_SUBCTA, EE_CFGREC, EE_CNABRC, EE_BKPREC, EE_INCREC, EE_DIRREC} (vazio se nao achar)
/*/
Static Function fSEE(cBco, cAge, cCta)
	Local cAliasQry := GetNextAlias()
	Local cQuery    := ""
	Local lIncRec   := SEE->(FieldPos("EE_INCREC")) > 0
	Local aRet      := {}

	cQuery := "SELECT EE_CODIGO, EE_AGENCIA, EE_CONTA, EE_SUBCTA, EE_CFGREC, EE_CNABRC, EE_BKPREC, EE_DIRREC, "
	cQuery += IIf(lIncRec, "EE_INCREC ", "' ' EE_INCREC ")
	cQuery += "  FROM " + RetSqlName("SEE") + " "
	cQuery += " WHERE D_E_L_E_T_ = ' ' "
	cQuery += "   AND EE_FILIAL = '" + xFilial("SEE") + "' "
	cQuery += "   AND TRIM(EE_CODIGO) = '"  + AllTrim(cBco) + "' "
	cQuery += "   AND TRIM(EE_AGENCIA) = '" + AllTrim(cAge) + "' "
	cQuery += "   AND TRIM(EE_CONTA) = '"   + AllTrim(cCta) + "' "
	cQuery += " ORDER BY CASE WHEN EE_RETAUT IN ('1','3') THEN 0 ELSE 1 END, EE_SUBCTA "

	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
	If (cAliasQry)->(!EoF())
		aRet := {(cAliasQry)->EE_CODIGO, (cAliasQry)->EE_AGENCIA, (cAliasQry)->EE_CONTA, (cAliasQry)->EE_SUBCTA, ;
			(cAliasQry)->EE_CFGREC, (cAliasQry)->EE_CNABRC, AllTrim((cAliasQry)->EE_BKPREC), ;
			AllTrim((cAliasQry)->EE_INCREC), AllTrim((cAliasQry)->EE_DIRREC)}
	EndIf
	(cAliasQry)->(DbCloseArea())

Return aRet

/*/{Protheus.doc} fArqRet
Chamado 001021 - caminho do arquivo de retorno no servidor. A FINA205 copia
o arquivo para EE_BKPREC (ou EE_INCREC, com inconsistencia) e apaga o
original (padrao:FINA205.PRW:218-242). Ordem: caminho completo gravado
no ZI0_NARQ (ZI0 do xFina200), backup, inconsistencias, entrada, /cnab/.
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@param   cBco    , Character, banco
@param   cAge    , Character, agencia
@param   cCta    , Character, conta
@param   cNomeArq, Character, FI0_ARQ (somente o nome)
@param   cNArqZI0, Character, ZI0_NARQ
@return  Character, caminho no servidor (vazio se nao achar)
/*/
Static Function fArqRet(cBco, cAge, cCta, cNomeArq, cNArqZI0)
	Local aSEE   := fSEE(cBco, cAge, cCta)
	Local aCand  := {}
	Local lUnix  := IsSrvUnix()
	Local cArq   := ""
	Local nX     := 0

	cNomeArq := AllTrim(cNomeArq)
	cNArqZI0 := AllTrim(cNArqZI0)

	If ("/" $ cNArqZI0 .Or. "\" $ cNArqZI0)
		aAdd(aCand, cNArqZI0)
	EndIf

	If !Empty(aSEE)
		aAdd(aCand, fBarra(aSEE[7], lUnix) + cNomeArq)
		aAdd(aCand, fBarra(aSEE[8], lUnix) + cNomeArq)
		aAdd(aCand, fBarra(aSEE[9], lUnix) + cNomeArq)
	EndIf
	aAdd(aCand, fBarra("/cnab/", lUnix) + cNomeArq)

	For nX := 1 To Len(aCand)
		If !Empty(aCand[nX]) .And. Len(aCand[nX]) > Len(cNomeArq) .And. File(aCand[nX])
			cArq := aCand[nX]
			Exit
		EndIf
	Next nX

Return cArq

/*/{Protheus.doc} fBarra
Chamado 001021 - normaliza as barras da pasta e garante a barra final (mesmo
tratamento da FINA205, padrao:FINA205.PRW:145-153).
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@param   cDir , Character, pasta
@param   lUnix, Logical  , servidor Unix
@return  Character, pasta normalizada (vazio se cDir vazio)
/*/
Static Function fBarra(cDir, lUnix)
	cDir := AllTrim(cDir)
	If Empty(cDir)
		Return ""
	EndIf
	If lUnix
		cDir := StrTran(cDir, "\", "/")
		cDir += IIf(Right(cDir, 1) == "/", "", "/")
	Else
		cDir := StrTran(cDir, "/", "\")
		cDir += IIf(Right(cDir, 1) == "\", "", "\")
	EndIf
Return cDir

/*/{Protheus.doc} fExpZI0
Chamado 001021 - Exportar ZI0 (V03 secao 5): arquivos marcados e visiveis, na
ordem das colunas da visao sintetica, com a legenda em texto (sem a selecao).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Nil
/*/
Static Function fExpZI0()
	Local aLin := {}

	AEval(aJobVis, {|x| IIf(fMarcado(x[1]), AAdd(aLin, x), Nil)})
	If Empty(aLin)
		FWAlertWarning("Marque ao menos um arquivo na visão sintética para exportar.", "FEBA")
		Return Nil
	EndIf

	fExpPla("Sintetica", aColJobs, aLin, {|x| fDescSit(x[M_STATUS])})

Return Nil

/*/{Protheus.doc} fExpZI1
Chamado 001021 - Exportar ZI1 (V03 secao 16): ocorrencias exibidas na visao
analitica (com o filtro aplicado), nas colunas da grid (39 do V06 e o ID
Integracao), legenda em texto.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Nil
/*/
Static Function fExpZI1()

	If Empty(aTitVis)
		FWAlertWarning("Não há ocorrências exibidas para exportar.", "FEBA")
		Return Nil
	EndIf

	fExpPla("Ocorrencias", aColTits, aTitVis, {|x| fDescCls(x[T_CLASSE])})

Return Nil

/*/{Protheus.doc} fExpPla
Exporta linhas de uma grid para o Excel (FWMsExcel), com a legenda em texto na
primeira coluna. Codigos vao como texto (preserva zeros a esquerda).
@type    Static Function
@author  Nao identificado (fonte original sem cabecalho - antiga ExpDet)
@param   cNome  , Character, nome da planilha
@param   aHeader, Array    , colunas da grid ([7] = posicao na linha)
@param   aLinhas, Array    , linhas a exportar
@param   bLeg   , Block    , descricao da legenda da linha
@return  Nil
@history 25/11/2026; Wanderley M Silva; Chamado 001021 - opcao arquivo selecionado ou todos os arquivos filtrados; datas ja vem como data; verifica se o Excel esta instalado.
@history 01/12/2026; Wanderley M Silva; Chamado 001021 - opcao visao sintetica; colunas pela posicao no array (aHeader[n][7]).
@history 02/12/2026; Wanderley M Silva; Chamado 001021 - com filtro de titulos ativo, opcao Filtrados (so os titulos exibidos na grid).
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - Onda 1 da V03: vira rotina comum do Exportar ZI0 (arquivos marcados) e do Exportar ZI1 (ocorrencias exibidas); sem a pergunta de opcao.
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - V04: .xlsx real pela U_C68XLSX (F0121308); sem ela, o XML como antes.
/*/
Static Function fExpPla(cNome, aHeader, aLinhas, bLeg)
Local nX       := 0
Local nY       := 0
Local nTipo    := 0
Local aRow     := {}
Local aCab     := {"Legenda"}
Local aTip     := {"C"}
Local aXls     := {}
Local cArquivo := GetTempPath() + GetNextAlias() + '.xml'
Local oFWMsExcel
Local oExcel

// Chamado 001021 - V04: Excel .xlsx (FWMsExcelXlsx), entregue na estacao (SmartClient ou WebApp)
If FindFunction("U_C68XLSX")
    AEval(aHeader, {|x| AAdd(aCab, x[2]), AAdd(aTip, x[3])})
    For nY := 1 To Len(aLinhas)
        aRow := {Eval(bLeg, aLinhas[nY])}
        AEval(aHeader, {|x| AAdd(aRow, aLinhas[nY][x[7]])})
        AAdd(aXls, aRow)
    Next nY
    U_C68XLSX(cNome, aCab, aTip, aXls)
    Return
EndIf

oFWMsExcel := FWMSExcel():New()
oFWMsExcel:AddworkSheet(cNome)
oFWMsExcel:AddTable(cNome, cNome)
oFWMsExcel:AddColumn(cNome, cNome, "Legenda", 1, 1)
For nX := 1 to Len(aHeader)
    nTipo := IIF(aHeader[nX][3] == "N", 2, 1) //1 = Texto, 2 = Numérico
    oFWMsExcel:AddColumn(cNome, cNome, aHeader[nX][2], nTipo, nTipo)
Next

For nY := 1 To Len(aLinhas)
    aRow := {Eval(bLeg, aLinhas[nY])}
    For nX := 1 to Len(aHeader)
        aAdd(aRow, fExcVal(aLinhas[nY][aHeader[nX][7]]))
    Next
    oFWMsExcel:AddRow(cNome, cNome, aRow)
Next

oFWMsExcel:Activate()
oFWMsExcel:GetXMLFile(cArquivo)

If ApOleClient("MsExcel")
    oExcel := MsExcel():New()             //Abre uma nova conexão com Excel
    oExcel:WorkBooks:Open(cArquivo)     //Abre uma planilha
    oExcel:SetVisible(.T.)                 //Visualiza a planilha
    oExcel:Destroy()
    FreeObj(oExcel)
Else
    FWAlertInfo("Excel não encontrado nesta estação. Arquivo gerado em: " + cArquivo, "FEBA")
EndIf

FreeObj(oFWMsExcel)
Return

/*/{Protheus.doc} fExcVal
Chamado 001021 - valor da celula para o Excel (data em texto).
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@param   xVal, Undefined, valor
@return  Undefined, valor convertido
/*/
Static Function fExcVal(xVal)
	If ValType(xVal) == "D"
		Return DtoC(xVal)
	EndIf
Return xVal

/*/{Protheus.doc} fDescSit
Chamado 001021 - descricao da situacao do arquivo (ZI0_STATUS), a mesma
da legenda da visao sintetica.
@type    Static Function
@author  Wanderley M Silva
@since   01/12/2026
@param   cSit, Character, S / R / E / D
@return  Character, descricao
@history 02/12/2026; Wanderley M Silva; Chamado 001021 - nomes da legenda do AJ03 (ajustes V01 do Eder).
/*/
Static Function fDescSit(cSit)
	cSit := AllTrim(cValToChar(cSit))
	// Chamado 001021 - Onda 2 da V03: 0 = no RECEBIDO, ainda nao processado; 1 = em processamento
	If cSit == "0" .Or. cSit == "1"
		Return IIf(cSit == "0", "Pendente de processamento", "Em processamento")
	EndIf
Return IIf(cSit == "S", "Processado com sucesso", IIf(cSit == "R", "Processado com ressalvas", IIf(cSit == "E", "Erro de processamento", IIf(cSit == "D", "Arquivo duplicado", ""))))

/*/{Protheus.doc} fHistZ20
Chamado 001021 - historico do titulo no controle bancario (Z20): status,
instrucao e log, pelo IDCNAB da linha (Z20_IDCNAB = ZI1_NUMTIT).
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@param   lSoTxt, Logical, .T. so devolve o texto (aba Remessa Bancaria dos Detalhes do Titulo)
@return  Character, texto (com lSoTxt)
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - V04 secao 8: texto reaproveitado nos Detalhes do Titulo; arquivo de remessa no texto.
/*/
Static Function fHistZ20(lSoTxt)
	Local aTit      := fTitAtu()
	Local aAreaZ20  := {}
	Local cAliasQry := ""
	Local cQuery    := ""
	Local cIdCnab   := ""
	Local cTxt      := ""
	Local aStatus   := {"Pendente", "Borderô gerado", "CNAB gerado", "Registrado banco", "Ocorrência", ;
		"Encerrado", "Aguardando cancelamento/prorrogação", "Aguardando compensação", "Erro"}
	Local nSt       := 0

	Default lSoTxt := .F.

	If Empty(aTit)
		Return ""
	EndIf

	cIdCnab := AllTrim(SubStr(aTit[T_NUMTIT], 1, GetSX3Cache("E1_IDCNAB", "X3_TAMANHO")))
	If Empty(cIdCnab)
		If lSoTxt
			Return "Linha de retorno sem número do título (IDCNAB)."
		EndIf
		FWAlertWarning("Linha de retorno sem número do título (IDCNAB).", "FEBA")
		Return ""
	EndIf

	If Select("Z20") == 0
		ChkFile("Z20")
	EndIf
	aAreaZ20 := Z20->(FWGetArea())

	cQuery := "SELECT R_E_C_N_O_ RECZ20 FROM " + RetSqlName("Z20") + " "
	cQuery += " WHERE D_E_L_E_T_ = ' ' "
	cQuery += "   AND Z20_IDCNAB = '" + PadR(cIdCnab, GetSX3Cache("Z20_IDCNAB", "X3_TAMANHO")) + "' "
	cQuery += " ORDER BY R_E_C_N_O_ DESC "

	cAliasQry := GetNextAlias()
	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)

	While (cAliasQry)->(!EoF())
		Z20->(DbGoTo(Val(cValToChar((cAliasQry)->RECZ20))))
		nSt  := Val(AllTrim(Z20->Z20_STATUS))
		cTxt += "Título: " + AllTrim(Z20->Z20_PREFIX) + " " + AllTrim(Z20->Z20_TITULO) + " " + AllTrim(Z20->Z20_PARCEL) + ;
			"   Banco: " + AllTrim(Z20->Z20_BANCO) + CRLF
		cTxt += "Status: " + AllTrim(Z20->Z20_STATUS) + IIf(nSt >= 1 .And. nSt <= Len(aStatus), " - " + aStatus[nSt], "") + ;
			"   Instrução: " + AllTrim(Z20->Z20_INSTR1) + CRLF
		// Chamado 001021 - V04: arquivo de remessa e Nosso Numero da Z20
		cTxt += "Arquivo de remessa: " + IIf(Empty(Z20->Z20_ARQCNA), "-", AllTrim(Z20->Z20_XDIRRE) + " " + AllTrim(Z20->Z20_ARQCNA)) + ;
			"   Nosso Número: " + AllTrim(Z20->Z20_NUMBCO) + CRLF
		cTxt += "Log:" + CRLF + AllTrim(Z20->Z20_LOG) + CRLF
		cTxt += Replicate("-", 80) + CRLF
		(cAliasQry)->(DbSkip())
	EndDo
	(cAliasQry)->(DbCloseArea())

	Z20->(FWRestArea(aAreaZ20))

	If lSoTxt
		Return IIf(Empty(cTxt), "Não há controle na Z20 para o IDCNAB " + cIdCnab + ".", cTxt)
	EndIf
	If Empty(cTxt)
		FWAlertInfo("Não há controle na Z20 para o IDCNAB " + cIdCnab + ".", "FEBA - Histórico Z20")
	Else
		fMostraTxt("Histórico Z20 - IDCNAB " + cIdCnab, cTxt)
	EndIf

Return cTxt

/*/{Protheus.doc} fMostraTxt
Chamado 001021 - exibe um texto longo somente leitura.
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@param   cTitulo, Character, titulo da janela
@param   cTexto , Character, texto
@return  Nil
/*/
Static Function fMostraTxt(cTitulo, cTexto)
	Local oDlgTxt
	Local oMemo
	Local oFont := TFont():New("Courier New", , -12)

	DEFINE MSDIALOG oDlgTxt FROM 000,000 TO 420,760 TITLE cTitulo PIXEL
		oMemo := TMultiGet():New(005, 005, {|u| IIf(PCount() > 0, cTexto := u, cTexto)}, oDlgTxt, 370, 180, oFont,,,,, .T.,,,,,, .T.)
		TButton():New(190, 325, "Fechar", oDlgTxt, {|| oDlgTxt:End()}, 50, 12,,,, .T.)
	ACTIVATE MSDIALOG oDlgTxt CENTERED

Return Nil

/*/{Protheus.doc} fDetTit
Chamado 001021 - V04 secao 8: Detalhes do Titulo da ocorrencia em foco (botao
e duplo clique), somente leitura, em seis abas: Titulo e Cliente, Remessa
Bancaria (com o Historico Z20 e o Abrir Arquivo Remessa), Retorno Bancario
(com o Abrir Arquivo Retorno), Valores Financeiros, Mensagem e Historico de
Tratativas. Cabecalho fixo com titulo, cliente e legenda.
@type    Static Function
@author  Wanderley M Silva
@since   04/12/2026
@return  Nil
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - layout do prototipo V07: campos somente leitura lado a lado (4 por linha) em agrupamentos, Mensagem em texto e Historico de Tratativas em grid.
/*/
Static Function fDetTit()
	Local aTit    := fTitAtu()
	Local aAbas   := {"Título e Cliente", "Remessa Bancária", "Retorno Bancário", "Valores Financeiros", "Mensagem", "Histórico de Tratativas"}
	Local aCpos   := {}
	Local aHist   := {}
	Local cCab    := ""
	Local cMsg    := ""
	Local cLinRet := ""
	Local nLin    := 0
	Local oDlgDet
	Local oFolder
	Local oFont   := TFont():New("Courier New", , -12)
	Local oFntCab := TFont():New("Arial", , -12, , .T.)

	If Empty(aTit)
		FWAlertWarning("Posicione uma ocorrência na visão analítica.", "FEBA")
		Return Nil
	EndIf

	cCab := "Título " + AllTrim(aTit[16]) + "/" + AllTrim(aTit[17]) + "/" + AllTrim(aTit[18]) + "/" + AllTrim(aTit[19]) + ;
		"   Cliente " + AllTrim(aTit[20]) + " - " + AllTrim(aTit[21]) + "   Legenda: " + fDescCls(aTit[T_CLASSE])
	cMsg := AllTrim(cValToChar(aTit[T_MSG]))
	If aTit[T_RECZI1] > 0
		ZI1->(DbGoTo(aTit[T_RECZI1]))
		If !ZI1->(Eof())
			cLinRet := AllTrim(ZI1->ZI1_LINHA)
		EndIf
	EndIf

	// Chamado 001021 - linhas do log ZH1 para a grid do Historico de Tratativas
	If aTit[T_RECZI1] > 0 .And. FindFunction("U_C68HISTT")
		U_C68HISTT(aTit[T_RECZI1], @aHist)
	EndIf
	If Empty(aHist)
		AAdd(aHist, {"", "", "", IIf(FindFunction("U_C68HISTT"), "Nenhuma tratativa registrada pela FEBA para esta ocorrência.", ;
			"Histórico indisponível: rotina U_C68HISTT (fonte F0121309.prw) não compilada."), 0})
	EndIf

	DEFINE MSDIALOG oDlgDet FROM 000,000 TO 560,1080 TITLE "Detalhes do Título - ID CNAB " + AllTrim(aTit[T_NUMTIT]) PIXEL
		TSay():New(004, 005, {|| cCab}, oDlgDet,, oFntCab,,,, .T.,,, 530, 10)
		oFolder := TFolder():New(016, 005, aAbas, aAbas, oDlgDet,,,, .T., .F., 530, 242)

		nLin := fGrpDet(oFolder:aDialogs[1], 004, "Identificação do Título", fCposDet(aTit, {"T_FIL4", "E1_FILORIG", "ZI1_PREFIX", "ZI1_NUM", ;
			"ZI1_PARCEL", "ZI1_TPTIT", "E1_XTPSAP", "E1_NATUREZ", "E1_XNUMATR", "E1_XREFER", "E1_XFORMA", "E1_XCODRAZ", "E1_XINTEG"}))
		fGrpDet(oFolder:aDialogs[1], nLin, "Dados do Cliente", fCposDet(aTit, {"T_CLILOJA", "T_NOMECLI", "T_CGC"}))

		nLin := fGrpDet(oFolder:aDialogs[2], 004, "Remessa Bancária", fCposDet(aTit, {"T_CARCAO", "T_CARBCO", "T_NSNUM", "E1_NUMBOR", "T_DTREM", "T_IDCNAB", "T_INSTR"}))
		// Chamado 001021 - V04: acoes somente leitura dentro das abas Remessa e Retorno
		TButton():New(nLin, 004, "Abrir Arquivo Remessa", oFolder:aDialogs[2], {|| fAbrRem(aTit)}, 75, 11,,,.F.,.T.,.F.,,.F.,,,.F.)
		TButton():New(nLin, 083, "Histórico Z20"        , oFolder:aDialogs[2], {|| fHistZ20()}   , 60, 11,,,.F.,.T.,.F.,,.F.,,,.F.)

		aCpos := fCposDet(aTit, {"T_ARQ", "T_SEQ", "T_OCODES", "T_DTOCO", "T_DTCRED", "T_OPER", "T_FIN"})
		AAdd(aCpos, {"Situação gravada", aTit[23] + IIf(Empty(aTit[24]), "", " / tratativa " + aTit[24]), .F.})
		AAdd(aCpos, {"Classe inicial (SEB)", IIf(Len(aTit) >= T_CLSINI .And. !Empty(aTit[T_CLSINI]), fDescCls(aTit[T_CLSINI]), "Não parametrizada (regra do processamento)"), .F.})
		AAdd(aCpos, {"Linha do retorno", cLinRet, .T.})
		nLin := fGrpDet(oFolder:aDialogs[3], 004, "Dados do Retorno Bancário", aCpos)
		TButton():New(nLin, 004, "Abrir Arquivo Retorno", oFolder:aDialogs[3], {|| fAbrRet(aTit)}, 75, 11,,,.F.,.T.,.F.,,.F.,,,.F.)

		fGrpDet(oFolder:aDialogs[4], 004, "Valores do Evento", fCposDet(aTit, {"T_VLNOM", "T_VLREC", "T_VLBX", "T_VLRA", "T_VLPEN", "ZI1_DESPES", "ZI1_JUROS", "ZI1_MULTA", "ZI1_ABATIM"}))

		// Chamado 001021 - Mensagem continua em texto multilinha
		TMultiGet():New(004, 004, {|u| IIf(PCount() > 0, cMsg := u, cMsg)}, oFolder:aDialogs[5], 518, 220, oFont,,,,, .T.,,,,,, .T.)

		fGrdHist(oFolder:aDialogs[6], aHist)

		TButton():New(263, 485, "Fechar", oDlgDet, {|| oDlgDet:End()}, 50, 12,,,, .T.)
	ACTIVATE MSDIALOG oDlgDet CENTERED

Return Nil

/*/{Protheus.doc} fCposDet
Chamado 001021 - campos "rotulo / valor" das colunas da analitica para um
agrupamento dos Detalhes do Titulo (pelo nome da coluna no aColTits).
@type    Static Function
@author  Wanderley M Silva
@since   04/12/2026
@param   aTit , Array, ocorrencia
@param   aCpos, Array, colunas (aColTits[n][1])
@return  Array, {{rotulo, valor, largura toda}, ...}
/*/
Static Function fCposDet(aTit, aCpos)
	Local aRet := {}
	Local nC   := 0
	Local nX   := 0

	For nX := 1 To Len(aCpos)
		nC := AScan(aColTits, {|x| x[1] == aCpos[nX]})
		If nC > 0
			AAdd(aRet, {AllTrim(aColTits[nC][2]), fTxtExi(aTit[aColTits[nC][7]], aColTits[nC][6]), .F.})
		EndIf
	Next nX

Return aRet

/*/{Protheus.doc} fGrpDet
Chamado 001021 - agrupamento dos Detalhes do Titulo (prototipo V07): titulo
com linha divisoria e campos somente leitura, 4 por linha.
@type    Static Function
@author  Wanderley M Silva
@since   04/12/2026
@param   oAba , Object   , aba (dialogo do TFolder)
@param   nLin , Numeric  , linha inicial
@param   cTit , Character, titulo do agrupamento
@param   aCpos, Array    , {{rotulo, valor, largura toda}, ...}
@return  Numeric, proxima linha livre
/*/
Static Function fGrpDet(oAba, nLin, cTit, aCpos)
	Local nLarg   := 518
	Local nColW   := 130
	Local nCol    := 0
	Local nX      := 0
	Local oFntGrp := TFont():New("Arial", , -11, , .T.)
	Local oFntRot := TFont():New("Arial", , -9)

	TSay():New(nLin, 004, {|| cTit}, oAba,, oFntGrp,,,, .T., RGB(167, 25, 32),, nLarg, 09)
	TPanel():New(nLin + 9, 004, "", oAba, , , , , RGB(210, 210, 210), nLarg, 001, .F., .F.)
	nLin += 13

	For nX := 1 To Len(aCpos)
		// Chamado 001021 - nova linha a cada 4 campos ou antes de campo com a largura toda
		If nCol == 4 .Or. (aCpos[nX][3] .And. nCol > 0)
			nLin += 20
			nCol := 0
		EndIf
		fCpoDet(oAba, nLin, 004 + nCol * nColW, IIf(aCpos[nX][3], nLarg, nColW - 6), aCpos[nX][1], aCpos[nX][2], oFntRot)
		nCol := IIf(aCpos[nX][3], 4, nCol + 1)
	Next nX

	nLin += 24

Return nLin

/*/{Protheus.doc} fCpoDet
Chamado 001021 - um campo dos Detalhes do Titulo: rotulo pequeno em cima e
valor num TGet somente leitura (permite selecionar e copiar).
@type    Static Function
@author  Wanderley M Silva
@since   04/12/2026
@param   oAba   , Object   , aba
@param   nLin   , Numeric  , linha
@param   nCol   , Numeric  , coluna
@param   nLarg  , Numeric  , largura
@param   cRot   , Character, rotulo
@param   cVal   , Character, valor
@param   oFntRot, Object   , fonte do rotulo
@return  Nil
/*/
Static Function fCpoDet(oAba, nLin, nCol, nLarg, cRot, cVal, oFntRot)

	cVal := AllTrim(cValToChar(cVal))
	TSay():New(nLin, nCol, {|| cRot}, oAba,, oFntRot,,,, .T., RGB(90, 90, 90),, nLarg, 07)
	TGet():New(nLin + 7, nCol, {|u| IIf(PCount() > 0, cVal := u, cVal)}, oAba, nLarg, 010, "",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .T., .F.)

Return Nil

/*/{Protheus.doc} fGrdHist
Chamado 001021 - grid do Historico de Tratativas (log ZH1 da FEBA) na aba
dos Detalhes do Titulo.
@type    Static Function
@author  Wanderley M Silva
@since   04/12/2026
@param   oAba , Object, aba
@param   aHist, Array , {data/hora, usuario, operacao, historico, valor}
@return  Nil
/*/
Static Function fGrdHist(oAba, aHist)
	Local aCols   := {{"Data/Hora", "C", 18, 0, ""}, {"Usuário", "C", 20, 0, ""}, {"Operação", "C", 30, 0, ""}, ;
		{"Histórico", "C", 80, 0, ""}, {"Valor", "N", 14, 2, "@E 999,999,999.99"}}
	Local nX      := 0
	Local oPnl
	Local oBrw
	Local oColumn

	oPnl := TPanel():New(0, 0, "", oAba, , , , , , 0, 0, .F., .F.)
	oPnl:Align := CONTROL_ALIGN_ALLCLIENT

	oBrw := FWBrowse():New(oPnl)
	oBrw:DisableFilter()
	oBrw:DisableConfig()
	oBrw:DisableReport()
	oBrw:DisableSeek()
	oBrw:DisableSaveConfig()
	oBrw:SetDataArrayoBrowse()
	oBrw:SetArray(aHist)

	For nX := 1 To Len(aCols)
		oColumn := FWBrwColumn():New()
		oColumn:SetTitle(aCols[nX][1])
		oColumn:SetType(aCols[nX][2])
		oColumn:SetSize(aCols[nX][3])
		oColumn:SetDecimal(aCols[nX][4])
		oColumn:SetPicture(aCols[nX][5])
		oColumn:SetData(fBlkHist(oBrw, aHist, nX))
		oBrw:SetColumns({oColumn})
	Next nX

	oBrw:Activate()

Return Nil

/*/{Protheus.doc} fBlkHist
Chamado 001021 - bloco de dado de uma coluna da grid do Historico de Tratativas.
@type    Static Function
@author  Wanderley M Silva
@since   04/12/2026
@param   oBrw , Object , grid
@param   aHist, Array  , linhas
@param   nPos , Numeric, coluna
@return  Block, bloco do SetData
/*/
Static Function fBlkHist(oBrw, aHist, nPos)
Return {|| IIf(oBrw:nAt >= 1 .And. oBrw:nAt <= Len(aHist), aHist[oBrw:nAt][nPos], "")}

/*/{Protheus.doc} fAbrRem
Chamado 001021 - V04 secao 8: Abrir Arquivo Remessa - ultimo arquivo CNAB
gravado na Z20 do titulo (Z20_XDIRRE + Z20_ARQCNA), copiado para a estacao.
@type    Static Function
@author  Wanderley M Silva
@since   04/12/2026
@param   aTit, Array, ocorrencia
@return  Nil
@history 08/12/2026; Wanderley M Silva; Chamado 001021 - Ajuste do Eder (Abertura do Arquivo de Remessa; arquivo renomeado pela VAN para .old): so o ciclo atual (ultima Z20 do IDCNAB); sem remessa / Nova Remessa pendente; nome do arquivo sem a pasta (o Z20_ARQCNA guarda o caminho completo - CAOA68.PRW:975 - e a pasta era repetida); busca nas subpastas de remessa do banco (a VAN move o arquivo); confere IDCNAB e Nosso Numero no conteudo.
/*/
Static Function fAbrRem(aTit)
	Local cAliasQry := GetNextAlias()
	Local cQuery    := ""
	Local cIdCnab   := AllTrim(SubStr(aTit[T_NUMTIT], 1, GetSX3Cache("E1_IDCNAB", "X3_TAMANHO")))
	Local cArq      := ""
	Local cArqZ20   := ""
	Local cDirZ20   := ""
	Local cNome     := ""
	Local cNN       := ""
	Local cBco      := ""
	Local cTxt      := ""
	Local aRaiz     := {}
	Local aAchou    := {}
	Local lUnix     := IsSrvUnix()
	Local lTemZ20   := .F.
	Local nX        := 0

	If Empty(cIdCnab)
		FWAlertWarning("Linha de retorno sem número do título (IDCNAB).", "FEBA")
		Return Nil
	EndIf

	// Chamado 001021 - ciclo atual: ultima Z20 do IDCNAB, com ou sem arquivo (nao volta para remessa anterior)
	cQuery := "SELECT Z20_XDIRRE, Z20_ARQCNA, Z20_NUMBCO, Z20_BANCO FROM " + RetSqlName("Z20") + " "
	cQuery += " WHERE D_E_L_E_T_ = ' ' "
	cQuery += "   AND Z20_IDCNAB = '" + PadR(cIdCnab, GetSX3Cache("Z20_IDCNAB", "X3_TAMANHO")) + "' "
	cQuery += " ORDER BY R_E_C_N_O_ DESC "
	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
	If (cAliasQry)->(!EoF())
		lTemZ20 := .T.
		cArqZ20 := AllTrim((cAliasQry)->Z20_ARQCNA)
		cDirZ20 := AllTrim((cAliasQry)->Z20_XDIRRE)
		cNN     := AllTrim((cAliasQry)->Z20_NUMBCO)
		cBco    := AllTrim((cAliasQry)->Z20_BANCO)
	EndIf
	(cAliasQry)->(DbCloseArea())

	Do Case
		Case lTemZ20 .And. Empty(cArqZ20) .And. AllTrim(aTit[T_XTRAT]) == "A"
			FWAlertInfo("Título pendente de geração de Nova Remessa.", "FEBA - Arquivo Remessa")
			Return Nil
		Case Empty(cArqZ20)
			FWAlertInfo("O título não possui arquivo de remessa bancária gerado (IDCNAB " + cIdCnab + ").", "FEBA - Arquivo Remessa")
			Return Nil
	EndCase

	// Chamado 001021 - o Z20_ARQCNA traz a pasta e o nome; a pasta vem do Z20_XDIRRE e das pastas de remessa do banco
	cNome := fNomeArq(cArqZ20)
	If "/" $ cArqZ20 .Or. "\" $ cArqZ20
		AAdd(aRaiz, fBarra(SubStr(cArqZ20, 1, Len(cArqZ20) - Len(cNome)), lUnix))
	EndIf
	AAdd(aRaiz, fBarra(cDirZ20, lUnix))
	AEval(fDirRemBco(cBco), {|x| AAdd(aRaiz, fBarra(x, lUnix))})
	// Raiz da busca: a pasta REMESSA de cada caminho (a VAN move o arquivo para as subpastas)
	For nX := 1 To Len(aRaiz)
		aRaiz[nX] := fRaizRem(aRaiz[nX], lUnix)
	Next nX
	aRaiz := fUnicos(aRaiz)

	For nX := 1 To Len(aRaiz)
		fBuscaArq(aRaiz[nX], cNome, lUnix, 1, @aAchou)
	Next nX

	// Arquivo localizado: confere se e o do titulo (IDCNAB e Nosso Numero no conteudo)
	For nX := 1 To Len(aAchou)
		cTxt := fLeArq(aAchou[nX])
		If cIdCnab $ cTxt
			If Empty(cNN) .Or. cNN $ cTxt .Or. Left(cNN, Len(cNN) - 1) $ cTxt .Or. ;
				MsgYesNo("O arquivo " + aAchou[nX] + " contém o IDCNAB " + cIdCnab + ", mas não o Nosso Número " + cNN + " da Z20." + CRLF + "Abrir mesmo assim?", "FEBA - Arquivo Remessa")
				cArq := aAchou[nX]
			EndIf
			Exit
		EndIf
	Next nX

	Do Case
		Case Empty(aAchou)
			FWAlertWarning("Arquivo de remessa " + cNome + " não localizado nas pastas de remessa do banco e subpastas: " + CRLF + ;
				fJunta(aRaiz), "FEBA - Arquivo Remessa")
		Case Empty(cArq) .And. nX > Len(aAchou)
			FWAlertWarning("Arquivo de remessa " + cNome + " localizado, mas o conteúdo não tem o IDCNAB " + cIdCnab + " (não corresponde a este título): " + CRLF + ;
				fJunta(aAchou), "FEBA - Arquivo Remessa")
		Case Empty(cArq)
			// Usuario nao quis abrir o arquivo sem o Nosso Numero
		Case !FindFunction("U_C68ENTRG") .Or. !U_C68ENTRG(cArq, .T.)
			FWAlertWarning("Não foi possível copiar o arquivo de remessa para esta estação: " + cArq, "FEBA - Arquivo Remessa")
	EndCase

Return Nil

/*/{Protheus.doc} fNomeArq
Chamado 001021 - nome do arquivo sem a pasta.
@type    Static Function
@author  Wanderley M Silva
@since   08/12/2026
@param   cCaminho, Character, caminho (pasta e nome ou so o nome)
@return  Character, nome do arquivo
/*/
Static Function fNomeArq(cCaminho)
	Local nPos := Max(RAt("/", cCaminho), RAt("\", cCaminho))
Return AllTrim(SubStr(cCaminho, nPos + 1))

/*/{Protheus.doc} fDirRemBco
Chamado 001021 - pastas de remessa configuradas para o banco: EE_XDIRREM
(SEE) e P36_DIRREM (P36, carteira manual).
@type    Static Function
@author  Wanderley M Silva
@since   08/12/2026
@param   cBco, Character, banco
@return  Array, pastas
/*/
Static Function fDirRemBco(cBco)
	Local aRet      := {}
	Local cAliasQry := GetNextAlias()
	Local cQuery    := ""

	If Empty(cBco)
		Return aRet
	EndIf

	cQuery := "SELECT DISTINCT EE_XDIRREM DIRREM FROM " + RetSqlName("SEE") + " "
	cQuery += " WHERE D_E_L_E_T_ = ' ' AND EE_FILIAL = '" + xFilial("SEE") + "' "
	cQuery += "   AND TRIM(EE_CODIGO) = '" + cBco + "' AND EE_XDIRREM <> ' ' "
	cQuery += "UNION "
	cQuery += "SELECT DISTINCT P36_DIRREM DIRREM FROM " + RetSqlName("P36") + " "
	cQuery += " WHERE D_E_L_E_T_ = ' ' AND P36_FILIAL = '" + xFilial("P36") + "' "
	cQuery += "   AND TRIM(P36_BANCO) = '" + cBco + "' AND P36_DIRREM <> ' ' "
	MPSysOpenQuery(cQuery, cAliasQry)
	While (cAliasQry)->(!EoF())
		AAdd(aRet, AllTrim((cAliasQry)->DIRREM))
		(cAliasQry)->(DbSkip())
	EndDo
	(cAliasQry)->(DbCloseArea())

Return aRet

/*/{Protheus.doc} fRaizRem
Chamado 001021 - pasta REMESSA do caminho (ate ela, inclusive); sem REMESSA
no caminho, a propria pasta.
@type    Static Function
@author  Wanderley M Silva
@since   08/12/2026
@param   cDir , Character, pasta normalizada (fBarra)
@param   lUnix, Logical  , servidor Unix
@return  Character, raiz da busca
/*/
Static Function fRaizRem(cDir, lUnix)
	Local cSep := IIf(lUnix, "/", "\")
	Local nPos := At(cSep + "REMESSA" + cSep, Upper(cDir))

	If nPos > 0
		cDir := Left(cDir, nPos + Len(cSep + "REMESSA" + cSep) - 1)
	EndIf

Return cDir

/*/{Protheus.doc} fUnicos
Chamado 001021 - pastas sem repeticao e sem vazias.
@type    Static Function
@author  Wanderley M Silva
@since   08/12/2026
@param   aLst, Array, pastas
@return  Array, pastas
/*/
Static Function fUnicos(aLst)
	Local aRet := {}
	Local nX   := 0

	For nX := 1 To Len(aLst)
		If !Empty(aLst[nX]) .And. AScan(aRet, {|x| Upper(x) == Upper(aLst[nX])}) == 0
			AAdd(aRet, aLst[nX])
		EndIf
	Next nX

Return aRet

/*/{Protheus.doc} fBuscaArq
Chamado 001021 - procura o arquivo pelo nome na pasta e nas subpastas (ate 6
niveis), no servidor; aceita o nome renomeado pela VAN (fNomeRem).
@type    Static Function
@author  Wanderley M Silva
@since   08/12/2026
@param   cDir  , Character, pasta (com a barra final)
@param   cNome , Character, nome do arquivo
@param   lUnix , Logical  , servidor Unix
@param   nNivel, Numeric  , nivel atual
@param   aAchou, Array    , (referencia) caminhos encontrados
@return  Nil
/*/
Static Function fBuscaArq(cDir, cNome, lUnix, nNivel, aAchou)
	Local aDir := {}
	Local cSep := IIf(lUnix, "/", "\")
	Local nX   := 0

	If nNivel > 6 .Or. Empty(cDir) .Or. !ExistDir(cDir)
		Return Nil
	EndIf

	aDir := Directory(cDir + "*.*", "D")
	For nX := 1 To Len(aDir)
		Do Case
			Case aDir[nX][1] == "." .Or. aDir[nX][1] == ".."
			Case "D" $ aDir[nX][5]
				fBuscaArq(cDir + aDir[nX][1] + cSep, cNome, lUnix, nNivel + 1, @aAchou)
			// Chamado 001021 - a VAN renomeia o arquivo lido para <nome>.<numero>.old (pasta remessa/enviado)
			Case fNomeRem(aDir[nX][1], cNome) .And. AScan(aAchou, {|x| Upper(x) == Upper(cDir + aDir[nX][1])}) == 0
				AAdd(aAchou, cDir + aDir[nX][1])
		EndCase
	Next nX

Return Nil

/*/{Protheus.doc} fNomeRem
Chamado 001021 - o arquivo da pasta e o da remessa: mesmo nome ou o nome
renomeado pela VAN Accesstage depois de lido (<nome>.<numero>.old, ex.:
ar20102372026...txt.505863722.old). Sem diferenca de maiusculas.
@type    Static Function
@author  Wanderley M Silva
@since   08/12/2026
@param   cArqDir, Character, nome do arquivo na pasta
@param   cNome  , Character, nome do arquivo gravado na Z20
@return  Logical, .T. = e o arquivo da remessa
/*/
Static Function fNomeRem(cArqDir, cNome)
	cArqDir := Upper(AllTrim(cArqDir))
	cNome   := Upper(AllTrim(cNome))
Return cArqDir == cNome .Or. (Left(cArqDir, Len(cNome) + 1) == cNome + "." .And. Right(cArqDir, 4) == ".OLD")

/*/{Protheus.doc} fLeArq
Chamado 001021 - conteudo do arquivo no servidor (vazio se nao abrir).
@type    Static Function
@author  Wanderley M Silva
@since   08/12/2026
@param   cArq, Character, caminho no servidor
@return  Character, conteudo
/*/
Static Function fLeArq(cArq)
	Local oArq := FWFileReader():New(cArq)
	Local cRet := ""

	If oArq:Open()
		cRet := oArq:FullRead()
		oArq:Close()
	EndIf
	FreeObj(oArq)

Return cRet

/*/{Protheus.doc} fJunta
Chamado 001021 - lista em linhas para mensagem.
@type    Static Function
@author  Wanderley M Silva
@since   08/12/2026
@param   aLst, Array, textos
@return  Character, texto
/*/
Static Function fJunta(aLst)
	Local cRet := ""

	AEval(aLst, {|x| cRet += x + CRLF})

Return cRet

/*/{Protheus.doc} fAbrRet
Chamado 001021 - V04 secao 8: Abrir Arquivo Retorno da ocorrencia (arquivo do
cabecalho T_IDJOB com o nome T_ARQ), copiado para a estacao.
@type    Static Function
@author  Wanderley M Silva
@since   04/12/2026
@param   aTit, Array, ocorrencia
@return  Nil
/*/
Static Function fAbrRet(aTit)
	Local aArq    := {}
	Local cArqSrv := ""
	Local nJ      := AScan(aJobs, {|x| x[1] == aTit[T_IDJOB]})
	Local nA      := 0

	If nJ > 0
		For nA := 1 To Len(aJobs[nJ][M_ARQS])
			If AllTrim(aJobs[nJ][M_ARQS][nA][A_ARQ]) == AllTrim(aTit[T_ARQ]) .Or. Empty(aArq)
				aArq := aJobs[nJ][M_ARQS][nA]
			EndIf
		Next nA
	EndIf
	If !Empty(aArq)
		cArqSrv := fArqRet(aArq[A_BCO], aArq[A_AGE], aArq[A_CTA], aArq[A_ARQ], aArq[A_NARQZI0])
	EndIf

	Do Case
		Case Empty(cArqSrv)
			FWAlertWarning("Arquivo de retorno " + AllTrim(aTit[T_ARQ]) + " não localizado no servidor.", "FEBA - Arquivo Retorno")
		Case !FindFunction("U_C68ENTRG") .Or. !U_C68ENTRG(cArqSrv, .T.)
			FWAlertWarning("Não foi possível copiar o arquivo de retorno para esta estação: " + cArqSrv, "FEBA - Arquivo Retorno")
	EndCase

Return Nil

/*/{Protheus.doc} fGesCred
Chamado 001021 - V04 secao 8: menu Gestao de Creditos - Gerar RA e Estornar RA
(mesmas acoes de antes, sobre as ocorrencias marcadas) e Creditos Gerados
(relatorio U_C68CREDG, consulta).
@type    Static Function
@author  Wanderley M Silva
@since   04/12/2026
@return  Nil
/*/
Static Function fGesCred()
	Local oDlgGC
	Local nOpc := 0

	DEFINE MSDIALOG oDlgGC FROM 000,000 TO 230,260 TITLE "Gestão de Créditos" PIXEL
		TButton():New(008, 015, "Gerar RA"         , oDlgGC, {|| nOpc := 1, oDlgGC:End()}, 100, 12,,,.F.,.T.,.F.,,.F.,,,.F.)
		TButton():New(024, 015, "Estornar RA"      , oDlgGC, {|| nOpc := 2, oDlgGC:End()}, 100, 12,,,.F.,.T.,.F.,,.F.,,,.F.)
		TButton():New(040, 015, "Créditos Gerados" , oDlgGC, {|| nOpc := 3, oDlgGC:End()}, 100, 12,,,.F.,.T.,.F.,,.F.,,,.F.)
		// Chamado 001021 - Ajuste 09: boletos avulsos (F0121310)
		TSay():New(058, 015, {|| Replicate("_", 40)}, oDlgGC,,,,,,.T.,,,100,008)
		TButton():New(070, 015, "Baixar Boletos Avulsos"        , oDlgGC, {|| nOpc := 4, oDlgGC:End()}, 100, 12,,,.F.,.T.,.F.,,.F.,,,.F.)
		TButton():New(086, 015, "Estornar Baixa Avulsa"         , oDlgGC, {|| nOpc := 5, oDlgGC:End()}, 100, 12,,,.F.,.T.,.F.,,.F.,,,.F.)
		TButton():New(102, 015, "Baixas Avulsas Realizadas"     , oDlgGC, {|| nOpc := 6, oDlgGC:End()}, 100, 12,,,.F.,.T.,.F.,,.F.,,,.F.)
	ACTIVATE MSDIALOG oDlgGC CENTERED

	Do Case
		Case nOpc == 1
			fAcaoFin("RA")
		Case nOpc == 2
			fAcaoFin("ES")
		Case nOpc == 3
			If FindFunction("U_C68CREDG")
				U_C68CREDG()
			Else
				FWAlertWarning("Rotina U_C68CREDG (fonte F0121309.prw) não compilada.", "FEBA")
			EndIf
		// Chamado 001021 - Ajuste 09
		Case nOpc == 4 .Or. nOpc == 5
			fAcaoAv(nOpc)
		Case nOpc == 6
			If FindFunction("U_C68BAVRL")
				U_C68BAVRL()
			Else
				FWAlertWarning("Rotina U_C68BAVRL (fonte F0121310.prw) não compilada.", "FEBA")
			EndIf
	EndCase

Return Nil

/*/{Protheus.doc} fAcaoAv
Chamado 001021 - Ajuste 09: Baixar Boletos Avulsos / Estornar Baixa Avulsa
da ocorrencia posicionada (uma por vez: a conciliacao e individual).
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   nOpc, Numeric, 4 baixar; 5 estornar
@return  Nil
/*/
Static Function fAcaoAv(nOpc)
	Local cFunc  := IIf(nOpc == 4, "U_C68BAVCO", "U_C68BAVES")
	Local aTit   := {}
	Local lMudou := .F.

	If !FindFunction(cFunc)
		FWAlertWarning("Rotina " + cFunc + " (fonte F0121310.prw) não compilada.", "FEBA")
		Return Nil
	EndIf
	If Len(aMarcaT) > 1
		FWAlertWarning("A conciliação de boleto avulso é individual: deixe marcada uma ocorrência só ou limpe a seleção e posicione a ocorrência.", "FEBA")
		Return Nil
	EndIf
	If Len(aMarcaT) == 1
		AAdd(aTit, aMarcaT[1])
	Else
		aTit := fTitAtu()
		aTit := IIf(Empty(aTit) .Or. aTit[T_RECZI1] <= 0, {}, {aTit[T_RECZI1]})
	EndIf
	If Empty(aTit)
		FWAlertWarning("Posicione uma ocorrência.", "FEBA")
		Return Nil
	EndIf

	lMudou := IIf(nOpc == 4, U_C68BAVCO(aTit[1]), U_C68BAVES(aTit[1]))
	If lMudou
		aMarcaT := {}
		fAtualiza()
	EndIf

Return Nil

/*/{Protheus.doc} fFranc
Chamado 001021 - francesinha do arquivo marcado (V04): relatorio padrao
FINSV051 (Smart View, Retorno CNAB) com os seis parametros preenchidos pela
ZI0 e pela SEE, sem pergunta para o usuario.
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@return  Nil
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - Onda 1 da V03: arquivos marcados (antes: arquivo em foco), sem abrir a pergunta para os nao localizados.
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - V04 secao 4: exatamente um arquivo marcado e visivel por vez.
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - ajuste da Francesinha (Eder 04/12): um relatorio so (processamento mais recente do arquivo), banco/agencia/conta da ZI0.
/*/
Static Function fFranc()
	Local aPar := {}
	Local aArq := {}
	Local cNao := ""
	Local nJ   := 0
	Local nA   := 0
	Local nQtd := 0

	// Chamado 001021 - V04: um arquivo de retorno por vez
	AEval(aJobVis, {|x| IIf(fMarcado(x[1]), nQtd++, Nil)})
	If nQtd <> 1
		FWAlertWarning("Selecione apenas um arquivo de retorno por vez para emissão da Francesinha.", "FEBA - Francesinha")
		Return Nil
	EndIf

	For nJ := 1 To Len(aJobVis)
		If fMarcado(aJobVis[nJ][1])
			cNao := AllTrim(aJobVis[nJ][M_NARQ])
			// Chamado 001021 - arquivo ainda nao processado nao tem francesinha
			If Empty(aJobVis[nJ][M_ARQS])
				FWAlertWarning("Francesinha não disponível: o arquivo " + cNao + " ainda está pendente de processamento.", "FEBA - Francesinha")
				Return Nil
			EndIf
			// Chamado 001021 - um relatorio so: do processamento mais recente (M_ARQS em ordem de FI0_IDARQ)
			// para o mais antigo, o primeiro com arquivo e SEE localizados
			For nA := Len(aJobVis[nJ][M_ARQS]) To 1 Step -1
				aArq := aJobVis[nJ][M_ARQS][nA]
				aPar := fParFran(aArq[A_IDARQ], aArq[A_NARQZI0], aJobVis[nJ][M_BANCO], aJobVis[nJ][M_AGE], aJobVis[nJ][M_CTA])
				If !Empty(aPar)
					Exit
				EndIf
			Next nA
			Exit
		EndIf
	Next nJ

	If Empty(aPar)
		FWAlertWarning("Francesinha não gerada para o arquivo " + cNao + ": arquivo de retorno no servidor ou parâmetros do banco (SEE) não localizados.", "FEBA - Francesinha")
		Return Nil
	EndIf

	fFranSV(aPar)

Return Nil

/*/{Protheus.doc} fAtualiza
Chamado 001021 - Atualizar Situacao: reconcilia o periodo e recarrega a tela,
mantendo filtros e marcacoes (V03 secao 5). Nao baixa nem reprocessa.
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@return  Nil
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - Onda 1 da V03: mantem marcacoes (por ZI0_ID) e filtros; atualiza tambem a lista de carteiras.
/*/
Static Function fAtualiza()

	MsAguarde({|| fCarrega(.F.)}, "Atualizando", "Aguarde...")
	oCmbCart:SetItems(aCartOpc)
	oCmbFil:SetItems(aFilOpc)	// Chamado 001021 - V04
	oCmbBco:SetItems(aBcoOpc)
	AEval(aCtlFil, {|x| x:Refresh()})
	fRefTela(.T.)

Return Nil

/*/{Protheus.doc} xFraZIO
Impressao da Francesinha do arquivo de retorno: Visao de Dados "Retorno CNAB"
do Smart View (backoffice.sv.fin.replyofbankcommunication), que substitui o
FINR650 padrao, bloqueado na 12.1.2510 desde 01/07/2026.
@type    User Function
@author  Edson Bella
@since   23/02/2026
@param   cIdArq  , Character, FI0_IDARQ (opcional; sem ele usa a ZI0 posicionada)
@param   cNArqZI0, Character, ZI0_NARQ (opcional)
@history 25/11/2026; Wanderley M Silva; Chamado 001021 - chama FINR650(aParam) com o mesmo array montado pela FINA205 (padrao:FINA205.PRW:173-181): arquivo localizado nas pastas da SEE, configuracao, banco, agencia, conta e subconta. Antes passava so o MV_PAR01 = ZI0_NARQ, que no caminho FINA205 e somente o nome do arquivo.
@history 02/12/2026; Wanderley M Silva; Chamado 001021 - FINR650 bloqueado pela VldDescRel na 12.1.2510 (padrao:FINR650.PRX:36-40, so libera para FA205JOB/FA435JOB): passa a abrir o Smart View "Retorno CNAB" com os mesmos parametros (pergunta FINT036).
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - parametros resolvidos pela fParFran (usada tambem pela francesinha dos arquivos marcados).
/*/
User Function xFraZIO(cIdArq, cNArqZI0)

	Local cAliasQry := ""
	Local cQuery    := ""
	Local aPar      := {}

	Default cIdArq   := ""
	Default cNArqZI0 := ""

	// Chamado 001021 - chamada pelo menu: arquivo da ZI0 posicionada
	If Empty(cIdArq)
		cNArqZI0 := ZI0->ZI0_NARQ
		If ZI0->(FieldPos("ZI0_IDARQ")) > 0
			cIdArq := ZI0->ZI0_IDARQ
		EndIf
		If Empty(cIdArq)
			cQuery := "SELECT MAX(ZI1_IDARQ) IDARQ FROM " + RetSqlName("ZI1") + " "
			cQuery += " WHERE ZI1_ZI0ID = '" + ZI0->ZI0_ID + "' AND D_E_L_E_T_ = ' ' "
			cAliasQry := GetNextAlias()
			MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
			If (cAliasQry)->(!EoF())
				cIdArq := cValToChar((cAliasQry)->IDARQ)
			EndIf
			(cAliasQry)->(DbCloseArea())
		EndIf
	EndIf

	aPar := fParFran(cIdArq, cNArqZI0)

	If Empty(aPar)
		FWAlertWarning("Não foi possível localizar o arquivo de retorno ou os parâmetros do banco (SEE) deste processamento." + CRLF + ;
			"A francesinha será aberta para informar os parâmetros manualmente.", "FEBA - Francesinha")
		// Chamado 001021 - FINR650 bloqueado na 12.1.2510: abre o Smart View para informar os parametros
		fFranSV({})
		Return
	EndIf

	fFranSV(aPar)

Return

/*/{Protheus.doc} fParFran
Chamado 001021 - parametros da francesinha (pergunta FINT036 do Smart View)
de um arquivo: ultimo processamento na FI0, SEE da conta e arquivo
localizado nas pastas da SEE (antes dentro da xFraZIO). Com banco, agencia
e conta da ZI0 informados, a conta vem da ZI0 (FI0 so para o nome do arquivo).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cIdArq  , Character, FI0_IDARQ
@param   cNArqZI0, Character, ZI0_NARQ
@param   cBcoZI0 , Character, ZI0_BCO (opcional)
@param   cAgeZI0 , Character, ZI0_AGE (opcional)
@param   cCtaZI0 , Character, ZI0_CTA (opcional)
@return  Array, {{"MV_PARnn", valor}, ...} (vazio se nao localizar arquivo ou SEE)
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - ajuste da Francesinha (Eder 04/12): MV_PAR03 com banco + agencia + conta da ZI0.
/*/
Static Function fParFran(cIdArq, cNArqZI0, cBcoZI0, cAgeZI0, cCtaZI0)
	Local aArea     := FWGetArea()
	Local cAliasQry := ""
	Local cQuery    := ""
	Local aFI0      := {}
	Local aSEE      := {}
	Local cArqEnt   := ""

	Default cBcoZI0 := ""
	Default cAgeZI0 := ""
	Default cCtaZI0 := ""

	// Ultimo processamento do arquivo na FI0
	If !Empty(cIdArq)
		cQuery := "SELECT FI0_BCO, FI0_AGE, FI0_CTA, FI0_ARQ FROM " + RetSqlName("FI0") + " "
		cQuery += " WHERE FI0_IDARQ = '" + PadR(cIdArq, GetSX3Cache("FI0_IDARQ", "X3_TAMANHO")) + "' AND D_E_L_E_T_ = ' ' "
		cQuery += " ORDER BY FI0_SEQ DESC "
		cAliasQry := GetNextAlias()
		MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
		If (cAliasQry)->(!EoF())
			aFI0 := {(cAliasQry)->FI0_BCO, (cAliasQry)->FI0_AGE, (cAliasQry)->FI0_CTA, (cAliasQry)->FI0_ARQ}
		EndIf
		(cAliasQry)->(DbCloseArea())
	EndIf

	// Chamado 001021 - ajuste da Francesinha: conta da ZI0 quando informada
	If !Empty(aFI0) .And. !Empty(cBcoZI0)
		aFI0[1] := cBcoZI0
		aFI0[2] := cAgeZI0
		aFI0[3] := cCtaZI0
	EndIf

	If !Empty(aFI0)
		aSEE    := fSEE(aFI0[1], aFI0[2], aFI0[3])
		cArqEnt := fArqRet(aFI0[1], aFI0[2], aFI0[3], aFI0[4], cNArqZI0)
	EndIf

	FWRestArea(aArea)

	If Empty(aSEE) .Or. Empty(cArqEnt)
		Return {}
	EndIf

	// Chamado 001021 - mesmos dados da FINA205 (padrao:FINA205.PRW:173-181) na pergunta FINT036 do
	// Smart View (padrao:backoffice.sv.fin.replyofbankcommunication.tlpp:244-262): o MV_PAR03 e
	// banco + agencia + conta, cada um no tamanho do campo da SA6
Return {;
		{"MV_PAR01", cArqEnt},;          //01 = Arquivo de Entrada ?
		{"MV_PAR02", AllTrim(aSEE[5])},; //02 = Arquivo de Config ?
		{"MV_PAR03", PadR(aFI0[1], GetSX3Cache("A6_COD", "X3_TAMANHO")) + PadR(aFI0[2], GetSX3Cache("A6_AGENCIA", "X3_TAMANHO")) + PadR(aFI0[3], GetSX3Cache("A6_NUMCON", "X3_TAMANHO"))},; //03 = Banco/Agencia/Conta ?
		{"MV_PAR04", aSEE[4]},;          //04 = Codigo da SubConta ?
		{"MV_PAR05", 1},;                //05 = Carteira ?  1=Receber;2=Pagar
		{"MV_PAR06", Val(aSEE[6])}}      //06 = Configuracao CNAB ?

/*/{Protheus.doc} fFranSV
Chamado 001021 - abre a Visao de Dados "Retorno CNAB" do Smart View
(backoffice.sv.fin.replyofbankcommunication, a mesma do menu padrao
FINSV051), no lugar do FINR650, pela classe callSmartView com os parametros
da pergunta FINT036 forcados e bloqueados para edicao. Mesmo uso do padrao
em padrao:backoffice.stock.iterativecost.wizard.costbreakdown.tlpp:1047-1056
(setForceParams + setParam "Disabled" + executeSmartView(.T.)).
@type    Static Function
@author  Wanderley M Silva
@since   02/12/2026
@param   aPar, Array, {{"MV_PARnn", valor}, ...}; vazio abre a pergunta para preencher
@return  Logical, .T. se o Smart View foi aberto
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - callSmartView com setForceParams(.T.) e parametros "Disabled" (padrao costbreakdown/MATA185); a chamada anterior (callTReports, "Hidden", sem force) nao abriu preenchida no teste do Eder.
/*/
Static Function fFranSV(aPar)
	Local cError     := ""
	Local lOk        := .F.
	Local nX         := 0
	Local oSmartView := Nil

	oSmartView := totvs.framework.smartview.callSmartView():new("backoffice.sv.fin.replyofbankcommunication")
	If Len(aPar) > 0
		// Chamado 001021 - valores da ZI0/SEE forcados (prevalecem sobre o ultimo uso salvo) e bloqueados para edicao
		oSmartView:setForceParams(.T.)
		For nX := 1 To Len(aPar)
			oSmartView:setParam(aPar[nX][1], aPar[nX][2], "Disabled")
		Next nX
	EndIf
	lOk := oSmartView:executeSmartView(.T.)
	If !lOk
		cError := oSmartView:getError()
	EndIf
	oSmartView:destroy()
	FreeObj(oSmartView)

	If !lOk
		FWAlertError("Não foi possível abrir a francesinha (Retorno CNAB) no Smart View." + ;
			IIf(Empty(cError), "", CRLF + CRLF + cValToChar(cError)) + CRLF + CRLF + "LIB: " + IIf(FindFunction("FWLibVersion"), FWLibVersion(), "não identificada"), "FEBA - Francesinha")
	EndIf

Return lOk

/*/{Protheus.doc} fPendRec
Chamado 001021 - Onda 2 da V03 (secao 3): arquivos no RECEBIDO ainda nao
processados como linhas virtuais da visao sintetica, sem gravar ZI0/ZI1.
Legenda cinza (0) ou azul (1) quando o retorno esta em execucao. A
data/hora de recebimento e a do arquivo na pasta (primeira deteccao).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Array, linhas no formato da visao sintetica (aJobs)
/*/
Static Function fPendRec()
	Local aArq := IIf(FindFunction("U_C68ARQRC"), U_C68ARQRC(), {})
	Local aRet := {}
	Local cSit := ""
	Local nX   := 0

	If Empty(aArq)
		Return aRet
	EndIf
	cSit := IIf(FindFunction("U_C68EMEXE") .And. U_C68EMEXE(), "1", "0")

	For nX := 1 To Len(aArq)
		AAdd(aRet, {"RECEBIDO:" + aArq[nX][5] + aArq[nX][6], aArq[nX][7], aArq[nX][8], 0, "", {}, ;
			aArq[nX][6], 0, 0, aArq[nX][2], "", 0, 0, 0, 0, aArq[nX][1], aArq[nX][3], aArq[nX][4], ;
			fDtHr(aArq[nX][7], aArq[nX][8]), "", "", cSit, "", "", 0, 0, 0, 0, aArq[nX][5], Left(aArq[nX][1], 4)})
	Next nX

Return aRet

/*/{Protheus.doc} fArqPend
Chamado 001021 - Abrir Arquivo Retorno de uma linha virtual (arquivo no
RECEBIDO, ainda sem cabecalho na FEBA): caminho, chegada e conteudo.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   aJob, Array, linha virtual da visao sintetica
@return  Nil
/*/
Static Function fArqPend(aJob)
	Local cArq    := SubStr(aJob[1], Len("RECEBIDO:") + 1)
	Local cTxt    := ""
	Local oFileRd := Nil

	cTxt := "Arquivo no RECEBIDO, ainda não processado: " + cArq + CRLF
	cTxt += "Situação: " + fDescSit(aJob[M_STATUS]) + "   Chegada na pasta: " + aJob[M_DHREC] + CRLF
	cTxt += "Banco / Agência / Conta: " + aJob[M_BANCO] + " / " + aJob[M_AGE] + " / " + aJob[M_CTA] + CRLF
	cTxt += "Ainda sem cabeçalho na FEBA (ZI0/ZI1): é processado pelo próximo retorno (Schedule ou Executar Schedule)." + CRLF

	If File(cArq)
		oFileRd := FWFileReader():New(cArq)
		If oFileRd:Open()
			cTxt += CRLF + "Conteúdo do arquivo (somente leitura):" + CRLF + oFileRd:FullRead() + CRLF
			oFileRd:Close()
		EndIf
	Else
		cTxt += CRLF + "O arquivo não está mais na pasta (já foi processado ou movido). Use o botão Atualizar." + CRLF
	EndIf

	fMostraTxt("Arquivo de Retorno - " + AllTrim(aJob[M_NARQ]), cTxt)

Return Nil

/*/{Protheus.doc} fUltExec
Chamado 001021 - Onda 2 da V03 (secao 5): linhas de ultima execucao do
retorno (FINA205) e do decurso (U_F0121307), pelo controle de execucao.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Nil
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - V04 secao 3: situacao do agendamento (XX1) na bolinha e no tooltip (fCorSch).
/*/
Static Function fUltExec()

	If FindFunction("U_C68ULTEX")
		aUltF205 := U_C68ULTEX("FINA205")
		aUltDec  := U_C68ULTEX("F0121307")
		cUltF205 := aUltF205[1]
		cUltDec  := aUltDec[1]
	Else
		cUltF205 := "controle de execução não compilado (F0121308)"
		cUltDec  := cUltF205
		aUltF205 := {}
		aUltDec  := {}
	EndIf

Return Nil

/*/{Protheus.doc} fCorSch
Chamado 001021 - V04 secao 3: bolinha antes do nome do Schedule - verde com o
agendamento ativo na XX1 (situacao 0), cinza inativo ou nao identificado.
Tooltip com a descricao da situacao. Roda so com a tela criada.
@type    Static Function
@author  Wanderley M Silva
@since   04/12/2026
@return  Nil
/*/
Static Function fCorSch()

	If Type("oBmpF205") == "O"
		fBmpSch(oBmpF205, aUltF205)
	EndIf
	If Type("oBmpDec") == "O"
		fBmpSch(oBmpDec, aUltDec)
	EndIf

Return Nil

/*/{Protheus.doc} fBmpSch
Chamado 001021 - bolinha e tooltip de um Schedule (retorno da U_C68ULTEX:
[5] situacao na XX1, [6] descricao).
@type    Static Function
@author  Wanderley M Silva
@since   04/12/2026
@param   oBmp, Object, bolinha
@param   aUlt, Array , retorno da U_C68ULTEX
@return  Nil
/*/
Static Function fBmpSch(oBmp, aUlt)
	Local lAtivo := Len(aUlt) >= 5 .And. AllTrim(cValToChar(aUlt[5])) == "0"

	oBmp:SetBmp(IIf(lAtivo, "BR_VERDE", "BR_CINZA"))
	oBmp:cToolTip := IIf(Len(aUlt) >= 6, AllTrim(cValToChar(aUlt[6])), "Situação do agendamento não identificada")
	oBmp:Refresh()

Return Nil

/*/{Protheus.doc} fCorTot
Chamado 001021 - V04 secao 3: Valor Baixado maior que zero em verde (#008000)
e Valor Pendente maior que zero em vermelho (#D00000); zerados em preto.
@type    Static Function
@author  Wanderley M Silva
@since   04/12/2026
@return  Nil
/*/
Static Function fCorTot()

	If Type("oSayVBx") == "O"
		oSayVBx:nClrText := IIf(nTotValBx > 0, RGB(0, 128, 0), RGB(0, 0, 0))
	EndIf
	If Type("oSayVPen") == "O"
		oSayVPen:nClrText := IIf(nTotValPend > 0, RGB(208, 0, 0), RGB(0, 0, 0))
	EndIf

Return Nil

/*/{Protheus.doc} fExecSch
Chamado 001021 - Onda 2 da V03 (secao 5): botao Executar Schedule (U_C68EXECS).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Nil
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - V04 secao 3: escolha da rotina (FINA205 ou U_F0121307); dispara so a escolhida.
/*/
Static Function fExecSch()
	Local aPergBox := {}
	Local aRetBox  := {}
	Local nRot     := 1

	If !FindFunction("U_C68EXECS")
		FWAlertWarning("Rotina U_C68EXECS (fonte F0121308.prw) não compilada.", "FEBA")
		Return Nil
	EndIf

	// Chamado 001021 - V04: {2, descricao, inicial, itens, tamanho, valid, obrigatorio}
	AAdd(aPergBox, {2, "Rotina", 1, {"1=FINA205 - Retorno bancário", "2=U_F0121307 - Decurso de prazo"}, 120, "", .T.})
	If !ParamBox(aPergBox, "Executar Schedule", @aRetBox)
		Return Nil
	EndIf
	// Combo do ParamBox: posicao se nao alterado, texto "n=..." se alterado
	nRot := IIf(ValType(aRetBox[1]) == "N", aRetBox[1], Val(Left(AllTrim(cValToChar(aRetBox[1])), 1)))

	If U_C68EXECS(IIf(nRot == 2, "F0121307", "FINA205"))
		fUltExec()
		fCorSch()
		AEval(aSays, {|x| x:Refresh()})
	EndIf

Return Nil

/*/{Protheus.doc} fMover
Chamado 001021 - Onda 2 da V03 (secao 7): Mover para Recebido / Reprocessar.
Pesquisa propria por periodo da ultima tentativa (inclusivo) e diretorio
(Ambos, PROCESSADO, ERRO), sem depender das marcacoes da tela; move so os
marcados e so depois da confirmacao. Filtro alterado depois da pesquisa
exige nova pesquisa.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Nil
/*/
Static Function fMover()
	Local oDlgMv
	Local oPnlMv
	Local oColumn
	Local aDir   := {"Ambos", "PROCESSADO", "ERRO"}
	Local aCols  := {{"Arquivo", 2, 30}, {"Carteira CAOA", 3, 15}, {"Último processamento", 4, 18}, {"Legenda", 9, 25}, {"Diretório", 6, 12}}
	Local lMoveu := .F.
	Local nX     := 0

	Private aArqMov := {}
	Private aMovFil := {}
	Private oBrwMov
	Private dMovDe  := dFilDe
	Private dMovAte := dFilAte
	Private cMovDir := "Ambos"

	If !FindFunction("U_C68ARQPR") .Or. !FindFunction("U_C68MOVAR")
		FWAlertWarning("Rotinas do fonte F0121308.prw não compiladas.", "FEBA")
		Return Nil
	EndIf

	DEFINE MSDIALOG oDlgMv FROM 000,000 TO 500,860 TITLE "Mover para Recebido / Reprocessar" PIXEL
		TSay():New(007, 005, {|| "Último processamento de"}, oDlgMv,,,,,,.T.,,,070,08)
		TGet():New(005, 078, {|u| If(PCount() > 0, dMovDe := u, dMovDe)}, oDlgMv, 055, 010, "@D",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F.,, "dMovDe")
		TSay():New(007, 138, {|| "até"}, oDlgMv,,,,,,.T.,,,015,08)
		TGet():New(005, 152, {|u| If(PCount() > 0, dMovAte := u, dMovAte)}, oDlgMv, 055, 010, "@D",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F.,, "dMovAte")
		TSay():New(007, 214, {|| "Diretório"}, oDlgMv,,,,,,.T.,,,035,08)
		TComboBox():New(005, 248, {|u| IIf(PCount() > 0, cMovDir := u, cMovDir)}, aDir, 070, 012, oDlgMv,,,,,, .T.)
		TButton():New(005, 325, "Pesquisar", oDlgMv, {|| fMovPesq()}, 50, 11,,,.F.,.T.,.F.,,.F.,,,.F.)

		oPnlMv  := TPanel():New(022, 005, "", oDlgMv, , , , , , 420, 190, .F., .F.)
		oBrwMov := FWBrowse():New(oPnlMv)
		oBrwMov:DisableFilter()
		oBrwMov:DisableConfig()
		oBrwMov:DisableReport()
		oBrwMov:DisableSeek()
		oBrwMov:DisableSaveConfig()
		oBrwMov:SetDataArrayoBrowse()
		oBrwMov:SetArray(aArqMov)
		oBrwMov:AddMarkColumns({|| IIf(fMovMarc(), "LBOK", "LBNO")}, {|| Nil}, {|| fMovTodos()})	// Chamado 001078 - marca com um clique (fUmClique)
		For nX := 1 To Len(aCols)
			oColumn := FWBrwColumn():New()
			oColumn:SetTitle(aCols[nX][1])
			oColumn:SetType("C")
			oColumn:SetSize(aCols[nX][3])
			oColumn:SetDecimal(0)
			oColumn:SetPicture("")
			oColumn:SetData(fBlkMov(aCols[nX][2]))
			oBrwMov:SetColumns({oColumn})
		Next nX
		If ValType(oBrwMov:aColumns) == "A" .And. Len(oBrwMov:aColumns) > 0
			oBrwMov:aColumns[1]:SetTitle("Seleção")
		EndIf
		oBrwMov:Activate()
		fUmClique(oBrwMov, {|| fMovTroca()})	// Chamado 001078

		TSay():New(217, 005, {|| cValToChar(fMovQtd()) + " de " + cValToChar(Len(aArqMov)) + " arquivo(s) marcado(s) | Duplo clique no cabeçalho Seleção: marcar todos"}, oDlgMv,,,,,,.T.,,,300,08)
		TButton():New(230, 260, "Mover para RECEBIDO", oDlgMv, {|| IIf(fMovExec(), lMoveu := .T., Nil)}, 80, 12,,,.F.,.T.,.F.,,.F.,,,.F.)
		TButton():New(230, 345, "Fechar", oDlgMv, {|| oDlgMv:End()}, 50, 12,,,.F.,.T.,.F.,,.F.,,,.F.)
	ACTIVATE MSDIALOG oDlgMv CENTERED

	If lMoveu
		fAtualiza()
	EndIf

Return Nil

/*/{Protheus.doc} fMovPesq
Chamado 001021 - pesquisa do Mover para Recebido (U_C68ARQPR).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Nil
/*/
Static Function fMovPesq()
	Local nDir := AScan({"Ambos", "PROCESSADO", "ERRO"}, {|x| x == cMovDir})

	If Empty(dMovDe) .Or. Empty(dMovAte) .Or. dMovDe > dMovAte
		FWAlertWarning("Informe as datas: as duas preenchidas, com a inicial menor ou igual à final.", "FEBA - Mover para Recebido")
		Return Nil
	EndIf

	MsAguarde({|| aArqMov := U_C68ARQPR(dMovDe, dMovAte, Max(nDir, 1))}, "Pesquisando arquivos", "Aguarde...")
	AEval(aArqMov, {|x| AAdd(x, fDescSit(x[5]))})
	aMovFil := {dMovDe, dMovAte, cMovDir}
	oBrwMov:SetArray(aArqMov)
	oBrwMov:Refresh(.T.)

Return Nil

/*/{Protheus.doc} fMovExec
Chamado 001021 - move os arquivos marcados para o RECEBIDO (U_C68MOVAR),
um a um, e mostra o resultado de cada arquivo (falha parcial nao vira
sucesso geral).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Logical, .T. se algum arquivo foi movido
/*/
Static Function fMovExec()
	Local aSel := {}
	Local cRes := ""
	Local cMsg := ""
	Local nOk  := 0
	Local nX   := 0

	If Empty(aMovFil) .Or. !(aMovFil[1] == dMovDe .And. aMovFil[2] == dMovAte .And. aMovFil[3] == cMovDir)
		aArqMov := {}
		oBrwMov:SetArray(aArqMov)
		oBrwMov:Refresh(.T.)
		FWAlertWarning("Os filtros mudaram depois da pesquisa. Pesquise de novo e marque os arquivos.", "FEBA - Mover para Recebido")
		Return .F.
	EndIf

	AEval(aArqMov, {|x| IIf(x[1], AAdd(aSel, x), Nil)})
	If Empty(aSel)
		FWAlertWarning("Marque ao menos um arquivo.", "FEBA - Mover para Recebido")
		Return .F.
	EndIf

	If !MsgYesNo("Mover " + cValToChar(Len(aSel)) + " arquivo(s) para o RECEBIDO?" + CRLF + CRLF + ;
			"Mover não baixa nem exclui nada. O próximo processamento do retorno (Schedule ou Executar Schedule) processa o arquivo; " + ;
			"a FINA200 retoma da última linha lida e não repete baixas já feitas.", "FEBA - Mover para Recebido")
		Return .F.
	EndIf

	For nX := 1 To Len(aSel)
		cMsg := ""
		If U_C68MOVAR(aSel[nX][7], aSel[nX][8], @cMsg)
			nOk++
			cRes += "MOVIDO      " + aSel[nX][2] + ": " + cMsg + CRLF
		Else
			cRes += "NÃO MOVIDO  " + aSel[nX][2] + ": " + cMsg + CRLF
		EndIf
	Next nX

	fMostraTxt("Mover para Recebido - " + cValToChar(nOk) + " de " + cValToChar(Len(aSel)) + " arquivo(s) movido(s)", cRes)
	fMovPesq()

Return nOk > 0

/*/{Protheus.doc} fBlkMov
Chamado 001021 - bloco de dado da coluna do Mover para Recebido.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   nPos, Numeric, posicao na linha
@return  Block, bloco do SetData
/*/
Static Function fBlkMov(nPos)
Return {|| fCelMov(nPos)}

/*/{Protheus.doc} fCelMov
Chamado 001021 - valor da celula do Mover para Recebido (grid vazia protegida).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   nPos, Numeric, posicao na linha
@return  Undefined, valor ("" fora da lista)
/*/
Static Function fCelMov(nPos)
	Local nAt := oBrwMov:nAt

	If nAt < 1 .Or. nAt > Len(aArqMov)
		Return ""
	EndIf

Return aArqMov[nAt][nPos]

/*/{Protheus.doc} fMovMarc
Chamado 001021 - arquivo em foco marcado (Mover para Recebido).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Logical, .T. marcado
/*/
Static Function fMovMarc()
	Local nAt := IIf(Type("oBrwMov") == "O", oBrwMov:nAt, 0)

	If nAt < 1 .Or. nAt > Len(aArqMov)
		Return .F.
	EndIf

Return aArqMov[nAt][1]

/*/{Protheus.doc} fMovTroca
Chamado 001021 - marca/desmarca o arquivo em foco (Mover para Recebido).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Nil
/*/
Static Function fMovTroca()
	Local nAt := oBrwMov:nAt

	If nAt >= 1 .And. nAt <= Len(aArqMov)
		aArqMov[nAt][1] := !aArqMov[nAt][1]
		oBrwMov:LineRefresh()	// Chamado 001078 - mantem a posicao da grid
	EndIf

Return Nil

/*/{Protheus.doc} fMovTodos
Chamado 001021 - cabecalho Selecao do Mover para Recebido: marca todos; se ja
estavam todos marcados, desmarca.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Nil
/*/
Static Function fMovTodos()
	Local lTodos := fMovQtd() == Len(aArqMov)

	AEval(aArqMov, {|x| x[1] := !lTodos})
	oBrwMov:Refresh()

Return Nil

/*/{Protheus.doc} fMovQtd
Chamado 001021 - quantidade de arquivos marcados (Mover para Recebido).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Numeric, quantidade
/*/
Static Function fMovQtd()
	Local nQtd := 0

	AEval(aArqMov, {|x| nQtd += IIf(x[1], 1, 0)})

Return nQtd

/*/{Protheus.doc} fUmClique
Chamado 001078 - marca com um clique na coluna de selecao (primeira) do FWBrowse.
O duplo clique da coluna fica sem acao, porque o FWBrowse o executa duas vezes
(marcava e desmarcava). Chamar depois do Activate da grid.
@type    Static Function
@author  Wanderley M Silva
@since   23/12/2026
@param   oBrw  , Object, grid (FWBrowse)
@param   bMarca, Block , marca/desmarca a linha em foco
@return  Nil
/*/
Static Function fUmClique(oBrw, bMarca)
	Local oGrd  := oBrw:oBrowse
	Local bCliq := oGrd:bRowLeftClick
	Local bMove := oGrd:bCursorMove
	Local nAlvo := -1

	// O clique chega antes de o FWBrowse mudar de linha: se for em outra linha, marca depois do movimento
	oGrd:bRowLeftClick := {|a, b, c, d| Eval(bCliq, a, b, c, d), nAlvo := fCliSel(oBrw, b, bMarca)}
	oGrd:bCursorMove   := {|a, b, c, d, e| Eval(bMove, a, b, c, d, e), IIf(nAlvo >= 0 .And. nAlvo == oBrw:nCursorPos, Eval(bMarca), Nil), nAlvo := -1}

Return Nil

/*/{Protheus.doc} fCliSel
Chamado 001078 - clique na grid: marca se foi na coluna de selecao da linha em
foco. A coluna sai da posicao do mouse, porque a informada pelo SmartClient web
pode vir errada quando a grid recebe o foco no clique.
@type    Static Function
@author  Wanderley M Silva
@since   23/12/2026
@param   oBrw  , Object , grid (FWBrowse)
@param   nX    , Numeric, posicao horizontal do clique
@param   bMarca, Block  , marca/desmarca a linha em foco
@return  Numeric, linha visivel a marcar depois do movimento (-1 = nenhuma)
/*/
Static Function fCliSel(oBrw, nX, bMarca)
	Local aRect := {}
	Local aCols := oBrw:oBrowse:GetColumnsSize()
	Local aPos  := {}
	Local aFim  := {}
	Local nIni  := 0
	Local nI    := 0

	// Celula clicada: {topo, esquerda, base, direita}; sem as colunas anteriores chega ao inicio da grid
	// Ao receber o foco a grid pode trocar de coluna entre as leituras: repete ate a posicao ficar igual
	For nI := 1 To 5
		aRect := {}
		aPos  := oBrw:oBrowse:GetCursorPos()
		oBrw:oBrowse:GetCellRect(aRect)
		aFim  := oBrw:oBrowse:GetCursorPos()
		If Len(aRect) < 4 .Or. Empty(aCols) .Or. Len(aPos) < 2 .Or. Len(aFim) < 2
			Return -1
		EndIf
		If aPos[1] == aFim[1] .And. aPos[2] == aFim[2]
			Exit
		EndIf
	Next nI
	If nI > 5
		Return -1
	EndIf
	nIni := aRect[2]
	For nI := 1 To Min(aPos[2], Len(aCols))
		nIni -= aCols[nI]
	Next nI
	If nX < nIni .Or. nX >= nIni + aCols[1]
		Return -1
	EndIf
	If aPos[1] <> oBrw:nCursorPos
		Return aPos[1]
	EndIf
	Eval(bMarca)

Return -1

/*/{Protheus.doc} fMarcadoT
Chamado 001021 - Onda 4 da V03: ocorrencia da linha marcada (pelo RECNO da ZI1).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Logical, .T. marcada
/*/
Static Function fMarcadoT()
	Local nAt := IIf(Type("oFwBrwTits") == "O", oFwBrwTits:nAt, 0)

	If nAt < 1 .Or. nAt > Len(aTitVis)
		Return .F.
	EndIf

Return AScan(aMarcaT, {|x| x == aTitVis[nAt][T_RECZI1]}) > 0

/*/{Protheus.doc} fMarcaT
Chamado 001021 - marca/desmarca a ocorrencia em foco (clique na Selecao).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Nil
/*/
Static Function fMarcaT()
	Local aTit := fTitAtu()
	Local nPos := 0

	If Empty(aTit) .Or. aTit[T_RECZI1] <= 0
		Return Nil
	EndIf

	nPos := AScan(aMarcaT, {|x| x == aTit[T_RECZI1]})
	If nPos > 0
		ADel(aMarcaT, nPos)
		ASize(aMarcaT, Len(aMarcaT) - 1)
	Else
		AAdd(aMarcaT, aTit[T_RECZI1])
	EndIf
	oFwBrwTits:LineRefresh()	// Chamado 001078 - mantem a posicao da grid
	oSayOco:Refresh()

Return Nil

/*/{Protheus.doc} fMarcaTodT
Chamado 001021 - cabecalho Selecao da analitica: marca as ocorrencias exibidas;
se ja estavam todas marcadas, desmarca.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Nil
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - corrige "variable does not exist X" (AScan aninhado no AEval).
/*/
Static Function fMarcaTodT()
	Local lTodos := !Empty(aTitVis)
	Local nX     := 0

	// Chamado 001021 - laco no lugar do AEval: o bloco interno do AScan nao enxerga o parametro do bloco externo
	// (erro "variable does not exist X" no duplo clique do cabecalho Sel.)
	For nX := 1 To Len(aTitVis)
		If AScan(aMarcaT, {|y| y == aTitVis[nX][T_RECZI1]}) == 0
			lTodos := .F.
			Exit
		EndIf
	Next nX

	If lTodos
		aMarcaT := {}
	Else
		For nX := 1 To Len(aTitVis)
			If aTitVis[nX][T_RECZI1] > 0 .And. AScan(aMarcaT, {|y| y == aTitVis[nX][T_RECZI1]}) == 0
				AAdd(aMarcaT, aTitVis[nX][T_RECZI1])
			EndIf
		Next nX
	EndIf
	oFwBrwTits:Refresh()
	oSayOco:Refresh()

Return Nil

/*/{Protheus.doc} fLimpMarT
Chamado 001021 - limpa a selecao da analitica (botao Limpar selecao) ou so a
das ocorrencias fora do filtro (V03 secao 4).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   lSoOcultas, Logical, .T. = so as ocorrencias que nao estao exibidas
@return  Nil
/*/
Static Function fLimpMarT(lSoOcultas)
	Local aNova := {}
	Local nX    := 0

	If lSoOcultas
		For nX := 1 To Len(aMarcaT)
			If AScan(aTitVis, {|x| x[T_RECZI1] == aMarcaT[nX]}) > 0
				AAdd(aNova, aMarcaT[nX])
			EndIf
		Next nX
	EndIf
	aMarcaT := aNova

Return Nil

/*/{Protheus.doc} fAcaoFin
Chamado 001021 - Onda 4 da V03: Gerar RA, Estornar RA e Nova Remessa
(F0121309) com as ocorrencias marcadas e exibidas ou, sem marcacao, a
ocorrencia em foco. Depois de uma operacao, limpa a selecao e atualiza a
tela (V03 secao 4).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cAcao, Character, RA = Gerar RA; ES = Estornar RA; NR = Nova Remessa
@return  Nil
/*/
Static Function fAcaoFin(cAcao)
	Local aRecs  := AClone(aMarcaT)
	Local aTit   := {}
	Local cFunc  := IIf(cAcao == "RA", "U_C68GERRA", IIf(cAcao == "ES", "U_C68ESTRA", "U_C68NOVRE"))
	Local lMudou := .F.

	If !FindFunction(cFunc)
		FWAlertWarning("Rotina " + cFunc + " (fonte F0121309.prw) não compilada.", "FEBA")
		Return Nil
	EndIf

	If Empty(aRecs)
		aTit := fTitAtu()
		If !Empty(aTit) .And. aTit[T_RECZI1] > 0
			AAdd(aRecs, aTit[T_RECZI1])
		EndIf
	EndIf
	If Empty(aRecs)
		FWAlertWarning("Marque as ocorrências na coluna Seleção ou posicione uma ocorrência.", "FEBA")
		Return Nil
	EndIf

	Do Case
		Case cAcao == "RA"
			lMudou := U_C68GERRA(aRecs)
		Case cAcao == "ES"
			lMudou := U_C68ESTRA(aRecs)
		Otherwise
			lMudou := U_C68NOVRE(aRecs)
	EndCase

	If lMudou
		aMarcaT := {}
		fAtualiza()
	EndIf

Return Nil

/*/{Protheus.doc} fSEBCls
Chamado 001021 - classes iniciais parametrizadas na SEB (EB_XCLASS S/P/E,
matriz da V03 aprovada pelo Eder em 03/12/2026), retorno (EB_TIPO R), por
banco|ocorrencia|motivo. Somente leitura para a FEBA: o padrao nao usa o
campo e o processamento do retorno nao muda.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Object, JsonObject com as classes (Nil sem o campo EB_XCLASS)
/*/
Static Function fSEBCls()
	Local oSEB      := Nil
	Local cAliasQry := ""
	Local cQuery    := ""

	If Select("SEB") == 0
		ChkFile("SEB")
	EndIf
	If SEB->(FieldPos("EB_XCLASS")) == 0
		Return Nil
	EndIf

	oSEB   := JsonObject():New()
	cQuery := "SELECT EB_BANCO, EB_REFBAN, EB_MOTBAN, EB_XCLASS FROM " + RetSqlName("SEB") + " "
	cQuery += " WHERE D_E_L_E_T_ = ' ' "
	cQuery += "   AND EB_FILIAL = '" + xFilial("SEB") + "' "
	cQuery += "   AND EB_TIPO = 'R' "
	cQuery += "   AND EB_XCLASS IN ('S','P','E') "
	cAliasQry := GetNextAlias()
	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
	While (cAliasQry)->(!EoF())
		oSEB[AllTrim((cAliasQry)->EB_BANCO) + "|" + AllTrim((cAliasQry)->EB_REFBAN) + "|" + AllTrim(cValToChar((cAliasQry)->EB_MOTBAN))] := ;
			AllTrim((cAliasQry)->EB_XCLASS)
		(cAliasQry)->(DbSkip())
	EndDo
	(cAliasQry)->(DbCloseArea())

Return oSEB

/*/{Protheus.doc} fSEBMot
Chamado 001021 - V04 Ajuste 02: descricao dos motivos do retorno (EB_TIPO R)
na SEB vigente, por banco|ocorrencia|motivo. Lida a cada carga da tela, entao
inclusao ou alteracao na FINA140 aparece no Atualizar sem reprocessar o
retorno; nada e gravado na ZI1.
@type    Static Function
@author  Wanderley M Silva
@since   07/12/2026
@return  Object, JsonObject com as descricoes (Nil sem o campo EB_DESCMOT)
/*/
Static Function fSEBMot()
	Local oMot      := Nil
	Local cAliasQry := ""
	Local cQuery    := ""

	If Select("SEB") == 0
		ChkFile("SEB")
	EndIf
	If SEB->(FieldPos("EB_DESCMOT")) == 0
		Return Nil
	EndIf

	oMot   := JsonObject():New()
	cQuery := "SELECT EB_BANCO, EB_REFBAN, EB_MOTBAN, EB_DESCMOT FROM " + RetSqlName("SEB") + " "
	cQuery += " WHERE D_E_L_E_T_ = ' ' "
	cQuery += "   AND EB_FILIAL = '" + xFilial("SEB") + "' "
	cQuery += "   AND EB_TIPO = 'R' "
	cQuery += "   AND EB_MOTBAN <> ' ' "
	cAliasQry := GetNextAlias()
	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
	While (cAliasQry)->(!EoF())
		oMot[AllTrim((cAliasQry)->EB_BANCO) + "|" + AllTrim((cAliasQry)->EB_REFBAN) + "|" + AllTrim((cAliasQry)->EB_MOTBAN)] := ;
			AllTrim((cAliasQry)->EB_DESCMOT)
		(cAliasQry)->(DbSkip())
	EndDo
	(cAliasQry)->(DbCloseArea())

Return oMot

/*/{Protheus.doc} fClsSEB
Chamado 001021 - classe inicial da ocorrencia pela SEB: para cada motivo do
retorno (Bradesco 400: ate cinco pares, sem "00"), a linha do motivo e, sem
ela, a linha da ocorrencia sem motivo (especifico antes do generico). Com
varios motivos, vale a pior (V03 secao 14: rejeicao prevalece sobre
ressalva; nao classificar so pelo primeiro).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   oSEB , Object   , classes da fSEBCls (Nil = sem parametrizacao)
@param   cBco , Character, banco do arquivo
@param   cOcor, Character, ocorrencia do banco (ZI1_OCORR)
@param   cMot , Character, motivos do banco (ZI1_MOTBX)
@param   lBrad, Logical  , .T. = banco 237 (motivos em pares)
@return  Character, S / P / E ou vazio (nao parametrizada)
/*/
Static Function fClsSEB(oSEB, cBco, cOcor, cMot, lBrad)
	Local aMot  := {}
	Local cBase := ""
	Local cCls  := ""
	Local cRet  := ""
	Local nX    := 0

	If ValType(oSEB) <> "J"
		Return ""
	EndIf

	cBase := AllTrim(cValToChar(cBco)) + "|" + AllTrim(cValToChar(cOcor)) + "|"
	cMot  := AllTrim(cValToChar(cMot))
	If lBrad
		For nX := 1 To Len(cMot) Step 2
			If !Empty(SubStr(cMot, nX, 2)) .And. !(SubStr(cMot, nX, 2) == "00")
				AAdd(aMot, SubStr(cMot, nX, 2))
			EndIf
		Next nX
	ElseIf !Empty(cMot) .And. !(cMot == Replicate("0", Len(cMot)))
		AAdd(aMot, cMot)
	EndIf
	If Empty(aMot)
		AAdd(aMot, "")
	EndIf

	For nX := 1 To Len(aMot)
		cCls := ""
		If !Empty(aMot[nX]) .And. ValType(oSEB[cBase + aMot[nX]]) == "C"
			cCls := oSEB[cBase + aMot[nX]]
		ElseIf ValType(oSEB[cBase]) == "C"
			cCls := oSEB[cBase]
		EndIf
		cRet := fPior(cRet, cCls)
	Next nX

Return cRet

/*/{Protheus.doc} fPior
Chamado 001021 - a pior de duas classes (E > P > S; vazio nao conta).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cCls1, Character, classe
@param   cCls2, Character, classe
@return  Character, a pior das duas
/*/
Static Function fPior(cCls1, cCls2)
	Local nP1 := IIf(Empty(cCls1), 0, At(cCls1, "SPE"))
	Local nP2 := IIf(Empty(cCls2), 0, At(cCls2, "SPE"))
Return IIf(nP2 > nP1, cCls2, cCls1)
