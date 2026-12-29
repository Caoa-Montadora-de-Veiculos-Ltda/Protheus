#Include "Totvs.Ch"
#include 'parmtype.ch'
#include "TBICONN.CH"
#include 'TOPCONN.CH'
#Include "RPTDef.ch"
#Include "FWPrintSetup.ch"
#Include "FWMVCDef.ch"

#Define CRLF Chr(13) + Chr(10)

/*/{Protheus.doc} ZFJOB001.PRW
Função de envio Automático da relação de pagamentos a fornecedores - CAOA
@author Roberto Marques
@since 27/08/2024
@version 1.0
@type function
/*/
User Function ZFJOB001(_aParam)
	Local _lJob := If( IsBlind(),.T.,.F.)
	Local _lAbre		:= .F.
	Local _lRet
	Local _nPos
	Local _cEmpresa
	Local _cFilial
	Private aRetP   := {}
	Private	lGeraPDF  := .F.
	Private dDataRel  := dDataBase

	If _lJob
		FWLogMsg("INFO", /*cTransactionId*/, FunName(), /*cCategory*/, /*cStep*/, /*cMsgId*/, "Inicio da funcionalidade - "+ CTOD(Date()) + " - Hora: " + Time(), /*nMensure*/, /*nElapseTime*/, /*aMessage*/)
	EndIf

	//sendo job testar parametros
	If _lJob
		If ValType(_aParam) == "A"
			//VarInfo("Valores dos parametros recebidos pela rotina ZFJOB001",_aParam)
			_cEmpresa 	:=  _aParam[1]
			_cFilial 	:=  _aParam[2]
			FWLogMsg("INFO", /*cTransactionId*/, FunName(), /*cCategory*/, /*cStep*/, /*cMsgId*/, "INICIANDO EMPRESA " + _cEmpresa, /*nMensure*/, /*nElapseTime*/, /*aMessage*/)
			FWLogMsg("INFO", /*cTransactionId*/, FunName(), /*cCategory*/, /*cStep*/, /*cMsgId*/, "INICIANDO FILIAL "  + _cFilial, /*nMensure*/, /*nElapseTime*/, /*aMessage*/)
			RpcClearEnv()
			//RpcSetType(3) ==> PCCRFO - 13/11/2026 - Chamado 000963
			Prepare Environment Empresa _cEmpresa Filial _cFilial Modulo "EST"
			_lAbre		:= .T.
		Else
			FWLogMsg("WARN", /*cTransactionId*/, FunName(), /*cCategory*/, /*cStep*/, /*cMsgId*/, "["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZFJOB001] Empresa/Filial não informada", /*nMensure*/, /*nElapseTime*/, /*aMessage*/)
			FWLogMsg("INFO", /*cTransactionId*/, FunName(), /*cCategory*/, /*cStep*/, /*cMsgId*/,"["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZFJOB001] Finalizado processamento da consulta pagamentos a fornecedores" , /*nMensure*/, /*nElapseTime*/, /*aMessage*/)
			Return(Nil)
		EndIf

	EndIF
	FWLogMsg("INFO", /*cTransactionId*/, FunName(), /*cCategory*/, /*cStep*/, /*cMsgId*/, "INICIADA EMPRESA " + cEmpAnt, /*nMensure*/, /*nElapseTime*/, /*aMessage*/)
	FWLogMsg("INFO", /*cTransactionId*/, FunName(), /*cCategory*/, /*cStep*/, /*cMsgId*/, "INICIADA FILIAL "  + cFilAnt, /*nMensure*/, /*nElapseTime*/, /*aMessage*/)


	FWLogMsg("INFO", /*cTransactionId*/, FunName(), /*cCategory*/, /*cStep*/, /*cMsgId*/, "VERIFICANDO SE JA EXISTE PROCESSAMENTO DO JOB", /*nMensure*/, /*nElapseTime*/, /*aMessage*/)

	If !LockByName("ZFJOB001",.T.,.T.)
		//tentar locar por 10 segundos caso não consiga não prosseguir
		_lRet := .F.
		For _nPos := 1 To 10
			Sleep( 1000 ) // Para o processamento por 1 segundo
			If LockByName("ZFJOB001",.T.,.T.)
				_lRet := .T.
			EndIf
		Next

		If !_lRet
			If !_lJob
				MsgInfo("Já existe um processamento em execução rotina ZFJOB001, aguarde!")
			Else
				FWLogMsg("WARN", /*cTransactionId*/, FunName(), /*cCategory*/, /*cStep*/, /*cMsgId*/, "["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZFJOB001] Já existe um processamento em execução, aguarde!", /*nMensure*/, /*nElapseTime*/, /*aMessage*/)
				FWLogMsg("INFO", /*cTransactionId*/, FunName(), /*cCategory*/, /*cStep*/, /*cMsgId*/,"["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZFJOB001] Finalizado processamento da consulta pagamentos a fornecedores" , /*nMensure*/, /*nElapseTime*/, /*aMessage*/)
			EndIf
			Return(Nil)
		EndIf
	EndIf
	If !_lJob
		FWMsgRun(,{|| ZFJOB001PRC(_lJob) },,"Gerando relatorios de baixas, aguarde...")
	Else
		FWLogMsg("INFO", /*cTransactionId*/, FunName(), /*cCategory*/, /*cStep*/, /*cMsgId*/, "["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZFJOB001] Iniciado processamento da consulta pagamentos a fornecedores ", /*nMensure*/, /*nElapseTime*/, /*aMessage*/)
		ZFJOB001PRC(_lJob)
	Endif
	UnLockByName("ZFJOB001",.T.,.T.)
	FWLogMsg("INFO", /*cTransactionId*/, FunName(), /*cCategory*/, /*cStep*/, /*cMsgId*/,"["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZFJOB001] Finalizado processamento da consulta pagamentos a fornecedores" , /*nMensure*/, /*nElapseTime*/, /*aMessage*/)

//Caso abriu o processo empresa e filial tem que fechar
	If  _lAbre
		Reset Environment
	Endif

Return Nil


/*/{Protheus.doc} ZFJOB001PRC
Função para consulta pagamentos a fornecedores e envia por email.
@author Roberto Marques
@since 27/08/2024
@version 1.0
@type function
/*/
Static Function ZFJOB001PRC(_lJob)

	Local cAliasSE2   	:= GetNextAlias()
	Local cQuery	 	:= ""

	Default _lJob       := .F.

	Private cCadastro	:= "Consulta de Pagamentos realizados"
	
	//Função para consultar e carregar os dados da consulta.
	If Select(cAliasSE2) > 0
		(cAliasSE2)->(DbCloseArea())
	EndIf

	If !_lJob
	    dDataRel := U_PegaData()
	Else
		dDataRel := dDataBase
	Endif

	cQuery := " "
	cQuery += " SELECT E2_FILIAL, E2_FORNECE, E2_LOJA, E2_NOMFOR "
	cQuery += " FROM " + RetSQLName("SE2") + " SE2 "
	cQuery += " INNER JOIN " + RetSQLName("SE5") + " SE5 "
	cQuery += "     ON E5_FILIAL   = E2_FILIAL "  // Filial
	cQuery += "     AND E5_NUMERO  = E2_NUM "  // Número do documento
	cQuery += "     AND E5_PREFIXO = E2_PREFIXO "
	cQuery += "     AND E5_NATUREZ = E2_NATUREZ "
	cQuery += "     AND E5_PARCELA = E2_PARCELA "
	cQuery += "     AND E5_TIPO    = E2_TIPO "
	cQuery += "     AND E5_CLIFOR  = E2_FORNECE "  // Código do fornecedor
	cQuery += "     AND E5_LOJA    = E2_LOJA "  // Loja do fornecedor
	cQuery += "     AND SE5.D_E_L_E_T_  = ' ' "
	cQuery += " INNER JOIN " + RetSQLName("SED") + " SED "
	cQuery += "     ON E2_NATUREZ = ED_CODIGO "  // Natureza da operação
	cQuery += "     AND SE2.D_E_L_E_T_  = ' ' "  // Registros não deletados
	cQuery += "     AND SED.D_E_L_E_T_  = ' ' "
	cQuery += " WHERE E5_DATA = '" + DTOS(dDataRel) + "' "  // Data específica
	cQuery += " GROUP BY E2_FILIAL, E2_FORNECE, E2_LOJA, E2_NOMFOR "


	cQuery := ChangeQuery(cQuery)
	DbUseArea(.T.,"TOPCONN",TCGENQRY(,,cQuery),cAliasSE2,.F.,.T.)

	If Select(cAliasSE2) > 0
		(cAliasSE2)->(DbGoTop())

		If (cAliasSE2)->(EOF())
			If !_lJob
				FWAlertWarning("Não foram encontradas baixas para essa data..." ,"ZFJOB001")
			Else
				FWLogMsg("WARN", /*cTransactionId*/, FunName(), /*cCategory*/, /*cStep*/, /*cMsgId*/, "Não foram encontradas baixas para essa data...", /*nMensure*/, /*nElapseTime*/, /*aMessage*/)
			EndIf
			Return(Nil)
		EndIf

		IF !_lJob
			//Selecionar Registros
			fMontaTela(cAliasSE2)
		Else
			While !(cAliasSE2)->(EOF())
				U_F0102101( (cAliasSE2)->E2_FORNECE, (cAliasSE2)->E2_LOJA, dDataRel )
				(cAliasSE2)->(DbSkip())
			EndDo
		EndIf
		IF _lJob
			FWLogMsg("WARN", /*cTransactionId*/, FunName(), /*cCategory*/, /*cStep*/, /*cMsgId*/, "Relatórios de baixas gerados com sucesso!", /*nMensure*/, /*nElapseTime*/, /*aMessage*/)
		EndIf

	Endif

Return(Nil)



/*/{Protheus.doc} fMontaTela
Monta a tela com a marcação de dados
@author Wanderley M Silva
@since 08/04/2025
@version 1.0
@type function
@see 
/*/

Static Function fMontaTela(cAliasSE2)
	Local aArea         := GetArea()
	Local aCampos := {}
	Local oTempTable := Nil
	Local aColunas := {}
	Local cFontPad    := 'Tahoma'
	Local oFontGrid   := TFont():New(cFontPad,,-14)
	//Janela e componentes
	Private oDlgMark
	Private oPanGrid
	Private oMarkBrowse
	Private cAliasTmp := GetNextAlias()
	Private aRotina   := MenuDef()
	//Tamanho da janela
	Private aTamanho := MsAdvSize()
	Private nJanLarg := aTamanho[5]
	Private nJanAltu := aTamanho[6]

	//Adiciona as colunas que serão criadas na temporária
	aAdd(aCampos, { 'OK', 'C', 2, 0}) //Flag para marcação
	aAdd(aCampos, { 'E2_FORNECE', TamSx3('E2_FORNECE')[3],TamSx3('E2_FORNECE')[1], TamSx3('E2_FORNECE')[2],})
	aAdd(aCampos, { 'E2_LOJA'   , TamSx3('E2_LOJA')[3]   ,TamSx3('E2_LOJA')[1]   , TamSx3('E2_LOJA')[2]   ,})
	aAdd(aCampos, { 'E2_NOMFOR' , TamSx3('E2_NOMFOR')[3] ,TamSx3('E2_NOMFOR')[1] , TamSx3('E2_NOMFOR')[2] ,})

	//Cria a tabela temporária
	oTempTable:= FWTemporaryTable():New(cAliasTmp)
	oTempTable:SetFields( aCampos )
	oTempTable:Create()

	//Popula a tabela temporária
	Processa({|| fPopula(cAliasSE2)}, 'Processando...')

	//Adiciona as colunas que serão exibidas no FWMarkBrowse
	aColunas := fCriaCols()

	//Criando a janela
	DEFINE MSDIALOG oDlgMark TITLE 'Selecione o(s) Fornecedores' FROM 000, 000  TO nJanAltu, nJanLarg COLORS 0, 16777215 PIXEL
	//Dados
	oPanGrid := tPanel():New(001, 001, '', oDlgMark, , , , RGB(000,000,000), RGB(254,254,254), (nJanLarg/2)-1,     (nJanAltu/2 - 1))
	oMarkBrowse := FWMarkBrowse():New()
	oMarkBrowse:SetAlias(cAliasTmp)
	oMarkBrowse:SetDescription('Pagamentos a Fornecedores - CAOA ('+DTOC(dDataRel)+')')
	oMarkBrowse:DisableFilter()
	oMarkBrowse:DisableConfig()
	oMarkBrowse:DisableSeek()
	oMarkBrowse:DisableSaveConfig()
	oMarkBrowse:SetFontBrowse(oFontGrid)
	oMarkBrowse:SetFieldMark('OK')
	oMarkBrowse:SetTemporary(.T.)
	oMarkBrowse:SetColumns(aColunas)
	//oMarkBrowse:AllMark()
	oMarkBrowse:SetOwner(oPanGrid)
	oMarkBrowse:Activate()
	ACTIVATE MsDialog oDlgMark CENTERED

	//Deleta a temporária e desativa a tela de marcação
	oTempTable:Delete()
	oMarkBrowse:DeActivate()

	RestArea(aArea)
Return

/*/{Protheus.doc} MenuDef
Botões usados no Browse
@author Wanderley M Silva
@since 08/04/2025
@version 1.0
@type function
@see 
/*/

Static Function MenuDef()
	Local aRotina := {}

	//Criação das opções
	ADD OPTION aRotina TITLE 'Gerer PDF'     ACTION 'u_ZFJOB01A(.T.)'    OPERATION 2 ACCESS 0
	ADD OPTION aRotina TITLE 'Enviar Email'  ACTION 'u_ZFJOB01A(.F.)'    OPERATION 2 ACCESS 0

Return aRotina

/*/{Protheus.doc} fPopula
Executa a query SQL e popula essa informação na tabela temporária usada no browse
@author Wanderley M Silva
@since 08/04/2025
@version 1.0
@type function

@see 
/*/

Static Function fPopula(cAliasSE2)
	Local nTotal := 0
	Local nAtual := 0

	//Definindo o tamanho da régua
	DbSelectArea(cAliasSE2)
	Count to nTotal
	ProcRegua(nTotal)
	(cAliasSE2)->(DbGoTop())

	//Enquanto houver registros, adiciona na temporária
	While ! (cAliasSE2)->(EoF())
		nAtual++
		IncProc('Analisando registro ' + cValToChar(nAtual) + ' de ' + cValToChar(nTotal) + '...')

		RecLock(cAliasTmp, .T.)
		(cAliasTmp)->OK := Space(2)
			(cAliasTmp)->E2_FORNECE := (cAliasSE2)->E2_FORNECE
			(cAliasTmp)->E2_LOJA    := (cAliasSE2)->E2_LOJA
			(cAliasTmp)->E2_NOMFOR  := (cAliasSE2)->E2_NOMFOR

		(cAliasTmp)->(MsUnlock())

		(cAliasSE2)->(DbSkip())
	EndDo
	(cAliasSE2)->(DbCloseArea())
	(cAliasTmp)->(DbGoTop())
Return

/*/{Protheus.doc} fCriaCols
Função que gera as colunas usadas no browse (similar ao antigo aHeader)
@author Wanderley M Silva
@since 08/04/2025
@version 1.0
@type function
@see 
/*/

Static Function fCriaCols()
	Local nAtual       := 0
	Local aColunas := {}
	Local aEstrut  := {}
	Local oColumn

	//Adicionando campos que serão mostrados na tela
	//[1] - Campo da Temporaria
	//[2] - Titulo
	//[3] - Tipo
	//[4] - Tamanho
	//[5] - Decimais
	//[6] - Máscara
	aAdd(aEstrut, { 'E2_FORNECE', RetTitle('E2_FORNECE'), TamSx3('E2_FORNECE')[3],TamSx3('E2_FORNECE')[1], TamSx3('E2_FORNECE')[2], ''})
	aAdd(aEstrut, { 'E2_LOJA'   , RetTitle('E2_LOJA'   ), TamSx3('E2_LOJA')[3]   ,TamSx3('E2_LOJA')[1]   , TamSx3('E2_LOJA')[2]   , ''})
	aAdd(aEstrut, { 'E2_NOMFOR' , RetTitle('E2_NOMFOR' ), TamSx3('E2_NOMFOR')[3] ,TamSx3('E2_NOMFOR')[1] , TamSx3('E2_NOMFOR')[2] , ''})

	//Percorrendo todos os campos da estrutura
	For nAtual := 1 To Len(aEstrut)
		//Cria a coluna
		oColumn := FWBrwColumn():New()
		oColumn:SetData(&('{|| ' + cAliasTmp + '->' + aEstrut[nAtual][1] +'}'))
		oColumn:SetTitle(aEstrut[nAtual][2])
		oColumn:SetType(aEstrut[nAtual][3])
		oColumn:SetSize(aEstrut[nAtual][4])
		oColumn:SetDecimal(aEstrut[nAtual][5])
		oColumn:SetPicture(aEstrut[nAtual][6])

		//Adiciona a coluna
		aAdd(aColunas, oColumn)
	Next
Return aColunas

/*/{Protheus.doc} ZFJOB01A
Função acionada pelo botão Gerar PDF e Enviar EMAIL da rotina
@author Wanderley M Silva
@since 08/04/2025
@version 1.0
@type function
@see 
/*/

User Function ZFJOB01A(lGeraPDF)
	Processa({|| fProcessa(lGeraPDF,dDataRel)}, 'Processando...')
Return

/*/{Protheus.doc} fProcessa
Função que percorre os registros da tela
@author Wanderley M Silva
@since 08/04/2025
@version 1.0
@type function

@see 
/*/

Static Function fProcessa(lGeraPDF,dDataRel)
	Local aArea     := FWGetArea()
	Local cMarca    := oMarkBrowse:Mark()
	Local nAtual    := 0
	Local nTotal    := 0
	Local nTotMarc := 0

	//Define o tamanho da régua
	DbSelectArea(cAliasTmp)
	(cAliasTmp)->(DbGoTop())
	Count To nTotal
	ProcRegua(nTotal)

	//Percorrendo os registros
	(cAliasTmp)->(DbGoTop())
	While ! (cAliasTmp)->(EoF())
		nAtual++
		IncProc('Analisando registro ' + cValToChar(nAtual) + ' de ' + cValToChar(nTotal) + '...')

		//Caso esteja marcado
		If oMarkBrowse:IsMark(cMarca)
			nTotMarc++
			U_F0102101( (cAliasTmp)->E2_FORNECE, (cAliasTmp)->E2_LOJA, dDataRel, lGeraPDF )
		EndIf

		(cAliasTmp)->(DbSkip())
	EndDo

	If nTotMarc > 0
		FWAlertSuccess("Relatorios de baixas gerados com sucesso!","ZFJOB001")
		ShellExecute( 'open', GetTempPath()+'totvsprinter\', '', '', 1 )
	EndIf

	//Mostra a mensagem de término e caso queria fechar a dialog, basta usar o método End()
	//FWAlertInfo('Dos [' + cValToChar(nTotal) + '] registros, foram processados [' + cValToChar(nTotMarc) + '] registros', 'Atenção')
	//oDlgMark:End()

	FWRestArea(aArea)
Return


/*/{Protheus.doc} PegaData
    Função para capturar uma data digitada pelo usuário via InputBox.
    Valida se a entrada é uma data válida e retorna o valor convertido.
@type    User Function
@version 1.0
@author  Wanderley M Silva
@since   24/04/2025
@param   Nenhum
@return  Date - Data informada pelo usuário (ou data vazia se inválida)
/*/
User Function PegaData()
    Local aPerg     := {}
    Local aRet      := {}
    Local dData     := dDataBase
    // Define o parâmetro (campo de entrada)
    
	aAdd(aPerg,{1 ,"Data do Relatorio:",dDataBase,"","","","",50,.T.})

    // Exibe o ParamBox
    If ParamBox(aPerg, "Informe a data desejada", @aRet)
        If ValType(aRet[1]) == "D" .And. !Empty(aRet[1])
            dData := aRet[1]
        Else
            MsgAlert("Data inválida ou vazia!", "Erro")
        EndIf
    Else
        MsgInfo("Operação cancelada pelo usuário.", "Aviso")
    EndIf

Return(dData)
