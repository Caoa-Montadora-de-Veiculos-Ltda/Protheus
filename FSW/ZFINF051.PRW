#INCLUDE 'totvs.ch'
#INCLUDE 'FWMVCDEF.CH'
#INCLUDE 'RWMAKE.CH'
#INCLUDE 'FONT.CH'
#INCLUDE 'COLORS.CH'

#DEFINE CTRLF chr(13)+chr(10)

//------------------------------------------------------------------
/*/{Protheus.doc} ZFINF051
Interface para Titulos a Receber (SE1) pendentes de Aprovação.
@author 	Wanderley M Silva
@since 		27/03/2023
@version 	1.1
@history    05/08/2025; Wanderley M Silva; Adicionado Processa() para melhorar performance percebida na carga.
@history    03/12/2026; Joni (TOTVS); Chamado 001027 (MIT044): aprovar/reprovar reconfere, com a Z12 travada, se o título continua pendente para o usuário (transferência pontual de aprovador).
@type 		User function
/*/
//------------------------------------------------------------------- 
User Function ZFINF051()
	//--- Declaração de Variáveis ---
	Local aArea         As Array
	Local aColumns      As Array
	Local aSize			As Array
	Local bVisuaZ12     As CodeBlock
	Local bSair         As CodeBlock
	Local oDlgMrk		As Object
	//--- Inicialização de Variáveis ---
	aArea       := GetArea()
	aColumns    := {}
	aSize		:= MSADVSIZE()
	oDlgMrk		:= Nil

	Private oTempTable  := Nil
	Private aRotina     := {}
	Private cTempTable  := ""
	Private oMarkBrowse
	Private cMsg		:= ""
	
	aRotina  := MenuDef()
	
	// Constrói a estrutura da tabela temporária
	cTempTable := fBuildTmp(@oTempTable)

	// Constrói a estrutura das colunas do browse
	aColumns := fBuildColumns()

	// Define as ações dos botões
	bVisuaZ12 := {|| ZFINAPRO(cTempTable,"SE1")}
	bSair     := {|| oMarkBrowse:Deactivate(),oDlgMrk:End()}

	// Define a Dialog e o Browse, mas ainda não os ativa
	DEFINE MSDIALOG oDlgMrk TITLE "Titulos pendentes de Aprovação AR" PIXEL FROM aSize[7],0 To aSize[6],aSize[5] OF oMainWnd PIXEL

	oMarkBrowse := FWMarkBrowse():New()
	oMarkBrowse:SetAlias(cTempTable)
	oMarkBrowse:SetDescription('Aprovador Responsável :'+__cUserID+" - "+Substr(cUsuario,7,15))
	oMarkBrowse:DisableReport()
	oMarkBrowse:SetOwner(oDlgMrk)
	oMarkBrowse:SetTemporary(.T.)
	oMarkBrowse:SetColumns(aColumns)
	oMarkBrowse:SetMenuDef("ZFINF051")
	oMarkBrowse:AllMark()
	oMarkBrowse:AddButton("Sair" ,bSair      ,,2)

	// Chama a função de carga de dados dentro do Processa()
	FWMsgRun(, {|| fPopulaDados() }, "Processando", "Buscando informações")

	// Agora que os dados estão carregados, ativa a tela
	oMarkBrowse:Activate()
	ACTIVATE MSDIALOG oDlgMrk CENTERED

	// Limpeza final
	oTempTable:Delete()
	oMarkBrowse:DeActivate()
	FreeObj(oTempTable)
	FreeObj(oMarkBrowse)
	
	RestArea( aArea )
Return

//------------------------------------------------------------------
/*/{Protheus.doc} fPopulaDadosR
Executa a query principal e popula a tabela temporária com os títulos
a receber pendentes de aprovação.
@author 	Wanderley M Silva
@since 		05/08/2025
@version 	1.0
@type 		Static Function
/*/
//------------------------------------------------------------------- 
Static Function fPopulaDadosR()
	//--- Declaração de Variáveis ---
	Local mSQL      As Character
	Local cAliasTrb As Character
	Local lAcao     As Logical
	Local cCriador  As Character
	Local cAprSubst As Character
	Local aUsrCache As Array   // Cache login->nome para evitar FWLeUserlg repetido
	Local nCachePos As Number
	//--- Inicialização de Variáveis ---
	mSQL      := ""
	cAliasTrb := GetNextAlias()
	lAcao     := .T.
	cCriador  := ""
	aUsrCache := {}
	cAprSubst := U_AprSubst(__cUserID)
	
	// Query otimizada: parte da Z12 (menor) e faz JOIN na SE1 aproveitando indice 1
	// SE1 indice 1: E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO
	mSQL := "SELECT SE1.E1_FILIAL, SE1.E1_FILORIG, SE1.E1_PREFIXO, SE1.E1_NUM, SE1.E1_PARCELA, SE1.E1_TIPO, SE1.E1_NATUREZ, SE1.E1_CLIENTE, SE1.E1_LOJA, "
	mSQL += "   SE1.E1_NOMCLI, SE1.E1_EMISSAO, SE1.E1_VENCTO, SE1.E1_VALOR, SE1.E1_XANIVEL, SE1.E1_MOEDA, SE1.E1_TXMOEDA, Z12.Z12_FILIAL, SE1.E1_USERLGI, SE1.E1_USERLGA, SE1.R_E_C_N_O_ AS E1_RECNO, Z12.R_E_C_N_O_ AS Z12_RECNO "
	mSQL += " FROM " + RetSqlName("Z12") + " Z12 "
	mSQL += " INNER JOIN " + RetSqlName("SE1") + " SE1 "
	mSQL += "   ON  SE1.E1_FILIAL  = Z12.Z12_FILORI "
	mSQL += "   AND SE1.E1_PREFIXO = Z12.Z12_PREFIX "
	mSQL += "   AND SE1.E1_NUM     = Z12.Z12_TITULO "
	mSQL += "   AND SE1.E1_PARCELA = Z12.Z12_PARCEL "
	mSQL += "   AND SE1.E1_TIPO    = Z12.Z12_TIPO "
	mSQL += "   AND SE1.E1_CLIENTE = Z12.Z12_CLIFOR "
	mSQL += "   AND SE1.E1_LOJA    = Z12.Z12_LOJA "
	mSQL += "   AND SE1.D_E_L_E_T_ = ' ' "
	mSQL += " WHERE Z12.Z12_STATUS = 'P' "
	If !Empty(cAprSubst)
		mSQL += "  AND ( Z12.Z12_APROVA IN (" + cAprSubst + ") OR Z12.Z12_APROVA = '"+__cUserID+"' )" 
	Else
		mSQL += "  AND Z12.Z12_APROVA = '"+__cUserID+"'"
	EndIf
	mSQL += "  AND Z12.Z12_NIVEL  = SE1.E1_XANIVEL "
	mSQL += "  AND Z12.D_E_L_E_T_ = ' ' "

	DbUseArea(.T.,"TOPCONN",TcGenQry(,,mSQL),cAliasTrb,.T.,.F.)
	DbSelectArea(cAliasTrb)
	(cAliasTrb)->(dbGoTop())

	DbSelectArea(cTempTable)
	(cTempTable)->( DbSetOrder(1) )
	(cTempTable)->( DbGoTop() )
	
	While ((cAliasTrb)->( !Eof() ))
		// Cache de usuários: evita dbGoTo+FWLeUserlg repetido para o mesmo login
		nCachePos := AScan(aUsrCache, {|x| x[1] == (cAliasTrb)->E1_USERLGI})
		If nCachePos > 0
			cCriador := aUsrCache[nCachePos][2]
		Else
			DbSelectArea("SE1")
			If SE1->(dbGoTo((cAliasTrb)->E1_RECNO))
				cCriador := FWLeUserlg(SE1->E1_USERLGI)
			Else
				cCriador := ""
			EndIf
			DbSelectArea(cAliasTrb)
			AAdd(aUsrCache, {(cAliasTrb)->E1_USERLGI, cCriador})
		EndIf
		DbSelectArea(cAliasTrb)
		If( RecLock(cTempTable, lAcao) )
			(cTempTable)->E1_FILIAL    := (cAliasTrb)->E1_FILIAL
			(cTempTable)->E1_FILORIG   := (cAliasTrb)->E1_FILORIG
			(cTempTable)->E1_PREFIXO   := (cAliasTrb)->E1_PREFIXO
			(cTempTable)->E1_FILZ12    := (cAliasTrb)->Z12_FILIAL
			(cTempTable)->E1_NUM       := (cAliasTrb)->E1_NUM
			(cTempTable)->E1_PARCELA   := (cAliasTrb)->E1_PARCELA
			(cTempTable)->E1_TIPO      := (cAliasTrb)->E1_TIPO
			(cTempTable)->E1_NATUREZ   := (cAliasTrb)->E1_NATUREZ
			(cTempTable)->E1_CLIENTE   := (cAliasTrb)->E1_CLIENTE
			(cTempTable)->E1_LOJA      := (cAliasTrb)->E1_LOJA
			(cTempTable)->E1_NOMCLI    := (cAliasTrb)->E1_NOMCLI
			(cTempTable)->E1_EMISSAO   := StoD((cAliasTrb)->E1_EMISSAO)
			(cTempTable)->E1_VENCTO    := StoD((cAliasTrb)->E1_VENCTO)
			(cTempTable)->E1_VALOR     := (cAliasTrb)->E1_VALOR
			(cTempTable)->E1_XANIVEL   := (cAliasTrb)->E1_XANIVEL
			(cTempTable)->E1_MOEDA     := (cAliasTrb)->E1_MOEDA
			(cTempTable)->E1_TXMOEDA   := (cAliasTrb)->E1_TXMOEDA
			(cTempTable)->E1_CRIADOR   := cCriador
			(cTempTable)->E1_RECNO     := (cAliasTrb)->E1_RECNO
			(cTempTable)->Z12_RECNO    := (cAliasTrb)->Z12_RECNO
			IF((cAliasTrb)->E1_MOEDA ==1)	//PCCRFO - 07/08/2026 - Alterado E1_TXMOEDA para E1_MOEDA
				(cTempTable)->VALORREL := (cAliasTrb)->E1_VALOR
			Else
				(cTempTable)->VALORREL := (cAliasTrb)->E1_VALOR * (cAliasTrb)->E1_TXMOEDA
			Endif
			MsUnLock()
		EndIf
		(cAliasTrb)->(DbSkip())
	ENDDO
	
	(cAliasTrb)->(DBCLOSEAREA())
Return

//------------------------------------------------------------------
/*/{Protheus.doc} MenuDef
Definicoes de Menu
@author 	Wanderley M Silva
@since 		27/03/2023
@version 	1.0
@type 		Static Function
/*/
//------------------------------------------------------------------- 
Static Function MenuDef()
	Local aRotina := {}
	Local oSay          As Object

	aAdd(aRotina,{'Analisar Todos',{||  U_fAnlAllR(cTempTable, oSay, oMarkBrowse) }  ,0,4,0,NIL})
	aAdd(aRotina,{'Analisar'      ,{||  U_fAnlSelR(cTempTable,oSay,oMarkBrowse) }  ,0,4,0,NIL})

Return aRotina

//------------------------------------------------------------------
/*/{Protheus.doc} fBuildTmp
Constrói tabela temporária.
@author 	Wanderley M Silva
@since 		27/03/2023
@version 	1.0
@type 		Static Function
/*/
//------------------------------------------------------------------- 
Static Function fBuildTmp(oTempTable)

	Local cAliasTemp := "ZMARC_"+FWTimeStamp(1)
	Local aFields    := {}

	//Monta estrutura de campos da temporária
	aAdd(aFields, { "OK"            , "C", 2, 0 })
	aAdd(aFields, { "E1_FILIAL"     , GetSx3Cache("E1_FILIAL"   ,"X3_TIPO"), GetSx3Cache("E1_FILIAL"    ,"X3_TAMANHO")   , GetSx3Cache("E1_FILIAL"      ,"X3_DECIMAL") })
	aAdd(aFields, { "E1_PREFIXO"    , GetSx3Cache("E1_PREFIXO"  ,"X3_TIPO"), GetSx3Cache("E1_PREFIXO"   ,"X3_TAMANHO")   , GetSx3Cache("E1_PREFIXO"     ,"X3_DECIMAL")  })
	aAdd(aFields, { "E1_FILORIG"    , GetSx3Cache("E1_FILORIG"  ,"X3_TIPO"), GetSx3Cache("E1_FILORIG"   ,"X3_TAMANHO")   , GetSx3Cache("E1_FILORIG"     ,"X3_DECIMAL") })
	aAdd(aFields, { "E1_NUM"        , GetSx3Cache("E1_NUM"      ,"X3_TIPO"), GetSx3Cache("E1_NUM"       ,"X3_TAMANHO")   , GetSx3Cache("E1_NUM"         ,"X3_DECIMAL")  })
	aAdd(aFields, { "E1_PARCELA"    , GetSx3Cache("E1_PARCELA"  ,"X3_TIPO"), GetSx3Cache("E1_PARCELA"   ,"X3_TAMANHO")   , GetSx3Cache("E1_PARCELA"     ,"X3_DECIMAL")  })
	aAdd(aFields, { "E1_TIPO"       , GetSx3Cache("E1_TIPO"     ,"X3_TIPO"), GetSx3Cache("E1_TIPO"      ,"X3_TAMANHO")   , GetSx3Cache("E1_TIPO"        ,"X3_DECIMAL")  })
	aAdd(aFields, { "E1_NATUREZ"    , GetSx3Cache("E1_NATUREZ"  ,"X3_TIPO"), GetSx3Cache("E1_NATUREZ"   ,"X3_TAMANHO")   , GetSx3Cache("E1_NATUREZ"     ,"X3_DECIMAL")  })
	aAdd(aFields, { "E1_CLIENTE"    , GetSx3Cache("E1_CLIENTE"  ,"X3_TIPO"), GetSx3Cache("E1_CLIENTE"   ,"X3_TAMANHO")   , GetSx3Cache("E1_CLIENTE"     ,"X3_DECIMAL")  })
	aAdd(aFields, { "E1_LOJA"       , GetSx3Cache("E1_LOJA"     ,"X3_TIPO"), GetSx3Cache("E1_LOJA"      ,"X3_TAMANHO")   , GetSx3Cache("E1_LOJA"        ,"X3_DECIMAL")  })
	aAdd(aFields, { "E1_NOMCLI"     , GetSx3Cache("E1_NOMCLI"   ,"X3_TIPO"), GetSx3Cache("E1_NOMCLI"    ,"X3_TAMANHO")   , GetSx3Cache("E1_NOMCLI"      ,"X3_DECIMAL")  })
	aAdd(aFields, { "E1_EMISSAO"    , "D"                                  , GetSx3Cache("E1_EMISSAO"   ,"X3_TAMANHO")   , GetSx3Cache("E1_EMISSAO"     ,"X3_DECIMAL")  })
	aAdd(aFields, { "E1_VENCTO "    , "D"                                  , GetSx3Cache("E1_VENCTO"    ,"X3_TAMANHO")   , GetSx3Cache("E1_VENCTO"      ,"X3_DECIMAL")  })
	aAdd(aFields, { "E1_VALOR"      , GetSx3Cache("E1_VALOR"    ,"X3_TIPO"), GetSx3Cache("E1_VALOR"     ,"X3_TAMANHO")   , GetSx3Cache("E1_VALOR"       ,"X3_DECIMAL")  })
	aAdd(aFields, { "E1_XANIVEL"    , GetSx3Cache("E1_XANIVEL"  ,"X3_TIPO"), GetSx3Cache("E1_XANIVEL"   ,"X3_TAMANHO")   , GetSx3Cache("E1_XANIVEL"     ,"X3_DECIMAL")  })
	aAdd(aFields, { "E1_MOEDA"      , GetSx3Cache("E1_MOEDA"    ,"X3_TIPO"), GetSx3Cache("E1_MOEDA"     ,"X3_TAMANHO")   , GetSx3Cache("E1_MOEDA"       ,"X3_DECIMAL")  })
	aAdd(aFields, { "E1_TXMOEDA"    , GetSx3Cache("E1_TXMOEDA"  ,"X3_TIPO"), GetSx3Cache("E1_TXMOEDA"   ,"X3_TAMANHO")   , GetSx3Cache("E1_TXMOEDA"     ,"X3_DECIMAL")  })
	aAdd(aFields, { "VALORREL"      , GetSx3Cache("E1_VALOR"    ,"X3_TIPO"), GetSx3Cache("E1_VALOR"     ,"X3_TAMANHO")   , GetSx3Cache("E1_VALOR"       ,"X3_DECIMAL")  })
	aAdd(aFields, { "E1_FILZ12"     , GetSx3Cache("E1_FILIAL"   ,"X3_TIPO"), GetSx3Cache("E1_FILIAL"    ,"X3_TAMANHO")   , GetSx3Cache("E1_FILIAL"      ,"X3_DECIMAL")  })
	aAdd(aFields, { "E1_RECNO"      , "N", 10, 0 })
	aAdd(aFields, { "Z12_RECNO"     , "N", 10, 0 })
	aAdd(aFields, { "E1_CRIADOR"    , "C", 20, 0 })

	oTempTable:= FWTemporaryTable():New(cAliasTemp)
	oTemptable:SetFields( aFields )
	oTempTable:AddIndex("01", {"E1_FILIAL","E1_PREFIXO","E1_NUM","E1_PARCELA","E1_TIPO","E1_CLIENTE","E1_LOJA"} )
	oTempTable:Create()

Return oTempTable:GetAlias()

//------------------------------------------------------------------
/*/{Protheus.doc} fBuildColumns
Constrói estrutura das colunas que serão apresentadas na tela.
@author 	Wanderley M Silva
@since 		27/03/2023
@version 	1.0
@type 		Static Function
/*/
//------------------------------------------------------------------- 
Static Function fBuildColumns()

	Local nX       := 0
	Local aColumns := {}
	Local aStruct  := {}

	AAdd(aStruct, {"OK"           , "C", 2 , 0})
	aAdd(aStruct, { "E1_FILIAL"     , GetSx3Cache("E1_FILIAL"   ,"X3_TIPO"), GetSx3Cache("E1_FILIAL"    ,"X3_TAMANHO")   , GetSx3Cache("E1_FILIAL"      ,"X3_DECIMAL") })
	aAdd(aStruct, { "E1_FILORIG"    , GetSx3Cache("E1_FILORIG"  ,"X3_TIPO"), GetSx3Cache("E1_FILORIG"   ,"X3_TAMANHO")   , GetSx3Cache("E1_FILORIG"     ,"X3_DECIMAL") })
	aAdd(aStruct, { "E1_PREFIXO"    , GetSx3Cache("E1_PREFIXO"  ,"X3_TIPO"), GetSx3Cache("E1_PREFIXO"   ,"X3_TAMANHO")   , GetSx3Cache("E1_PREFIXO"     ,"X3_DECIMAL") })
	aAdd(aStruct, { "E1_NUM"        , GetSx3Cache("E1_NUM"      ,"X3_TIPO"), GetSx3Cache("E1_NUM"       ,"X3_TAMANHO")   , GetSx3Cache("E1_NUM"         ,"X3_DECIMAL") })
	aAdd(aStruct, { "E1_PARCELA"    , GetSx3Cache("E1_PARCELA"  ,"X3_TIPO"), GetSx3Cache("E1_PARCELA"   ,"X3_TAMANHO")   , GetSx3Cache("E1_PARCELA"     ,"X3_DECIMAL") })
	aAdd(aStruct, { "E1_TIPO"       , GetSx3Cache("E1_TIPO"     ,"X3_TIPO"), GetSx3Cache("E1_TIPO"      ,"X3_TAMANHO")   , GetSx3Cache("E1_TIPO"        ,"X3_DECIMAL") })
	aAdd(aStruct, { "E1_NATUREZ"    , GetSx3Cache("E1_NATUREZ"  ,"X3_TIPO"), GetSx3Cache("E1_NATUREZ"   ,"X3_TAMANHO")   , GetSx3Cache("E1_NATUREZ"     ,"X3_DECIMAL") })
	aAdd(aStruct, { "E1_CLIENTE"    , GetSx3Cache("E1_CLIENTE"  ,"X3_TIPO"), GetSx3Cache("E1_CLIENTE"   ,"X3_TAMANHO")   , GetSx3Cache("E1_CLIENTE"     ,"X3_DECIMAL") })
	aAdd(aStruct, { "E1_LOJA"       , GetSx3Cache("E1_LOJA"     ,"X3_TIPO"), GetSx3Cache("E1_LOJA"      ,"X3_TAMANHO")   , GetSx3Cache("E1_LOJA"        ,"X3_DECIMAL") })
	aAdd(aStruct, { "E1_NOMCLI"     , GetSx3Cache("E1_NOMCLI"   ,"X3_TIPO"), GetSx3Cache("E1_NOMCLI"    ,"X3_TAMANHO")   , GetSx3Cache("E1_NOMCLI"      ,"X3_DECIMAL") })
	aAdd(aStruct, { "E1_EMISSAO"    , "D"                                  , GetSx3Cache("E1_EMISSAO"   ,"X3_TAMANHO")   , GetSx3Cache("E1_EMISSAO"     ,"X3_DECIMAL") })
	aAdd(aStruct, { "E1_VENCTO "    , "D"                                  , GetSx3Cache("E1_VENCTO"    ,"X3_TAMANHO")   , GetSx3Cache("E1_VENCTO"      ,"X3_DECIMAL") })
	aAdd(aStruct, { "E1_VALOR"      , GetSx3Cache("E1_VALOR"    ,"X3_TIPO"), GetSx3Cache("E1_VALOR"     ,"X3_TAMANHO")   , GetSx3Cache("E1_VALOR"       ,"X3_DECIMAL") })
	aAdd(aStruct, { "E1_XANIVEL"    , GetSx3Cache("E1_XANIVEL"  ,"X3_TIPO"), GetSx3Cache("E1_XANIVEL"   ,"X3_TAMANHO")   , GetSx3Cache("E1_XANIVEL"     ,"X3_DECIMAL") })
	aAdd(aStruct, { "E1_MOEDA"      , GetSx3Cache("E1_MOEDA"    ,"X3_TIPO"), GetSx3Cache("E1_MOEDA"     ,"X3_TAMANHO")   , GetSx3Cache("E1_MOEDA"       ,"X3_DECIMAL") })
	aAdd(aStruct, { "E1_TXMOEDA"    , GetSx3Cache("E1_TXMOEDA"  ,"X3_TIPO"), GetSx3Cache("E1_TXMOEDA"   ,"X3_TAMANHO")   , GetSx3Cache("E1_TXMOEDA"     ,"X3_DECIMAL") })
	aAdd(aStruct, { "VALORREL"      , GetSx3Cache("E1_VALOR"    ,"X3_TIPO"), GetSx3Cache("E1_VALOR"     ,"X3_TAMANHO")   , GetSx3Cache("E1_VALOR"       ,"X3_DECIMAL") })
	aAdd(aStruct, { "E1_FILZ12"     , GetSx3Cache("E1_FILIAL"   ,"X3_TIPO"), GetSx3Cache("E1_FILIAL"    ,"X3_TAMANHO")   , GetSx3Cache("E1_FILIAL"      ,"X3_DECIMAL") })
	aAdd(aStruct, { "E1_RECNO"      , "N", 10, 0 })
	aAdd(aStruct, { "Z12_RECNO"     , "N", 10, 0 })
	aAdd(aStruct, { "E1_CRIADOR"    , "C", 20, 0 })

	For nX := 2 To Len(aStruct)
		AAdd(aColumns,FWBrwColumn():New())
		aColumns[Len(aColumns)]:SetData( &("{||"+aStruct[nX][1]+"}") )
		aColumns[Len(aColumns)]:SetTitle(RetTitle(aStruct[nX][1]))
		aColumns[Len(aColumns)]:SetSize(aStruct[nX][3])
		aColumns[Len(aColumns)]:SetDecimal(aStruct[nX][4])
		IF(aStruct[nX][1]=="VALORREL")
			aColumns[Len(aColumns)]:SetPicture(PesqPict("SE1","E1_VALOR"))
			aColumns[Len(aColumns)]:SetTitle(RetTitle("E1_VALOR"))
		ElseIf (aStruct[nX][1]=="E1_CRIADOR")
			aColumns[Len(aColumns)]:SetPicture("@!")
			aColumns[Len(aColumns)]:SetTitle("Criador")
		ElseIf (aStruct[nX][1]=="E1_RECNO")
			aColumns[Len(aColumns)]:SetTitle("E2_RECNO")
			// DUMMY CODE
		ElseIf (aStruct[nX][1]=="Z12_RECNO")
			aColumns[Len(aColumns)]:SetTitle("Z12_RECNO")
			// DUMMY CODE			
		ElseIf (aStruct[nX][1]=="E1_FILZ12")
			aColumns[Len(aColumns)]:SetPicture(PesqPict("SE1","E1_FILIAL"))
			aColumns[Len(aColumns)]:SetTitle("FILIAL ORIG")
		Else
			aColumns[Len(aColumns)]:SetPicture(PesqPict("SE1",aStruct[nX][1]))
		Endif
	Next nX
Return aColumns

//------------------------------------------------------------------
/*/{Protheus.doc} AprovTits
Realiza Aprovação dos Titulos
@author 	Wanderley M Silva
@since 		27/03/2023
@version 	1.0
@type 		Static Function
/*/
//-------------------------------------------------------------------     
Static Function AprovTits(cCabAlias,oSay,oBrowse)
	Local cCodUser := __cUserID
	Local nCountZ12 := 0
	Local nCountNVL := 0
	Local lAprOK    := .F.
	Local cOrigem   := "SE1"
	Local aAprovs := AllApr((cCabAlias)->E1_FILZ12,(cCabAlias)->E1_PREFIXO,(cCabAlias)->E1_NUM,(cCabAlias)->E1_PARCELA,(cCabAlias)->E1_TIPO,(cCabAlias)->E1_CLIENTE,(cCabAlias)->E1_LOJA,cOrigem,(cCabAlias)->E1_FILIAL,1)


	lAprOK    := AprovZ12((cCabAlias)->Z12_RECNO)

	//Chamado 001027 (MIT044): o título pode ter sido transferido a outro aprovador (ou analisado) depois que a tela foi aberta
	If !lAprOK
		FWAlertWarning("O título " + AllTrim((cCabAlias)->E1_PREFIXO) + "/" + AllTrim((cCabAlias)->E1_NUM) + "/" + AllTrim((cCabAlias)->E1_PARCELA) + ;
			" não está mais pendente para você: foi transferido para outro aprovador ou já foi analisado. Nada foi gravado e ele sai da sua lista.", "ZFINF051")
		Reclock( cCabAlias , .F. )
		(cCabAlias)->(DbDelete())
		(cCabAlias)->(MsUnlock())
		Return Nil
	EndIf

	nCountZ12 := fTotZ12((cCabAlias)->E1_FILZ12,(cCabAlias)->E1_PREFIXO,(cCabAlias)->E1_NUM,(cCabAlias)->E1_PARCELA,(cCabAlias)->E1_TIPO,(cCabAlias)->E1_CLIENTE,(cCabAlias)->E1_LOJA,cOrigem,(cCabAlias)->E1_FILIAL)
	nCountNVL := fTNVZ12((cCabAlias)->E1_FILZ12,(cCabAlias)->E1_PREFIXO,(cCabAlias)->E1_NUM,(cCabAlias)->E1_PARCELA,(cCabAlias)->E1_TIPO,(cCabAlias)->E1_CLIENTE,(cCabAlias)->E1_LOJA,cOrigem,(cCabAlias)->E1_XANIVEL,(cCabAlias)->E1_FILIAL)
	if(nCountZ12==0)
		SE1->(DbSetOrder(1)) //-- E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO+E1_CLIENTE+E1_LOJA
		If SE1->(DbSeek((cCabAlias)->(E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO+E1_CLIENTE+E1_LOJA)))

			Reclock( "SE1" , .F. )
				SE1->E1_XSTAPRO := "A"
				SE1->E1_XDTAPRO := dDataBase
				//SE1->E1_XUAPROV := __cUserID
				SE1->E1_XBLQREC := " "
				SE1->E1_XVLRORI := (cCabAlias)->VALORREL
				cMsg := SE1->E1_XHISTAL+ Chr(13) + Chr(10) +" APROVAÇÃO - TITULO MANUAL - Data: " + DTOC(dDATABASE)
				cMsg += " - Hora:" + TIME() + " - Usuario: "+Substr(cUsuario,7,15) + Chr(13) + Chr(10)
				cMsg += " Valor: "+AllTrim(TransForm((cCabAlias)->VALORREL,PesqPict("SE1","E1_VALOR"))) + Chr(13) + Chr(10)
				cMsg += " Status: APROVADO "  + Chr(13) + Chr(10)
				cMsg += " ------------------------------------------------------------ "  + Chr(13) + Chr(10)
				SE1->E1_XHISTAL := cMsg
			SE1->(MsUnlock())

			FMailAprRep(cCodUser,1,aAprovs)

		Endif
	Endif

	IF(nCountNVL==0)
		SE1->(DbSetOrder(1)) //-- E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO+E1_CLIENTE+E1_LOJA
		If SE1->(DbSeek((cCabAlias)->(E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO+E1_CLIENTE+E1_LOJA)))
			Reclock( "SE1" , .F. )
			aNextInfo := NextNVL((cCabAlias)->E1_FILZ12,(cCabAlias)->E1_PREFIXO,(cCabAlias)->E1_NUM,(cCabAlias)->E1_PARCELA,(cCabAlias)->E1_TIPO,(cCabAlias)->E1_CLIENTE,(cCabAlias)->E1_LOJA,cOrigem,(cCabAlias)->E1_FILIAL)
			If !Empty(aNextInfo)
				SE1->E1_XANIVEL := aNextInfo[1]
				SE1->E1_XUAPROV := aNextInfo[2]
				cMsg := SE1->E1_XHISTAL+ Chr(13) + Chr(10)
				cMsg += " Proximo Aprovador:"+aNextInfo[2] + "-" + UsrRetName(aNextInfo[2])
				cMsg += " Status: AGUARDANDO APROVAÇÃO "  + Chr(13) + Chr(10)
				cMsg += " ------------------------------------------------------------ "  + Chr(13) + Chr(10)
				SE1->E1_XHISTAL := cMsg
				SE1->(MsUnlock())
				FMailNext(aNextInfo[2])
			EndIf
		Endif
	Endif

	If lAprOK
		Reclock( cCabAlias , .F. )
		(cCabAlias)->(DbDelete())
		(cCabAlias)->(MsUnlock())
	EndIf

	IF lAprOK
		//FWAlertSuccess("Titulos Aprovados com Sucesso", "ZFINF051")
		//oBrowse:Refresh()
		//oBrowse:GoTop(.T.)
	Else
		FWAlertWarning("Nenhum título foi aprovado", "ZFINF051")
	EndIf

Return (Nil)

//------------------------------------------------------------------
/*/{Protheus.doc} AprovZ12
Realiza Aprovação dos Titulos
@author 	Wanderley M Silva
@since 		27/03/2023
@version 	1.0
@type 		Static Function
/*/
//-------------------------------------------------------------------  
Static Function AprovZ12(nRecZ12)

	Local lRet := .F.

	Z12->(DbGoTo(nRecZ12))
	Z12->(RecLock("Z12",.F.))
	//Chamado 001027 (MIT044): reconfere, com o registro travado, se a linha ainda está pendente para o usuário
	If fDonoZ12()
		Z12->Z12_STATUS := "A"
		Z12->Z12_DTAPRO := dDataBase
		lRet := .T.
	EndIf
	Z12->(MsUnLock())
	Z12->(DbCommit())

Return(lRet)

//------------------------------------------------------------------
/*/{Protheus.doc} fDonoZ12
Chamado 001027 (MIT044 - Transferência Pontual de Aprovador): a linha da fila (Z12 posicionada) continua
pendente e é do usuário logado ou de quem ele substitui (Aprovador Substituto vigente).
@author 	Joni (TOTVS)
@since 		03/12/2026
@version 	1.0
@type 		Static Function
/*/
//-------------------------------------------------------------------
Static Function fDonoZ12()

	Local cSubst := ""

	If Z12->(Eof()) .Or. Z12->(Deleted()) .Or. Z12->Z12_STATUS <> "P"
		Return .F.
	EndIf

	If AllTrim(Z12->Z12_APROVA) == AllTrim(__cUserID)
		Return .T.
	EndIf

	cSubst := U_AprSubst(__cUserID)

Return !Empty(cSubst) .And. ("'" + AllTrim(Z12->Z12_APROVA) + "'") $ cSubst

//------------------------------------------------------------------
/*/{Protheus.doc} fTotZ12
Realiza Totalização dos Titulos
@author 	Wanderley M Silva
@since 		27/03/2023
@version 	1.0
@type 		Static Function
/*/
//-------------------------------------------------------------------  
Static Function fTotZ12(cFilz12,cPrefixo,cTitulo,cParcela,cTIPO,cForCli,cLoja,cOrigem,cFilOri)
	Local nZ12Count := 0
	Local mSQL := ""
	Local cAliasTrb := GetNextAlias()


	mSQL := " SELECT COUNT(Z12_PREFIX) AS NUMREG "
	mSQL += " FROM " + RetSqlName("Z12") + " Z12 "
	mSQL += " WHERE Z12_FILIAL = '" + cFilz12 + "' "
	mSQL += "   AND Z12_PREFIX = '" + cPrefixo + "' "
	mSQL += "   AND Z12_TITULO = '" + cTitulo + "' "
	mSQL += "   AND Z12_PARCEL = '" + cParcela + "' "
	mSQL += "   AND Z12_TIPO   = '" + cTipo + "' "
	mSQL += "   AND Z12_CLIFOR = '" + cForCli + "' "
	mSQL += "   AND Z12_LOJA   = '" + cLoja + "' "
	mSQL += "   AND Z12_ORIGEM = '" + cOrigem + "' "
	mSQL += "   AND Z12_FILORI = '" + cFilOri + "' "
	mSQL += "   AND Z12_STATUS <> 'A' "
	mSQL += "   AND Z12.D_E_L_E_T_ = ' ' "
	mSQL := ChangeQuery(mSQL)


	DbUseArea(.T.,"TOPCONN",TCGENQRY(,,mSQL),cAliasTrb,.T.,.T.)
	dbSelectArea(cAliasTrb)
	(cAliasTrb)->(dbGoTop())
	nZ12Count := (cAliasTrb)->NUMREG
	(cAliasTrb)->(DbCloseArea())

Return nZ12Count

//------------------------------------------------------------------
/*/{Protheus.doc} fTNVZ12
verifica se ha mais um nível de aprovação
@author 	Wanderley M Silva
@since 		27/03/2023
@version 	1.0
@type 		Static Function
/*/
//------------------------------------------------------------------- 
Static Function fTNVZ12(cFilz12,cPrefixo,cTitulo,cParcela,cTIPO,cForCli,cLoja,cOrigem,cNivel,cFilOri)
	Local nZ12Count := 0
	Local mSQL := ""
	Local cAliasTrb := GetNextAlias()


	mSQL := "SELECT COUNT(Z12_PREFIX) AS NUMREG "
	mSQL += " FROM " + RetSqlName("Z12") + " Z12 "
	mSQL += " WHERE Z12_FILIAL  = '" + cFilz12 + "' "
	mSQL += "   AND Z12_PREFIX  = '" + cPrefixo + "' "
	mSQL += "   AND Z12_TITULO  = '" + cTitulo + "' "
	mSQL += "   AND Z12_PARCEL  = '" + cParcela + "' "
	mSQL += "   AND Z12_TIPO    = '" + cTipo + "' "
	mSQL += "   AND Z12_CLIFOR  = '" + cForCli + "' "
	mSQL += "   AND Z12_LOJA    = '" + cLoja + "' "
	mSQL += "   AND Z12_ORIGEM  = '" + cOrigem + "' "
	mSQL += "   AND Z12_NIVEL   = '" + cNivel + "' "
	mSQL += "   AND Z12_FILORI  = '" + cFilOri + "' "
	mSQL += "   AND Z12_STATUS  = 'P' "
	mSQL += "   AND Z12.D_E_L_E_T_ = ' ' "
	mSQL := ChangeQuery(mSQL)


	DbUseArea(.T.,"TOPCONN",TCGENQRY(,,mSQL),cAliasTrb,.T.,.T.)
	dbSelectArea(cAliasTrb)
	(cAliasTrb)->(dbGoTop())
	nZ12Count := (cAliasTrb)->NUMREG
	(cAliasTrb)->(DbCloseArea())

Return nZ12Count

//------------------------------------------------------------------
/*/{Protheus.doc} ReprvTits
realiza a reprovação do Título
@author 	Wanderley M Silva
@since 		27/03/2023
@version 	1.0
@type 		Static Function
/*/
//------------------------------------------------------------------- 
Static Function ReprvTits(cCabAlias,oSay,oBrowse)

	Private cMGetTXT

	IF FWAlertYesNo("Confirma reprovação do Títulos selecionados? Sim / Não", "ZFINF051")

		SetPrvt("oDlgRepro","oMGetTXT","oBtnCan","oBtnOK")

		oDlgRepro  := MSDialog():New( 092,232,265,743,"Reprovação",,,.F.,,,,,,.T.,,,.T. )
		oMGetTXT   := TMultiGet():New( 008,016,{|u| If(PCount()>0,cMGetTXT:=u,cMGetTXT)},oDlgRepro,224,044,,,CLR_BLACK,CLR_WHITE,,.T.,"",,,.F.,.F.,.F.,,,.F.,,  )
		oBtnCan    := TButton():New( 060,204,"Cancelar" ,oDlgRepro,{||oDlgRepro:End()},037,012,,,,.T.,,"",,,,.F. )
		oBtnOK     := TButton():New( 060,164,"Gravar"   ,oDlgRepro,{||ReprvGrv(cCabAlias,cMGetTXT, oBrowse),oDlgRepro:End()},037,012,,,,.T.,,"",,,,.F. )

		oDlgRepro:Activate(,,,.T.)
	EndIF
Return

//------------------------------------------------------------------
/*/{Protheus.doc} ReprvGrv
realiza a gravação da reprovação do Título
@author 	Wanderley M Silva
@since 		27/03/2023
@version 	1.0
@type 		Static Function
/*/
//------------------------------------------------------------------- 
Static Function ReprvGrv(cCabAlias,cMGetTXT,oBrowse)
	Local cCodUser := __cUserID
	Local cOrigem  := "SE1"
	Local lAprOK   := .F.
	Local aAprovs := AllApr((cCabAlias)->E1_FILZ12,(cCabAlias)->E1_PREFIXO,(cCabAlias)->E1_NUM,(cCabAlias)->E1_PARCELA,(cCabAlias)->E1_TIPO,(cCabAlias)->E1_CLIENTE,(cCabAlias)->E1_LOJA,cOrigem,(cCabAlias)->E1_FILIAL,2)


	//Chamado 001027 (MIT044): o título pode ter sido transferido a outro aprovador (ou analisado) depois que a tela foi aberta
	If !ReprvZ12((cCabAlias)->Z12_RECNO)
		FWAlertWarning("O título " + AllTrim((cCabAlias)->E1_PREFIXO) + "/" + AllTrim((cCabAlias)->E1_NUM) + "/" + AllTrim((cCabAlias)->E1_PARCELA) + ;
			" não está mais pendente para você: foi transferido para outro aprovador ou já foi analisado. Nada foi gravado e ele sai da sua lista.", "ZFINF051")
		Reclock( cCabAlias , .F. )
		(cCabAlias)->(DbDelete())
		(cCabAlias)->(MsUnlock())
		Return Nil
	EndIf
	SE1->(DbSetOrder(1)) //-- E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO+E1_CLIENTE+E1_LOJA
	If SE1->(DbSeek((cCabAlias)->E1_FILIAL+(cCabAlias)->(E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO+E1_CLIENTE+E1_LOJA)))
		Reclock( "SE1" , .F. )

		SE1->E1_XDTREPR := dDataBase
		SE1->E1_XSTAPRO := "R"
		cMsg := SE1->E1_XHISTAL + Chr(13) + Chr(10) +  " REPROVADO - TITULO MANUAL - Data: " + DTOC(dDATABASE)
		cMsg +=	" - Hora:" + TIME() + " - Usuario: "+Substr(cUsuario,7,15) + Chr(13) + Chr(10)
		cMsg +=	" Valor: "+AllTrim(TransForm((cCabAlias)->VALORREL,PesqPict("SE1","E1_VALOR"))) + Chr(13) + Chr(10)
		cMsg += " Status: REPROVADO "  + Chr(13) + Chr(10)
		cMsg += " ------------------------------------------------------------ "  + Chr(13) + Chr(10)
		SE1->E1_XHISTAL := cMsg



		SE1->E1_XOBSREP := SE1->E1_XOBSREP + cMGetTXT + Chr(13) + Chr(10)
		if(SE1->E1_XVLRORI == 0)
			SE1->E1_XVLRORI := (cCabAlias)->VALORREL
		Endif
		SE1->(MsUnlock())

		FMailAprRep(cCodUser,2,aAprovs)

		lAprOK := .T.

		Reclock( cCabAlias , .F. )
		(cCabAlias)->(DbDelete())
		(cCabAlias)->(MsUnlock())

	Endif

	IF lAprOK
		FWAlertSuccess("Titulos Reprovados com Sucesso", "ZFINF051")
		oBrowse:Refresh()
		oBrowse:GoTop(.T.)
	Else
		FWAlertWarning("Nenhum título foi reprovado", "ZFINF051")
	EndIf


Return Nil

//------------------------------------------------------------------
/*/{Protheus.doc} FMailAprRep
Envio de Email de Aprovado/Reprovado
@author 	Wanderley M Silva
@since 		27/03/2023
@version 	1.0
@type 		Static Function
/*/
//------------------------------------------------------------------- 
STATIC Function FMailAprRep(cUser,nType,aAprovs)


	Local cCC       := ""
	Local cCorpo    := ""
	Local cObsMail  := ""
	Local cTipo     := IIF(nType==1,"APROVACAO","REPROVACAO")
	Local cAssunto  := "[WF INTERNO CAOA] "+cTipo+" DE TITULO AR MANUAL Nro."+Alltrim(SE1->E1_NUM)
	Local cCriador  := SE1->(FWLeUserlg("E1_USERLGI"))
	Local cGrpCaoa  := SuperGetMV( "CMV_GRPWFL" ,,"")

	Local cIdCriador:= GetUserIDlByLogin(cCriador)

	Local cPara     := GetUserEmailByLogin(cCriador)
	Local cNomeUser := UsrRetName(cIdCriador)
	Local cMailSup  := ""
	Local nI        := 0

	Local aSuperior := FWSFUsrSup(cIdCriador)

	If !empty(aSuperior)
		cMailSup  := FWSFALLUSERS({aSuperior[1]})[1,5]
	EndIF

	cPara     += iif(!Empty(cMailSup),";"+cMailSup,"")

	cCC := ""

	for nI := 1 to len(aAprovs)
		cCC += GetUserEmailByLogin(aAprovs[nI])+";"
	Next

	cSubst:= U_GetSubst(cUser)

	IF !Empty(cSubst)
		cCC += ";"+UsrRetMail(cSubst)
	EndIF

	cCC += iif(!Empty(cGrpCaoa),";"+cGrpCaoa,"")

	cCorpo := "Olá, "+ cNomeUser +" <br>"
	cCorpo += "<br>"
	cCorpo += IIF(nType==1,"Aprovação","Reprovação")+" de título manual AP, o qual foi submetido a análise de gestores!<br>"
	cCorpo += "<br>"
	cCorpo += "Informações do título AP manual: <br><br>"

	cCorpo := "<table border='1' cellspacing='0' cellpadding='4' style='border-collapse:collapse;font-family:Arial;font-size:12px;'>"

	cCorpo += "<tr><td><b>Empresa do grupo</b></td><td>" + SE1->E1_FILIAL + "</td></tr>"
	cCorpo += "<tr><td><b>Número do registro AR</b></td><td>" + SE1->E1_NUM + "</td></tr>"
	cCorpo += "<tr><td><b>Parcela AP</b></td><td>" + SE1->E1_PARCELA + "</td></tr>"
	cCorpo += "<tr><td><b>Código do cliente</b></td><td>" + SE1->E1_CLIENTE + "</td></tr>"
	cCorpo += "<tr><td><b>Loja do cliente</b></td><td>" + SE1->E1_LOJA + "</td></tr>"
	cCorpo += "<tr><td><b>Nome do cliente</b></td><td>" + SE1->E1_NOMCLI + "</td></tr>"
	cCorpo += "<tr><td><b>Emissão</b></td><td>" + Dtoc(SE1->E1_EMISSAO) + "</td></tr>"
	cCorpo += "<tr><td><b>Vencimento</b></td><td>" + Dtoc(SE1->E1_VENCTO) + "</td></tr>"
	cCorpo += "<tr><td><b>Vencimento real</b></td><td>" + Dtoc(SE1->E1_VENCREA) + "</td></tr>"
	cCorpo += "<tr><td><b>Valor</b></td><td>" + AllTrim(Transform(SE1->E1_VALOR, PesqPict("SE1", "E1_VALOR"))) + "</td></tr>"
	cCorpo += "<tr><td><b>Tipo Protheus</b></td><td>" + SE1->E1_TIPO + "</td></tr>"
	cCorpo += "<tr><td><b>Tipo CAOA</b></td><td>" + SE1->E1_XTPSAP + "</td></tr>"
	cCorpo += "<tr><td><b>Natureza financeiro</b></td><td>" + SE1->E1_NATUREZ + "</td></tr>"
	cCorpo += "<tr><td><b>Histórico de inclusão CAOA</b></td><td>" + SE1->E1_HIST + "</td></tr>"
	cCorpo += "<tr><td><b>Observações e justificativas </b></td><td>" + SE1->E1_XOBSJUT + "</td></tr>"
	If nType == 2
		cCorpo += "<tr><td><b>Observações Reprovação </b></td><td>" + SE1->E1_XOBSREP + "</td></tr>"
	EndIf
	cCorpo += "<tr><td><b>Historico de Alçadas </b></td><td>" + SE1->E1_XHISTAL + "</td></tr>"
	cCorpo += "<tr><td><b>Usuário de inclusão</b></td><td>" + cCriador + "</td></tr>"
	cCorpo += "<tr><td><b>Destinado ao aprovador</b></td><td>" + cUserName + "</td></tr>"
	IF !Empty(cSubst)
		cCorpo += "<tr><td><b>Aprovador Substituto</b></td><td>" + UsrRetName(cSubst) + "</td></tr>"
	EndIf
	cCorpo += "<tr><td><b>Status do título</b></td><td> "+IIF(nType==1,"APROVADO","REPROVADO")+" </td></tr>"

	cCorpo += "</table>"
	cCorpo += "<br><br>"

	cCorpo += "Atenciosamente"
	cCorpo += "<br>"
	cCorpo += "Setor Financeiro - CAOA"
	cCorpo += "<br>"

	cObsMail := "Usuario: "+cUser + " - "+ cNomeUser + CRLF
	cObsMail += "Envio de Alçada:   " + dtoc(date())

	//   	  (cMailDestino	,cMailCopia	,cAssunto	,cHtml		,aAttach	,lMsgErro  ,lMsgOK		,Rotina ,	Observação	, cReplyTo	)
	U_ZGENMAIL( cPara,cCC,cAssunto,cCorpo,,.F.,.F.,,cObsMail )

Return(NIL)

//------------------------------------------------------------------
/*/{Protheus.doc} FMailNext
Envio de Email de proximo aprovador
@author 	Wanderley M Silva
@since 		27/03/2023
@version 	1.0
@type 		Static Function
/*/
//------------------------------------------------------------------- 

STATIC Function FMailNext(cUser)


	Local cCC       := ""
	Local cCorpo    := ""
	Local cObsMail  := ""
	Local cAssunto  := "[WF INTERNO CAOA] TITULO AR MANUAL AGUARDANDO ANALISE Nro."+Alltrim(SE1->E1_NUM)
	Local cCriador  := SE1->(FWLeUserlg("E1_USERLGI"))
	Local cGrpCaoa  := SuperGetMV( "CMV_GRPWFL" ,,"")

	Local cIdCriador:= GetUserIDlByLogin(cCriador)
	Local cIdUser   := GetUserIDlByLogin(cUSer)

	Local cPara     := GetUserEmailByLogin(cUser)
	Local cNomeUser := UsrRetName(cIdUser)
	Local cMailSup  := ""

	Local aSuperior := FWSFUsrSup(cIdCriador)

	If !empty(aSuperior)
		cMailSup  := FWSFALLUSERS({aSuperior[1]})[1,5]
	EndIF

	cCC := GetUserEmailByLogin(cCriador) += iif(!Empty(cMailSup),";"+cMailSup,"")

	cSubst:= U_GetSubst(cUser)

	IF !Empty(cSubst)
		cCC += ";"+UsrRetMail(cSubst)
	EndIF

	cCC += iif(!Empty(cGrpCaoa),";"+cGrpCaoa,"")

	cCorpo := "Olá, "+ cNomeUser +" <br>"
	cCorpo += "<br>"
	cCorpo += "Título manual AR aguardando análise de gestores!<br>"
	cCorpo += "<br>"
	cCorpo += "Informações do título AP manual: <br><br>"

	cCorpo := "<table border='1' cellspacing='0' cellpadding='4' style='border-collapse:collapse;font-family:Arial;font-size:12px;'>"

	cCorpo += "<tr><td><b>Empresa do grupo</b></td><td>" + SE1->E1_FILIAL + "</td></tr>"
	cCorpo += "<tr><td><b>Filial</b></td><td>" + SE1->E1_FILORIG + "</td></tr>"
	cCorpo += "<tr><td><b>Número do registro AR</b></td><td>" + SE1->E1_NUM + "</td></tr>"
	cCorpo += "<tr><td><b>Parcela AP</b></td><td>" + SE1->E1_PARCELA + "</td></tr>"
	cCorpo += "<tr><td><b>Código do cliente</b></td><td>" + SE1->E1_CLIENTE + "</td></tr>"
	cCorpo += "<tr><td><b>Loja do cliente</b></td><td>" + SE1->E1_LOJA + "</td></tr>"
	cCorpo += "<tr><td><b>Nome do cliente</b></td><td>" + SE1->E1_NOMCLI + "</td></tr>"
	cCorpo += "<tr><td><b>Emissão</b></td><td>" + Dtoc(SE1->E1_EMISSAO) + "</td></tr>"
	cCorpo += "<tr><td><b>Vencimento</b></td><td>" + Dtoc(SE1->E1_VENCTO) + "</td></tr>"
	cCorpo += "<tr><td><b>Vencimento real</b></td><td>" + Dtoc(SE1->E1_VENCREA) + "</td></tr>"
	cCorpo += "<tr><td><b>Valor</b></td><td>" + AllTrim(Transform(SE1->E1_VALOR, PesqPict("SE1", "E1_VALOR"))) + "</td></tr>"
	cCorpo += "<tr><td><b>Tipo Protheus</b></td><td>" + SE1->E1_TIPO + "</td></tr>"
	cCorpo += "<tr><td><b>Tipo CAOA</b></td><td>" + SE1->E1_XTPSAP + "</td></tr>"
	cCorpo += "<tr><td><b>Natureza financeiro</b></td><td>" + SE1->E1_NATUREZ + "</td></tr>"
	cCorpo += "<tr><td><b>Histórico de inclusão CAOA</b></td><td>" + SE1->E1_HIST + "</td></tr>"
	cCorpo += "<tr><td><b>Observações e justificativas </b></td><td>" + SE1->E1_XOBSJUT + "</td></tr>"
	cCorpo += "<tr><td><b>Historico de Alçadas </b></td><td>" + SE1->E1_XHISTAL + "</td></tr>"
	cCorpo += "<tr><td><b>Usuário de inclusão</b></td><td>" + cCriador + "</td></tr>"
	cCorpo += "<tr><td><b>Destinado ao aprovador</b></td><td>" + UsrRetName(cUser) + "</td></tr>"
	IF !Empty(cSubst)
		cCorpo += "<tr><td><b>Aprovador Substituto</b></td><td>" + UsrRetName(cSubst) + "</td></tr>"
	EndIf
	cCorpo += "<tr><td><b>Status do título</b></td><td> EM APROVAÇÃO </td></tr>"

	cCorpo += "</table>"
	cCorpo += "<br><br>"

	cCorpo += "Atenciosamente"
	cCorpo += "<br>"
	cCorpo += "Setor Financeiro - CAOA"
	cCorpo += "<br>"

	cObsMail := "Usuario: "+cUser + " - "+ cNomeUser + CRLF
	cObsMail += "Envio de Alçada:   " + dtoc(date())

	//   	  (cMailDestino	,cMailCopia	,cAssunto	,cHtml		,aAttach	,lMsgErro  ,lMsgOK		,Rotina ,	Observação	, cReplyTo	)
	U_ZGENMAIL( cPara,cCC,cAssunto,cCorpo,,.F.,.F.,,cObsMail )

Return(NIL)


//------------------------------------------------------------------
/*/{Protheus.doc} ReprvZ12
realiza a gravação da reprovação do Título
@author 	Wanderley M Silva
@since 		27/03/2023
@version 	1.0
@type 		Static Function
/*/
//------------------------------------------------------------------- 
Static Function ReprvZ12(nRecZ12)

	Local lRet := .F.

	Z12->(DbGoTo(nRecZ12))
	Z12->(RecLock("Z12",.F.))
	//Chamado 001027 (MIT044): reconfere, com o registro travado, se a linha ainda está pendente para o usuário
	If fDonoZ12()
		Z12->Z12_STATUS := "R"
		Z12->Z12_DTAPRO := dDataBase
		Z12->Z12_OBSREP := cMsg
		lRet := .T.
	EndIf
	Z12->(MsUnLock())

Return lRet

//------------------------------------------------------------------
/*/{Protheus.doc} ZFINAPRO
Consultar aprovadores para tilulo.
@author 	Wanderley M Silva
@since 		27/03/2023
@version 	1.0
@type 		Static Function
/*/
//-------------------------------------------------------------------
Static Function ZFINAPRO(cCabAlias,cOrigem)

	IF(cCabAlias)->(!Eof())
		ZFINFAPR((cCabAlias)->E1_FILZ12,(cCabAlias)->E1_PREFIXO,(cCabAlias)->E1_NUM,(cCabAlias)->E1_PARCELA,(cCabAlias)->E1_TIPO,(cCabAlias)->E1_CLIENTE,(cCabAlias)->E1_LOJA,cOrigem,(cCabAlias)->E1_FILIAL)
	Endif
Return

//-------------------------------------------------------------------
/*/{Protheus.doc} ZFINFAPR
Botão para consultar aprovadores para tilulo.

@author 	Wanderley M Silva
@since 		27/03/2023
@version 	1.0
@type 		Static Function
/*/
//-------------------------------------------------------------------
Static Function ZFINFAPR(cFilz12,cPrefixo,cTitulo,cParcela,cTipo,cForCli,cLoja,cOrigem,cFilOri)
	Local aArea			:= FWGetArea()
	Local cSql			:= ""
	Local clAlias		:= GetNextAlias()
	Local oDlg			:= Nil
	Local aHeader		:= {}
	Local aCols			:= {}
	Local alFields      := {}
	Local nY            := 0
	Local nPos
	lOCAL cStatus       :=""

	cSql := "SELECT Z12_PREFIX, Z12_TITULO, Z12_PARCEL, Z12_TIPO, Z12_CLIFOR, Z12_LOJA, "
	cSql += " Z12_DATA, Z12_STATUS, Z12_DTAPRO, Z12_APROVA, Z12_APRNOM "
	cSql += " FROM " + RetSqlName("Z12") + " Z12 "
	cSql += " WHERE Z12_FILIAL = '" + cFilz12 + "' "
	cSql += "   AND Z12_PREFIX = '" + cPrefixo + "' "
	cSql += "   AND Z12_TITULO = '" + cTitulo + "' "
	cSql += "   AND Z12_PARCEL = '" + cParcela + "' "
	cSql += "   AND Z12_TIPO   = '" + cTipo + "' "
	cSql += "   AND Z12_CLIFOR = '" + cForCli + "' "
	cSql += "   AND Z12_LOJA   = '" + cLoja + "' "
	cSql += "   AND Z12_ORIGEM = '" + cOrigem + "' "
	cSql += "   AND Z12_FILORI = '" + cFilOri + "' "
	cSql += "   AND Z12.D_E_L_E_T_ = ' ' "

	If Select(clAlias) > 0
		(clAlias)->(dbCloseArea())
	Endif

	dbUseArea(.T.,"TOPCONN",TcGenQry(,,cSql),clAlias,.T.,.T.)

	(clAlias)->(dbGoTop())

	If (clAlias)->(!Eof())

		nPos := ( clAlias )->(FieldPos("X5_DESCRI"))

		dbSelectArea("SX3")
		SX3->(dbSetOrder(2))

		aadd(alFields, "Z12_STATUS" )
		aadd(alFields, "Z12_DATA" )
		aadd(alFields, "Z12_DTAPRO" 	)
		aadd(alFields, "Z12_APROVA"   )
		aadd(alFields, "Z12_APRNOM"  )

		For nY := 1 To Len( alFields )
			If SX3->( dbSeek(alFields[ nY ] ) )
				if(alFields[ nY ]=="Z12_STATUS")
					Aadd( aHeader,{ TRIM(X3Titulo()), alFields[ nY ], GetSx3Cache(alFields[ nY ], "X3_PICTURE"), 20, GetSx3Cache(alFields[ nY ], "X3_DECIMAL"), GetSx3Cache(alFields[ nY ], "X3_VALID"), GetSx3Cache(alFields[ nY ], "X3_USADO"), GetSx3Cache(alFields[ nY ], "X3_TIPO"), , GetSx3Cache(alFields[ nY ], "X3_CONTEXT") })
				Else
					Aadd( aHeader,{ TRIM(X3Titulo()), alFields[ nY ], GetSx3Cache(alFields[ nY ], "X3_PICTURE"), GetSx3Cache(alFields[ nY ], "X3_TAMANHO"), GetSx3Cache(alFields[ nY ], "X3_DECIMAL"), GetSx3Cache(alFields[ nY ], "X3_VALID"), GetSx3Cache(alFields[ nY ], "X3_USADO"), GetSx3Cache(alFields[ nY ], "X3_TIPO"), , GetSx3Cache(alFields[ nY ], "X3_CONTEXT") })
				EndIf
			Endif
		Next nY

		While (clAlias)->( !Eof() )

			Aadd( aCols, {} )

			IF(( clAlias )->Z12_STATUS=="A")
				cStatus := "Aprovado"
			ElseIF(( clAlias )->Z12_STATUS=="R")
				cStatus := "Reprovado"
			ElseIF(( clAlias )->Z12_STATUS=="J")
				cStatus := "Questionado"
			ElseIF(( clAlias )->Z12_STATUS=="P")
				cStatus := "Pendente"

			Endif

			Aadd( aTail( aCols ), cStatus )
			Aadd( aTail( aCols ), StoD(( clAlias )->Z12_DATA) )
			Aadd( aTail( aCols ), StoD(( clAlias )->Z12_DTAPRO) )
			Aadd( aTail( aCols ), ( clAlias )->Z12_APROVA )
			Aadd( aTail( aCols ), ( clAlias )->Z12_APRNOM )
			//Aadd( aTail( aCols ), ( clAlias )->(FieldGet(nPos) ) )

			Aadd( aTail( aCols ), .F.)

			( clAlias )->( dbSkip() )

		EndDo

		DEFINE MSDIALOG oDlg TITLE "Solicitação de Aprovação" FROM 009,000 TO 035,120 OF oMainWnd

		oGet := MsNewGetDados():New(005,005,100,232,0,,,,,,,,,,oDlg,aHeader,aCols)
		oGet:obrowse:align:= CONTROL_ALIGN_ALLCLIENT
		oGet:nAt := oGet:OBROWSE:NAT := 1

		EnchoiceBar(oDlg, {|| If(len(aCols)>0,lPosicio:=.T.,lPosicio:=.F.), oDlg:End() },{|| oDlg:End() },,{} )

		ACTIVATE MSDIALOG oDlg CENTERED

	Else
		Help(" ",1, 'Help','Aprovação', "Não há aprovadores para o titulos selecionado.", 3, 0 )
	EndIf

	(clAlias)->(dbCloseArea())

	FWRestArea(aArea)

Return


/*/{Protheus.doc} GetUserEmailByLogin
    Retorna o e-mail de um usuário a partir do login (posição 3) usando o FWSFAllUsers().
@param cLogin, caracter, login a ser pesquisado (exemplo: "TOTVS-CARLOS")
@return cEmail, caracter, e-mail correspondente ou string vazia se não encontrado.
/*/

Static Function GetUserEmailByLogin(cLogin)
	Local aUsers := FWSFAllUsers()
	Local cEmail := ""
	Local nI

	For nI := 1 To Len(aUsers)
		If Upper(AllTrim(aUsers[nI][3])) == Upper(AllTrim(cLogin))
			cEmail := AllTrim(aUsers[nI][5])
			Exit
		EndIf
	Next nI

Return cEmail

/*/{Protheus.doc} GetUserEmailByLogin
    Retorna o e-mail de um usuário a partir do login (posição 3) usando o FWSFAllUsers().
@param cLogin, caracter, login a ser pesquisado (exemplo: "TOTVS-CARLOS")
@return cEmail, caracter, e-mail correspondente ou string vazia se não encontrado.
/*/

Static Function GetUserIDlByLogin(cLogin)
	Local aUsers := FWSFAllUsers()
	Local cID := ""
	Local nI

	For nI := 1 To Len(aUsers)
		If Upper(AllTrim(aUsers[nI][3])) == Upper(AllTrim(cLogin))
			cEmail := AllTrim(aUsers[nI][2])
			Exit
		EndIf
	Next nI

Return cID


//-------------------------------------------------------------------
/*/{Protheus.doc} NextNVL
Consulta qual proximo nivel de aprovação

@author 	Wanderley M Silva
@since 		27/03/2023
@history	07/08/2025,	Plinio Ribeiro,	Ajuste no retorno de Z12_APRNOM para Z12_APROVA
@version 	1.0
@type 		Static Function
/*/
//-------------------------------------------------------------------
Static Function NextNVL(cFilz12,cPrefixo,cTitulo,cParcela,cTipo,cForCli,cLoja,cOrigem,cFilOri)
	Local aArea		:= FWGetArea()
	Local cSql		:= ""
	Local clAlias	:= GetNextAlias()
	Local aRet      := {}

	cSql := " SELECT Z12_NIVEL, Z12_APROVA "
	cSql += " FROM " + RetSqlName("Z12") + " Z12 "
	cSql += " WHERE Z12_FILIAL = '" + cFilz12 + "' "
	cSql += "   AND Z12_PREFIX = '" + cPrefixo + "' "
	cSql += "   AND Z12_TITULO = '" + cTitulo + "' "
	cSql += "   AND Z12_PARCEL = '" + cParcela + "' "
	cSql += "   AND Z12_TIPO   = '" + cTipo + "' "
	cSql += "   AND Z12_CLIFOR = '" + cForCli + "' "
	cSql += "   AND Z12_LOJA   = '" + cLoja + "' "
	cSql += "   AND Z12_ORIGEM = '" + cOrigem + "' "
	cSql += "   AND Z12_FILORI = '" + cFilOri + "' "
	cSql += "   AND Z12_STATUS = 'P' "
	cSql += "   AND Z12.D_E_L_E_T_ = ' ' "
	cSql += " ORDER BY Z12_NIVEL "

	If Select(clAlias) > 0
		(clAlias)->(dbCloseArea())
	Endif

	dbUseArea(.T.,"TOPCONN",TcGenQry(,,cSql),clAlias,.T.,.T.)

	(clAlias)->(dbGoTop())

	If (clAlias)->(!Eof())

		aRet := {(clAlias)->Z12_NIVEL, (clAlias)->Z12_APROVA }

	EndIF

	(clAlias)->(dbCloseArea())

	FWRestArea(aArea)

Return(aRet)

//-------------------------------------------------------------------
/*/{Protheus.doc} AllApr
Retorna Todos Aprovadores

@author 	Wanderley M Silva
@since 		27/03/2023
@version 	1.0
@type 		Static Function
/*/
//-------------------------------------------------------------------
Static Function AllApr(cFilz12,cPrefixo,cTitulo,cParcela,cTipo,cForCli,cLoja,cOrigem,cFilOri,nTipo)
	Local aArea		:= FWGetArea()
	Local cSql		:= ""
	Local clAlias	:= GetNextAlias()
	Local aRet      := {}

	cSql := " SELECT Z12_APRNOM "
	cSql += " FROM " + RetSqlName("Z12") + " Z12 "
	cSql += " WHERE Z12_FILIAL = '" + cFilz12 + "' "
	cSql += "   AND Z12_PREFIX = '" + cPrefixo + "' "
	cSql += "   AND Z12_TITULO = '" + cTitulo + "' "
	cSql += "   AND Z12_PARCEL = '" + cParcela + "' "
	cSql += "   AND Z12_TIPO   = '" + cTipo + "' "
	cSql += "   AND Z12_CLIFOR = '" + cForCli + "' "
	cSql += "   AND Z12_LOJA   = '" + cLoja + "' "
	cSql += "   AND Z12_ORIGEM = '" + cOrigem + "' "
	cSql += "   AND Z12_FILORI = '" + cFilOri + "' "
	cSql += "   AND Z12.D_E_L_E_T_ = ' ' "
	cSql += " ORDER BY Z12_NIVEL "

	If Select(clAlias) > 0
		(clAlias)->(dbCloseArea())
	Endif

	dbUseArea(.T.,"TOPCONN",TcGenQry(,,cSql),clAlias,.T.,.T.)

	(clAlias)->(dbGoTop())

	While (clAlias)->(!Eof())

		AADD(aRet, ( clAlias )->Z12_APRNOM)
		IF UPPER(ALLTRIM(cUserName)) == UPPER(ALLTRIM(( clAlias )->Z12_APRNOM)) .AND. nTipo == 2
			EXIT
		ENDIF
		(clAlias)->(DbSkip())
	End

	(clAlias)->(dbCloseArea())

	FWRestArea(aArea)

Return(aRet)

//-------------------------------------------------------------------
/*/{Protheus.doc} fAnlAllR
Inicia o processo de análise de todos os títulos em sequência, um por um.
@type Static Function
@author Wanderley M Silva 
@since 04/08/2025
/*/
//-------------------------------------------------------------------
User Function fAnlAllR(cTempTable, oSay, oMarkBrowse)
	//--- Declaração de Variáveis ---
	Local nAction As Number
	Local _cTempTable  := cTempTable
	Local _oSay        := oSay
	Local _oMarkBrowse := oMarkBrowse

	//--- Inicialização de Variáveis ---
	nAction := 0

	DbSelectArea(cTempTable)
	(cTempTable)->(DbGoTop())

	If (cTempTable)->(!Eof())
		While !(cTempTable)->(Eof())

			// Chama a dialog e aguarda a ação do usuário
			nAction := sTelaAnl(2,_cTempTable)

			Do Case
			Case nAction == 1 // Aprovar
				AprovTits(_cTempTable, _oSay, _oMarkBrowse)

			Case nAction == 2 // Reprovar
				ReprvTits(_cTempTable, _oSay, _oMarkBrowse)

			Case nAction == 4 // Voltar (Cancelar)
				Exit // Sai do loop
			EndCase

			// Se o usuário cancelou, não pula para o próximo
			If nAction == 4
				Exit
			Endif

			(cTempTable)->(DbSkip())
		EndDo

		FWAlertSuccess("Fim da sequencia de análise.", "ZFINF051")

	Else
		FWAlertWarning("Nenhum título disponivel para análise.", "Atenção")
	Endif

	// Atualiza o browse principal ao final do processo
	_oMarkBrowse:Refresh()
	_oMarkBrowse:GoTop(.T.)
Return

//-------------------------------------------------------------------
/*/{Protheus.doc} fAnlSelR
Processa a análise apenas do título atualmente selecionado no browse.
@type Static Function
@author Wanderley M Silva 
@since 04/08/2025
/*/
//-------------------------------------------------------------------
User Function fAnlSelR(cTempTable, oSay, oMarkBrowse)
	//--- Declaração de Variáveis ---
	Local nAction As Number
	Local _cTempTable  := cTempTable
	Local _oSay        := oSay
	Local _oMarkBrowse := oMarkBrowse

	//--- Inicialização de Variáveis ---
	nAction := 0


	If (cTempTable)->(!Eof())
		nAction := sTelaAnl(1,_cTempTable)

		Do Case
		Case nAction == 1 // Aprovar
			AprovTits(_cTempTable, _oSay, _oMarkBrowse)
		Case nAction == 2 // Reprovar
			ReprvTits(_cTempTable, _oSay, _oMarkBrowse)
		EndCase

		_oMarkBrowse:Refresh()
		_oMarkBrowse:GoTop(.T.)
	Else
		FWAlertWarning("Nenhum título disponivel para análise.", "Atenção")
	Endif
Return

//-------------------------------------------------------------------
/*/{Protheus.doc} sTelaAnl
Exibe a dialog com os detalhes do título posicionado e retorna a ação do usuário.
@type Static Function
@author Wanderley M Silva 
@since 04/08/2025
@return nOpc, Number, 1=Aprovar, 2=Reprovar, 3=Próximo, 4=Voltar
/*/
//-------------------------------------------------------------------
Static Function sTelaAnl(nOpcApr,cTempTable)
	//--- Declaração de Variáveis ---
	Local oDlg, oFont, oBtn1, oBtn2, oBtn3, oBtnProx As Object
	Local _cAlias  As Character
	Local aSize    As Array
	Local cCriador As Character
	Local aArea    As Array
	Local nOpc     As Number
	Local _cTempTable  As Character

	//--- Inicialização de Variáveis ---
	_cAlias  := "SE1"
	aSize    := MSADVSIZE()
	cCriador := ""
	aArea    := GetArea()
	nOpc     := 3 // Padrão é "Próximo" caso o usuário feche a janela
	_cTempTable  := cTempTable

	dbSelectArea("SE1")
	SE1->(dbGoTo((_cTempTable)->E1_RECNO))


	DEFINE FONT oFont NAME "Arial" SIZE 0, -12

	DEFINE MSDIALOG oDlg TITLE "Detalhes do Título - SE1" FROM aSize[7], 0 TO aSize[6], aSize[5] PIXEL

	// COLUNA 1
	@ 010,010 SAY "Prefixo:"            OF oDlg PIXEL SIZE 70,10
	@ 010,090 GET (_cAlias)->E1_PREFIXO WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 025,010 SAY "Título:"             OF oDlg PIXEL SIZE 70,10
	@ 025,090 GET (_cAlias)->E1_NUM     WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 040,010 SAY "Parcela:"            OF oDlg PIXEL SIZE 70,10
	@ 040,090 GET (_cAlias)->E1_PARCELA WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 055,010 SAY "Tipo:"               OF oDlg PIXEL SIZE 70,10
	@ 055,090 GET (_cAlias)->E1_TIPO    WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 070,010 SAY "Cliente:"         OF oDlg PIXEL SIZE 70,10
	@ 070,090 GET (_cAlias)->E1_CLIENTE WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 085,010 SAY "Loja:"               OF oDlg PIXEL SIZE 70,10
	@ 085,090 GET (_cAlias)->E1_LOJA    WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 100,010 SAY "Nat Caoa:"           OF oDlg PIXEL SIZE 70,10
	@ 100,090 GET (_cAlias)->E1_NATUREZ WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 115,010 SAY "Natureza:"           OF oDlg PIXEL SIZE 70,10
	@ 115,090 GET (_cAlias)->E1_NATUREZ WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 130,010 SAY "Tipo Doc Caoa:"      OF oDlg PIXEL SIZE 70,10
	@ 130,090 GET (_cAlias)->E1_XTPSAP  WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 145,010 SAY "Moeda:"              OF oDlg PIXEL SIZE 70,10
	@ 145,090 GET STR((_cAlias)->E1_MOEDA,1)   WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 160,010 SAY "Status Aprov.:"      OF oDlg PIXEL SIZE 70,10
	@ 160,090 GET (_cAlias)->E1_XSTAPRO WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 175,010 SAY "Bloq. Pag Caoa:"     OF oDlg PIXEL SIZE 70,10
	@ 175,090 GET (_cAlias)->E1_XBLQREC WHEN .F. OF oDlg PIXEL SIZE 90,10

	// COLUNA 2
	@ 010,210 SAY "Nome:"               OF oDlg PIXEL SIZE 70,10
	@ 010,290 GET (_cAlias)->E1_NOMCLI  WHEN .F. OF oDlg PIXEL SIZE 200,10

	@ 025,210 SAY "Emissão:"            OF oDlg PIXEL SIZE 70,10
	@ 025,290 GET Dtoc((_cAlias)->E1_EMISSAO) WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 040,210 SAY "Vencimento:"         OF oDlg PIXEL SIZE 70,10
	@ 040,290 GET Dtoc((_cAlias)->E1_VENCTO) WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 055,210 SAY "Venc. Real:"         OF oDlg PIXEL SIZE 70,10
	@ 055,290 GET Dtoc((_cAlias)->E1_VENCREA) WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 070,210 SAY "Valor:"              OF oDlg PIXEL SIZE 70,10
	@ 070,290 GET Transform((_cAlias)->E1_VALOR,"@E 999,999.99") WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 085,210 SAY "Histórico:"          OF oDlg PIXEL SIZE 70,10
	@ 085,290 GET (_cAlias)->E1_HIST    WHEN .F. OF oDlg PIXEL SIZE 200,10

	@ 100,210 SAY "Obs/Just Usu:"       OF oDlg PIXEL SIZE 70,10
	@ 100,290 GET (_cAlias)->E1_XOBSJUT WHEN .F. OF oDlg PIXEL SIZE 250,40

	@ 145,210 SAY "Hist. Alçada:"       OF oDlg PIXEL SIZE 70,10
	@ 145,290 GET (_cAlias)->E1_XHISTAL WHEN .F. OF oDlg PIXEL SIZE 250,40

	cCriador := FWLeUserlg("E1_USERLGI")
	cCriador := cCriador + " - " + UsrRetName(cCriador)
	@ 190,210 SAY "Incluído por:"       OF oDlg PIXEL SIZE 70,10
	@ 190,290 GET cCriador  WHEN .F. OF oDlg PIXEL SIZE 200,10


	// BOTÕES COM A NOVA LÓGICA
	@ 240,050 BUTTON oBtn1 PROMPT "Aprovar"     SIZE 70, 12 PIXEL OF oDlg ACTION (nOpc := 1, oDlg:End())
	@ 240,140 BUTTON oBtn2 PROMPT "Reprovar"    SIZE 70, 12 PIXEL OF oDlg ACTION (nOpc := 2, oDlg:End())
	If nOpcApr == 2
		@ 240,230 BUTTON oBtnProx PROMPT "Próximo"  SIZE 70, 12 PIXEL OF oDlg ACTION (nOpc := 3, oDlg:End())
	EndIf
	@ 240,320 BUTTON oBtn4 PROMPT "Aprovadores" SIZE 70, 12 PIXEL OF oDlg ACTION ZFINAPRO(cTempTable,"SE1")
	@ 240,410 BUTTON oBtn3 PROMPT "Voltar"      SIZE 70, 12 PIXEL OF oDlg ACTION (nOpc := 4, oDlg:End())

	ACTIVATE MSDIALOG oDlg CENTERED
	RELEASE FONT oFont

	RestArea(aArea)

Return nOpc
