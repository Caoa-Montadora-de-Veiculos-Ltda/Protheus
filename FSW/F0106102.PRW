#Include "Totvs.ch"
#Include "FWMVCDef.ch"

//-----------------------------------------------------------------------------
/*/{Protheus.doc} F0106102
Ponto de entrada principal para a rotina de Estorno em Massa de Títulos,
permitindo a seleção de títulos a receber para estorno de baixa, estorno
de compensação ou exclusão.
@type function
@author Alan Oliveira / Wanderley M Silva
@since 10/06/2025
@version 2.0
@history 31/07/2025; Wanderley M Silva; Mescladas funcionalidades de colunas extras e update da Z13. Código padronizado.
@history 04/08/2025; Wanderley M Silva; Unificado parâmetro de Empresa para multi-seleção.
@history 02/12/2026; Joni; Chamado 001030 (cenário 249, evidências do Éder):
         1) Est.Baixa: lista todo título com baixa ativa na SE5 (com ou sem banco, total ou parcial), ligada
            pela filial da SE5 (antes pela E5_FILORIG e só saldo zero); estorna todas as baixas ativas do título
            (AUTSEQ); baixa conciliada ou de outra rotina (CEC na FINA450, LIQ, FAT) aparece sinalizada
            e não pode ser marcada.
         2) Est.Compens.: RA/NCC com compensação ativa (também usado em parte e da LSMW); os títulos
            compensados vêm da mesma busca do estorno (getDocumen). Sai o dToc na data da compensação.
         3) Exc.Titulos: RA de qualquer forma de inclusão (fora as origens de outros módulos); a Divisão
            informada traz também os títulos sem divisão (cargas LSMW sem E1_XDIVIS).
         4) Exc.Titulos: Memo (E1_XCODRAZ = F) em borderô não pode ser marcado nem excluído.
         5) Exc.Titulos: título com WF pendente, questionado, reprovado ou sem aprovação (tipo SAP com
            ZE8_GERAWF = S e sem WF) não pode ser marcado nem excluído; conferido de novo antes de excluir.
         6) Rodapé com a quantidade selecionada, confirmação antes de processar e totais no log.
/*/
//-----------------------------------------------------------------------------
User Function F0106102()
	//--- Declaração de Variáveis ---
	Local aArea    As Array
	Local aPergs   As Array
	Local xPar2    As Character
	Local xPar3    As Date
	Local xPar4    As Date
	Local aRet         := {}

	Private xPar1    As Character
	
	Private cMarca    As Character
	//--- Inicialização de Variáveis ---
	aArea    := FWGetArea()
	aPergs   := {}
	xPar1    := Space(100) // Aumentamos o tamanho para comportar várias filiais
	xPar2    := Space(GetSx3Cache("E1_XDIVIS","X3_TAMANHO"))
	xPar3    := Ctod(Space(8))
	xPar4    := Ctod(Space(8))

	Private cPastaErro 		:= "C:\TOTVS_LOG\"
	Private cNomeErro  		:= "estornno_" + dToS(Date()) + "_" + StrTran(Time(), ":", "-") + ".txt"
	Private cTextoErro      := ""

	// Filtro Avançado
	Private _aParInf 	:= {}
	Private cProFilFil	:= ""
	Private c1Avancado  := ""
	Private c1CpAvanc   := ""
	Private c2Avancado  := ""
	Private c2CpAvanc   := ""
	Private c3Avancado  := ""
	Private c3CpAvanc   := ""
	Private c4Avancado  := ""
	Private c4CpAvanc   := ""
	Private c5Avancado  := ""
	Private c5CpAvanc   := ""
	Private c6Avancado  := ""
	Private c6CpAvanc   := ""

	Private lMsErroAuto 	:= .F.
	Private lAutoErrNoFile  := .T.
	Private lMsHelpAuto 	:= .T.

	//Adicionando os parametros do ParamBox
	aAdd(aPergs, {1,"Empresa"           , xPar1,  "", "U_ZSelEmp()", ""	 , ".T.", 80,  .F.})
	aAdd(aPergs, {1,"Divisão"           , xPar2, "", ".T.", "", ".T.", 80, .F.})
	aAdd(aPergs, {1,"Emissão Inicial"   , xPar3, "", ".T.", "", ".T.", 80, .T.})
	aAdd(aPergs, {1,"Emissão Final "    , xPar4, "", ".T.", "", ".T.", 80, .T.})
	aAdd(aPergs, {3,"Tipo Processo"     , 1, {"Est.Baixa","Est.Compens.","Exc.Titulos"}, 100,'.T.',.T.})
	aAdd(aPergs, {3,"Filtro Avançado 1:", 2, {"Sim","Não"},80,"",.F.})
	aAdd(aPergs, {3,"Filtro Avançado 2:", 2, {"Sim","Não"},80,"",.F.})
	aAdd(aPergs, {3,"Filtro Avançado 3:", 2, {"Sim","Não"},80,"",.F.})
	aAdd(aPergs, {3,"Filtro Avançado 4:", 2, {"Sim","Não"},80,"",.F.})
	aAdd(aPergs, {3,"Filtro Avançado 5:", 2, {"Sim","Não"},80,"",.F.})
	aAdd(aPergs, {3,"Filtro Avançado 6:", 2, {"Sim","Não"},80,"",.F.})

	If !ExistDir(cPastaErro)
		MakeDir(cPastaErro)
	EndIf
//	If ParamBox(aPergs, "Informe os parametros")
	If ParamBox(aPergs, "Informe os parametros", @aRet , , , .T. /*lCentered*/, 0, 0, , , .T. /*lCanSave*/, .T. /*lUserSave*/)
		fMontaTela()
	EndIf

	FWRestArea(aArea)
Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fMontaTela
Monta a tela principal com um browse de marcação (FWMarkBrowse) para que
o usuário selecione os títulos que serão processados.
@author Alan Oliveira / Wanderley M Silva
@since 10/06/2025
@history 31/07/2025; Wanderley M Silva; Padronização e adição de campos na temp.
@history 04/08/2025; Wanderley M Silva; Unificado parâmetro de Empresa para multi-seleção.
@type function
/*/
//-----------------------------------------------------------------------------
Static Function fMontaTela()
	//--- Declaração de Variáveis ---
	Local aArea      As Array
	Local aCampos    As Array
	Local oTempTable As Object
	Local aColunas   As Array
	Local cFontPad   As Character
	Local oFontGrid  As Object
	//--- Inicialização de Variáveis ---
	aArea      := GetArea()
	aCampos    := {}
	oTempTable := Nil
	aColunas   := {}
	cFontPad   := 'Tahoma'
	oFontGrid  := TFont():New(cFontPad,,-14)

	Private oDlgMark
	Private oPanGrid
	Private oPanRod                  // Chamado 001030: rodapé com a quantidade selecionada
	Private oSayQtd
	Private nQtdSel   := 0           // Chamado 001030: quantidade de títulos marcados
	Private oMarkBrowse
	Private cAliasTmp := GetNextAlias()
	Private aRotina   := MenuDef()
	Private cMarcaZ0  := "XX"

	Private aTamanho := MsAdvSize()
	Private nJanLarg := aTamanho[5]
	Private nJanAltu := aTamanho[6]

	//Adiciona as colunas que serão criadas na temporária
	aAdd(aCampos, { 'OK'		, 'C', 2, 0})
	aAdd(aCampos, { 'E1_FILORIG', 'C', GetSx3Cache("E1_FILORIG","X3_TAMANHO"), 0})
	aAdd(aCampos, { 'E1_FILIAL'	, 'C', GetSx3Cache("E1_FILIAL" ,"X3_TAMANHO"), 0})
	aAdd(aCampos, { 'E1_XDIVIS'	, 'C', GetSx3Cache("E1_XDIVIS" ,"X3_TAMANHO"), 0})
	aAdd(aCampos, { 'REGCON'    , 'C', 20, 0, ''})
	aAdd(aCampos, { 'E1_PREFIXO', 'C', GetSx3Cache("E1_PREFIXO","X3_TAMANHO"), 0})
	aAdd(aCampos, { 'E1_NUM'	, 'C', GetSx3Cache("E1_NUM"    ,"X3_TAMANHO"), 0})
	aAdd(aCampos, { 'E1_TIPO'	, 'C', GetSx3Cache("E1_TIPO"   ,"X3_TAMANHO"), 0})
	aAdd(aCampos, { 'E1_PARCELA', 'C', GetSx3Cache("E1_PARCELA","X3_TAMANHO"), 0})
	aAdd(aCampos, { 'E1_CLIENTE', 'C', GetSx3Cache("E1_CLIENTE","X3_TAMANHO"), 0})
	aAdd(aCampos, { 'E1_LOJA'	, 'C', GetSx3Cache("E1_LOJA"   ,"X3_TAMANHO"), 0})
	aAdd(aCampos, { 'E1_XNOME'	, 'C', GetSx3Cache("A1_NOME"   ,"X3_TAMANHO"), 0})
	aAdd(aCampos, { 'E1_EMISSAO', 'D', GetSx3Cache("E1_EMISSAO","X3_TAMANHO"), 0})
	aAdd(aCampos, { 'E1_VALOR'	, 'N', GetSx3Cache("E1_VALOR"  ,"X3_TAMANHO"), 2})
	aAdd(aCampos, { 'E5_MOTBX'  , 'C', GetSx3Cache("E5_MOTBX"  ,"X3_TAMANHO"), 0})
	aAdd(aCampos, { 'E1_BAIXA',   'D', GetSx3Cache("E1_BAIXA",  "X3_TAMANHO"), 0})
	aAdd(aCampos, { 'E1_XNUMATR', 'C', GetSx3Cache("E1_XNUMATR","X3_TAMANHO"), 0})
	aAdd(aCampos, { 'E1_XREFER',  'C', GetSx3Cache("E1_XREFER", "X3_TAMANHO"), 0})
	aAdd(aCampos, { 'E1_XTPSAP',  'C', GetSx3Cache("E1_XTPSAP", "X3_TAMANHO"), 0})
	aAdd(aCampos, { 'E1_XSTAPRO', 'C', GetSx3Cache("E1_XSTAPRO","X3_TAMANHO"), 0}) // Chamado 001030
	aAdd(aCampos, { 'XBLOQ'     , 'C', 40, 0})  // Chamado 001030: motivo de não poder marcar (vazio = pode)
	aAdd(aCampos, { 'XVINC'     , 'C', 250, 0}) // Chamado 001060: títulos compensados com o RA/NCC (só informação)
	aAdd(aCampos, { 'RECSE1'	, 'N', 15, 0})

	oTempTable:= FWTemporaryTable():New(cAliasTmp)
	oTempTable:SetFields( aCampos )
	oTempTable:Create()

	//FWAlertInfo("SÓ SERÁ PERMITIDO O ESTORNO DOS TÍTULOS TIPO NCC/RA!", "ATENÇÃO!")

	DEFINE MSDIALOG oDlgMark TITLE 'Títulos para Estorno' FROM 000, 000  TO nJanAltu, nJanLarg COLORS 0, 16777215 PIXEL
	// Chamado 001030: a grade perde 21 pixels embaixo para o rodapé com a quantidade selecionada
	oPanGrid := tPanel():New(001, 001, '', oDlgMark, , , , RGB(000,000,000), RGB(254,254,254), (nJanLarg/2)-1, (nJanAltu/2) - 22)
	oPanRod  := tPanel():New((nJanAltu/2) - 20, 001, '', oDlgMark, , , , RGB(000,000,000), RGB(240,240,240), (nJanLarg/2)-1, 19)
	oSayQtd  := TSay():New(004, 006, {|| fTxtQtd()}, oPanRod, , oFontGrid, , , , .T., , , (nJanLarg/2) - 20, 12)
	oMarkBrowse := FWMarkBrowse():New()
	oMarkBrowse:SetAlias(cAliasTmp)

	Processa({|| fPopula()}, 'Processando...')

	aColunas := fCriaCols()

	// Chamado 001060: o título dizia "APENAS PERMITIDO SELECIONAR OS TIPOS NCC/RA" nas três opções; agora diz o
	// que cada opção lista
	If MV_PAR05 == 1
		oMarkBrowse:SetDescription('Estorno de Baixa - títulos com baixa ativa (com banco ou por motivo sem banco)')
	ElseIf MV_PAR05 == 2
		oMarkBrowse:SetDescription('Estorno de Compensação - selecione o RA/NCC; os títulos compensados com ele aparecem na coluna Títulos Compensados')
	Else
		oMarkBrowse:SetDescription('Exclusão de Títulos')
	EndIf
	oMarkBrowse:DisableFilter()
	oMarkBrowse:DisableConfig()
	oMarkBrowse:DisableSeek()
	oMarkBrowse:DisableSaveConfig()
	oMarkBrowse:SetFontBrowse(oFontGrid)
	oMarkBrowse:SetFieldMark("OK")
	oMarkBrowse:SetMark(cMarca,cAliasTmp,"OK")
	oMarkBrowse:SetTemporary(.T.)
	oMarkBrowse:SetColumns(aColunas)

	oMarkBrowse:SetValid({|| F106VLD()})
	// Chamado 001030: contador de selecionados (marcar um e marcar todos)
	oMarkBrowse:SetAfterMark({|| fAtuRodape()})
	oMarkBrowse:SetAllMark({|| fMarcaTd()})

	//oMarkBrowse:AllMark()
	oMarkBrowse:SetOwner(oPanGrid)
	oMarkBrowse:Activate()
	ACTIVATE MsDialog oDlgMark CENTERED

	oTempTable:Delete()
	oMarkBrowse:DeActivate()

	RestArea(aArea)
Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} MenuDef
Define o menu de botões (Ações Relacionadas) para o browse de estornos.
@author Alan Oliveira
@since 10/06/2025
@history 31/07/2025; Wanderley M Silva; Padronização de Protheus.doc.
@type function
@return aRotina, Array, Array com as definições de menu.
/*/
//-----------------------------------------------------------------------------
Static Function MenuDef()
	Local aRotina As Array
	aRotina := {}

	ADD OPTION aRotina TITLE 'Estorno'  ACTION 'u_F106AUX1'     OPERATION 2 ACCESS 0
Return aRotina

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fPopula
Executa a query SQL apropriada com base na seleção do usuário e popula a
tabela temporária usada no browse.
@author Alan Oliveira / Wanderley M Silva
@since 10/06/2025
@history 31/07/2025; Wanderley M Silva; Adicionados novos campos e otimizada a busca de nome.
@history 04/08/2025; Wanderley M Silva; Unificado parâmetro de Empresa para multi-seleção.
@type function
/*/
//-----------------------------------------------------------------------------
Static Function fPopula()
	//--- Declaração de Variáveis ---
	Local cQryDados As Character
	Local nTotal    As Number
	Local nAtual    As Number
	Local _cTitCo   As Character
	Local cFiltroFil As Character
	Local cQryRel
	Local cE5       := RetSqlName("SE5")
	Local cBxAtiva  := ""
	Local aFilhos   := {}
	Local nF        := 0
	Local cBloq     := ""
	Local cVinc     := ""

	//--- Inicialização de Variáveis ---
	cQryDados := ''
	nTotal    := 0
	nAtual    := 0
	_cTitCo   := ""
	cFiltroFil:= StrTran(MV_PAR01, " ", "")
	cFiltroFil:= "'" + StrTran(cFiltroFil, ",", "','") + "'"

	_aParInf := { 2,MV_PAR06,MV_PAR07,MV_PAR08,MV_PAR09,MV_PAR10,MV_PAR11}
	u_ZCREXECREL( XFILIAL("ZCR"), SuperGetMV("CAOA_PRE1C",.F.,"000022"), 0) // 0 = _aparinf preenchido
	cQryRel := U_ExecFilAvanc( .f.)//------------ FILTRO AVANCADO ------------
	If !Empty(MV_PAR02)
		// Chamado 001030: a Divisão informada traz também o título sem divisão (as cargas LSMW de RA vieram
		// sem E1_XDIVIS e sumiam da lista com a Divisão preenchida nos parâmetros)
		cQryRel += " AND SE1.E1_XDIVIS IN ('"+MV_PAR02+"',' ') "+ CRLF
	Endif

	If MV_PAR05 == 1 //Estorno de Baixa
		// Chamado 001030: antes o título só entrava com saldo zero e com um movimento ligado pela E5_FILORIG
		// (a filial onde a baixa foi feita, que pode ser outra que a do título), sem olhar se a baixa já tinha
		// sido estornada. Agora entra o título com baixa ATIVA na SE5 (com ou sem banco, total ou parcial),
		// ligada pela filial da SE5, a mesma chave que a BUSBAIXA usa para estornar.
		cBxAtiva := fBxAtiva()
		cQryDados += "SELECT "+ CRLF
		cQryDados += "  SE1.E1_FILORIG AS FILORIG, SE1.E1_FILIAL AS XEMP, SE1.E1_XDIVIS AS XDIVIS, SE1.E1_PREFIXO AS PREFIXO, SE1.E1_NUM AS NUMERO, SE1.E1_TIPO AS TIPO,  SE1.E1_CLIENTE AS CLIENTE, "+ CRLF
		cQryDados += "  SE1.E1_LOJA AS LOJA, SE1.E1_EMISSAO AS EMISSAO, SE1.E1_VALOR AS VALOR, SE1.R_E_C_N_O_ RECSE1, SE1.E1_PARCELA AS PARCELA, E1_NUM||E1_TIPO ||E1_LOJA AS DOCUMENTO,"+ CRLF
		cQryDados += "  SE1.E1_NOMCLI, SE1.E1_XNUMATR, SE1.E1_XREFER, SE1.E1_XTPSAP, SE1.E1_BAIXA, SE1.E1_XSTAPRO, " + CRLF
		cQryDados += "  (SELECT MAX(BX.E5_MOTBX) FROM "+cE5+" BX WHERE "+cBxAtiva+") AS MOTBX, "+ CRLF
		cQryDados += "  (SELECT MAX(BX.E5_RECONC) FROM "+cE5+" BX WHERE "+cBxAtiva+") AS RECONC, "+ CRLF
		cQryDados += "  (SELECT MAX(BX.E5_MOTBX) FROM "+cE5+" BX WHERE "+cBxAtiva+" AND BX.E5_MOTBX IN ('CEC','LIQ','FAT')) AS MOTOUT, "+ CRLF
		cQryDados += "  2 AS ORIGEM "+ CRLF
		cQryDados += "FROM "+RetSqlName("SE1")+" SE1 "+ CRLF
		cQryDados += "WHERE "+ CRLF
		// Chamado 001060: o RA/NCC também entra (ex.: RA da LSMW baixado pelo motivo RDS, sem banco); a
		// compensação dele (CMP) continua fora, ela é estornada no Est.Compens. (fBxCond)
		cQryDados += " SE1.E1_BAIXA <> ' ' "+ CRLF
		cQryDados += " AND SE1.D_E_L_E_T_ = ' ' "+ CRLF
		cQryDados += " AND SE1.E1_EMISSAO BETWEEN '"+dtos(MV_PAR03)+"' AND '"+dtos(MV_PAR04)+"' "+ CRLF
		cQryDados += " AND EXISTS (SELECT 1 FROM "+cE5+" BX WHERE "+cBxAtiva+") "+ CRLF

		cQryDados += cQryRel + CRLF

	ElseIf MV_PAR05 == 2 //Estorno de Compensação
		// Chamado 001030: o RA/NCC entrava só com SALDO = 0 e com um movimento NÃO-CMP dele na SE5 ligado pela
		// E5_FILORIG: ficavam de fora o RA usado em parte (ex.: RA de 10.000,00 com saldo de 2.611,00) e o RA
		// sem esse movimento ou com outra filial de origem. Os títulos compensados vinham de uma terceira
		// consulta com a data da compensação em dToc ('dd/mm/aaaa' contra 'aaaammdd') e o filtro de emissão.
		// Agora: lista o RA/NCC com compensação ATIVA (fExistCmp, mesma regra do getDocumen) e, embaixo de
		// cada um, os títulos compensados que o estorno vai desfazer (o próprio getDocumen).
		cQryDados += "SELECT "+ CRLF
		cQryDados += "    SE1.E1_FILORIG AS FILORIG , SE1.E1_FILIAL AS XEMP, SE1.E1_XDIVIS AS XDIVIS , SE1.E1_PREFIXO AS PREFIXO, SE1.E1_NUM AS NUMERO, "+ CRLF
		cQryDados += "    SE1.E1_TIPO AS TIPO,  SE1.E1_PARCELA AS PARCELA, SE1.E1_CLIENTE AS CLIENTE, SE1.E1_LOJA AS LOJA, SE1.E1_VALOR  AS VALOR, "+ CRLF
		cQryDados += "    SE1.E1_NOMCLI, SE1.E1_XNUMATR, SE1.E1_XREFER, SE1.E1_XTPSAP, SE1.E1_BAIXA, SE1.E1_XSTAPRO, ' ' AS RECONC, " + CRLF
		cQryDados += "    SE1.E1_PREFIXO||SE1.E1_NUM||SE1.E1_PARCELA||SE1.E1_TIPO||SE1.E1_LOJA AS DOCUMENTO, SE1.R_E_C_N_O_ RECSE1, 1 AS ORIGEM, 'CMP' AS MOTBX, SE1.E1_EMISSAO AS EMISSAO "+ CRLF
		cQryDados += "FROM "+RetSqlName("SE1")+" SE1 "+ CRLF
		cQryDados += "WHERE "+ CRLF
		cQryDados += "        SE1.E1_TIPO IN ('RA','NCC') "+ CRLF
		cQryDados += "    AND SE1.E1_SALDO   < SE1.E1_VALOR "+ CRLF
		cQryDados += "    AND SE1.D_E_L_E_T_ = ' ' "+ CRLF
		cQryDados += "    AND SE1.E1_EMISSAO BETWEEN '"+dtos(MV_PAR03)+"' AND '"+dtos(MV_PAR04)+"' "+ CRLF
		cQryDados += fExistCmp() + CRLF
		cQryDados += cQryRel + CRLF
		cQryDados += "ORDER BY SE1.E1_FILORIG, SE1.E1_PREFIXO, SE1.E1_NUM, SE1.E1_PARCELA, SE1.E1_TIPO "+ CRLF

	Else //Exclusão de Títulos
		cQryDados := " SELECT DISTINCT "+ CRLF
		cQryDados += "     SE1.E1_FILORIG AS FILORIG, SE1.E1_FILIAL AS XEMP, SE1.E1_XDIVIS AS XDIVIS, SE1.E1_PREFIXO AS PREFIXO, SE1.E1_NUM AS NUMERO, SE1.E1_TIPO AS TIPO,  SE1.E1_CLIENTE AS CLIENTE,"+ CRLF
		cQryDados += "     SE1.E1_LOJA AS LOJA, SE1.E1_EMISSAO AS EMISSAO, SE1.E1_VALOR AS VALOR, SE1.R_E_C_N_O_ RECSE1, ' ' AS MOTBX, SE1.E1_PARCELA AS PARCELA, E1_NUM||E1_TIPO ||E1_LOJA AS DOCUMENTO,"+ CRLF
		cQryDados += "     SE1.E1_NOMCLI, SE1.E1_XNUMATR, SE1.E1_XREFER, SE1.E1_XTPSAP, SE1.E1_BAIXA, SE1.E1_XSTAPRO, ' ' AS RECONC, " + CRLF
		cQryDados += "     2 AS ORIGEM"+ CRLF
		cQryDados += " FROM "+RetSqlName("SE1")+" SE1 "+ CRLF
		cQryDados += " WHERE SE1.D_E_L_E_T_ = ' ' AND (SE1.E1_SALDO = E1_VALOR OR SE1.E1_SALDO = SE1.E1_VALLIQ) "+ CRLF
		If !Empty(MV_PAR01)
			cQryDados += "AND TRIM(SE1.E1_FILIAL) IN (" + cFiltroFil + ") "+ CRLF
		Else  // Se nenhuma filial for selecionada, usa a filial atual
			cQryDados += "AND SE1.E1_FILIAL = '"+FWxFilial("SE1")+"' "+ CRLF
		Endif
		// Chamado 000353: FINA040, LNCCXP46 e Memo do DealerNet (CTRCBP45 com E1_XCODRAZ = F).
		// Chamado 001030: o adiantamento (RA) entra qualquer que seja a forma de inclusão (manual, LSMW, outras
		// cargas), menos o RA gerado por outro módulo, que tem a sua própria rotina (faturamento, DealerNet, EIC).
		cQryDados += "AND ( SE1.E1_ORIGEM IN ('FINA040','LNCCXP46') "+ CRLF
		cQryDados += "   OR (SE1.E1_ORIGEM = 'CTRCBP45' AND SE1.E1_XCODRAZ = 'F') "+ CRLF
		// Chamado 001060: Memo gerado no TOTVS (prefixo PVM, pedido de veículos do SIGAVEI) também entra; a
		// regra é pelo prefixo, que é o que identifica o Memo do Protheus (F0196501, F040BLQ_PE, MT103FIM_PE)
		cQryDados += "   OR SE1.E1_PREFIXO = 'PVM' "+ CRLF
		cQryDados += "   OR (SE1.E1_TIPO = 'RA' AND SE1.E1_ORIGEM NOT IN ('MATA460','MATA461','DEALERNT') AND SE1.E1_ORIGEM NOT LIKE 'F0121%') ) "+ CRLF
		cQryDados += "AND SE1.E1_EMISSAO BETWEEN '"+dtos(MV_PAR03)+"' AND '"+dtos(MV_PAR04)+"' "+ CRLF
		cQryDados += cQryRel + CRLF
	Endif
//	MsgAlert( cQryDados) //REMOVER

	dbUseArea(.T.,"TOPCONN",TcGenQry(,,ChangeQuery(cQryDados)),'QRYDADTMP',.F.,.T.)

	DbSelectArea('QRYDADTMP')
	Count to nTotal
	ProcRegua(nTotal)
	QRYDADTMP->(DbGoTop())

	While !QRYDADTMP->(EoF())
		nAtual++
		IncProc('Analisando registro ' + cValToChar(nAtual) + ' de ' + cValToChar(nTotal) + '...')

		cBloq   := ""
		cVinc   := ""
		aFilhos := {}
		If MV_PAR05 == 1
			// Chamado 001030: baixa conciliada ou feita por outra rotina (CEC/LIQ/FAT) aparece, mas não pode ser
			// estornada por aqui
			If !Empty(QRYDADTMP->RECONC)
				cBloq := "BAIXA CONCILIADA"
			ElseIf AllTrim(QRYDADTMP->MOTOUT) == "CEC"
				// baixa da compensação entre carteiras: o FINA070 não cancela (help BX_CEC), o estorno é na FINA450
				cBloq := "BAIXA CEC - ESTORNAR NA FINA450"
			ElseIf AllTrim(QRYDADTMP->MOTOUT) == "LIQ"
				cBloq := "LIQUIDACAO - ESTORNAR NA FINA460"
			ElseIf AllTrim(QRYDADTMP->MOTOUT) == "FAT"
				cBloq := "FATURA - ESTORNAR NA FINA280"
			EndIf
		ElseIf MV_PAR05 == 2
			// Chamado 001030: os compensados do RA/NCC são os que o estorno vai desfazer (getDocumen)
			_cTitCo := AllTrim(QRYDADTMP->DOCUMENTO)
			aFilhos := getDocumen(QRYDADTMP->PREFIXO+QRYDADTMP->NUMERO+QRYDADTMP->PARCELA+QRYDADTMP->TIPO+QRYDADTMP->LOJA, QRYDADTMP->XEMP, QRYDADTMP->TIPO)
			If Len(aFilhos) == 0
				QRYDADTMP->(DbSkip())
				Loop
			EndIf
			// Chamado 001060: os compensados não viram mais linhas (não podiam ser marcados e confundiam);
			// ficam na coluna Títulos Compensados do RA/NCC: quantidade e prefixo/número/parcela/tipo
			cVinc := ""
			For nF := 1 To Len(aFilhos)
				SE1->(DbGoTo(aFilhos[nF][1]))
				cVinc += IIf(Empty(cVinc), "", ", ") + AllTrim(SE1->E1_PREFIXO) + "/" + AllTrim(SE1->E1_NUM) + ;
					IIf(Empty(SE1->E1_PARCELA), "", "/" + AllTrim(SE1->E1_PARCELA)) + " " + AllTrim(SE1->E1_TIPO)
			Next nF
			cVinc := cValToChar(Len(aFilhos)) + " título(s): " + cVinc
			aFilhos := {}
		Else
			// Chamado 001030: Memo em borderô e título sem aprovação confirmada não podem ser marcados
			SE1->(DbGoTo(QRYDADTMP->RECSE1))
			cBloq := fBloqExc()
		EndIf

		RecLock(cAliasTmp, .T.)
		(cAliasTmp)->OK          := ""
		(cAliasTmp)->E1_FILORIG  := QRYDADTMP->FILORIG
		(cAliasTmp)->E1_FILIAL   := QRYDADTMP->XEMP
		(cAliasTmp)->E1_XDIVIS   := QRYDADTMP->XDIVIS
		(cAliasTmp)->REGCON      := ""
		(cAliasTmp)->E1_PREFIXO  := QRYDADTMP->PREFIXO
		(cAliasTmp)->E1_NUM      := QRYDADTMP->NUMERO
		(cAliasTmp)->E1_TIPO     := QRYDADTMP->TIPO
		(cAliasTmp)->E1_PARCELA  := QRYDADTMP->PARCELA
		(cAliasTmp)->E1_CLIENTE  := QRYDADTMP->CLIENTE
		(cAliasTmp)->E1_LOJA     := QRYDADTMP->LOJA
		(cAliasTmp)->E1_XNOME    := QRYDADTMP->E1_NOMCLI
		(cAliasTmp)->E1_EMISSAO  := Stod(QRYDADTMP->EMISSAO)
		(cAliasTmp)->E1_VALOR    := QRYDADTMP->VALOR
		(cAliasTmp)->E5_MOTBX    := QRYDADTMP->MOTBX
		(cAliasTmp)->RECSE1      := QRYDADTMP->RECSE1
		(cAliasTmp)->E1_BAIXA    := Stod(QRYDADTMP->E1_BAIXA)
		(cAliasTmp)->E1_XNUMATR  := QRYDADTMP->E1_XNUMATR
		(cAliasTmp)->E1_XREFER   := QRYDADTMP->E1_XREFER
		(cAliasTmp)->E1_XTPSAP   := QRYDADTMP->E1_XTPSAP
		(cAliasTmp)->E1_XSTAPRO  := QRYDADTMP->E1_XSTAPRO // Chamado 001030
		(cAliasTmp)->XBLOQ       := cBloq                 // Chamado 001030
		(cAliasTmp)->XVINC       := cVinc                 // Chamado 001060
		(cAliasTmp)->(MsUnlock())

		// Chamado 001030: títulos compensados do RA/NCC (só leitura: não podem ser marcados)
		// Chamado 001060: não é mais usado (aFilhos fica vazio); os compensados vão na coluna XVINC
		For nF := 1 To Len(aFilhos)
			SE1->(DbGoTo(aFilhos[nF][1]))
			SE5->(DbGoTo(aFilhos[nF][2]))
			RecLock(cAliasTmp, .T.)
			(cAliasTmp)->OK          := cMarcaZ0
			(cAliasTmp)->E1_FILORIG  := SE1->E1_FILORIG
			(cAliasTmp)->E1_FILIAL   := SE1->E1_FILIAL
			(cAliasTmp)->E1_XDIVIS   := SE1->E1_XDIVIS
			(cAliasTmp)->REGCON      := _cTitCo
			(cAliasTmp)->E1_PREFIXO  := SE1->E1_PREFIXO
			(cAliasTmp)->E1_NUM      := SE1->E1_NUM
			(cAliasTmp)->E1_TIPO     := SE1->E1_TIPO
			(cAliasTmp)->E1_PARCELA  := SE1->E1_PARCELA
			(cAliasTmp)->E1_CLIENTE  := SE1->E1_CLIENTE
			(cAliasTmp)->E1_LOJA     := SE1->E1_LOJA
			(cAliasTmp)->E1_XNOME    := SE1->E1_NOMCLI
			(cAliasTmp)->E1_EMISSAO  := SE1->E1_EMISSAO
			(cAliasTmp)->E1_VALOR    := SE5->E5_VALOR
			(cAliasTmp)->E5_MOTBX    := ""
			(cAliasTmp)->RECSE1      := 0
			(cAliasTmp)->E1_BAIXA    := SE5->E5_DATA
			(cAliasTmp)->E1_XNUMATR  := SE1->E1_XNUMATR
			(cAliasTmp)->E1_XREFER   := SE1->E1_XREFER
			(cAliasTmp)->E1_XTPSAP   := SE1->E1_XTPSAP
			(cAliasTmp)->E1_XSTAPRO  := SE1->E1_XSTAPRO
			(cAliasTmp)->XBLOQ       := "COMPENSADO (SEQ " + AllTrim(SE5->E5_SEQ) + ")"
			(cAliasTmp)->(MsUnlock())
		Next nF

		QRYDADTMP->(DbSkip())
	EndDo

	QRYDADTMP->(DbCloseArea())
	(cAliasTmp)->(DbGoTop())
Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fCriaCols
Define e cria a estrutura de colunas para o browse de marcação (FWMarkBrowse).
@author Alan Oliveira
@since 10/06/2025
@history 31/07/2025; Wanderley M Silva; Adicionadas novas colunas de visualização.
@type function
@return aColunas, Array, Array de objetos FWBrwColumn para o browse.
/*/
//-----------------------------------------------------------------------------
Static Function fCriaCols()
	Local nAtual   As Number
	Local aColunas As Array
	Local aEstrut  As Array
	Local oColumn  As Object
	nAtual   := 0
	aColunas := {}
	aEstrut  := {}

	aAdd(aEstrut, { 'E1_FILORIG', 'Filial'      , 'C', GetSx3Cache("E1_FILORIG","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_FILIAL' , 'Empresa'     , 'C', GetSx3Cache("E1_FILIAL"   ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_XDIVIS' , 'Divisao'     , 'C', GetSx3Cache("E1_XDIVIS" ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'REGCON'    , 'Reg.Compens.', 'C', 20, 0, ''})
	aAdd(aEstrut, { 'E1_PREFIXO', 'Prefixo'     , 'C', GetSx3Cache("E1_PREFIXO","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_NUM'    , 'Numero'      , 'C', GetSx3Cache("E1_NUM"    ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_TIPO'   , 'Tipo'        , 'C', GetSx3Cache("E1_TIPO"   ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_PARCELA', 'Parcela'     , 'C', GetSx3Cache("E1_PARCELA","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_CLIENTE', 'Cod. Cliente', 'C', GetSx3Cache("E1_CLIENTE","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_LOJA'   , 'Loja'        , 'C', GetSx3Cache("E1_LOJA"   ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_XNOME'  , 'Nome Cliente', 'C', GetSx3Cache("A1_NOME"  ,"X3_TAMANHO") , 0, ''})
	aAdd(aEstrut, { 'E1_EMISSAO', 'Emissao'     , 'D', GetSx3Cache("E1_EMISSAO","X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_VALOR'  , 'Valor'       , 'N', GetSx3Cache("E1_VALOR"  ,"X3_TAMANHO"), 2, '@E 9,999,999,999,999.99'})
	aAdd(aEstrut, { 'E1_BAIXA'  , 'Dt. Baixa'   , 'D', GetSx3Cache("E1_BAIXA"   ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E5_MOTBX'  , 'Mot.Baixas'  , 'C', GetSx3Cache("E5_MOTBX"  ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_XNUMATR', 'Num. Apolice', 'C', GetSx3Cache("E1_XNUMATR" ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_XREFER' , 'Referencia'  , 'C', GetSx3Cache("E1_XREFER"  ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_XTPSAP' , 'Tp. SAP'     , 'C', GetSx3Cache("E1_XTPSAP"  ,"X3_TAMANHO"), 0, ''})
	aAdd(aEstrut, { 'E1_XSTAPRO', 'Sit. Aprov.' , 'C', GetSx3Cache("E1_XSTAPRO" ,"X3_TAMANHO"), 0, ''}) // Chamado 001030
	aAdd(aEstrut, { 'XBLOQ'     , 'Bloqueio'    , 'C', 40, 0, ''}) // Chamado 001030: por que não pode marcar
	If MV_PAR05 == 2 // Chamado 001060: compensados com o RA/NCC, só informação
		aAdd(aEstrut, { 'XVINC' , 'Títulos Compensados', 'C', 250, 0, ''})
	EndIf
	aAdd(aEstrut, { 'RECSE1'    , 'RECSE1'      , 'N', 15, 0, ''})

	For nAtual := 1 To Len(aEstrut)
		oColumn := FWBrwColumn():New()
		oColumn:SetData(&('{|| ' + cAliasTmp + '->' + aEstrut[nAtual][1] +'}'))
		oColumn:SetTitle(aEstrut[nAtual][2])
		oColumn:SetType(aEstrut[nAtual][3])
		oColumn:SetSize(aEstrut[nAtual][4])
		oColumn:SetDecimal(aEstrut[nAtual][5])
		oColumn:SetPicture(aEstrut[nAtual][6])
		aAdd(aColunas, oColumn)
	Next
Return aColunas

//-----------------------------------------------------------------------------
/*/{Protheus.doc} F106AUX1
Ponto de entrada para o botão 'Estorno' do menu, que dispara o processamento
dos títulos marcados no browse.
@author Alan Oliveira
@since 10/06/2025
@history 31/07/2025; Wanderley M Silva; Padronização de Protheus.doc.
@type function
/*/
//-----------------------------------------------------------------------------
User Function F106AUX1()
	Local nQtdConf := fQtdMarc() // Chamado 001030: confirma com a quantidade selecionada

	If nQtdConf == 0
		FWAlertWarning("Nenhum título selecionado.", "Estorno")
		Return
	EndIf
	If !MsgYesNo("Tipo de processo: " + {"Estorno de baixa","Estorno de compensação","Exclusão de títulos"}[MV_PAR05] + CRLF + ;
			"Títulos selecionados: " + cValToChar(nQtdConf) + CRLF + CRLF + ;
			"Confirma o processamento de " + cValToChar(nQtdConf) + " título(s)?", "Estorno")
		Return
	EndIf

	Processa({|| fProcessa()}, 'Processando...')
Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fProcessa
Percorre os registros marcados na tabela temporária e executa a operação
de estorno ou exclusão apropriada, gerando um log ao final.
@author Alan Oliveira
@since 10/06/2025
@history 31/07/2025; Wanderley M Silva; Padronização de Protheus.doc e variáveis.
@type function
/*/
//-----------------------------------------------------------------------------
Static Function fProcessa()
	//--- Declaração de Variáveis ---
	Local aArea     As Array
	Local nAtual    As Number
	Local nTotal    As Number
	Local nTotMarc  As Number
	Local aBaixa    As Array
	Local _nRecSE5  As Number
	Local _nTipo    As Number
	Local nAux      As Number
	Local aTitBx    As Array
	Local aLogErro  As Array
	Local _cFilOri  As Character
    Local aKeysP46  As Array
	Local aBxAtiv   := {}
	Local nBx       := 0
	Local lOk       := .F.
	Local nQtdOk    := 0
	Local cBloq     := ""
	Local cSeqBx    := ""
	Local nSelec    := 0

	//--- Inicialização de Variáveis ---
	aArea    := FWGetArea()
	cMarca   := oMarkBrowse:Mark()
	nAtual   := 0
	nTotal   := 0
	nTotMarc := 0
	aBaixa   := {}
	_nRecSE5 := 0
	_nTipo   := MV_PAR05
	nAux     := 0
	_cFilOri := cFilAnt
	aTitBx   := {}
	aLogErro := {}

	DbSelectArea(cAliasTmp)
	(cAliasTmp)->(DbGoTop())
	Count To nTotal
	ProcRegua(nTotal)

	(cAliasTmp)->(DbGoTop())
	While ! (cAliasTmp)->(EoF())
		nAtual++
		IncProc('Analisando registro ' + cValToChar(nAtual) + ' de ' + cValToChar(nTotal) + '...')

		aTitBx      := {}
		lMsErroAuto := .F.

		// Chamado 001060: o log conta o que podia ser selecionado (sem as linhas com motivo de bloqueio)
		If fPodeMarc()
			nSelec++
		EndIf

		If oMarkBrowse:IsMark(cMarca)
			nTotMarc++
			lOk := .F.

			DbSelectArea("SE1")
			SE1->(DbSetOrder(1))
			SE1->(DbGoTo((cAliasTmp)->RECSE1))

			//Seta a filial de Acordo com a Filial do Título
			If SE1->E1_FILORIG != _cFilOri
				cFilAnt := SE1->E1_FILORIG
				cNumEmp := cEmpAnt + cFilAnt
				OpenFile(cNumEmp)
			Endif

			If _nTipo == 1 //Estorno de Baixa
				// Chamado 001030: estorna todas as baixas ATIVAS do título, da mais nova para a mais antiga,
				// cada uma pela sua sequência (AUTSEQ; sem ela o FINA070 cancela a 1a baixa, mesmo já estornada)
				aBxAtiv := BUSBAIXA(SE1->E1_PREFIXO,SE1->E1_NUM,SE1->E1_PARCELA,SE1->E1_CLIENTE,SE1->E1_LOJA,SE1->E1_FILIAL,SE1->E1_TIPO)
				If Len(aBxAtiv) == 0
					cTextoErro += "Baixa NÃO estornada, nenhuma baixa ativa encontrada: "+SE1->E1_FILIAL+SE1->E1_CLIENTE+SE1->E1_LOJA+SE1->E1_PREFIXO+SE1->E1_NUM+SE1->E1_PARCELA+SE1->E1_TIPO + CRLF
				EndIf
				lOk := Len(aBxAtiv) > 0
				For nBx := 1 To Len(aBxAtiv)
					_nRecSE5 := aBxAtiv[nBx]
					DbSelectArea("SE5")
					SE5->(DbSetOrder(1))
					SE5->(DbGoTo(_nRecSE5))
					cSeqBx := SE5->E5_SEQ
					SE1->(DbGoTo((cAliasTmp)->RECSE1))

	                aKeysP46 := { SE1->E1_FILIAL, SE1->E1_FILIAL, SE1->E1_XDIVIS, SE1->E1_FILORIG, SE1->E1_BAIXA, SE1->E1_XREFER, SE1->E1_PARCELA }

					aBaixa := { {"E1_PREFIXO"  ,SE1->E1_PREFIXO        ,Nil}, {"E1_NUM"      ,SE1->E1_NUM            ,Nil}, {"E1_PARCELA"  ,SE1->E1_PARCELA        ,Nil}, {"E1_TIPO"     ,SE1->E1_TIPO           ,Nil}, {"AUTMOTBX"    ,SE5->E5_MOTBX          ,Nil}, {"AUTBANCO"    ,SE5->E5_BANCO          ,Nil}, {"AUTAGENCIA"  ,SE5->E5_AGENCIA        ,Nil}, {"AUTCONTA"    ,SE5->E5_CONTA          ,Nil}, {"AUTDTBAIXA"  ,dDataBase              ,Nil}, {"AUTDTCREDITO",dDataBase              ,Nil}, {"AUTHIST"     ,"ESTORNO EM MASSA"     ,Nil}, {"AUTJUROS"    ,0                      ,Nil,.T.}, {"AUTVALREC"   ,SE1->E1_VALOR          ,Nil}, {"AUTSEQ"      ,cSeqBx                 ,Nil}}
					lMsErroAuto := .F.
					MSExecAuto({|x,y| Fina070(x,y)},aBaixa,5)

					If lMsErroAuto
						lOk := .F.
						cTextoErro += "Houve erros no Estorno da Baixa do titulo " + AllTrim(SE1->E1_PREFIXO) + "/" + AllTrim(SE1->E1_NUM) + " " + SE1->E1_TIPO + " (seq " + cSeqBx + "), segue inconsistencia a baixo para analise:" + CRLF
						aLogErro := GetAutoGRLog()
						For nAux := 1 To Len(aLogErro)
							cTextoErro += aLogErro[nAux] + CRLF
						Next
						Exit
					Else
						cTextoErro += "Baixa de Título estornada com sucesso (seq " + cSeqBx + "): "+SE1->E1_FILIAL+SE1->E1_CLIENTE+SE1->E1_LOJA+SE1->E1_PREFIXO+SE1->E1_NUM+SE1->E1_PARCELA+SE1->E1_TIPO + CRLF
	                    sUpdP46Sts(aKeysP46)// Chamado 000354
					Endif
				Next nBx
			ElseIF _nTipo == 2 //Estorno de Compensação
				lOk := ESTORCMP((cAliasTmp)->RECSE1,SE1->E1_PREFIXO + SE1->E1_NUM + SE1->E1_PARCELA + SE1->E1_TIPO + SE1->E1_LOJA, SE1->E1_FILIAL,SE1->E1_TIPO)
			Else //Exclusão de Títulos
				// Chamado 001030: Memo em borderô e título sem aprovação confirmada não são excluídos por aqui
				// (conferido de novo na SE1, a situação pode ter mudado depois de montar a lista)
				cBloq := fBloqExc()
				If !Empty(cBloq)
					cTextoErro += "Título NÃO excluído (" + AllTrim(cBloq) + "): "+SE1->E1_FILIAL+SE1->E1_CLIENTE+SE1->E1_LOJA+SE1->E1_PREFIXO+SE1->E1_NUM+SE1->E1_PARCELA+SE1->E1_TIPO + CRLF
				Else
					lOk := EXCTITULO((cAliasTmp)->RECSE1)
				EndIf
			Endif

			If lOk
				nQtdOk++
			EndIf

			//Volta a Empresa Original e o número da Empresa
			If _cFilOri <> cFilAnt
				cFilAnt := _cFilOri
				cNumEmp := cEmpAnt + cFilAnt
				OpenFile(cNumEmp)
			Endif
		Endif
		(cAliasTmp)->(DbSkip())
	EndDo

	// Chamado 001030: totais no fim do log (selecionados, processados com sucesso e não processados)
	// Chamado 001060: conta o que podia ser selecionado (antes contava as linhas dos compensados e as bloqueadas)
	cTextoErro += 'Dos [' + cValToChar(nSelec) + '] títulos que podiam ser selecionados (de [' + cValToChar(nTotal) + ;
		'] listados), foram selecionados [' + cValToChar(nTotMarc) + ']' + CRLF
	cTextoErro += 'Títulos selecionados: ' + cValToChar(nTotMarc) + ' | Processados com sucesso: ' + cValToChar(nQtdOk) + ;
		' | Não processados: ' + cValToChar(nTotMarc - nQtdOk) + CRLF

	MemoWrite(cPastaErro + cNomeErro, cTextoErro)
	ShellExecute("OPEN", cNomeErro, "", cPastaErro, 1)

	FWAlertInfo("Títulos selecionados: " + cValToChar(nTotMarc) + CRLF + ;
		"Processados com sucesso: " + cValToChar(nQtdOk) + CRLF + ;
		"Não processados: " + cValToChar(nTotMarc - nQtdOk) + CRLF + CRLF + ;
		"Detalhes no log " + cPastaErro + cNomeErro, "Estorno")

	oDlgMark:End()

	FWRestArea(aArea)
Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} getDocumen
Busca os documentos da SE1 relacionados a um documento de compensação da SE5.
@author Alan Oliveira
@since 10/06/2025
@history 31/07/2025; Wanderley M Silva; Padronização de Protheus.doc e variáveis.
@type function
@param _cDocSe1, Character, Documento da SE1.
@param _cFilial, Character, Filial.
@param _cTipo, Character, Tipo de título.
@return _aTit, Array, Array com RECNOs da SE1 e SE5.
/*/
//-----------------------------------------------------------------------------
static function getDocumen(_cDocSe1,_cFilial,_cTipo)
	//--- Declaração de Variáveis ---
	Local _aTit      As Array
	Local _cAlias    As Character
	//--- Inicialização de Variáveis ---
	_aTit      := {}
	_cAlias    := GetNextAlias()
	Default _cDocSe1 := ""
	Default _cTipo   := ""
	Default _cFilial := ""

	BeginSql Alias _cAlias
        SELECT DISTINCT 
            SE1.R_E_C_N_O_ AS RECSE1, SE5.R_E_C_N_O_ RECSE5
        FROM 
            %Table:SE5% SE5 INNER JOIN %Table:SE1% SE1
        ON 
            SE1.E1_PREFIXO = SE5.E5_PREFIXO
        AND SE1.E1_NUM     = SE5.E5_NUMERO
        AND SE1.E1_PARCELA = SE5.E5_PARCELA
        AND SE1.E1_TIPO    = SE5.E5_TIPO
        AND SE1.E1_LOJA    = SE5.E5_LOJA
        AND SE1.E1_CLIENTE = SE5.E5_CLIFOR
        AND SE1.E1_FILIAL  = SE5.E5_FILIAL
        AND SE1.D_E_L_E_T_ = ' '

        WHERE 
            SE5.E5_DOCUMEN IN (%EXP:_cDocSe1%)   
        AND SE5.E5_TIPO <> %EXP:_cTipo%
        AND SE5.E5_FILIAL = %EXP:_cFilial%
        AND SE5.E5_MOTBX  = 'CMP'
        AND SE5.E5_TIPODOC = 'CP'
        AND SE5.E5_RECPAG = 'R'
        AND NOT REGEXP_LIKE (SE5.E5_HISTOR,'CANCEL.|ESTORNO','i') 
        AND SE5.E5_SEQ NOT IN(SELECT S5.E5_SEQ FROM %Table:SE5% S5 WHERE S5.E5_FILIAL = %EXP:_cFilial% AND S5.E5_DOCUMEN IN (%EXP:_cDocSe1%)  AND S5.E5_RECPAG = 'P' AND S5.D_E_L_E_T_ = ' ' ) 
        AND SE5.D_E_L_E_T_ = ' '
	EndSql

	(_cAlias)->(DbGoTop())
	While (_cAlias)->(!Eof())
		aadd(_aTit,{(_cAlias)->RECSE1,(_cAlias)->RECSE5})
		(_cAlias)->(DbSkip())
	EndDo
	(_cAlias)->(DbCloseArea())
return _aTit

//-----------------------------------------------------------------------------
/*/{Protheus.doc} F106VLD
Função de validação executada na marcação de um registro no browse. Impede
a marcação de títulos secundários de compensação.
@type function
@author Alan Oliveira
@since 10/06/2025
@history 31/07/2025; Wanderley M Silva; Padronização de Protheus.doc e variáveis.
@return lRetMk, Logical, .T. para permitir marcação, .F. para bloquear.
/*/
//-----------------------------------------------------------------------------
Static Function F106VLD()
	//--- Declaração de Variáveis ---
	Local lRetMk As Logical
	//--- Inicialização de Variáveis ---
	lRetMk := .T.
	//Apenas o Registro Principal possui RECSE1 preenchido, não alterar essa validação nos processos de compensação
	//e estrono.
	IF (MV_PAR05==1 .OR. MV_PAR05==2) .AND. (cAliasTmp)->RECSE1 == 0
		FWAlertWarning("Apenas o Registro principal na compensação (RA/NCC), pode ser marcado!", "Aviso")
		lRetMk := .F.
	ENDIF
	// Chamado 001030: linha com motivo de bloqueio (Memo em borderô, sem aprovação confirmada, baixa conciliada)
	// não pode ser marcada; desmarcar continua livre
	IF lRetMk .AND. !Empty((cAliasTmp)->XBLOQ) .AND. !oMarkBrowse:IsMark(oMarkBrowse:Mark())
		FWAlertWarning("Título não pode ser processado por esta rotina: " + AllTrim((cAliasTmp)->XBLOQ) + ".", "Aviso")
		lRetMk := .F.
	ENDIF

Return lRetMk

//-----------------------------------------------------------------------------
/*/{Protheus.doc} ESTORCMP
Executa o estorno de compensação para um título específico e seus vinculados,
e atualiza o status na Z13.
@author Alan Oliveira
@since 10/06/2025   
@history 31/07/2025; Wanderley M Silva; Adicionada chamada para fUpdateZ13Status.
@type function
@param _nRecRA, Number, RECNO do título principal.
@param _cDocSe1, Character, Documento concatenado da SE1.
@param _cFilial, Character, Filial.
@param _cTipo, Character, Tipo de título.
@return lRetCmp, Logical, .T. quando todas as compensações ativas foram estornadas (chamado 001030).
/*/
//-----------------------------------------------------------------------------
Static Function ESTORCMP(_nRecRA,_cDocSe1,_cFilial,_cTipo)
	//--- Declaração de Variáveis ---
	Local aSE1       As Array
	Local aEstorno   As Array
	Local oMovements As Object
	Local cIdComp    As Character
	Local _aSE1COM   As Array
	Local _nX        As Number
    Local aKeysP46   As Array
	Local lRetCmp    := .F.
	Local cChvTit    := ""
	//--- Inicialização de Variáveis ---
	aSE1       := {}
	aEstorno   := {}
	oMovements := Nil
	cIdComp    := ""
	_aSE1COM   := {}
	_nX        := 0
   

	_aSE1COM := getDocumen(_cDocSe1,_cFilial,_cTipo)
	// Chamado 001030: sucesso = todas as compensações ativas do RA/NCC estornadas
	lRetCmp  := Len(_aSE1COM) > 0
	If Len(_aSE1COM) == 0
		cTextoErro += "Compensação NÃO estornada, nenhuma compensação ativa encontrada para: " + _cFilial + " " + _cDocSe1 + CRLF
	EndIf

	For _nX:=1 To Len(_aSE1COM)
		Begin Transaction
			DbSelectArea("SE1")
			SE1->(DbSetOrder(1))
			SE1->(DbGoto(_aSE1COM[_nX][1]))
			aSE1 := { SE1->( Recno() ) }
			aEstorno := {} // Chamado 001030: cada título estorna só a sua compensação

            aKeysP46 := { SE1->E1_FILIAL, SE1->E1_FILIAL, SE1->E1_XDIVIS, SE1->E1_FILORIG, SE1->E1_BAIXA, SE1->E1_XREFER, SE1->E1_PARCELA }
			// Chamado 001030: chave do título guardada antes da MaIntBxCR (depois dela a SE1 pode estar em outro registro)
			cChvTit := SE1->E1_FILIAL+SE1->E1_CLIENTE+SE1->E1_LOJA+SE1->E1_PREFIXO+SE1->E1_NUM+SE1->E1_PARCELA+SE1->E1_TIPO

			DbSelectArea("SE5")
			SE5->(DbSetOrder(1))
			SE5->(DbGoto(_aSE1COM[_nX][2]))

			If FindClass('totvs.protheus.backoffice.fin.movements.Movements') .And. Len(aSE1) > 0
				oMovements  := totvs.protheus.backoffice.fin.movements.Movements():New()
				cIdComp := oMovements:getIdComp(aSE1[1], "R", SE5->E5_SEQ)
				oMovements:clear()
			EndIf

			If !Empty(cIdComp)
				aAdd(aEstorno, {"","", cIdComp})
			Else
				aAdd(aEstorno, {SE5->E5_DOCUMEN,SE5->E5_SEQ})
			EndIf

			If MaIntBxCR(3 , aSE1,,,, {.T.,.F.,.F.,.F.,.F.,.F.},, aEstorno )
				cTextoErro += "A compensação foi estornada com sucesso: " + cChvTit + " x " + _cDocSe1 + CRLF
				fUpdateZ13Status(aSE1[1])
                sUpdP46Sts(aKeysP46) // Chamado 000354
			Else
				cTextoErro += "Não foi possível realizar o estorno da compensacao: " + cChvTit + " x " + _cDocSe1 + CRLF
				lRetCmp := .F.
				DisarmTransaction()
			EndIf

		End Transaction
	Next _nX

	aSize( aSE1, 0 )
	aSE1 := Nil
	aSize( aEstorno, 0 )
	aEstorno := Nil

	// Chamado 001030: a MaIntBxCR devolve .T. mesmo sem estornar; confere se sobrou compensação ativa
	If lRetCmp .And. Len(getDocumen(_cDocSe1,_cFilial,_cTipo)) > 0
		lRetCmp := .F.
		cTextoErro += "Ainda há compensação ativa depois do estorno: " + _cFilial + " " + _cDocSe1 + CRLF
	EndIf

Return lRetCmp

//-----------------------------------------------------------------------------
/*/{Protheus.doc} BUSBAIXA
Busca os registros de baixa ATIVOS (SE5) do título (SE1).
@author Alan Oliveira
@since 10/06/2025
@history 31/07/2025; Wanderley M Silva; Padronização de Protheus.doc e variáveis.
@history 02/12/2026; Chamado 001030; Devolve todas as baixas ativas (com banco ou por motivo que
	não movimenta banco), da sequência mais nova para a mais antiga; ignora baixa já cancelada
	(E5_SITUACA = 'C' ou com estorno ES da mesma sequência) e compensação (CMP).
@type function
@param _cPref, Character, Prefixo do título.
@param _cNum, Character, Número do título.
@param _cParc, Character, Parcela do título.
@param _cCli, Character, Cliente do título.
@param _cLoja, Character, Loja do título.
@param _cFilial, Character, Filial do título.
@param _cTipo, Character, Tipo do título.
@return _aRecSE5, Array, RECNOs das baixas ativas na SE5.
/*/
//-----------------------------------------------------------------------------
Static Function BUSBAIXA(_cPref,_cNum,_cParc,_cCli,_cLoja,_cFilial,_cTipo)
	//--- Declaração de Variáveis ---
	Local _cAlias  As Character
	Local _aRecSE5 As Array
	Local _cQry    As Character
	//--- Inicialização de Variáveis ---
	_cAlias  := GetNextAlias()
	_aRecSE5 := {}

	_cQry := "SELECT BX.R_E_C_N_O_ AS RECSE5 FROM " + RetSqlName("SE5") + " BX " + ;
		" WHERE BX.D_E_L_E_T_ = ' ' " + ;
		" AND BX.E5_FILIAL  = '" + _cFilial + "' " + ;
		" AND BX.E5_PREFIXO = '" + _cPref + "' " + ;
		" AND BX.E5_NUMERO  = '" + _cNum + "' " + ;
		" AND BX.E5_PARCELA = '" + _cParc + "' " + ;
		" AND BX.E5_TIPO    = '" + _cTipo + "' " + ;
		" AND BX.E5_CLIFOR  = '" + _cCli + "' " + ;
		" AND BX.E5_LOJA    = '" + _cLoja + "' " + ;
		" AND " + fBxCond("BX") + ;
		" ORDER BY BX.E5_SEQ DESC, BX.R_E_C_N_O_ DESC "

	DbUseArea(.T., "TOPCONN", TcGenQry(,, _cQry), _cAlias, .F., .T.)
	While !(_cAlias)->(Eof())
		aAdd(_aRecSE5, (_cAlias)->RECSE5)
		(_cAlias)->(DbSkip())
	EndDo

	(_cAlias)->(DbCloseArea())

Return _aRecSE5

//-----------------------------------------------------------------------------
/*/{Protheus.doc} EXCTITULO
Executa a exclusão de um título a receber (SE1) via FINA040.
@author Alan Oliveira
@since 10/06/2025
@history 31/07/2025; Wanderley M Silva; Padronização de Protheus.doc e variáveis.
@type function
@param _nRecSE1, Number, RECNO do título a ser excluído.
@return lRetExc, Logical, .T. quando o título foi excluído (chamado 001030).
/*/
//-----------------------------------------------------------------------------
Static Function EXCTITULO(_nRecSE1)
	//--- Declaração de Variáveis ---
	Local _cArea     As Character
	Local nAux       As Number
	Local aLogErro   As Array
	Local aArray     As Array
    Local aKeysP46   As Array
	Local lRetExc    := .F.
	Local cChvSE1    := ""
	//--- Inicialização de Variáveis ---
	_cArea     := GetArea()
	nAux       := 0
	aLogErro   := {}

	Default _nRecSE1 := 0

	//DbSelectArea("SE1")
	//SE1->(DbGoto(_nRecSE1))

    aKeysP46 := { SE1->E1_FILIAL, SE1->E1_FILIAL, SE1->E1_XDIVIS, SE1->E1_FILORIG, SE1->E1_BAIXA, SE1->E1_XREFER, SE1->E1_PARCELA }
	// Chamado 001060: chave do título para conferir, depois do ExecAuto, se ele saiu mesmo da SE1 (índice 2)
	cChvSE1 := SE1->E1_FILIAL+SE1->E1_CLIENTE+SE1->E1_LOJA+SE1->E1_PREFIXO+SE1->E1_NUM+SE1->E1_PARCELA+SE1->E1_TIPO

	lMsErroAuto := .F.

	Begin Transaction

	    //E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO                                                                                                                  
		aArray := {{ "E1_FILIAL"  , SE1->E1_FILIAL   , NIL }, { "E1_PREFIXO"  , SE1->E1_PREFIXO   , NIL }, { "E1_NUM"      , SE1->E1_NUM       , NIL }, { "E1_PARCELA"     , SE1->E1_PARCELA      , NIL },{ "E1_TIPO"     , SE1->E1_TIPO      , NIL }, { "E1_NATUREZ"  , SE1->E1_NATUREZ   , NIL }, { "E1_CLIENTE"  , SE1->E1_CLIENTE   , NIL }, { "E1_LOJA"     , SE1->E1_LOJA      , NIL }, { "E1_EMISSAO"  , SE1->E1_EMISSAO   , NIL }, { "E1_VENCTO"   , SE1->E1_VENCTO    , NIL }, { "E1_VENCREA"  , SE1->E1_VENCREA   , NIL }, { "E1_VALOR"    , SE1->E1_VALOR     , NIL }}
		MsExecAuto( { |x,y| FINA040(x,y)} , aArray, 5)

		If lMsErroAuto
			cTextoErro += "Houve erros na Exclusão do titulo, segue inconsistencia a baixo para analise:" +(cAliasTmp)->E1_FILIAL+(cAliasTmp)->E1_CLIENTE+(cAliasTmp)->E1_LOJA+(cAliasTmp)->E1_PREFIXO+(cAliasTmp)->E1_NUM+(cAliasTmp)->E1_PARCELA+(cAliasTmp)->E1_TIPO + CRLF
			aLogErro := GetAutoGRLog()
			For nAux := 1 To Len(aLogErro)
				cTextoErro += aLogErro[nAux] + CRLF
			Next
		ElseIf fTitExiste(cChvSE1)
			// Chamado 001060: o FINA040 não excluiu e não acusou erro: um ponto de entrada da exclusão recusou só
			// com aviso na tela, sem Help (ex.: FA040DEL "Usuário não pertence a um grupo com permissão para excluir
			// títulos já aprovados"). Antes isso saía no log como excluído com sucesso.
			cTextoErro += "Título NÃO excluído (a exclusão foi recusada por validação/ponto de entrada sem mensagem de erro do ExecAuto, " + ;
				"ex.: usuário sem grupo com permissão para excluir título aprovado; o título continua na SE1): " + ;
				(cAliasTmp)->E1_FILIAL+(cAliasTmp)->E1_CLIENTE+(cAliasTmp)->E1_LOJA+(cAliasTmp)->E1_PREFIXO+(cAliasTmp)->E1_NUM+(cAliasTmp)->E1_PARCELA+(cAliasTmp)->E1_TIPO + CRLF
		Else
			cTextoErro += "Título excluído com sucesso: "+(cAliasTmp)->E1_FILIAL+(cAliasTmp)->E1_CLIENTE+(cAliasTmp)->E1_LOJA+(cAliasTmp)->E1_PREFIXO+(cAliasTmp)->E1_NUM+(cAliasTmp)->E1_PARCELA+(cAliasTmp)->E1_TIPO + CRLF
			lRetExc := .T.
            sUpdP46Sts(aKeysP46) // Chamado 000354
		Endif
	End Transaction


	RestArea(_cArea)
Return lRetExc

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fUpdateZ13Status
Busca um registro na Z13 com base nas chaves de um título da SE1 e
atualiza seu status para '3' (Aguardando Reprocessamento).
@type function
@author Wanderley M Silva / Gemini
@since 31/07/2025
@version 2.0 - Otimizada com Query SQL
@param nRecSE1, Number, R_E_C_N_O_ do título da SE1 que foi estornado.
/*/
//-----------------------------------------------------------------------------
Static Function fUpdateZ13Status(nRecSE1)
	//--- Declaração de Variáveis ---
	Local aAreaSE1   As Array
	Local aAreaZ13   As Array
	Local cPrefixo   As Character
	Local cNum       As Character
	Local cParcela   As Character
	Local cTipo      As Character
	Local cCliente   As Character
	Local cLoja      As Character
	Local _cFilAux    As Character
	Local cQuery     As Character
	Local aRecZ13    As Array
	Local nRecZ13    As Number
	//--- Inicialização de Variáveis ---
	aAreaSE1 := FWGetArea()
	aAreaZ13 := {}
	cPrefixo := ""
	cNum     := ""
	cParcela := ""
	cTipo    := ""
	cCliente := ""
	cLoja    := ""
	_cFilAux  := ""
	cQuery   := ""
	aRecZ13  := {}
	nRecZ13  := 0

	DbSelectArea("SE1")
	SE1->(DbGoTo(nRecSE1))

	_cFilAux  := SE1->E1_FILIAL
	cPrefixo := SE1->E1_PREFIXO
	cNum     := SE1->E1_NUM
	cParcela := SE1->E1_PARCELA
	cTipo    := SE1->E1_TIPO
	cCliente := SE1->E1_CLIENTE
	cLoja    := SE1->E1_LOJA

	FWRestArea(aAreaSE1)

	cQuery := "SELECT R_E_C_N_O_ FROM " + RetSqlName("Z13") + " Z13 "
	cQuery += " WHERE Z13.D_E_L_E_T_ = ' ' "
	cQuery += "   AND Z13.Z13_FILIAL = '" + _cFilAux + "' "
	cQuery += "   AND ( "
	cQuery += "         (Z13.Z13_1PREFI = '" + cPrefixo + "' AND Z13.Z13_1NUM = '" + cNum + "' AND Z13.Z13_1PARCE = '" + cParcela + "' AND Z13.Z13_1TIPO = '" + cTipo + "' AND Z13.Z13_1CLIEN = '" + cCliente + "' AND Z13.Z13_1LOJA = '" + cLoja + "') "
	cQuery += "      OR "
	cQuery += "         (Z13.Z13_2PREFI = '" + cPrefixo + "' AND Z13.Z13_2NUM = '" + cNum + "' AND Z13.Z13_2PARCE = '" + cParcela + "' AND Z13.Z13_2TIPO = '" + cTipo + "' AND Z13.Z13_2FORNE = '" + cCliente + "' AND Z13.Z13_2LOJA = '" + cLoja + "') "
	cQuery += "       ) "

	TCSqlToArr(ChangeQuery(cQuery), @aRecZ13)

	If !Empty(aRecZ13)
		nRecZ13 := aRecZ13[1][1]
		aAreaZ13 := FWGetArea()
		DbSelectArea("Z13")
		Z13->(DbGoTo(nRecZ13))
		If Found()
			RecLock("Z13", .F.)
			Z13->Z13_STATUS := "3"
			Z13->Z13_LOG    := "Estornado em " + DtoC(dDataBase) + ". Aguardando reprocessamento."
			Z13->(MsUnlock())
		Endif
		FWRestArea(aAreaZ13)
	Endif

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} ZSelEmp
Tela para seleção de Empresas (4 primeiros dígitos da filial da SM0),
excluindo registros iniciados com '9'.
@type User Function
@author Wanderley M Silva / Gemini
@since 04/08/2025
@version 2.1
@history 04/08/2025; Wanderley M Silva; Função renomeada de ZSelTpSap para ZSelEmp.
@return lRet, Logical, Retorna .T. para o Protheus. O valor é setado no campo via FwFldPut.
/*/
//-----------------------------------------------------------------------------
User Function ZSelEmp()
	//--- Declaração de Variáveis ---
	Local aArea 	As Array
	Local aOpc 	    As Array
	Local cRet 	    As Character
	Local aRet 	    As Array
	Local cTitulo 	As Character
	Local cSel 	    As Character
	Local i         As Number
	Local cValue    As Character
	Local cQuery    As Character
	Local aDados    As Array
	//--- Inicialização de Variáveis ---
	aArea 	 := FWGetArea()
	aOpc 	 := {}
	cRet 	 := ""
	aRet 	 := {}
	cTitulo  := "Seleção de Empresa"
	cSel 	 := ""
	i        := 0
	cValue   := MV_PAR01
	cQuery   := ""
	aDados   := {}

	// A função só é acionada se o campo estiver vazio
	If empty(cValue)

		// 1. Monta a query para buscar os dados já filtrados e agrupados da SM0
		cQuery := "SELECT DISTINCT SUBSTR(M0_CODFIL, 1, 4) AS EMPRESA, MAX(M0_FILIAL) AS NOME "
		cQuery += "  FROM " + RetSqlName("SM0")
		cQuery += " WHERE D_E_L_E_T_ = ' ' "
		cQuery += "   AND SUBSTR(M0_CODFIL, 1, 1) <> '9' "
		cQuery += " GROUP BY SUBSTR(M0_CODFIL, 1, 4) "
		cQuery += " ORDER BY 1 "

		// Executa a query
		TCSqlToArr(ChangeQuery(cQuery), @aDados)

		// 2. Prepara os arrays para a tela de seleção F_Opcoes
		If !Empty(aDados)
			For i := 1 To Len(aDados)
				// Adiciona a descrição (M0_FILIAL) para o usuário ver
				aAdd(aOpc, aDados[i, 2])
				// Concatena os códigos (4 primeiros dígitos do M0_CODFIL)
				cRet += Alltrim(aDados[i, 1])
			Next i
		Endif

		// 3. Chama a tela de opções com seleção múltipla
		If F_Opcoes(@aRet, cTitulo, aOpc, cRet, 12, 49, .F., 4, 999, .T.)
			If !empty(aRet)
				// 4. Concatena os códigos selecionados em uma única string
				For i := 1 to len(aRet)
					cSel += AllTrim(aRet[i]) + ","
				Next
				// Remove a última vírgula e atualiza o campo na tela
				MV_PAR01 := Left(cSel, Len(cSel)-1)
				xPar1 := Left(cSel, Len(cSel)-1)
			EndIf
		Endif
	Endif

	FWRestArea(aArea)

Return(.T.)

//-----------------------------------------------------------------------------
/*/{Protheus.doc} sUpdP46Sts
[FUNÇÃO INTERNA] - GATILHO PARA CHAMADO 000354
Busca registros na P46 (Fechamento de Caixa) com base nas chaves de um título
da SE1 que acabou de ser estornado/excluído.
Se encontrar, atualiza o P46_STATUS para 'N' (Não Processado), permitindo
que a rotina xVisZZR possa anular o caixa.

@type static function
@author Wanderley M Silva 
@since 13/11/2025
@param aKeys, Array, Array contendo as chaves do SE1 capturadas ANTES do estorno:
					  {cFil, cEmp, cDiv, cFilP46, dDtCx, cXRef, cParc}
/*/
//-----------------------------------------------------------------------------
Static Function sUpdP46Sts(aKeys) 
	//--- Declaração de Variáveis ---
	Local aAreaP46  As Array
	Local cQry      As Character
	Local aRecsP46  As Array
	Local nRecP46   As Number
	Local nX        As Number
	Local cLogMsg   As Character
	
	//--- Chaves do Título Estornado ---
	Local cFil      As Character
	Local cEmp      As Character
	Local cDiv      As Character
	Local cFilP46   As Character
	Local cXRef     As Character
	Local cParc     As Character
	Local dDtCx     As Date

	//--- Inicialização ---
	aAreaP46 := {}
	aRecsP46 := {}
	cLogMsg  := "Estorno F0106102 " + DtoC(dDataBase) + ". Caixa reaberto." + CRLF

	// Captura as chaves do SE1 para encontrar o P46
    cFil     := aKeys[1] // E1_FILIAL
	cEmp     := aKeys[2] // E1_FILIAL (para P46_EMP)
	cDiv     := aKeys[3] // E1_XDIVIS
	cFilP46  := aKeys[4] // E1_FILORIG
	dDtCx    := aKeys[5] // E1_BAIXA
	cXRef    := aKeys[6] // E1_XREFER
	cParc    := aKeys[7] // E1_PARCELA

	// Se a data da baixa ou a referência estiverem vazias, não há como encontrar o P46.
	If Empty(dDtCx) .Or. Empty(cXRef)
		Return
	Endif

	// Busca o(s) registro(s) na P46 que contenham este título e estejam FECHADOS ('F')
	cQry := "SELECT R_E_C_N_O_ FROM " + RetSqlName("P46") + " P46 "
	cQry += " WHERE P46.D_E_L_E_T_ = ' ' "
	cQry += "   AND P46.P46_FILIAL = '" + cFil + "' "      // Ligação com SE1->E1_FILIAL
	cQry += "   AND P46.P46_EMP    = '" + cEmp + "' "
	cQry += "   AND P46.P46_DIVIS  = '" + cDiv + "' "
	cQry += "   AND P46.P46_FIL    = '" + cFilP46 + "' "
	cQry += "   AND P46.P46_DTCAIX = '" + DtoS(dDtCx) + "' "
	cQry += "   AND P46.P46_NUMDOC = '" + cXRef + "' "     // Ligação com SE1->E1_XREFER
	cQry += "   AND P46.P46_PARCEL = '" + cParc + "' "     // Ligação com SE1->E1_PARCELA
	cQry += "   AND P46.P46_STATUS = 'F' " // Somente caixas FECHADOS

	TCSqlToArr(ChangeQuery(cQry), @aRecsP46)

	If !Empty(aRecsP46)
		aAreaP46 := FWGetArea()
		DbSelectArea("P46")
		
		For nX := 1 To Len(aRecsP46)
			nRecP46 := aRecsP46[nX][1]
			P46->(DbGoTo(nRecP46))
			
			If Found()
				RecLock("P46", .F.)
				P46->P46_STATUS := "N" // 'N' = Não Processado
				P46->P46_MSGPRC := P46->P46_MSGPRC + cLogMsg
				P46->(MsUnlock())
			Endif
		Next nX

		FWRestArea(aAreaP46)
	Endif

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fBxCond
Condição SQL de baixa ATIVA de contas a receber na SE5 (chamado 001030): baixa com banco (VL/V2) ou por
motivo que não movimenta banco (BA), que não é compensação (CMP) e que não foi cancelada (E5_SITUACA = 'C'
ou estorno ES com a mesma sequência).
@type function
@author Joni
@since 02/12/2026
@param cAli, Character, Alias da SE5 na consulta.
@return cRet, Character, Condição SQL (sem AND inicial).
/*/
//-----------------------------------------------------------------------------
Static Function fBxCond(cAli)
	Local cRet := ""

	// Chamado 001060: a baixa do RA/NCC (devolução, ex.: motivo RDS sem banco) é um movimento de pagamento ('P')
	cRet += " ( " + cAli + ".E5_RECPAG = 'R' OR " + cAli + ".E5_TIPO IN ('RA','NCC') ) "
	cRet += " AND " + cAli + ".E5_TIPODOC IN ('VL','BA','V2') "
	cRet += " AND " + cAli + ".E5_MOTBX <> 'CMP' "
	cRet += " AND " + cAli + ".E5_SITUACA <> 'C' "
	cRet += " AND NOT EXISTS (SELECT 1 FROM " + RetSqlName("SE5") + " ES "
	cRet += "                  WHERE ES.D_E_L_E_T_ = ' ' AND ES.E5_TIPODOC = 'ES' "
	cRet += "                    AND ES.E5_FILIAL  = " + cAli + ".E5_FILIAL "
	cRet += "                    AND ES.E5_PREFIXO = " + cAli + ".E5_PREFIXO "
	cRet += "                    AND ES.E5_NUMERO  = " + cAli + ".E5_NUMERO "
	cRet += "                    AND ES.E5_PARCELA = " + cAli + ".E5_PARCELA "
	cRet += "                    AND ES.E5_TIPO    = " + cAli + ".E5_TIPO "
	cRet += "                    AND ES.E5_CLIFOR  = " + cAli + ".E5_CLIFOR "
	cRet += "                    AND ES.E5_LOJA    = " + cAli + ".E5_LOJA "
	cRet += "                    AND ES.E5_SEQ     = " + cAli + ".E5_SEQ) "

Return cRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fBxAtiva
Condição SQL (alias BX da SE5) da baixa ATIVA do título da SE1 da consulta principal (chamado 001030).
Liga pela filial da SE5 (E5_FILIAL = E1_FILIAL), a mesma chave da BUSBAIXA que faz o estorno.
@type function
@author Joni
@since 02/12/2026
@return cRet, Character, Condição SQL (sem WHERE).
/*/
//-----------------------------------------------------------------------------
Static Function fBxAtiva()
	Local cRet := ""

	cRet += " BX.D_E_L_E_T_ = ' ' "
	cRet += " AND BX.E5_FILIAL  = SE1.E1_FILIAL "
	cRet += " AND BX.E5_PREFIXO = SE1.E1_PREFIXO "
	cRet += " AND BX.E5_NUMERO  = SE1.E1_NUM "
	cRet += " AND BX.E5_PARCELA = SE1.E1_PARCELA "
	cRet += " AND BX.E5_TIPO    = SE1.E1_TIPO "
	cRet += " AND BX.E5_CLIFOR  = SE1.E1_CLIENTE "
	cRet += " AND BX.E5_LOJA    = SE1.E1_LOJA "
	cRet += " AND " + fBxCond("BX")

Return cRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fBloqExc
Motivo de o título da SE1 (posicionada) não poder ser excluído pela rotina em massa (chamado 001030).
- Memo (E1_XCODRAZ = F) em borderô: a retirada do borderô fica com o Monitor de Ocorrências Bancárias.
- Sem aprovação confirmada no WF: pendente (P), questionado (J), reprovado (R) ou sem WF quando o
  tipo SAP gera WF (ZE8_GERAWF = S, mesma regra do FA040INC) e o WF está ligado (COA_WFAPRV).
@type function
@author Joni
@since 02/12/2026
@return cRet, Character, Motivo (vazio = pode excluir).
/*/
//-----------------------------------------------------------------------------
Static Function fBloqExc()
	Local cRet  := ""

	// Chamado 001060: o Memo do TOTVS (prefixo PVM) segue a mesma regra do borderô
	// Chamado 001060: título sem aprovação no WF (pendente, questionado, reprovado ou sem WF) passou a ser
	// elegível (reteste do cenário 249 em 09/12: a CAOA quer excluir em massa o que não foi aprovado). O
	// título APROVADO continua com a trava do ponto de entrada da exclusão (FA040DEL: só grupo autorizado).
	If (SE1->E1_XCODRAZ == "F" .Or. AllTrim(SE1->E1_PREFIXO) == "PVM") .And. !Empty(SE1->E1_NUMBOR)
		cRet := "MEMO EM BORDERO " + AllTrim(SE1->E1_NUMBOR)
	ElseIf !Empty(SE1->E1_SITUACA) .And. SE1->E1_SITUACA <> "0"
		// Chamado 001060: fora de carteira o FINA040 recusa (FA040SITU "Este título não está em carteira")
		cRet := "FORA DE CARTEIRA (SITUACAO " + AllTrim(SE1->E1_SITUACA) + ")"
	EndIf

Return cRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fTitExiste
Diz se o título ainda existe (não deletado) na SE1 pela chave do índice 2 (chamado 001060).
@type function
@author Joni
@since 10/12/2026
@param cChave, Character, E1_FILIAL+E1_CLIENTE+E1_LOJA+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO
@return lRet, Logical, .T. se o título continua na SE1
/*/
//-----------------------------------------------------------------------------
Static Function fTitExiste(cChave)
	Local aAreaE1 := SE1->(GetArea())
	Local lRet    := .F.

	SE1->(DbSetOrder(2))
	lRet := SE1->(MsSeek(cChave))
	RestArea(aAreaE1)

Return lRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fExistCmp
Condição SQL (AND EXISTS) para o RA/NCC que tem compensação ativa na SE5: o
movimento do título compensado aponta o RA/NCC na E5_DOCUMEN, na mesma regra
do getDocumen (que é quem busca o que estornar).
@type Static Function
@author Joni
@since 02/12/2026
@history 02/12/2026; Joni; Chamado 001030.
@return character, trecho " AND EXISTS (...)" para a query do Est.Compens.
/*/
//-----------------------------------------------------------------------------
Static Function fExistCmp()
	Local cRet := ""

	cRet += "        AND EXISTS ( SELECT 1 FROM " + RetSqlName("SE5") + " CMP " + CRLF
	cRet += "                      WHERE CMP.E5_FILIAL  = SE1.E1_FILIAL " + CRLF
	cRet += "                        AND RTRIM(CMP.E5_DOCUMEN) = RTRIM(SE1.E1_PREFIXO||SE1.E1_NUM||SE1.E1_PARCELA||SE1.E1_TIPO||SE1.E1_LOJA) " + CRLF
	cRet += "                        AND CMP.E5_MOTBX   = 'CMP' " + CRLF
	cRet += "                        AND CMP.E5_TIPODOC = 'CP' " + CRLF
	cRet += "                        AND CMP.E5_RECPAG  = 'R' " + CRLF
	cRet += "                        AND CMP.E5_TIPO   <> SE1.E1_TIPO " + CRLF
	cRet += "                        AND NOT REGEXP_LIKE (CMP.E5_HISTOR,'CANCEL.|ESTORNO','i') " + CRLF
	cRet += "                        AND CMP.E5_SEQ NOT IN (SELECT S5.E5_SEQ FROM " + RetSqlName("SE5") + " S5 " + CRLF
	cRet += "                                                WHERE S5.E5_FILIAL = SE1.E1_FILIAL " + CRLF
	cRet += "                                                  AND RTRIM(S5.E5_DOCUMEN) = RTRIM(SE1.E1_PREFIXO||SE1.E1_NUM||SE1.E1_PARCELA||SE1.E1_TIPO||SE1.E1_LOJA) " + CRLF
	cRet += "                                                  AND S5.E5_RECPAG = 'P' AND S5.D_E_L_E_T_ = ' ') " + CRLF
	cRet += "                        AND CMP.D_E_L_E_T_ = ' ' ) " + CRLF

Return cRet

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fQtdMarc
Conta os títulos marcados na temporária do browse.
@type Static Function
@author Joni
@since 02/12/2026
@history 02/12/2026; Joni; Chamado 001030.
@return numeric, quantidade de registros marcados
/*/
//-----------------------------------------------------------------------------
Static Function fQtdMarc()
	Local nQtd   := 0
	Local cMarc  := ""
	Local nRec   := 0

	If ValType(oMarkBrowse) <> "O" .Or. Select(cAliasTmp) == 0
		Return 0
	EndIf

	cMarc := oMarkBrowse:Mark()
	nRec  := (cAliasTmp)->(RecNo())
	(cAliasTmp)->(DbGoTop())
	While (cAliasTmp)->(!EoF())
		If (cAliasTmp)->OK == cMarc
			nQtd++
		EndIf
		(cAliasTmp)->(DbSkip())
	EndDo
	(cAliasTmp)->(DbGoTo(nRec))

Return nQtd

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fTxtQtd
Texto do rodapé com a quantidade de títulos selecionados.
@type Static Function
@author Joni
@since 02/12/2026
@history 02/12/2026; Joni; Chamado 001030.
@return character, texto do rodapé
/*/
//-----------------------------------------------------------------------------
Static Function fTxtQtd()
Return "Títulos selecionados: " + cValToChar(nQtdSel)

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fAtuRodape
Depois de marcar ou desmarcar (um ou todos): reconta os marcados e atualiza o rodapé.
@type Static Function
@author Joni
@since 02/12/2026
@history 02/12/2026; Joni; Chamado 001030.
@return logical, .T.
/*/
//-----------------------------------------------------------------------------
Static Function fAtuRodape()

	nQtdSel := fQtdMarc()

	If ValType(oSayQtd) == "O"
		oSayQtd:SetText(fTxtQtd())
		oSayQtd:Refresh()
	EndIf
Return .T.

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fMarcaTd
Marcar todos (clique no cabeçalho): marca ou desmarca só o que pode ser
marcado - o registro principal (RECSE1 preenchido) sem motivo de bloqueio
(coluna Bloqueio vazia). Se tudo isso já está marcado, desmarca.
@type Static Function
@author Joni
@since 02/12/2026
@history 02/12/2026; Joni; Chamado 001030.
@return nil
/*/
//-----------------------------------------------------------------------------
Static Function fMarcaTd()
	Local cMarc  := oMarkBrowse:Mark()
	Local nRec   := (cAliasTmp)->(RecNo())
	Local lTodos := .T.

	(cAliasTmp)->(DbGoTop())
	While (cAliasTmp)->(!EoF())
		If fPodeMarc() .And. (cAliasTmp)->OK <> cMarc
			lTodos := .F.
			Exit
		EndIf
		(cAliasTmp)->(DbSkip())
	EndDo

	(cAliasTmp)->(DbGoTop())
	While (cAliasTmp)->(!EoF())
		If fPodeMarc()
			RecLock(cAliasTmp, .F.)
			(cAliasTmp)->OK := IIf(lTodos, Space(2), cMarc)
			(cAliasTmp)->(MsUnlock())
		EndIf
		(cAliasTmp)->(DbSkip())
	EndDo

	(cAliasTmp)->(DbGoTo(nRec))
	oMarkBrowse:Refresh(.T.)
	fAtuRodape()

Return Nil

//-----------------------------------------------------------------------------
/*/{Protheus.doc} fPodeMarc
Diz se o registro posicionado na temporária pode ser marcado (mesma regra do
F106VLD, sem mensagem).
@type Static Function
@author Joni
@since 02/12/2026
@history 02/12/2026; Joni; Chamado 001030.
@return logical, .T. se pode marcar
/*/
//-----------------------------------------------------------------------------
Static Function fPodeMarc()
	Local lRet := .T.

	If (MV_PAR05 == 1 .Or. MV_PAR05 == 2) .And. (cAliasTmp)->RECSE1 == 0
		lRet := .F.
	ElseIf !Empty((cAliasTmp)->XBLOQ)
		lRet := .F.
	EndIf

Return lRet
