#Include 'TOTVS.ch'
#Include 'FwMVCDef.ch'
#Include "Shell.ch"


/*/{Protheus.doc} P0100006()
	Rotinas para Consultar o Log de Importação de Dados 
@author	 	Enzo
@since	 	25/04/2025
@type    Function
@param   Nil
@return  Nil.
/*/
User Function P0100006()

	Local oBrowse := FWMBrowse():New()

	Private cTab     := "P60"
	Private cNomeTab := FWX2Nome(cTab)

	oBrowse:SetAlias(cTab)
	oBrowse:SetDescription(cNomeTab)
	oBrowse:SetMenuDef("P0100006")
	oBrowse:SetMainProc("P0100006")

	oBrowse:AddLegend("P60_STATPR=='1'"	,"YELLOW"	,"Pendente (Fila)")
	oBrowse:AddLegend("P60_STATPR=='2'"	,"ORANGE"	,"Em processamento")
	oBrowse:AddLegend("P60_STATPR=='3'"	,"GREEN"	,"Bem sucedido (Ok)")
	oBrowse:AddLegend("P60_STATPR=='4'"	,"RED"		,"Falha na Carga")

	oBrowse:Activate()

Return Nil


/*/{Protheus.doc} MenuDef
Função do Menu
@author	 	Enzo
@since	 	25/04/2025
@param   Nil
@return  aRotina
/*/
Static Function MenuDef()

	Local aRotina := {}

	ADD OPTION aRotina TITLE 'Visualizar' 	ACTION 'VIEWDEF.P0100006'	OPERATION 2 ACCESS 0
	ADD OPTION aRotina TITLE 'Log de Erros'	ACTION 'U_P01LOG06' 		OPERATION 6 ACCESS 0
	ADD OPTION aRotina TITLE 'Excluir'	    ACTION 'U_Exclui' 			OPERATION 5 ACCESS 0

Return aRotina


/*/{Protheus.doc} MODELDEF
Função do Modelo
@author	 	Enzo
@since	 	25/04/2025
@param   Nil
@return  oModel
/*/
Static Function MODELDEF()

	Local oModel  := MPFormModel():New("M0100006")
	Local oStruMD := FWFormStruct(1, cTab)

	oModel:AddFields("MASTER",, oStruMD)
	oModel:SetDescription(cNomeTab)
	oModel:SetPrimaryKey({})
	oModel:GetModel("MASTER"):SetDescription(cNomeTab)

Return oModel


/*/{Protheus.doc} VIEWDEF
Função View
@author	 	Enzo
@since	 	25/04/2025
@param   Nil
@return  oView
/*/
Static Function VIEWDEF()

	Local oModel  := FWLoadModel("P0100006")
	Local oView   := FWFormView():New()
	Local oStruVW := FWFormStruct(2, cTab)

	oView:SetModel(oModel)
	oView:AddField('VIEW_TAB', oStruVW, "MASTER")
	oView:CreateHorizontalBox('SUPERIOR', 100)
	oView:SetOwnerView('VIEW_TAB', 'SUPERIOR')

Return oView


/*/{Protheus.doc} P01LOG06
description Geração da Planilha Excel dos LOGs da Importação
@type function
@author	 	Enzo
@since	 	25/04/2025
@param 	Nil
@return Nil
/*/
User Function P01LOG06

	Local aRet      := {}
	Local aPerg 	:= {}
	Local aCombo	:= {"Analítico","Sintético"}

	//Cria Perguntas para filtrar os registros
	aAdd(aPerg,{1,"Data De"		,CTOD("")             	    	,""  	,"","","",50,.T.})	//MV_PAR01
	aAdd(aPerg,{1,"Data Ate"	,CTOD("")             	    	,""  	,"","","",50,.T.})  //MV_PAR02
	aAdd(aPerg,{1,"Tabela De"	,Space(TamSX3('P60_TABELA')[1])	,"@!" 	,"","","", 0,.F.})  //MV_PAR03
	aAdd(aPerg,{1,"Tabela Ate"	,Space(TamSX3('P60_TABELA')[1])	,"@!" 	,"","","", 0,.F.})  //MV_PAR04
	aAdd(aPerg,{1,"Arquivo"		,SPACE(15)						,"@!" 	,"","","", 0,.F.})  //MV_PAR05
	aAdd(aPerg,{2,"Tipo"      	,1                          	,aCombo 	  ,60,"",.F.})  //MV_PAR06

	If ParamBox(aPerg,"Log de Importação - CSV",@aRet,,,,,,,.F.,.F.)
		If ValType(MV_PAR06) <> "N"
			MV_PAR06 := aScan(aCombo, MV_PAR06)
		EndIf
		FWMsgRun(, {|| GrvExcel(aPerg) }, "Geração da Planilha", "Aguarde...")
	EndIf

Return


/*/{Protheus.doc} GrvExcel
description Gravação da Planilha Excel dos LOGs da Importação
@type 	function
@author	 	Enzo
@since	 	25/04/2025
@param 	aPerg
@return Nil
/*/
Static Function GrvExcel(aPerg)

	Local cAlias    := GetNextAlias()
	Local cWhere    := ""

	Local cMsgRet	:= ""
	Local cMsg		:= ""
	Local nPos		:= 0
	Local nIni		:= 0
	Local nFim		:= 0

	Local cDirDest 	:= ""
	Local cNomeArq 	:= "P0100006.xml"
	Local aDados	:= {}
	Local i			:= 0
	Local nTipRel   := MV_PAR06

	Local oExcel 	:= Nil

	cWhere += "P60_DATAPR Between '" + DTOS(MV_PAR01) + "' And '" + DTOS(MV_PAR02) + "'"
	If !Empty(MV_PAR03) .Or. !Empty(MV_PAR04)
		cWhere += " And P60_TABELA Between '" + AllTrim(MV_PAR03) + "' And '" + AllTrim(MV_PAR04) + "'"
	EndIf
	If !Empty(MV_PAR05)
		cWhere += " And P60_ARQUIV = '" + AllTrim(MV_PAR05) + "'"
	EndIf
	cWhere := "%" + cWhere + "%"

	BeginSql Alias cAlias
	
		Column  DATAPR	As Date

		SELECT 
			P60_ARQUIV	AS ARQUIVO,
			P60_TABELA	AS TABELA,
			P60_LINHA	AS LINHA,
			P60_DATAPR	AS DATAPR,
			P60_HORAPR	AS HORAPR,
			TRIM(REPLACE(REPLACE(P60_MSGRET, CHR(13), ' '), CHR(10), ' ')) AS MSGRET
		FROM 
			%Table:P60% 
		WHERE 
			%NotDel%  
		AND %exp:cWhere%
		AND P60_STATPR 	= '4'
		ORDER BY 
			1, 2, 3
	
	EndSql
	
	(cAlias)->(DbGoTop())

	If (cAlias)->(Eof()) .Or. (cAlias)->(Bof())
		msgInfo("Nenhum registro foi encontrado nos filtros informados!", "AVISO")
		(cAlias)->(dbCloseArea())
		Return
	EndIf

	//Cria Objeto FWMsExcelEx
	oExcel := FWMsExcelEx():New()
	//Cria Planilha
	oExcel:AddWorkSheet("LOGs")
	//Cria tabela
	oExcel:AddTable("LOGs", "LOGs da Importação")
	//Cria Colunas
	oExcel:AddColumn("LOGs", "LOGs da Importação", "ARQUIVO", 1, 1, .F.)
	oExcel:AddColumn("LOGs", "LOGs da Importação", "TABELA" , 2, 1, .F.)
	oExcel:AddColumn("LOGs", "LOGs da Importação", "LINHA"	, 3, 1, .F.)
	oExcel:AddColumn("LOGs", "LOGs da Importação", "DATA"	, 2, 1, .F.)
	oExcel:AddColumn("LOGs", "LOGs da Importação", "HORA"	, 2, 1, .F.)
	oExcel:AddColumn("LOGs", "LOGs da Importação", "ERRO"	, 1, 1, .F.)

	While (cAlias)->(!Eof())

		cMsgRet := Alltrim((cAlias)->MSGRET)

		If nTipRel = 2	//Sintetico
			If (nIni := (AT("Mensagem do erro: [",cMsgRet))) > 0
				If (nFim := AT("]", SubStr(cMsgRet,nIni))) > 0
					cMsgRet := Capital(SubStr(cMsgRet, nIni+12, nFim-12))
				EndIf
			EndIf
		EndIf

		While At("  ", cMsgRet) > 0
			cMsgRet := StrTran(cMsgRet, "  ", " ")
		End

		cMsg := ''
		//Tratativa na string do resultado do campo memo
		aDados := U_CaoaMToA(cMsgRet, 100, , .T.)

		//Percorrendo as linhas geradas
		For i := 1 To Len(aDados)
				cMsg += aDados[i]  + CRLF
		Next	

		//Adiciona a Linha na Planilha
		oExcel:AddRow( "LOGs", "LOGs da Importação", 	;
			{										;
			(cAlias)->ARQUIVO,				;
			(cAlias)->TABELA,				;
			cValToChar((cAlias)->LINHA),	;
			DTOC((cAlias)->DATAPR),			;
			(cAlias)->HORAPR,				;
			cMsgRet							;
			})

		(cAlias)->(DbSkip())

	End

	(cAlias)->(DbCloseArea())

	//Cria Planilha dos Filtros
	oExcel:AddWorkSheet("Filtros")
	oExcel:AddTable("Filtros", "Parâmetros")

	oExcel:AddColumn("Filtros", "Parâmetros", "Pergunta", 1, 1, .F.)
	oExcel:AddColumn("Filtros", "Parâmetros", "Resposta", 1, 1, .F.)

	For nPos := 1 To Len(aPerg)
		oExcel:AddRow("Filtros", "Parâmetros", { aPerg[nPos][2], cValToChar(&("MV_PAR"+StrZero(nPos,2))) })
	Next

	//Habilita o uso da classe, indicando que esta configurada e pronto para uso
	oExcel:Activate()

	//Seleciona a Pasta
	cDirDest := cGetFile("C:\", "Pasta para gravação da planilha",,,,GETF_RETDIRECTORY+GETF_LOCALHARD+GETF_LOCALFLOPPY+GETF_NETWORKDRIVE)
	If !Empty(cDirDest)
		//Cria um arquivo no formato XML do MSExcel 2003 em diante
		oExcel:GetXMLFile( cNomeArq )
		// Copia a planilha para maquina local e executa.
		If CpyS2T(cNomeArq, cDirDest, .T.)
			If MsgYesNo("Deseja abrir a planilha: " + cNomeArq + " gerada na pasta: " + cDirDest + " ?")
				//Executa o Excel
				ShellExecute( "OPEN", "EXCEL", cDirDest + "\" + cNomeArq, "", SW_SHOWMAXIMIZED )
			EndIf
		Else
			msgStop("Não foi possível gravar a Planilha, verifique se ela está em uso!", "ATENÇÃO")
		EndIf
	Else
		msgStop("Gravação da Planilha cancelada!")
	EndIf

	//Apaga o arquivo do servidor.
	If (File(cNomeArq))
		FErase(cNomeArq)
	EndIf

	oExcel:DeActivate()
	FreeObj(oExcel)
	oExcel := Nil

Return


/*/{Protheus.doc} TiraTag
Funcao para substituir o <CONTEUDO> por [CONTEUDO]
@author	 	Enzo
@since	 	25/04/2025
@type    Function
@param   cString
@return  cStr
/*/
Static Function TiraTag(cString)

	Local cStr  := AllTrim(cString)
	Local cSub  := ""
	Local cPos  := ""
	Local nPos  := 0
	Local lOpen := .F.

	If AT("<", cStr) > 0

		For nPos := 1 To Len(cString)

			cPos := SubStr(cString, nPos, 1)

			If cPos == "<"
				lOpen := .T.
				cSub  := ""
			EndIf

			If lOpen
				cSub += cPos
			EndIf

			If cPos == ">" .And. lOpen
				If Len(cSub) > 2
					cStr := StrTran(cStr, cSub, "[" + SubStr(cSub, 2, Len(cSub) - 2) + "]" )
				Else
					cStr := StrTran(cStr, cSub, "")
				EndIf
				lOpen := .F.
			EndIf

		Next

	EndIf

Return cStr


/*/{Protheus.doc} Exclui
(long_description)
@type user function
@author Enzo
@since 02/06/2025
@version 
@param , , 
@return , , 
@example
(examples)
@see (links_or_references)
/*/
User Function Exclui()

	Local cLote := P60->P60_LOTE

	If MsgYesNo("Deseja Excluir o Lote?", "Exclui lote")
		P60->(DbGoTop())
		While P60->(!Eof())
			If P60->P60_LOTE == cLote
				RecLock("P60",.F.)
				P60->(DbDelete())
				P60->(MsUnlock())
			Endif

			P60->(DbSkip())
		Enddo


	Else
		RecLock("P60",.F.)
		P60->(DbDelete())
		P60->(MsUnlock())
	Endif
Return
