#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"
#INCLUDE "TBICONN.CH"

#DEFINE STA_OK      "1"
#DEFINE STA_ERRO    "2"
#DEFINE STA_AGUARD  "3"
#DEFINE TPFIN_CR    "1"
#DEFINE LOCK_EXEC   "F0121201"
#DEFINE TAM_LOG     250
#DEFINE LOG_PREFIX  "[F0121218] "
#DEFINE TIP_AGUARD  "A"   // aguardando processamento
#DEFINE TIP_DIVERG  "D"   // divergência (valor/filial/cliente/borderô)
#DEFINE TIP_SEMPAR  "S"   // crédito sem NF elegível com o mesmo vínculo
#DEFINE TIP_ERRO    "E"   // erro na execução da compensação
#DEFINE PFX_DIVERG  "Divergência"
#DEFINE PFX_SEMPAR  "Sem par"

Static cTitRot   := "Monitor de Compensação Automática"
Static oTmpTab   := Nil
Static cAliasTmp := ""
Static oBrwMon   := Nil
Static cTempos   := ""
Static nDicChv   := -1   // campo Z13_MODAL no dicionário: -1 não verificado, 0 não, 1 sim (chamado 001053)

/*/{Protheus.doc} F0121201
Monitor de Compensação Automática - exibe as pendências de compensação
e permite antecipar a execução do processo automático
@type user function
@version 12.1.2510
@author Saulo Colpa
@since 08/09/2026
@return Nil, sem retorno
@history 09/12/2026, Joni, Chamado 001053 (GAP 212 v2, MIT031 v1.0) - compensação por Chave de Compensação antes da
         Atribuição, com o parâmetro FS_CHVCOMP ligado: colunas Modalidade e Chave, pendências da chave no monitor e
         resultado próprio. Desligado (padrão), o monitor e a execução ficam como antes
/*/
User Function F0121201()
	Local aArea := FWGetArea()

	Private aRotina := MenuDef()

	// Chamado 001053: o Executar Schedule do monitor compensa com FunName = F0121201 e o EvalTrigger do padrão
	// executaria esta tela de novo dentro da gravação
	If FWIsInCallStack("EVALTRIGGER")
		Return Nil
	EndIf

	If !F0121208() .Or. !F0121209()
		Help(" ", 1, "F0121201TMP", , "Não foi possível montar a tabela de trabalho do monitor.", 1, 0, , , , , , ;
			{"Verifique a conexão com o banco de dados e tente novamente. Se o problema persistir, acione a TI."})
		F0121211()
		FWRestArea(aArea)
		Return Nil
	EndIf

	oBrwMon := FWMBrowse():New()
	oBrwMon:SetAlias(cAliasTmp)
	oBrwMon:SetTemporary(.T.)
	oBrwMon:SetDescription(cTitRot)
	oBrwMon:DisableDetails()
	oBrwMon:SetWalkThru(.F.)
	oBrwMon:SetAmbiente(.F.)
	oBrwMon:SetUseFilter(.F.)
	// Coluna de status (imagem) como primeira coluna do browse; o duplo clique abre a legenda
	oBrwMon:AddStatusColumns({|| F0121226() }, {|| U_F0121205() })
	oBrwMon:SetColumns(F0121206())
	oBrwMon:SetSeek(.T., F0121207())
	oBrwMon:Activate()

	F0121211()
	oBrwMon := Nil

	FWRestArea(aArea)
Return Nil

/*/{Protheus.doc} MenuDef
Opções do monitor
@type static function
@version 12.1.2510
@author Saulo Colpa
@since 08/09/2026
@return Array, opções do menu
/*/
Static Function MenuDef()
	Local aRot := {}

	ADD OPTION aRot TITLE "Executar Schedule" ACTION "U_F0121202()" OPERATION 3 ACCESS 0
	ADD OPTION aRot TITLE "Visualizar"        ACTION "U_F0121203()" OPERATION 1 ACCESS 0
	ADD OPTION aRot TITLE "Atualizar"         ACTION "U_F0121204()" OPERATION 6 ACCESS 0
	ADD OPTION aRot TITLE "Legenda"           ACTION "U_F0121205()" OPERATION 6 ACCESS 0

Return aRot

/*/{Protheus.doc} F0121202
Executar Schedule - executa imediatamente o processo de compensação automática
com as mesmas regras da execução agendada e apresenta o resultado da execução atual
@type user function
@version 12.1.2510
@author Saulo Colpa
@since 08/09/2026
@return Nil, sem retorno
/*/
User Function F0121202()
	Local aArea := FWGetArea()
	Local aRet  := {}
	Local nIni  := 0

	FWMsgRun(, {|| aRet := F0121219(.F.) }, cTitRot, "Executando a compensação automática, aguarde...")

	If Len(aRet) < 4 .Or. !aRet[4]
		Help(" ", 1, "F0121201EXE", , "Já existe uma execução da compensação automática em andamento.", 1, 0, , , , , , ;
			{"Aguarde o término da execução em andamento e utilize a opção Atualizar para ver o resultado."})
	Else
		nIni := Seconds()
		U_F0121204()
		cTempos += " | Atualização do monitor " + F0121233(nIni)
		F0121215(aRet[1], aRet[2], aRet[3], aRet[5], aRet[6], Iif(Len(aRet) >= 7, aRet[7], Nil))
	EndIf

	FWRestArea(aArea)
Return Nil

/*/{Protheus.doc} F0121203
Visualizar - abre o registro da pendência posicionada, somente leitura,
em uma lista campo/conteúdo montada a partir do dicionário da Z13
@type user function
@version 12.1.2510
@author Saulo Colpa
@since 08/09/2026
@return Nil, sem retorno
/*/
User Function F0121203()
	Local aArea  := FWGetArea()
	Local nRec   := 0
	Local aDados := {}
	Local aCols  := {}
	Local oDlg   := Nil
	Local oLayer := Nil
	Local oPanel := Nil
	Local oBrw   := Nil

	If Empty(cAliasTmp) .Or. (cAliasTmp)->(Eof()) .Or. (cAliasTmp)->ZRECNO <= 0
		Help(" ", 1, "F0121201VIS", , "Não há pendência selecionada para visualização.", 1, 0, , , , , , ;
			{"Selecione um registro na lista e tente novamente."})
		FWRestArea(aArea)
		Return Nil
	EndIf

	nRec := (cAliasTmp)->ZRECNO

	DbSelectArea("Z13")
	Z13->(DbGoto(nRec))

	If Z13->(Eof()) .Or. Z13->(Deleted())
		Help(" ", 1, "F0121201REG", , "O registro selecionado não foi localizado.", 1, 0, , , , , , ;
			{"Utilize a opção Atualizar para recarregar a lista de pendências."})
		FWRestArea(aArea)
		Return Nil
	EndIf

	aDados := F0121221()

	aAdd(aCols, F0121217("Campo",    {|| aDados[oBrw:At(), 1] }, "C", "@!", 30))
	aAdd(aCols, F0121217("Conteúdo", {|| aDados[oBrw:At(), 2] }, "C", "@!", 120))

	DEFINE MSDIALOG oDlg TITLE "Visualizar - " + cTitRot + " - ID " + AllTrim(Z13->Z13_ID) FROM 0, 0 TO 520, 920 PIXEL

	oLayer := FWLayer():New()
	oLayer:Init(oDlg, .T., .T.)
	oLayer:AddLine("LIN", 100, .F.)
	oLayer:AddCollumn("COL", 100, .T., "LIN")
	oPanel := oLayer:GetColPanel("COL", "LIN")

	oBrw := FWBrowse():New(oPanel)
	oBrw:SetDataArray()
	oBrw:SetArray(aDados)
	oBrw:SetColumns(aCols)
	oBrw:SetDescription("Pendência de compensação - somente leitura")
	oBrw:DisableReport()
	oBrw:DisableConfig()
	oBrw:Activate()

	ACTIVATE MSDIALOG oDlg CENTERED ON INIT EnchoiceBar(oDlg, {|| oDlg:End() }, {|| oDlg:End() })

	FWRestArea(aArea)
Return Nil

/*/{Protheus.doc} F0121204
Atualizar - recarrega a lista de pendências
@type user function
@version 12.1.2510
@author Saulo Colpa
@since 08/09/2026
@return Nil, sem retorno
/*/
User Function F0121204()
	Local aArea := FWGetArea()

	If F0121209() .And. oBrwMon != Nil
		oBrwMon:Refresh(.T.)
	EndIf

	FWRestArea(aArea)
Return Nil

/*/{Protheus.doc} F0121205
Legenda do monitor
@type user function
@version 12.1.2510
@author Saulo Colpa
@since 08/09/2026
@return Nil, sem retorno
/*/
User Function F0121205()
	Local aLegenda := {}

	aAdd(aLegenda, {"BR_VERMELHO", "Sem par - crédito aguardando débito (NF/FT/DP) elegível com o mesmo vínculo"})
	aAdd(aLegenda, {"BR_AMARELO",  "Divergência - valor, filial, cliente/loja, Razão Especial/DV ou borderô"})
	aAdd(aLegenda, {"BR_PRETO",    "Erro na execução da compensação"})
	aAdd(aLegenda, {"BR_AZUL",     "Aguardando processamento"})

	BrwLegenda(cTitRot, "Legenda", aLegenda)
Return Nil

/*/{Protheus.doc} F0121206
Colunas do monitor
@type static function
@version 12.1.2510
@author Saulo Colpa
@since 08/09/2026
@return Array, colunas do browse
/*/
Static Function F0121206()
	Local aCols := {}

	aAdd(aCols, F0121217("Filial",        {|| (cAliasTmp)->Z13_FILIAL }, "C", "@!", TamSX3("Z13_FILIAL")[1]))
	aAdd(aCols, F0121217("ID",            {|| (cAliasTmp)->Z13_ID }, "C", "@!", TamSX3("Z13_ID")[1]))
	aAdd(aCols, F0121217("Situação",      {|| F0121227((cAliasTmp)->ZTIPO) }, "C", "@!", 12))
	// Chamado 001053: modalidade e chave só aparecem com a compensação por chave ligada
	If U_ID64CHP()
		aAdd(aCols, F0121217("Modalidade", {|| Iif((cAliasTmp)->ZMODAL == "C", "Chave", "Atribuição") }, "C", "@!", 10))
		aAdd(aCols, F0121217("Chave Compensação", {|| (cAliasTmp)->ZCHAVE }, "C", "@!", 20))
	EndIf
	aAdd(aCols, F0121217("Data/Hora",     {|| (cAliasTmp)->Z13_DTHR }, "C", "@!", TamSX3("Z13_DTHR")[1]))
	aAdd(aCols, F0121217("Cliente",       {|| (cAliasTmp)->Z13_1CLIEN }, "C", "@!", TamSX3("Z13_1CLIEN")[1]))
	aAdd(aCols, F0121217("Loja",          {|| (cAliasTmp)->Z13_1LOJA }, "C", "@!", TamSX3("Z13_1LOJA")[1]))
	aAdd(aCols, F0121217("Nome",          {|| (cAliasTmp)->Z13_1DESCC }, "C", "@!", 30))
	aAdd(aCols, F0121217("Tipo Crédito",  {|| (cAliasTmp)->Z13_1TIPO }, "C", "@!", TamSX3("Z13_1TIPO")[1]))
	aAdd(aCols, F0121217("Pref. Crédito", {|| (cAliasTmp)->Z13_1PREFI }, "C", "@!", TamSX3("Z13_1PREFI")[1]))
	aAdd(aCols, F0121217("Núm. Crédito",  {|| (cAliasTmp)->Z13_1NUM }, "C", "@!", TamSX3("Z13_1NUM")[1]))
	aAdd(aCols, F0121217("Parc. Crédito", {|| (cAliasTmp)->Z13_1PARCE }, "C", "@!", TamSX3("Z13_1PARCE")[1]))
	aAdd(aCols, F0121217("Valor Crédito", {|| (cAliasTmp)->Z13_1VALOR }, "N", PesqPict("Z13", "Z13_1VALOR"), TamSX3("Z13_1VALOR")[1], TamSX3("Z13_1VALOR")[2]))
	aAdd(aCols, F0121217("Saldo Crédito", {|| (cAliasTmp)->Z13_1SALDO }, "N", PesqPict("Z13", "Z13_1SALDO"), TamSX3("Z13_1SALDO")[1], TamSX3("Z13_1SALDO")[2]))
	aAdd(aCols, F0121217("Tipo NF",       {|| (cAliasTmp)->Z13_2TIPO }, "C", "@!", TamSX3("Z13_2TIPO")[1]))
	aAdd(aCols, F0121217("Pref. NF",      {|| (cAliasTmp)->Z13_2PREFI }, "C", "@!", TamSX3("Z13_2PREFI")[1]))
	aAdd(aCols, F0121217("Núm. NF",       {|| (cAliasTmp)->Z13_2NUM }, "C", "@!", TamSX3("Z13_2NUM")[1]))
	aAdd(aCols, F0121217("Parc. NF",      {|| (cAliasTmp)->Z13_2PARCE }, "C", "@!", TamSX3("Z13_2PARCE")[1]))
	aAdd(aCols, F0121217("Valor NF",      {|| (cAliasTmp)->Z13_2VALOR }, "N", PesqPict("Z13", "Z13_2VALOR"), TamSX3("Z13_2VALOR")[1], TamSX3("Z13_2VALOR")[2]))
	aAdd(aCols, F0121217("Saldo NF",      {|| (cAliasTmp)->Z13_2SALDO }, "N", PesqPict("Z13", "Z13_2SALDO"), TamSX3("Z13_2SALDO")[1], TamSX3("Z13_2SALDO")[2]))
	aAdd(aCols, F0121217("Ocorrência",    {|| (cAliasTmp)->ZLOG }, "C", "@!", 60))

Return aCols

/*/{Protheus.doc} F0121207
Índices de pesquisa do monitor
@type static function
@version 12.1.2510
@author Saulo Colpa
@since 08/09/2026
@return Array, definição da pesquisa
/*/
Static Function F0121207()
	Local aSeek := {}

	aAdd(aSeek, {"Filial + ID", { ;
		{"", "C", TamSX3("Z13_FILIAL")[1], 0, "Z13_FILIAL", "@!"}, ;
		{"", "C", TamSX3("Z13_ID")[1],     0, "Z13_ID",     "@!"} }, 1, .T.})

	aAdd(aSeek, {"Situação + Filial + ID", { ;
		{"", "C", TamSX3("Z13_STATUS")[1], 0, "Z13_STATUS", "@!"}, ;
		{"", "C", TamSX3("Z13_FILIAL")[1], 0, "Z13_FILIAL", "@!"}, ;
		{"", "C", TamSX3("Z13_ID")[1],     0, "Z13_ID",     "@!"} }, 2, .T.})

	aAdd(aSeek, {"Cliente + Loja", { ;
		{"", "C", TamSX3("Z13_1CLIEN")[1], 0, "Z13_1CLIEN", "@!"}, ;
		{"", "C", TamSX3("Z13_1LOJA")[1],  0, "Z13_1LOJA",  "@!"} }, 3, .T.})

Return aSeek

/*/{Protheus.doc} F0121208
Cria a tabela de trabalho do monitor
@type static function
@version 12.1.2510
@author Saulo Colpa
@since 08/09/2026
@return Logical, .T. se a tabela foi criada
/*/
Static Function F0121208()
	Local aCampos := {}
	Local lRet    := .T.

	If oTmpTab != Nil
		Return .T.
	EndIf

	aAdd(aCampos, {"ZRECNO",     "N", 10, 0})
	aAdd(aCampos, {"Z13_FILIAL", "C", TamSX3("Z13_FILIAL")[1], 0})
	aAdd(aCampos, {"Z13_ID",     "C", TamSX3("Z13_ID")[1],     0})
	aAdd(aCampos, {"Z13_STATUS", "C", TamSX3("Z13_STATUS")[1], 0})
	aAdd(aCampos, {"Z13_DTHR",   "C", TamSX3("Z13_DTHR")[1],   0})
	aAdd(aCampos, {"Z13_1CLIEN", "C", TamSX3("Z13_1CLIEN")[1], 0})
	aAdd(aCampos, {"Z13_1LOJA",  "C", TamSX3("Z13_1LOJA")[1],  0})
	aAdd(aCampos, {"Z13_1DESCC", "C", TamSX3("Z13_1DESCC")[1], 0})
	aAdd(aCampos, {"Z13_1TIPO",  "C", TamSX3("Z13_1TIPO")[1],  0})
	aAdd(aCampos, {"Z13_1PREFI", "C", TamSX3("Z13_1PREFI")[1], 0})
	aAdd(aCampos, {"Z13_1NUM",   "C", TamSX3("Z13_1NUM")[1],   0})
	aAdd(aCampos, {"Z13_1PARCE", "C", TamSX3("Z13_1PARCE")[1], 0})
	aAdd(aCampos, {"Z13_1VALOR", "N", TamSX3("Z13_1VALOR")[1], TamSX3("Z13_1VALOR")[2]})
	aAdd(aCampos, {"Z13_1SALDO", "N", TamSX3("Z13_1SALDO")[1], TamSX3("Z13_1SALDO")[2]})
	aAdd(aCampos, {"Z13_2TIPO",  "C", TamSX3("Z13_2TIPO")[1],  0})
	aAdd(aCampos, {"Z13_2PREFI", "C", TamSX3("Z13_2PREFI")[1], 0})
	aAdd(aCampos, {"Z13_2NUM",   "C", TamSX3("Z13_2NUM")[1],   0})
	aAdd(aCampos, {"Z13_2PARCE", "C", TamSX3("Z13_2PARCE")[1], 0})
	aAdd(aCampos, {"Z13_2VALOR", "N", TamSX3("Z13_2VALOR")[1], TamSX3("Z13_2VALOR")[2]})
	aAdd(aCampos, {"Z13_2SALDO", "N", TamSX3("Z13_2SALDO")[1], TamSX3("Z13_2SALDO")[2]})
	aAdd(aCampos, {"ZLOG",       "C", TAM_LOG, 0})
	aAdd(aCampos, {"ZTIPO",      "C", 1, 0})
	aAdd(aCampos, {"ZMODAL",     "C", 1, 0})  // chamado 001053: modalidade (C = chave)
	aAdd(aCampos, {"ZCHAVE",     "C", 20, 0}) // chamado 001053: Chave de Compensação

	oTmpTab := FWTemporaryTable():New()
	oTmpTab:SetFields(aCampos)
	oTmpTab:AddIndex("01", {"Z13_FILIAL", "Z13_ID"})
	oTmpTab:AddIndex("02", {"Z13_STATUS", "Z13_FILIAL", "Z13_ID"})
	oTmpTab:AddIndex("03", {"Z13_1CLIEN", "Z13_1LOJA", "Z13_ID"})
	oTmpTab:Create()

	cAliasTmp := oTmpTab:GetAlias()
	lRet      := !Empty(cAliasTmp) .And. Select(cAliasTmp) > 0

Return lRet

/*/{Protheus.doc} F0121209
Carrega as pendências na tabela de trabalho
@type static function
@version 12.1.2510
@author Saulo Colpa
@since 08/09/2026
@return Logical, .T. se a carga foi concluída
/*/
Static Function F0121209()
	Local cAliasQ := GetNextAlias()
	Local cQuery  := ""
	Local cLog    := ""
	Local cTipo   := ""
	Local lRet    := .T.
	Local lChave  := U_ID64CHP() // chamado 001053: compensação por chave ligada (FS_CHVCOMP) e dicionário aplicado

	If Empty(cAliasTmp) .Or. Select(cAliasTmp) == 0
		Return .F.
	EndIf

	F0121210()

	cQuery := "SELECT Z13.R_E_C_N_O_ ZRECNO, Z13.Z13_FILIAL, Z13.Z13_ID, Z13.Z13_STATUS, Z13.Z13_DTHR, "
	cQuery += "Z13.Z13_1CLIEN, Z13.Z13_1LOJA, Z13.Z13_1DESCC, Z13.Z13_1TIPO, Z13.Z13_1PREFI, "
	cQuery += "Z13.Z13_1NUM, Z13.Z13_1PARCE, Z13.Z13_1VALOR, Z13.Z13_1SALDO, "
	cQuery += "Z13.Z13_2TIPO, Z13.Z13_2PREFI, Z13.Z13_2NUM, Z13.Z13_2PARCE, Z13.Z13_2VALOR, Z13.Z13_2SALDO, Z13.Z13_REC2 "
	If lChave
		cQuery += ", Z13.Z13_MODAL, Z13.Z13_CHAVE "
	EndIf
	cQuery += "FROM " + RetSqlName("Z13") + " Z13 "
	cQuery += "WHERE Z13.D_E_L_E_T_ = ' ' "
	cQuery += "AND Z13.Z13_TPFIN = '" + TPFIN_CR + "' "
	cQuery += "AND Z13.Z13_STATUS <> '" + STA_OK + "' "
	If lChave
		// A pendência da chave é revalidada e encerrada pela própria compensação por chave a cada rodada
		cQuery += "AND (Z13.Z13_MODAL = 'C' OR (1 = 1 " + F0121216() + ")) "
	Else
		cQuery += F0121234()
		cQuery += F0121216()
	EndIf
	cQuery += "ORDER BY Z13.Z13_FILIAL, Z13.Z13_ID"
	cQuery := ChangeQuery(cQuery)

	DbUseArea(.T., "TOPCONN", TcGenQry(, , cQuery), cAliasQ, .F., .T.)

	DbSelectArea("Z13")

	While (cAliasQ)->(!Eof())
		Z13->(DbGoto((cAliasQ)->ZRECNO))
		cLog := Iif(Z13->(!Eof()), Z13->Z13_LOG, "")
		cLog := Left(StrTran(StrTran(cLog, CRLF, " "), Chr(10), " "), TAM_LOG)

		// Classificação da ocorrência para a coluna de status e a situação
		If (cAliasQ)->Z13_STATUS == STA_AGUARD
			cTipo := TIP_AGUARD
		ElseIf (cAliasQ)->Z13_REC2 == 0 .And. Left(cLog, Len(PFX_SEMPAR)) == PFX_SEMPAR
			cTipo := TIP_SEMPAR
		ElseIf Left(cLog, Len(PFX_DIVERG)) == PFX_DIVERG
			cTipo := TIP_DIVERG
		Else
			cTipo := TIP_ERRO
		EndIf

		If RecLock(cAliasTmp, .T.)
			(cAliasTmp)->ZRECNO     := (cAliasQ)->ZRECNO
			(cAliasTmp)->Z13_FILIAL := (cAliasQ)->Z13_FILIAL
			(cAliasTmp)->Z13_ID     := (cAliasQ)->Z13_ID
			(cAliasTmp)->Z13_STATUS := (cAliasQ)->Z13_STATUS
			(cAliasTmp)->Z13_DTHR   := (cAliasQ)->Z13_DTHR
			(cAliasTmp)->Z13_1CLIEN := (cAliasQ)->Z13_1CLIEN
			(cAliasTmp)->Z13_1LOJA  := (cAliasQ)->Z13_1LOJA
			(cAliasTmp)->Z13_1DESCC := (cAliasQ)->Z13_1DESCC
			(cAliasTmp)->Z13_1TIPO  := (cAliasQ)->Z13_1TIPO
			(cAliasTmp)->Z13_1PREFI := (cAliasQ)->Z13_1PREFI
			(cAliasTmp)->Z13_1NUM   := (cAliasQ)->Z13_1NUM
			(cAliasTmp)->Z13_1PARCE := (cAliasQ)->Z13_1PARCE
			(cAliasTmp)->Z13_1VALOR := (cAliasQ)->Z13_1VALOR
			(cAliasTmp)->Z13_1SALDO := (cAliasQ)->Z13_1SALDO
			(cAliasTmp)->Z13_2TIPO  := (cAliasQ)->Z13_2TIPO
			(cAliasTmp)->Z13_2PREFI := (cAliasQ)->Z13_2PREFI
			(cAliasTmp)->Z13_2NUM   := (cAliasQ)->Z13_2NUM
			(cAliasTmp)->Z13_2PARCE := (cAliasQ)->Z13_2PARCE
			(cAliasTmp)->Z13_2VALOR := (cAliasQ)->Z13_2VALOR
			(cAliasTmp)->Z13_2SALDO := (cAliasQ)->Z13_2SALDO
			(cAliasTmp)->ZLOG       := cLog
			(cAliasTmp)->ZTIPO      := cTipo
			If lChave
				(cAliasTmp)->ZMODAL := (cAliasQ)->Z13_MODAL
				(cAliasTmp)->ZCHAVE := (cAliasQ)->Z13_CHAVE
			EndIf
			(cAliasTmp)->(MsUnlock())
		EndIf

		(cAliasQ)->(DbSkip())
	EndDo

	(cAliasQ)->(DbCloseArea())

	(cAliasTmp)->(DbSetOrder(1))
	(cAliasTmp)->(DbGoTop())

Return lRet

/*/{Protheus.doc} F0121210
Limpa a tabela de trabalho
@type static function
@version 12.1.2510
@author Saulo Colpa
@since 08/09/2026
@return Nil, sem retorno
/*/
Static Function F0121210()

	If !Empty(cAliasTmp) .And. Select(cAliasTmp) > 0
		(cAliasTmp)->(DbGoTop())
		While (cAliasTmp)->(!Eof())
			If RecLock(cAliasTmp, .F.)
				(cAliasTmp)->(DbDelete())
				(cAliasTmp)->(MsUnlock())
			EndIf
			(cAliasTmp)->(DbSkip())
		EndDo
	EndIf

Return Nil

/*/{Protheus.doc} F0121211
Encerra a tabela de trabalho
@type static function
@version 12.1.2510
@author Saulo Colpa
@since 08/09/2026
@return Nil, sem retorno
/*/
Static Function F0121211()

	If oTmpTab != Nil
		oTmpTab:Delete()
		oTmpTab := Nil
	EndIf
	cAliasTmp := ""

Return Nil

/*/{Protheus.doc} F0121212
Encadeia o processo de compensação automática na mesma ordem da execução agendada:
localização de créditos RA e NCC, registro das divergências, reenvio das
ocorrências com erro e compensação
@type static function
@version 12.1.2510
@author Saulo Colpa
@since 08/09/2026
@return Array, {ocorrências com erro reenviadas, divergências registradas, créditos sem par registrados, resultado da compensação por chave}
@history 09/12/2026, Joni, Chamado 001053 (GAP 212 v2, MIT031) - com o parâmetro FS_CHVCOMP ligado, a compensação
         por Chave de Compensação roda antes da Atribuição; desligado, o encadeamento é o mesmo de antes
/*/
Static Function F0121212()
	Local nReenv := 0
	Local aOcor  := {0, 0}
	Local aChv   := {0, 0, 0, 0, 0}
	Local nIni   := 0
	Local nGeral := Seconds()

	cTempos := ""

	If U_ID64CHP()
		// Títulos cuja compensação por chave não teve a integridade confirmada: a Atribuição não os usa
		Private _aChvBlq := {}

		nIni := Seconds()
		aChv := U_ID64CHV()
		cTempos := "Chave de Compensação " + F0121233(nIni) + " | "
	EndIf

	nIni := Seconds()
	U_ID64MIT3()
	cTempos += "Busca RA " + F0121233(nIni)

	nIni := Seconds()
	U_ID64MIT6()
	cTempos += " | Busca NCC " + F0121233(nIni)

	nIni  := Seconds()
	aOcor := F0121223()
	cTempos += " | Divergências/sem par " + F0121233(nIni)

	nIni   := Seconds()
	nReenv := F0121213()
	cTempos += " | Reenvio " + F0121233(nIni)

	nIni := Seconds()
	U_ID64MIT4()
	cTempos += " | Compensação " + F0121233(nIni)

	cTempos += " | Processamento " + F0121233(nGeral)

Return {nReenv, aOcor[1], aOcor[2], aChv}

/*/{Protheus.doc} F0121213
Reenvia para processamento as ocorrências com erro cujos títulos continuam
ativos, com saldo e atendendo às regras de pareamento (vínculo, valor, filial,
cliente/loja, matriz de Razão Especial x DV e borderô). Uma divergência registrada só volta a ser
processada depois que os títulos forem corrigidos, o que impede compensação parcial
@type static function
@version 12.1.2510
@author Saulo Colpa
@since 08/09/2026
@return Numeric, quantidade reenviada
/*/
Static Function F0121213()
	Local nQtd    := 0
	Local cAliasQ := GetNextAlias()
	Local cQuery  := ""

	cQuery := "SELECT Z13.R_E_C_N_O_ ZRECNO, E1C.E1_XCODRAZ RAZCR, E1C.E1_XTPSAP SAPCR, E1C.E1_TIPO TIPOCR, "
	cQuery += "E1D.E1_XCODRAZ RAZNF, E1D.E1_XTPSAP SAPNF, E1D.E1_TIPO TIPONF "
	cQuery += "FROM " + RetSqlName("Z13") + " Z13 "
	cQuery += "JOIN " + RetSqlName("SE1") + " E1C ON E1C.R_E_C_N_O_ = Z13.Z13_REC1 "
	cQuery += "JOIN " + RetSqlName("SE1") + " E1D ON E1D.R_E_C_N_O_ = Z13.Z13_REC2 "
	cQuery += "WHERE Z13.D_E_L_E_T_ = ' ' "
	cQuery += "AND Z13.Z13_TPFIN = '" + TPFIN_CR + "' "
	cQuery += "AND Z13.Z13_STATUS = '" + STA_ERRO + "' "
	cQuery += F0121234() // chamado 001053: a compensação por chave revalida as próprias pendências
	cQuery += F0121216()
	cQuery += F0121225()
	cQuery := ChangeQuery(cQuery)

	DbUseArea(.T., "TOPCONN", TcGenQry(, , cQuery), cAliasQ, .F., .T.)

	DbSelectArea("Z13")

	While (cAliasQ)->(!Eof())
		// Matriz de Razão Especial x DV: par incompatível permanece com erro, sem reenvio
		If !Empty(U_ID64RAZ((cAliasQ)->RAZCR, (cAliasQ)->SAPCR, (cAliasQ)->RAZNF, (cAliasQ)->SAPNF, AllTrim((cAliasQ)->TIPOCR), AllTrim((cAliasQ)->TIPONF)))
			(cAliasQ)->(DbSkip())
			Loop
		EndIf
		Z13->(DbGoto((cAliasQ)->ZRECNO))
		If Z13->(!Eof()) .And. RecLock("Z13", .F.)
			Z13->Z13_STATUS := STA_AGUARD
			Z13->Z13_LOG    := "Reenviado para processamento pelo monitor em " + DToC(Date()) + " " + Time()
			Z13->(MsUnlock())
			nQtd++
		EndIf
		(cAliasQ)->(DbSkip())
	EndDo

	(cAliasQ)->(DbCloseArea())

Return nQtd

/*/{Protheus.doc} F0121214
Totaliza as ocorrências por situação
@type static function
@version 12.1.2510
@author Saulo Colpa
@since 08/09/2026
@return Array, {aguardando, erro, concluídas, total}
/*/
Static Function F0121214()
	Local aQtd    := {0, 0, 0, 0}
	Local cAliasQ := GetNextAlias()
	Local cQuery  := ""

	cQuery := "SELECT Z13.Z13_STATUS CSTATUS, COUNT(*) QTD "
	cQuery += "FROM " + RetSqlName("Z13") + " Z13 "
	cQuery += "WHERE Z13.D_E_L_E_T_ = ' ' "
	cQuery += "AND Z13.Z13_TPFIN = '" + TPFIN_CR + "' "
	cQuery += F0121234() // chamado 001053: totais da Atribuição; a chave tem linha própria no resultado
	cQuery += "GROUP BY Z13.Z13_STATUS"
	cQuery := ChangeQuery(cQuery)

	DbUseArea(.T., "TOPCONN", TcGenQry(, , cQuery), cAliasQ, .F., .T.)

	While (cAliasQ)->(!Eof())
		Do Case
			Case (cAliasQ)->CSTATUS == STA_AGUARD
				aQtd[1] += (cAliasQ)->QTD
			Case (cAliasQ)->CSTATUS == STA_ERRO
				aQtd[2] += (cAliasQ)->QTD
			Case (cAliasQ)->CSTATUS == STA_OK
				aQtd[3] += (cAliasQ)->QTD
		EndCase
		aQtd[4] += (cAliasQ)->QTD
		(cAliasQ)->(DbSkip())
	EndDo

	(cAliasQ)->(DbCloseArea())

Return aQtd

/*/{Protheus.doc} F0121215
Apresenta o resultado da execução atual
@type static function
@version 12.1.2510
@author Saulo Colpa
@since 08/09/2026
@param aAntes, Array, totais antes da execução
@param aDepois, Array, totais depois da execução
@param nReenv, Numeric, ocorrências com erro reenviadas
@param nDiverg, Numeric, divergências registradas
@param nSemPar, Numeric, créditos sem par registrados
@param aChv, Array, resultado da compensação por chave (chamado 001053)
@return Nil, sem retorno
/*/
Static Function F0121215(aAntes, aDepois, nReenv, nDiverg, nSemPar, aChv)
	Local nNovos := 0
	Local nComp  := Max(aDepois[3] - aAntes[3], 0)
	Local cMsg   := ""

	Default nDiverg := 0
	Default nSemPar := 0

	nNovos := Max(aDepois[4] - aAntes[4] - nDiverg - nSemPar, 0)

	cMsg += "Resultado da execução atual:" + CRLF + CRLF
	cMsg += "Novos pares localizados (RA/NCC x débito): " + cValToChar(nNovos) + CRLF
	cMsg += "Divergências registradas (valor/filial/cliente/razão/borderô): " + cValToChar(nDiverg) + CRLF
	cMsg += "Créditos sem par registrados (aguardando NF): " + cValToChar(nSemPar) + CRLF
	cMsg += "Ocorrências com erro reenviadas: " + cValToChar(nReenv) + CRLF
	cMsg += "Compensados com sucesso: " + cValToChar(nComp) + CRLF
	cMsg += "Pendentes com erro: " + cValToChar(aDepois[2]) + CRLF
	cMsg += "Aguardando processamento: " + cValToChar(aDepois[1])

	// Chamado 001053: resultado da compensação por chave, só com ela ligada
	If ValType(aChv) == "A" .And. Len(aChv) >= 5 .And. U_ID64CHP()
		cMsg += CRLF + CRLF + F0121235(aChv)
	EndIf

	If !Empty(cTempos)
		cMsg += CRLF + CRLF + "Tempos por etapa: " + cTempos
	EndIf

	FWAlertInfo(cMsg, cTitRot)

Return Nil

/*/{Protheus.doc} F0121216
Condição que garante que os dois títulos da ocorrência continuam ativos,
com a mesma chave e com saldo. A comparação da chave é feita sem RTRIM:
no Oracle, RTRIM de um campo em branco (ex.: parcela) resulta em NULL e
NULL = NULL nunca é verdadeiro, o que ocultava as pendências. Os campos
da Z13 têm o mesmo tamanho dos campos correspondentes da SE1
@type static function
@version 12.1.2510
@author Saulo Colpa
@since 08/09/2026
@return Character, trecho de condição SQL
/*/
Static Function F0121216()
	Local cSql := ""

	cSql += "AND EXISTS (SELECT 1 FROM " + RetSqlName("SE1") + " E1A "
	cSql += "WHERE E1A.R_E_C_N_O_ = Z13.Z13_REC1 "
	cSql += "AND E1A.D_E_L_E_T_ = ' ' "
	cSql += "AND E1A.E1_PREFIXO = Z13.Z13_1PREFI "
	cSql += "AND E1A.E1_NUM = Z13.Z13_1NUM "
	cSql += "AND E1A.E1_PARCELA = Z13.Z13_1PARCE "
	cSql += "AND E1A.E1_TIPO = Z13.Z13_1TIPO "
	cSql += "AND E1A.E1_SALDO > 0) "
	// Ocorrência sem par (crédito aguardando NF) não tem segundo título: Z13_REC2 = 0
	cSql += "AND (Z13.Z13_REC2 = 0 OR EXISTS (SELECT 1 FROM " + RetSqlName("SE1") + " E1B "
	cSql += "WHERE E1B.R_E_C_N_O_ = Z13.Z13_REC2 "
	cSql += "AND E1B.D_E_L_E_T_ = ' ' "
	cSql += "AND E1B.E1_PREFIXO = Z13.Z13_2PREFI "
	cSql += "AND E1B.E1_NUM = Z13.Z13_2NUM "
	cSql += "AND E1B.E1_PARCELA = Z13.Z13_2PARCE "
	cSql += "AND E1B.E1_TIPO = Z13.Z13_2TIPO "
	cSql += "AND E1B.E1_SALDO > 0)) "

Return cSql

/*/{Protheus.doc} F0121217
Monta uma coluna do browse
@type static function
@version 12.1.2510
@author Saulo Colpa
@since 08/09/2026
@param cTitulo, Character, título da coluna
@param bDados, Block, bloco de dados
@param cTipo, Character, tipo do dado
@param cPict, Character, picture
@param nTam, Numeric, tamanho
@param nDec, Numeric, decimais
@return Object, coluna
/*/
Static Function F0121217(cTitulo, bDados, cTipo, cPict, nTam, nDec)
	Local oCol := FWBrwColumn():New()

	Default nDec := 0

	oCol:SetData(bDados)
	oCol:SetTitle(cTitulo)
	oCol:SetType(cTipo)
	oCol:SetPicture(cPict)
	oCol:SetSize(nTam)
	oCol:SetDecimal(nDec)

Return oCol

/*/{Protheus.doc} F0121218
Execução agendada da compensação automática - mesmo processo acionado pela
opção Executar Schedule do monitor, sem interface. Quando o agendador não
entrega o ambiente aberto, a própria rotina o prepara com a empresa e a
filial recebidas: em array, pelo Schedule, ou em dois parâmetros, como job
do appserver.ini ou StartJob. O ambiente aberto aqui é encerrado ao final
@type user function
@version 12.1.2510
@author Saulo Colpa
@since 16/09/2026
@param [xPar], variant, array {empresa, filial} do Schedule ou a empresa (padrão vazio)
@param [cFil], Character, filial, quando a empresa vem no primeiro parâmetro (padrão vazio)
@return Nil, sem retorno
@history 09/12/2026, Joni, Chamado 001053 - não roda de novo quando chamada pela gravação do padrão: com o
         SetFunName("F0121218") abaixo, o EvalTrigger da compensação (MATXATU, EvalGeneric) executava a
         U_F0121218 dentro do MaIntBxCR, abrindo uma segunda rodada no meio da primeira (TMPSZ13 já em uso)
/*/
User Function F0121218(xPar, cFil)
	Local aRet     := {}
	Local cBkpFun  := ""
	Local cId      := ""
	Local cEmp     := ""
	Local lPrepara := .F.

	Default cFil := ""

	// Chamado 001053: chamada pelo EvalTrigger do padrão (FunName = F0121218) dentro da compensação: não é uma rodada
	If FWIsInCallStack("EVALTRIGGER")
		Return Nil
	EndIf

	// Empresa e filial chegam em array pelo Schedule ou em dois parâmetros como job
	If ValType(xPar) == "A" .And. Len(xPar) >= 2
		cEmp := AllTrim(cValToChar(xPar[1]))
		cFil := AllTrim(cValToChar(xPar[2]))
	ElseIf ValType(xPar) == "C"
		cEmp := AllTrim(xPar)
		cFil := AllTrim(cFil)
	EndIf

	// Sem ambiente aberto pelo agendador, a própria rotina prepara
	If Type("cEmpAnt") != "C" .Or. Empty(cEmpAnt)
		If Empty(cEmp) .Or. Empty(cFil)
			F0121220("Ambiente não preparado e empresa/filial não informadas (parâmetro recebido: " + ValType(xPar) + ") - rodada encerrada sem processamento")
			Return Nil
		EndIf

		PREPARE ENVIRONMENT EMPRESA cEmp FILIAL cFil MODULO "FIN"

		If Type("cEmpAnt") != "C" .Or. Empty(cEmpAnt)
			F0121220("Falha ao preparar o ambiente da empresa/filial " + cEmp + "/" + cFil + " - rodada encerrada")
			Return Nil
		EndIf
		lPrepara := .T.
	EndIf

	cBkpFun := FunName()
	SetFunName("F0121218")

	cId := AllTrim(cEmpAnt) + "/" + AllTrim(cFilAnt)

	F0121220("Início da rodada - empresa/filial " + cId + Iif(lPrepara, " (ambiente preparado pela rotina)", " (ambiente preparado pelo Schedule)"))

	If !ChkFile("Z13") .Or. !ChkFile("SE1") .Or. !ChkFile("SA1")
		F0121220("Tabelas indisponíveis no ambiente - rodada encerrada sem processamento")
	Else
		aRet := F0121219(.T.)

		If Len(aRet) < 4 .Or. !aRet[4]
			F0121220("Execução em andamento por outro processo - rodada ignorada")
		Else
			F0121220("Novos pares: "        + cValToChar(Max(aRet[2][4] - aRet[1][4] - aRet[5] - aRet[6], 0)) + ;
			         " | Divergências: "    + cValToChar(aRet[5]) + ;
			         " | Sem par: "         + cValToChar(aRet[6]) + ;
			         " | Reenviados: "      + cValToChar(aRet[3]) + ;
			         " | Compensados: "     + cValToChar(Max(aRet[2][3] - aRet[1][3], 0)) + ;
			         " | Com erro: "        + cValToChar(aRet[2][2]) + ;
			         " | Aguardando: "      + cValToChar(aRet[2][1]))
			// Chamado 001053: resultado da compensação por chave, só com ela ligada
			If Len(aRet) >= 7 .And. Len(aRet[7]) >= 5 .And. U_ID64CHP()
				F0121220(F0121235(aRet[7]))
			EndIf
		EndIf
	EndIf

	If !Empty(cTempos)
		F0121220("Tempos por etapa - " + cTempos)
	EndIf

	F0121220("Fim da rodada - empresa/filial " + cId)

	SetFunName(cBkpFun)

	If lPrepara
		RESET ENVIRONMENT
	EndIf

Return Nil
/*/{Protheus.doc} F0121219
Núcleo da execução - compartilhado pelo monitor e pelo schedule.
Obtém o bloqueio, totaliza, executa o encadeamento, restaura o ambiente
do usuário e libera o bloqueio
@type static function
@version 12.1.2510
@author Saulo Colpa
@since 16/09/2026
@param lJob, Logical, .T. quando executado pelo schedule (registra log no console)
@return Array, {totais antes, totais depois, reenviados, bloqueio obtido, divergências, sem par, resultado da chave}
@history 09/12/2026, Joni, Chamado 001053 - devolve também o resultado da compensação por chave (7º elemento)
/*/
Static Function F0121219(lJob)
	Local aArea   := FWGetArea()
	Local aAntes  := {0, 0, 0, 0}
	Local aDepois := {0, 0, 0, 0}
	Local aExec   := {0, 0, 0}
	Local nReenv  := 0
	Local nDiverg := 0
	Local nSemPar := 0
	Local aChv    := {0, 0, 0, 0, 0}
	Local lLock   := .F.
	Local dDtBkp  := dDataBase
	Local cFilBkp := cFilAnt
	Local nIniTot := 0
	Local cTotAnt := ""

	Private _cFilante  := cFilAnt
	Private _cES_XID64 := SuperGetMv("ES_XID64", .F., "PA|PC|AT|VS")
	Private _cTpDest   := Upper(AllTrim(SuperGetMv("FS_C012121", .F., "NF|FT|DP"))) // tipos de destino da compensação (SM 03/11/2026)

	Default lJob := .F.

	lLock := LockByName(LOCK_EXEC, .T., .F.)

	If lLock
		nIniTot := Seconds()
		aAntes  := F0121214()
		cTotAnt := F0121233(nIniTot)

		If lJob
			F0121220("Situação inicial - aguardando: " + cValToChar(aAntes[1]) + " | com erro: " + cValToChar(aAntes[2]))
		EndIf

		aExec   := F0121212()
		nReenv  := aExec[1]
		nDiverg := aExec[2]
		nSemPar := aExec[3]
		aChv    := aExec[4]

		dDataBase := dDtBkp
		cFilAnt   := cFilBkp

		UnLockByName(LOCK_EXEC, .T., .F.)

		nIniTot := Seconds()
		aDepois := F0121214()
		cTempos := "Totais " + cTotAnt + " | " + cTempos + " | Totais " + F0121233(nIniTot)
	EndIf

	FWRestArea(aArea)

Return {aAntes, aDepois, nReenv, lLock, nDiverg, nSemPar, aChv}

/*/{Protheus.doc} F0121220
Registro de ocorrência da execução agendada no console do servidor
@type static function
@version 12.1.2510
@author Saulo Colpa
@since 16/09/2026
@param cMsg, Character, texto da ocorrência
@return Nil, sem retorno
/*/
Static Function F0121220(cMsg)

	ConOut(LOG_PREFIX + DToC(Date()) + " " + Time() + " - " + cMsg)

Return Nil

/*/{Protheus.doc} F0121221
Monta a lista campo/conteúdo do registro posicionado na Z13, na ordem do
dicionário, com formatação por tipo e descrição da situação
@type static function
@version 12.1.2510
@author Saulo Colpa
@since 29/09/2026
@return Array, {{título, conteúdo}, ...}
/*/
Static Function F0121221()
	Local aDados  := {}
	Local aCampos := FWSX3Util():GetAllFields("Z13", .F.)
	Local nI      := 0
	Local cCampo  := ""
	Local cTipo   := ""
	Local cTit    := ""
	Local cPict   := ""
	Local cVal    := ""
	Local xVal    := Nil

	For nI := 1 To Len(aCampos)
		cCampo := AllTrim(aCampos[nI])
		If Z13->(FieldPos(cCampo)) == 0
			Loop
		EndIf
		cTipo := GetSx3Cache(cCampo, "X3_TIPO")
		cTit  := AllTrim(GetSx3Cache(cCampo, "X3_TITULO"))
		xVal  := Z13->(FieldGet(FieldPos(cCampo)))

		Do Case
			Case cCampo == "Z13_STATUS"
				Do Case
					Case xVal == STA_OK
						cVal := xVal + " - Concluído"
					Case xVal == STA_ERRO
						cVal := xVal + " - Erro"
					Case xVal == STA_AGUARD
						cVal := xVal + " - Aguardando processamento"
					Otherwise
						cVal := xVal
				EndCase
				aAdd(aDados, {cTit, cVal})
			Case cTipo == "M"
				F0121222(aDados, cTit, xVal)
			Case cTipo == "N"
				cPict := GetSx3Cache(cCampo, "X3_PICTURE")
				cVal  := Iif(Empty(cPict), cValToChar(xVal), AllTrim(Transform(xVal, cPict)))
				aAdd(aDados, {cTit, cVal})
			Case cTipo == "D"
				aAdd(aDados, {cTit, DToC(xVal)})
			Case cTipo == "L"
				aAdd(aDados, {cTit, Iif(xVal, "Sim", "Não")})
			Otherwise
				aAdd(aDados, {cTit, AllTrim(cValToChar(xVal))})
		EndCase
	Next nI

	If Empty(aDados)
		aAdd(aDados, {"", ""})
	EndIf

Return aDados

/*/{Protheus.doc} F0121222
Acrescenta um campo memo à lista campo/conteúdo, quebrado em linhas
@type static function
@version 12.1.2510
@author Saulo Colpa
@since 29/09/2026
@param aDados, Array, lista campo/conteúdo (alterada por referência)
@param cTit, Character, título do campo
@param cTexto, Character, conteúdo do memo
@return Nil, sem retorno
/*/
Static Function F0121222(aDados, cTit, cTexto)
	Local cTxt  := AllTrim(StrTran(StrTran(cTexto, CRLF, " "), Chr(10), " "))
	Local nTam  := 110
	Local lPrim := .T.

	If Empty(cTxt)
		aAdd(aDados, {cTit, ""})
		Return Nil
	EndIf

	While !Empty(cTxt)
		aAdd(aDados, {Iif(lPrim, cTit, ""), Left(cTxt, nTam)})
		cTxt  := SubStr(cTxt, nTam + 1)
		lPrim := .F.
	EndDo

Return Nil

/*/{Protheus.doc} F0121223
Registra na Z13, com situação de erro, as ocorrências que o motor não trata:
1) divergência - crédito (RA/NCC) com débito elegível (tipos do FS_C012121) de
   mesmo vínculo (E1_XNUMATR) em que valor, filial ou cliente/loja
   diferem, um dos títulos está em borderô, ou a matriz de Razão Especial x DV
   (U_ID64RAZ) rejeita o par;
   motivo no log com prefixo "Divergência";
2) sem par - crédito com vínculo informado e nenhum débito elegível, ativo e com
   saldo, com o mesmo vínculo; fica no monitor aguardando a NF; log com prefixo
   "Sem par".
Elegibilidade do título, igual à do motor: tipo, saldo, Razão Especial vazia
ou admitida (U_ID64RZL: FS_C012122/123/124) e tipo de documento fora do ES_XID64
@type static function
@version 12.1.2510
@author Saulo Colpa
@since 30/09/2026
@return Array, {divergências registradas, créditos sem par registrados}
/*/
Static Function F0121223()
	Local nDiverg := 0
	Local nSemPar := 0
	Local cAliasQ := GetNextAlias()
	Local cQuery  := ""
	Local cSE1    := RetSqlName("SE1")
	Local cSA1    := RetSqlName("SA1")
	Local cXtap   := "'" + StrTran(AllTrim(_cES_XID64), "|", "','") + "'"
	Local cTpDest := "'" + StrTran(Iif(Empty(_cTpDest), "NF|FT|DP", _cTpDest), "|", "','") + "'"
	Local cFiltCR := ""
	Local cFiltNF := ""
	Local cMotivo := ""

	// Filtros do crédito, comuns às duas consultas (mesmos critérios do motor)
	cFiltCR += "CR.D_E_L_E_T_ = ' ' "
	cFiltCR += "AND CR.E1_TIPO IN ('RA', 'NCC') "
	cFiltCR += "AND CR.E1_SALDO > 0 "
	cFiltCR += "AND CR.E1_XNUMATR <> ' ' AND RTRIM(CR.E1_XNUMATR) IS NOT NULL "
	cFiltCR += "AND RTRIM(CR.E1_XTPSAP) NOT IN (" + cXtap + ") "
	cFiltCR += "AND " + F0121231("CR.E1_XCODRAZ") + " "

	// Filtros do débito elegível (tipos do FS_C012121, mesmos critérios do motor); borderô fica fora de propósito:
	// NF em borderô é localizada e registrada como divergência, com o motivo
	cFiltNF += "NF.E1_XNUMATR = CR.E1_XNUMATR AND NF.E1_TIPO IN (" + cTpDest + ") AND NF.D_E_L_E_T_ = ' ' "
	cFiltNF += "AND NF.E1_SALDO > 0 AND NF.R_E_C_N_O_ <> CR.R_E_C_N_O_ "
	cFiltNF += "AND RTRIM(NF.E1_XTPSAP) NOT IN (" + cXtap + ") "
	cFiltNF += "AND " + F0121231("NF.E1_XCODRAZ") + " "

	// 1) Divergências
	cQuery := "SELECT CR.R_E_C_N_O_ RECCR, CR.E1_FILIAL FILCR, CR.E1_PREFIXO PREFCR, CR.E1_NUM NUMCR, CR.E1_PARCELA PARCCR, "
	cQuery += "CR.E1_TIPO TIPOCR, CR.E1_CLIENTE CLICR, CR.E1_LOJA LOJCR, CR.E1_NOMCLI NOMCR, CR.E1_EMISSAO EMISCR, "
	cQuery += "CR.E1_VENCTO VENCCR, CR.E1_VENCREA VREACR, CR.E1_VALOR VALCR, CR.E1_SALDO SLDCR, C1.A1_CGC CGCCR, "
	cQuery += "NF.R_E_C_N_O_ RECNF, NF.E1_FILIAL FILNF, NF.E1_PREFIXO PREFNF, NF.E1_NUM NUMNF, NF.E1_PARCELA PARCNF, "
	cQuery += "NF.E1_TIPO TIPONF, NF.E1_CLIENTE CLINF, NF.E1_LOJA LOJNF, NF.E1_NOMCLI NOMNF, NF.E1_EMISSAO EMISNF, "
	cQuery += "NF.E1_VENCTO VENCNF, NF.E1_VENCREA VREANF, NF.E1_VALOR VALNF, NF.E1_SALDO SLDNF, C2.A1_CGC CGCNF, "
	cQuery += "CR.E1_XNUMATR NUMATR, CR.E1_NUMBOR BORDCR, NF.E1_NUMBOR BORDNF, "
	cQuery += "CR.E1_XCODRAZ RAZCR, NF.E1_XCODRAZ RAZNF, CR.E1_XTPSAP SAPCR, NF.E1_XTPSAP SAPNF "
	cQuery += "FROM " + cSE1 + " CR "
	cQuery += "JOIN " + cSA1 + " C1 ON C1.A1_COD = CR.E1_CLIENTE AND C1.A1_LOJA = CR.E1_LOJA AND C1.D_E_L_E_T_ = ' ' "
	cQuery += "JOIN " + cSE1 + " NF ON " + cFiltNF
	cQuery += "JOIN " + cSA1 + " C2 ON C2.A1_COD = NF.E1_CLIENTE AND C2.A1_LOJA = NF.E1_LOJA AND C2.D_E_L_E_T_ = ' ' "
	cQuery += "WHERE " + cFiltCR
	cQuery += "ORDER BY CR.E1_FILIAL, CR.E1_XNUMATR, CR.E1_NUM, NF.E1_NUM"
	cQuery := ChangeQuery(cQuery)

	DbUseArea(.T., "TOPCONN", TcGenQry(, , cQuery), cAliasQ, .F., .T.)

	// Todos os pares candidatos (mesmo vínculo) são avaliados aqui; o que passar em todas as regras
	// é par compensável, tratado pelo motor, e não é registrado
	While (cAliasQ)->(!Eof())
		cMotivo := F0121232(cAliasQ) // extraído - redução de complexidade - 30/11/2026

		If Empty(cMotivo)
			(cAliasQ)->(DbSkip())
			Loop
		EndIf

		cMotivo := PFX_DIVERG + " - não compensado: " + cMotivo + " | Vínculo " + AllTrim((cAliasQ)->NUMATR) + ;
		           " - " + DToC(Date()) + " " + Time()

		If F0121224(cAliasQ, cMotivo, .T.)
			nDiverg++
		EndIf

		(cAliasQ)->(DbSkip())
	EndDo

	(cAliasQ)->(DbCloseArea())

	// 2) Créditos sem NF elegível com o mesmo vínculo
	cAliasQ := GetNextAlias()
	cQuery  := "SELECT CR.R_E_C_N_O_ RECCR, CR.E1_FILIAL FILCR, CR.E1_PREFIXO PREFCR, CR.E1_NUM NUMCR, CR.E1_PARCELA PARCCR, "
	cQuery += "CR.E1_TIPO TIPOCR, CR.E1_CLIENTE CLICR, CR.E1_LOJA LOJCR, CR.E1_NOMCLI NOMCR, CR.E1_EMISSAO EMISCR, "
	cQuery += "CR.E1_VENCTO VENCCR, CR.E1_VENCREA VREACR, CR.E1_VALOR VALCR, CR.E1_SALDO SLDCR, C1.A1_CGC CGCCR, "
	cQuery += "0 RECNF, ' ' FILNF, ' ' PREFNF, ' ' NUMNF, ' ' PARCNF, ' ' TIPONF, ' ' CLINF, ' ' LOJNF, ' ' NOMNF, "
	cQuery += "' ' EMISNF, ' ' VENCNF, ' ' VREANF, 0 VALNF, 0 SLDNF, ' ' CGCNF, "
	cQuery += "CR.E1_XNUMATR NUMATR, CR.E1_NUMBOR BORDCR, ' ' BORDNF "
	cQuery += "FROM " + cSE1 + " CR "
	cQuery += "JOIN " + cSA1 + " C1 ON C1.A1_COD = CR.E1_CLIENTE AND C1.A1_LOJA = CR.E1_LOJA AND C1.D_E_L_E_T_ = ' ' "
	cQuery += "WHERE " + cFiltCR
	cQuery += "AND NOT EXISTS (SELECT 1 FROM " + cSE1 + " NF WHERE " + cFiltNF + ") "
	cQuery += "ORDER BY CR.E1_FILIAL, CR.E1_XNUMATR, CR.E1_NUM"
	cQuery := ChangeQuery(cQuery)

	DbUseArea(.T., "TOPCONN", TcGenQry(, , cQuery), cAliasQ, .F., .T.)

	While (cAliasQ)->(!Eof())
		cMotivo := PFX_SEMPAR + " - " + AllTrim((cAliasQ)->TIPOCR) + " aguardando débito elegível com o vínculo " + AllTrim((cAliasQ)->NUMATR) + ;
		           " - " + DToC(Date()) + " " + Time()

		If F0121224(cAliasQ, cMotivo, .F.)
			nSemPar++
		EndIf

		(cAliasQ)->(DbSkip())
	EndDo

	(cAliasQ)->(DbCloseArea())

Return {nDiverg, nSemPar}

/*/{Protheus.doc} F0121232
Monta o texto das divergências do par corrente da consulta de candidatos
(valor, filial, CNPJ ou cliente/loja, borderô do débito e do crédito e matriz de
Razão Especial), separadas por " | ". Bloco extraído sem alteração de F0121223
(redução de complexidade); não movimenta o alias nem grava dados
@type static function
@version 12.1.2510
@author Saulo Colpa
@since 30/11/2026
@param cAliasQ, Character, alias da consulta posicionado no par
@return Character, divergências encontradas; vazio quando o par é compensável
@see F0121223, ID64RAZ
/*/
Static Function F0121232(cAliasQ)
	Local cMotivo := ""
	Local cMotRaz := ""

	If (cAliasQ)->VALCR <> (cAliasQ)->VALNF
		cMotivo += "Divergência de valor: " + AllTrim((cAliasQ)->TIPOCR) + " " + Transform((cAliasQ)->VALCR, "@E 999,999,999,999.99") + ;
		           " x " + AllTrim((cAliasQ)->TIPONF) + " " + Transform((cAliasQ)->VALNF, "@E 999,999,999,999.99")
	EndIf
	If (cAliasQ)->FILCR <> (cAliasQ)->FILNF
		cMotivo += Iif(Empty(cMotivo), "", " | ") + "Divergência de filial: " + AllTrim((cAliasQ)->TIPOCR) + " " + AllTrim((cAliasQ)->FILCR) + ;
		           " x " + AllTrim((cAliasQ)->TIPONF) + " " + AllTrim((cAliasQ)->FILNF)
	EndIf
	If (cAliasQ)->CGCCR <> (cAliasQ)->CGCNF
		cMotivo += Iif(Empty(cMotivo), "", " | ") + "Divergência de cliente (CNPJ): " + AllTrim((cAliasQ)->TIPOCR) + " " + AllTrim((cAliasQ)->CGCCR) + ;
		           " x " + AllTrim((cAliasQ)->TIPONF) + " " + AllTrim((cAliasQ)->CGCNF)
	ElseIf (cAliasQ)->CLICR + (cAliasQ)->LOJCR <> (cAliasQ)->CLINF + (cAliasQ)->LOJNF
		cMotivo += Iif(Empty(cMotivo), "", " | ") + "Divergência de cliente/loja: " + AllTrim((cAliasQ)->TIPOCR) + " " + AllTrim((cAliasQ)->CLICR) + "/" + AllTrim((cAliasQ)->LOJCR) + ;
		           " x " + AllTrim((cAliasQ)->TIPONF) + " " + AllTrim((cAliasQ)->CLINF) + "/" + AllTrim((cAliasQ)->LOJNF)
	EndIf
	If !Empty((cAliasQ)->BORDNF)
		cMotivo += Iif(Empty(cMotivo), "", " | ") + AllTrim((cAliasQ)->TIPONF) + " no borderô " + AllTrim((cAliasQ)->BORDNF) + " - não compensável enquanto estiver em borderô"
	EndIf
	If !Empty((cAliasQ)->BORDCR)
		cMotivo += Iif(Empty(cMotivo), "", " | ") + AllTrim((cAliasQ)->TIPOCR) + " no borderô " + AllTrim((cAliasQ)->BORDCR) + " - não compensável enquanto estiver em borderô"
	EndIf
	cMotRaz := U_ID64RAZ((cAliasQ)->RAZCR, (cAliasQ)->SAPCR, (cAliasQ)->RAZNF, (cAliasQ)->SAPNF, AllTrim((cAliasQ)->TIPOCR), AllTrim((cAliasQ)->TIPONF))
	If !Empty(cMotRaz)
		cMotivo += Iif(Empty(cMotivo), "", " | ") + cMotRaz
	EndIf

Return cMotivo

/*/{Protheus.doc} F0121224
Grava a ocorrência (divergência ou sem par) na Z13 sem duplicar:
- par já pendente (erro ou aguardando): só atualiza o motivo quando mudou;
- divergência para um crédito que estava registrado como "sem par": reaproveita
  o registro, completando os dados da NF;
- caso contrário inclui um registro novo com situação de erro
@type static function
@version 12.1.2510
@author Saulo Colpa
@since 30/09/2026
@param cAliasQ, Character, alias da consulta posicionada na ocorrência
@param cMotivo, Character, texto do log
@param lDiverg, Logical, .T. divergência (com NF), .F. sem par (Z13_REC2 = 0)
@return Logical, .T. quando um registro novo foi incluído
/*/
Static Function F0121224(cAliasQ, cMotivo, lDiverg)
	Local lNovo    := .F.
	Local nRecZ13  := 0
	Local cStatus  := ""
	Local lReaprov := .F.

	// Registro pendente do mesmo par (ou do mesmo crédito sem par)
	F0121228((cAliasQ)->RECCR, (cAliasQ)->RECNF, @nRecZ13, @cStatus)

	// Divergência nova para um crédito que estava aguardando NF: reaproveita o registro "sem par"
	If nRecZ13 == 0 .And. lDiverg
		F0121228((cAliasQ)->RECCR, 0, @nRecZ13, @cStatus)
		lReaprov := nRecZ13 > 0 .And. cStatus == STA_ERRO
		If !lReaprov
			nRecZ13 := 0
		EndIf
	EndIf

	DbSelectArea("Z13")

	If nRecZ13 > 0 .And. !lReaprov
		// Par já pendente: se estiver com erro, mantém o motivo atualizado; se estiver aguardando, o motor decide
		Z13->(DbGoto(nRecZ13))
		If Z13->(!Eof()) .And. cStatus == STA_ERRO .And. F0121229(Z13->Z13_LOG) <> F0121229(cMotivo) .And. RecLock("Z13", .F.)
			Z13->Z13_LOG := cMotivo
			Z13->(MsUnlock())
		EndIf
		Return .F.
	EndIf

	If lReaprov
		Z13->(DbGoto(nRecZ13))
		If Z13->(Eof()) .Or. !RecLock("Z13", .F.)
			Return .F.
		EndIf
	Else
		If !RecLock("Z13", .T.)
			Return .F.
		EndIf
		Z13->Z13_FILIAL := (cAliasQ)->FILCR
		Z13->Z13_ID     := GetSXENum("Z13", "Z13_ID")
		Z13->Z13_TPFIN  := TPFIN_CR
		// Z13_1 = crédito (RA/NCC)
		Z13->Z13_1PREFI := (cAliasQ)->PREFCR
		Z13->Z13_1NUM   := (cAliasQ)->NUMCR
		Z13->Z13_1PARCE := (cAliasQ)->PARCCR
		Z13->Z13_1TIPO  := AllTrim((cAliasQ)->TIPOCR)
		Z13->Z13_1CLIEN := (cAliasQ)->CLICR
		Z13->Z13_1LOJA  := (cAliasQ)->LOJCR
		Z13->Z13_1DESCC := (cAliasQ)->NOMCR
		Z13->Z13_1EMIS  := SToD((cAliasQ)->EMISCR)
		Z13->Z13_1VENC  := SToD((cAliasQ)->VENCCR)
		Z13->Z13_1VENCR := SToD((cAliasQ)->VREACR)
		Z13->Z13_1VALOR := (cAliasQ)->VALCR
		Z13->Z13_1SALDO := (cAliasQ)->SLDCR
		Z13->Z13_REC1   := (cAliasQ)->RECCR
		lNovo := .T.
	EndIf

	Z13->Z13_DTHR   := SubStr(DToC(Date(), "dd/mm/yy") + " às " + Time(), 1, 19)
	Z13->Z13_STATUS := STA_ERRO
	Z13->Z13_LOG    := cMotivo

	// Z13_2 = NF (vazio na ocorrência sem par)
	If lDiverg
		Z13->Z13_2PREFI := (cAliasQ)->PREFNF
		Z13->Z13_2NUM   := (cAliasQ)->NUMNF
		Z13->Z13_2PARCE := (cAliasQ)->PARCNF
		Z13->Z13_2TIPO  := AllTrim((cAliasQ)->TIPONF)
		Z13->Z13_2FORNE := (cAliasQ)->CLINF
		Z13->Z13_2LOJA  := (cAliasQ)->LOJNF
		Z13->Z13_2DESCF := (cAliasQ)->NOMNF
		Z13->Z13_2EMISS := SToD((cAliasQ)->EMISNF)
		Z13->Z13_2VENC  := SToD((cAliasQ)->VENCNF)
		Z13->Z13_2VENCR := SToD((cAliasQ)->VREANF)
		Z13->Z13_2VALOR := (cAliasQ)->VALNF
		Z13->Z13_2SALDO := (cAliasQ)->SLDNF
		Z13->Z13_REC2   := (cAliasQ)->RECNF
	Else
		Z13->Z13_REC2   := 0
	EndIf

	Z13->(MsUnlock())
	If lNovo
		ConfirmSX8()
	EndIf

Return lNovo

/*/{Protheus.doc} F0121225
Condição SQL com as regras de pareamento entre os dois títulos da ocorrência:
vínculo informado e igual, mesmo valor, mesma filial, mesmo cliente e loja,
Razão Especial admitida nos dois e nenhum dos dois em
borderô. A matriz de Razão Especial x DV é validada em F0121213 por U_ID64RAZ.
Usada no reenvio de erros para garantir que só volte ao processamento o par
que o motor compensaria integralmente
@type static function
@version 12.1.2510
@author Saulo Colpa
@since 30/09/2026
@return Character, trecho de condição SQL
/*/
Static Function F0121225()
	Local cSql := ""
	Local cSE1 := RetSqlName("SE1")
	Local cSA1 := RetSqlName("SA1")

	cSql += "AND EXISTS (SELECT 1 FROM " + cSE1 + " E1C "
	cSql += "JOIN " + cSA1 + " A1C ON A1C.A1_COD = E1C.E1_CLIENTE AND A1C.A1_LOJA = E1C.E1_LOJA AND A1C.D_E_L_E_T_ = ' ' "
	cSql += "JOIN " + cSE1 + " E1D ON E1D.R_E_C_N_O_ = Z13.Z13_REC2 AND E1D.D_E_L_E_T_ = ' ' "
	cSql += "JOIN " + cSA1 + " A1D ON A1D.A1_COD = E1D.E1_CLIENTE AND A1D.A1_LOJA = E1D.E1_LOJA AND A1D.D_E_L_E_T_ = ' ' "
	cSql += "WHERE E1C.R_E_C_N_O_ = Z13.Z13_REC1 "
	cSql += "AND E1C.D_E_L_E_T_ = ' ' "
	cSql += "AND E1C.E1_XNUMATR <> ' ' AND RTRIM(E1C.E1_XNUMATR) IS NOT NULL "
	cSql += "AND E1D.E1_XNUMATR = E1C.E1_XNUMATR "
	cSql += "AND E1D.E1_VALOR = E1C.E1_VALOR "
	cSql += "AND E1D.E1_FILIAL = E1C.E1_FILIAL "
	cSql += "AND A1D.A1_CGC = A1C.A1_CGC "
	cSql += "AND E1D.E1_CLIENTE = E1C.E1_CLIENTE AND E1D.E1_LOJA = E1C.E1_LOJA "
	cSql += "AND " + F0121231("E1C.E1_XCODRAZ") + " AND " + F0121231("E1D.E1_XCODRAZ") + " "
	cSql += "AND " + F0121230("E1C.E1_NUMBOR") + " AND " + F0121230("E1D.E1_NUMBOR") + ") "

Return cSql

/*/{Protheus.doc} F0121226
Imagem da coluna de status do monitor, conforme a classificação da ocorrência
@type static function
@version 12.1.2510
@author Saulo Colpa
@since 30/09/2026
@return Character, nome do recurso de imagem
/*/
Static Function F0121226()
	Local cImg := "BR_PRETO"

	Do Case
		Case (cAliasTmp)->ZTIPO == TIP_SEMPAR
			cImg := "BR_VERMELHO"
		Case (cAliasTmp)->ZTIPO == TIP_DIVERG
			cImg := "BR_AMARELO"
		Case (cAliasTmp)->ZTIPO == TIP_AGUARD
			cImg := "BR_AZUL"
	EndCase

Return cImg

/*/{Protheus.doc} F0121227
Descrição da situação da ocorrência para a coluna do monitor
@type static function
@version 12.1.2510
@author Saulo Colpa
@since 30/09/2026
@param cTipo, Character, classificação da ocorrência
@return Character, descrição
/*/
Static Function F0121227(cTipo)
	Local cDesc := "Erro"

	Do Case
		Case cTipo == TIP_SEMPAR
			cDesc := "Sem par"
		Case cTipo == TIP_DIVERG
			cDesc := "Divergência"
		Case cTipo == TIP_AGUARD
			cDesc := "Aguardando"
	EndCase

Return cDesc

/*/{Protheus.doc} F0121228
Localiza na Z13 a ocorrência pendente (erro ou aguardando) do crédito e da NF
informados. Z13_REC2 = 0 localiza a ocorrência "sem par" do crédito
@type static function
@version 12.1.2510
@author Saulo Colpa
@since 30/09/2026
@param nRecCR, Numeric, RecNo do crédito na SE1
@param nRecNF, Numeric, RecNo da NF na SE1 (0 = sem par)
@param nRecZ13, Numeric, por referência: RecNo da Z13 localizado (0 = não existe)
@param cStatus, Character, por referência: situação do registro localizado
@return Nil, sem retorno
/*/
Static Function F0121228(nRecCR, nRecNF, nRecZ13, cStatus)
	Local cAliasZ := GetNextAlias()
	Local cQuery  := ""

	nRecZ13 := 0
	cStatus := ""

	cQuery := "SELECT Z13.R_E_C_N_O_ ZRECNO, Z13.Z13_STATUS ZSTATUS "
	cQuery += "FROM " + RetSqlName("Z13") + " Z13 "
	cQuery += "WHERE Z13.D_E_L_E_T_ = ' ' "
	cQuery += "AND Z13.Z13_TPFIN = '" + TPFIN_CR + "' "
	cQuery += "AND Z13.Z13_STATUS IN ('" + STA_ERRO + "', '" + STA_AGUARD + "') "
	cQuery += "AND Z13.Z13_REC1 = " + cValToChar(nRecCR) + " "
	cQuery += "AND Z13.Z13_REC2 = " + cValToChar(nRecNF) + " "
	cQuery += F0121234() // chamado 001053
	cQuery += "ORDER BY Z13.R_E_C_N_O_"
	cQuery := ChangeQuery(cQuery)

	DbUseArea(.T., "TOPCONN", TcGenQry(, , cQuery), cAliasZ, .F., .T.)
	If (cAliasZ)->(!Eof())
		nRecZ13 := (cAliasZ)->ZRECNO
		cStatus := (cAliasZ)->ZSTATUS
	EndIf
	(cAliasZ)->(DbCloseArea())

Return Nil

/*/{Protheus.doc} F0121229
Texto do log sem a data/hora final, para comparar se o motivo mudou
@type static function
@version 12.1.2510
@author Saulo Colpa
@since 30/09/2026
@param cLog, Character, texto do log
@return Character, texto sem o sufixo " - dd/mm/aaaa hh:mm:ss"
/*/
Static Function F0121229(cLog)
	Local cTxt := AllTrim(StrTran(StrTran(cLog, CRLF, " "), Chr(10), " "))
	Local nPos := RAt(" - ", cTxt)

	If nPos > 0
		cTxt := AllTrim(Left(cTxt, nPos - 1))
	EndIf

Return cTxt

/*/{Protheus.doc} F0121230
Condição SQL "campo em branco" portável entre Oracle e SQL Server. No Oracle,
RTRIM de um campo só com espaços resulta em NULL; no SQL Server resulta em ''
@type static function
@version 12.1.2510
@author Saulo Colpa
@since 01/10/2026
@param cCampo, Character, campo qualificado (ex.: "E1A.E1_NUMBOR")
@return Character, expressão entre parênteses
/*/
Static Function F0121230(cCampo)
Return "(RTRIM(" + cCampo + ") IS NULL OR RTRIM(" + cCampo + ") = '')"

/*/{Protheus.doc} F0121231
Condição SQL de Razão Especial admitida na compensação automática: vazia ou
uma das razões dos parâmetros FS_C012122 (livres), FS_C012123 (MEMO) e
FS_C012124 (restritas), lidas por U_ID64RZL. A compatibilidade entre as
razões dos dois títulos é validada depois, par a par, por U_ID64RAZ.
Portável entre Oracle e SQL Server (mesmo critério de F0121230)
@type static function
@version 12.1.2510
@author Saulo Colpa
@since 29/10/2026
@param cCampo, Character, campo qualificado (ex.: "E1A.E1_XCODRAZ")
@return Character, expressão entre parênteses
/*/
Static Function F0121231(cCampo)
	Local cLista := "'" + StrTran(U_ID64RZL(), "|", "','") + "'"
Return "(RTRIM(" + cCampo + ") IS NULL OR RTRIM(" + cCampo + ") = '' OR RTRIM(" + cCampo + ") IN (" + cLista + "))"

/*/{Protheus.doc} F0121233
Tempo decorrido desde o instante informado, para a medição das etapas da
execução. Trata a virada de dia
@type static function
@version 12.1.2510
@author Saulo Colpa
@since 03/12/2026
@param nIni, Numeric, Seconds() do início da etapa
@return Character, tempo decorrido no formato "0.00s"
/*/
Static Function F0121233(nIni)
	Local nSeg := Seconds() - nIni

	If nSeg < 0 // virada de dia durante a execução
		nSeg += 86400
	EndIf

Return AllTrim(Str(nSeg, 12, 2)) + "s"

/*/{Protheus.doc} F0121234
Compensação por Chave de Compensação (chamado 001053, GAP 212 v2): condição que deixa as linhas da
compensação por chave (Z13_MODAL = "C") fora das consultas da compensação por Atribuição - reenvio,
pareamento, totais e, com o parâmetro FS_CHVCOMP desligado, o próprio monitor. Sem o campo Z13_MODAL
no dicionário devolve vazio: a consulta fica exatamente como antes
@type static function
@version 12.1.2510
@author Joni
@since 09/12/2026
@return Character, trecho de condição SQL
/*/
Static Function F0121234()
	Local aArea := {}

	If nDicChv < 0
		aArea := GetArea()
		DbSelectArea("Z13")
		nDicChv := Iif(Z13->(FieldPos("Z13_MODAL")) > 0, 1, 0)
		RestArea(aArea)
	EndIf

Return Iif(nDicChv == 1, "AND Z13.Z13_MODAL <> 'C' ", "")

/*/{Protheus.doc} F0121235
Texto do resultado da compensação por Chave de Compensação na rodada (chamado 001053)
@type static function
@version 12.1.2510
@author Joni
@since 09/12/2026
@param aChv, Array, {grupos compensados, movimentos, divergências, erros, estornos conciliados}
@return Character, texto do resultado
/*/
Static Function F0121235(aChv)
Return "Compensação por Chave de Compensação: grupos compensados " + cValToChar(aChv[1]) + ;
       " (" + cValToChar(aChv[2]) + " movimento(s)) | grupos com divergência " + cValToChar(aChv[3]) + ;
       " | grupos com erro " + cValToChar(aChv[4]) + " | estornos conciliados " + cValToChar(aChv[5])

/*/{Protheus.doc} SchedDef
Habilita as rotinas deste fonte para agendamento no Schedule (tipo Processo)
@type static function
@version 12.1.2510
@author Saulo Colpa
@since 16/09/2026
@return Array, definição do agendamento
/*/
Static Function SchedDef()
	Local aParam := {"P", "PARAMDEF", "", {}, cTitRot}
Return aParam
