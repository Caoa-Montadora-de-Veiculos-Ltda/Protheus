#INCLUDE 'totvs.ch'
#INCLUDE 'FWMVCDEF.CH'
#INCLUDE 'RWMAKE.CH'
#INCLUDE 'FONT.CH'
#INCLUDE 'COLORS.CH'

//------------------------------------------------------------------
/*/{Protheus.doc} ZFINF050
Interface para Titulos pendentes de Aprovação  
@author 	Wanderley M Silva
@since 		27/03/2023
@version 	1.1
@history    05/08/2025; Wanderley M Silva; Adicionado Processa() para melhorar performance percebida na carga.
@history    03/12/2026; Joni (TOTVS); Chamado 001027 (MIT044): aprovar/reprovar reconfere, com a Z12 travada, se o título continua pendente para o usuário (transferência pontual de aprovador).
@type 		User function
/*/
//------------------------------------------------------------------- 
User Function ZFINF050()
	//--- Declaração de Variáveis ---
	Local aArea         As Array
	Local aColumns      As Array
	Local aSize			As Array
	Local bVisuaZ12     As CodeBlock
	Local bSair         As CodeBlock
	Local oDlgMrk		As Object
	//--- Inicialização de Variáveis ---
	aArea       := FwGetArea()
	aColumns    := {}
	aSize		:= MSADVSIZE()
	oDlgMrk		:= Nil

	Private aRotina     := {}
	Private oTempTable  := Nil
	Private cTempTable  := ""
	Private oMarkBrowse
	Private cMsg		:= ""
	
	aRotina := MenuDef()

	// Constrói a estrutura da tabela temporária ANTES de chamar o Processa()
	cTempTable := fBuildTmp(@oTempTable)

	// Constrói a estrutura das colunas do browse
	aColumns := fBuildColumns()
	
	// Define as ações dos botões
	bVisuaZ12 := {|| ZFINAPRO(cTempTable,"SE2")}
	bSair     := {|| oMarkBrowse:Deactivate(),oDlgMrk:End()}

	// Define a Dialog e o Browse, mas ainda não os ativa
	DEFINE MSDIALOG oDlgMrk TITLE "Titulos pendentes de Aprovação" PIXEL FROM aSize[7],0 To aSize[6],aSize[5] OF oMainWnd PIXEL
	
	oMarkBrowse := FWMarkBrowse():New()
	oMarkBrowse:SetAlias(cTempTable)
	oMarkBrowse:SetDescription('Aprovador Responsável :'+__cUserID+" - "+Substr(cUsuario,7,15))
	oMarkBrowse:DisableReport()
	oMarkBrowse:SetOwner(oDlgMrk)
	oMarkBrowse:SetTemporary(.T.)
	oMarkBrowse:SetColumns(aColumns)
	oMarkBrowse:SetMenuDef("ZFINF050") // Adicionado para usar o menu customizado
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
	
	FwRestArea( aArea )
Return

//------------------------------------------------------------------
/*/{Protheus.doc} fPopulaDados
Executa a query principal e popula a tabela temporária com os títulos
pendentes de aprovação.
@author 	Wanderley M Silva
@since 		05/08/2025
@version 	1.0
@type 		Static Function
/*/
//------------------------------------------------------------------- 
Static Function fPopulaDados()

	//--- Declaração de Variáveis ---
	Local aArea		As Array
	Local aUsrCache As Array   // Cache login->nome para evitar FWLeUserlg repetido
	Local cAliasTrb As Character
	Local cAprSubst As Character
	Local cCriador  As Character
	Local mSQL      As Character
	Local nCachePos As Number
	Local lAcao     As Logical

	//--- Inicialização de Variáveis ---
	aArea		:= FwGetArea()
	aUsrCache 	:= {}
	cAliasTrb 	:= GetNextAlias()
	cAprSubst 	:= U_AprSubst(__cUserID)
	cCriador  	:= ""
	lAcao     	:= .T.
	
	// Query otimizada: parte da Z12 (menor) e faz JOIN na SE2 aproveitando indice 1
	// SE2 indice 1: E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA
	mSQL := "SELECT SE2.E2_FILIAL, SE2.E2_FILORIG, SE2.E2_PREFIXO, SE2.E2_NUM, SE2.E2_PARCELA, SE2.E2_TIPO, SE2.E2_NATUREZ, SE2.E2_FORNECE, SE2.E2_LOJA, "
	mSQL += "   SE2.E2_NOMFOR, SE2.E2_EMISSAO, SE2.E2_VENCTO, SE2.E2_VALOR, SE2.E2_XANIVEL, SE2.E2_MOEDA, SE2.E2_TXMOEDA, Z12.Z12_FILIAL, SE2.E2_USERLGI, "
	mSQL += "   SE2.E2_USERLGA, SE2.R_E_C_N_O_ AS E2_RECNO, Z12.R_E_C_N_O_ AS Z12_RECNO "
	mSQL += " FROM " + RetSqlName("Z12") + " Z12 "
	mSQL += " INNER JOIN " + RetSqlName("SE2") + " SE2 "
	mSQL += "   ON  SE2.E2_FILIAL  = Z12.Z12_FILORI "
	mSQL += "   AND SE2.E2_PREFIXO = Z12.Z12_PREFIX "
	mSQL += "   AND SE2.E2_NUM     = Z12.Z12_TITULO "
	mSQL += "   AND SE2.E2_PARCELA = Z12.Z12_PARCEL "
	mSQL += "   AND SE2.E2_TIPO    = Z12.Z12_TIPO "
	mSQL += "   AND SE2.E2_FORNECE = Z12.Z12_CLIFOR "
	mSQL += "   AND SE2.E2_LOJA    = Z12.Z12_LOJA "
	mSQL += "   AND SE2.D_E_L_E_T_ = ' ' "
	mSQL += " WHERE Z12.Z12_STATUS = 'P' "
	If !Empty(cAprSubst)
		mSQL += "  AND ( Z12.Z12_APROVA IN (" + cAprSubst + ") OR Z12.Z12_APROVA = '"+__cUserID+"' )" 
	Else
		mSQL += "  AND Z12.Z12_APROVA = '"+__cUserID+"'"
	EndIf
	mSQL += "  AND Z12.Z12_NIVEL  = SE2.E2_XANIVEL "
	mSQL += "  AND Z12.D_E_L_E_T_ = ' ' "

	DbUseArea(.T.,"TOPCONN",TcGenQry(,,mSQL),cAliasTrb,.T.,.F.)
	DbSelectArea(cAliasTrb)
	(cAliasTrb)->(dbGoTop())

	DbSelectArea(cTempTable)
	(cTempTable)->( DbSetOrder(1) )
	(cTempTable)->( DbGoTop() )
	
	While ((cAliasTrb)->( !Eof() ))
		// Cache de usuários: evita dbGoTo+FWLeUserlg repetido para o mesmo login
		nCachePos := AScan(aUsrCache, {|x| x[1] == (cAliasTrb)->E2_USERLGI})
		If nCachePos > 0
			cCriador := aUsrCache[nCachePos][2]
		Else
			DbSelectArea("SE2")
			SE2->(dbGoTo((cAliasTrb)->E2_RECNO))	//PCCRFO - 24/08/2026 - Chamado 000807
			If SE2->(!Eof()) .And. SE2->(!Deleted()) 
				cCriador := FWLeUserlg('E2_USERLGI')
			Else
				cCriador := ""
			EndIf
			DbSelectArea(cAliasTrb)
			AAdd(aUsrCache, {(cAliasTrb)->E2_USERLGI, cCriador})
		EndIf
		DbSelectArea(cAliasTrb)
		If( RecLock(cTempTable, lAcao) )
			(cTempTable)->E2_FILIAL    := (cAliasTrb)->E2_FILIAL
			(cTempTable)->E2_FILORIG   := (cAliasTrb)->E2_FILORIG
			(cTempTable)->E2_FILZ12    := (cAliasTrb)->Z12_FILIAL
			(cTempTable)->E2_PREFIXO   := (cAliasTrb)->E2_PREFIXO
			(cTempTable)->E2_NUM       := (cAliasTrb)->E2_NUM
			(cTempTable)->E2_PARCELA   := (cAliasTrb)->E2_PARCELA
			(cTempTable)->E2_TIPO      := (cAliasTrb)->E2_TIPO
			(cTempTable)->E2_NATUREZ   := (cAliasTrb)->E2_NATUREZ
			(cTempTable)->E2_FORNECE   := (cAliasTrb)->E2_FORNECE
			(cTempTable)->E2_LOJA      := (cAliasTrb)->E2_LOJA
			(cTempTable)->E2_NOMFOR    := (cAliasTrb)->E2_NOMFOR
			(cTempTable)->E2_EMISSAO   := StoD((cAliasTrb)->E2_EMISSAO)
			(cTempTable)->E2_VENCTO    := StoD((cAliasTrb)->E2_VENCTO)
			(cTempTable)->E2_VALOR     := (cAliasTrb)->E2_VALOR
			(cTempTable)->E2_XANIVEL   := (cAliasTrb)->E2_XANIVEL
			(cTempTable)->E2_MOEDA     := (cAliasTrb)->E2_MOEDA      // Ajustado
			(cTempTable)->E2_TXMOEDA   := (cAliasTrb)->E2_TXMOEDA    // Ajustado
			(cTempTable)->E2_CRIADOR   := cCriador
			(cTempTable)->E2_RECNO     := (cAliasTrb)->E2_RECNO
			(cTempTable)->Z12_RECNO    := (cAliasTrb)->Z12_RECNO
			IF((cAliasTrb)->E2_MOEDA == 1)	//PCCRFO - 07/08/2026 - Alterado E2_TXMOEDA para E2_MOEDA
				(cTempTable)->VALORREL := (cAliasTrb)->E2_VALOR
			Else
				(cTempTable)->VALORREL := (cAliasTrb)->E2_VALOR * (cAliasTrb)->E2_TXMOEDA
			Endif
			(cTempTable)->(MsUnLock())
		EndIf
		(cAliasTrb)->(DbSkip())
	ENDDO
	
	(cAliasTrb)->(DBCLOSEAREA())

	FwRestArea(aArea)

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

	aAdd(aRotina,{'Analisar Todos',{||  U_fAnlAllP(cTempTable, oSay, oMarkBrowse) }  ,0,4,0,NIL})
	aAdd(aRotina,{'Analisar'      ,{||  U_fAnlSelP(cTempTable,oSay,oMarkBrowse) }  ,0,4,0,NIL})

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
	aAdd(aFields, { "E2_FILIAL"     , GetSx3Cache("E2_FILIAL"   ,"X3_TIPO"), GetSx3Cache("E2_FILIAL"    ,"X3_TAMANHO")   , GetSx3Cache("E2_FILIAL"      ,"X3_DECIMAL") })
	aAdd(aFields, { "E2_FILORIG"    , GetSx3Cache("E2_FILORIG"  ,"X3_TIPO"), GetSx3Cache("E2_FILORIG"   ,"X3_TAMANHO")   , GetSx3Cache("E2_FILORIG"     ,"X3_DECIMAL") })
	aAdd(aFields, { "E2_PREFIXO"    , GetSx3Cache("E2_PREFIXO"  ,"X3_TIPO"), GetSx3Cache("E2_PREFIXO"   ,"X3_TAMANHO")   , GetSx3Cache("E2_PREFIXO"     ,"X3_DECIMAL")  })
	aAdd(aFields, { "E2_NUM"        , GetSx3Cache("E2_NUM"      ,"X3_TIPO"), GetSx3Cache("E2_NUM"       ,"X3_TAMANHO")   , GetSx3Cache("E2_NUM"         ,"X3_DECIMAL")  })
	aAdd(aFields, { "E2_PARCELA"    , GetSx3Cache("E2_PARCELA"  ,"X3_TIPO"), GetSx3Cache("E2_PARCELA"   ,"X3_TAMANHO")   , GetSx3Cache("E2_PARCELA"     ,"X3_DECIMAL")  })
	aAdd(aFields, { "E2_TIPO"       , GetSx3Cache("E2_TIPO"     ,"X3_TIPO"), GetSx3Cache("E2_TIPO"      ,"X3_TAMANHO")   , GetSx3Cache("E2_TIPO"        ,"X3_DECIMAL")  })
	aAdd(aFields, { "E2_NATUREZ"    , GetSx3Cache("E2_NATUREZ"  ,"X3_TIPO"), GetSx3Cache("E2_NATUREZ"   ,"X3_TAMANHO")   , GetSx3Cache("E2_NATUREZ"     ,"X3_DECIMAL")  })
	aAdd(aFields, { "E2_FORNECE"    , GetSx3Cache("E2_FORNECE"  ,"X3_TIPO"), GetSx3Cache("E2_FORNECE"   ,"X3_TAMANHO")   , GetSx3Cache("E2_FORNECE"     ,"X3_DECIMAL")  })
	aAdd(aFields, { "E2_LOJA"       , GetSx3Cache("E2_LOJA"     ,"X3_TIPO"), GetSx3Cache("E2_LOJA"      ,"X3_TAMANHO")   , GetSx3Cache("E2_LOJA"        ,"X3_DECIMAL")  })
	aAdd(aFields, { "E2_NOMFOR"     , GetSx3Cache("E2_NOMFOR"   ,"X3_TIPO"), GetSx3Cache("E2_NOMFOR"    ,"X3_TAMANHO")   , GetSx3Cache("E2_NOMFOR"      ,"X3_DECIMAL")  })
	aAdd(aFields, { "E2_EMISSAO"    , "D"                                  , GetSx3Cache("E2_EMISSAO"   ,"X3_TAMANHO")   , GetSx3Cache("E2_EMISSAO"     ,"X3_DECIMAL")  })
	aAdd(aFields, { "E2_VENCTO "    , "D"                                  , GetSx3Cache("E2_VENCTO"    ,"X3_TAMANHO")   , GetSx3Cache("E2_VENCTO"      ,"X3_DECIMAL")  })
	aAdd(aFields, { "E2_VALOR"      , GetSx3Cache("E2_VALOR"    ,"X3_TIPO"), GetSx3Cache("E2_VALOR"     ,"X3_TAMANHO")   , GetSx3Cache("E2_VALOR"       ,"X3_DECIMAL")  })
	aAdd(aFields, { "E2_XANIVEL"    , GetSx3Cache("E2_XANIVEL"  ,"X3_TIPO"), GetSx3Cache("E2_XANIVEL"   ,"X3_TAMANHO")   , GetSx3Cache("E2_XANIVEL"     ,"X3_DECIMAL")  })
	aAdd(aFields, { "E2_MOEDA"      , GetSx3Cache("E2_MOEDA"    ,"X3_TIPO"), GetSx3Cache("E2_MOEDA"     ,"X3_TAMANHO")   , GetSx3Cache("E2_MOEDA"       ,"X3_DECIMAL")  })
	aAdd(aFields, { "E2_TXMOEDA"    , GetSx3Cache("E2_TXMOEDA"  ,"X3_TIPO"), GetSx3Cache("E2_TXMOEDA"   ,"X3_TAMANHO")   , GetSx3Cache("E2_TXMOEDA"     ,"X3_DECIMAL")  })
	aAdd(aFields, { "VALORREL"      , GetSx3Cache("E2_VALOR"    ,"X3_TIPO"), GetSx3Cache("E2_VALOR"     ,"X3_TAMANHO")   , GetSx3Cache("E2_VALOR"       ,"X3_DECIMAL")  })
	aAdd(aFields, { "E2_FILZ12"     , GetSx3Cache("E2_FILIAL"   ,"X3_TIPO"), GetSx3Cache("E2_FILIAL"    ,"X3_TAMANHO")   , GetSx3Cache("E2_FILIAL"      ,"X3_DECIMAL") })
	aAdd(aFields, { "E2_RECNO"      , "N", 10, 0 })
	aAdd(aFields, { "Z12_RECNO"		, "N", 10, 0 })
	aAdd(aFields, { "E2_CRIADOR"    , "C", 20, 0 })

	oTempTable:= FWTemporaryTable():New(cAliasTemp)
	oTemptable:SetFields( aFields )
	oTempTable:AddIndex("01", {"E2_FILIAL","E2_PREFIXO","E2_NUM","E2_PARCELA","E2_TIPO","E2_FORNECE","E2_LOJA"} )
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
	aAdd(aStruct, { "E2_FILIAL"     , GetSx3Cache("E2_FILIAL"   ,"X3_TIPO"), GetSx3Cache("E2_FILIAL"    ,"X3_TAMANHO")   , GetSx3Cache("E2_FILIAL"      ,"X3_DECIMAL") })
	aAdd(aStruct, { "E2_FILORIG"    , GetSx3Cache("E2_FILORIG"  ,"X3_TIPO"), GetSx3Cache("E2_FILORIG"   ,"X3_TAMANHO")   , GetSx3Cache("E2_FILORIG"     ,"X3_DECIMAL") })
	aAdd(aStruct, { "E2_PREFIXO"    , GetSx3Cache("E2_PREFIXO"  ,"X3_TIPO"), GetSx3Cache("E2_PREFIXO"   ,"X3_TAMANHO")   , GetSx3Cache("E2_PREFIXO"     ,"X3_DECIMAL")  })
	aAdd(aStruct, { "E2_NUM"        , GetSx3Cache("E2_NUM"      ,"X3_TIPO"), GetSx3Cache("E2_NUM"       ,"X3_TAMANHO")   , GetSx3Cache("E2_NUM"         ,"X3_DECIMAL")  })
	aAdd(aStruct, { "E2_PARCELA"    , GetSx3Cache("E2_PARCELA"  ,"X3_TIPO"), GetSx3Cache("E2_PARCELA"   ,"X3_TAMANHO")   , GetSx3Cache("E2_PARCELA"     ,"X3_DECIMAL")  })
	aAdd(aStruct, { "E2_TIPO"       , GetSx3Cache("E2_TIPO"     ,"X3_TIPO"), GetSx3Cache("E2_TIPO"      ,"X3_TAMANHO")   , GetSx3Cache("E2_TIPO"        ,"X3_DECIMAL")  })
	aAdd(aStruct, { "E2_NATUREZ"    , GetSx3Cache("E2_NATUREZ"  ,"X3_TIPO"), GetSx3Cache("E2_NATUREZ"   ,"X3_TAMANHO")   , GetSx3Cache("E2_NATUREZ"     ,"X3_DECIMAL")  })
	aAdd(aStruct, { "E2_FORNECE"    , GetSx3Cache("E2_FORNECE"  ,"X3_TIPO"), GetSx3Cache("E2_FORNECE"   ,"X3_TAMANHO")   , GetSx3Cache("E2_FORNECE"     ,"X3_DECIMAL")  })
	aAdd(aStruct, { "E2_LOJA"       , GetSx3Cache("E2_LOJA"     ,"X3_TIPO"), GetSx3Cache("E2_LOJA"      ,"X3_TAMANHO")   , GetSx3Cache("E2_LOJA"        ,"X3_DECIMAL")  })
	aAdd(aStruct, { "E2_NOMFOR"     , GetSx3Cache("E2_NOMFOR"   ,"X3_TIPO"), GetSx3Cache("E2_NOMFOR"    ,"X3_TAMANHO")   , GetSx3Cache("E2_NOMFOR"      ,"X3_DECIMAL")  })
	aAdd(aStruct, { "E2_EMISSAO"    , "D"                                  , GetSx3Cache("E2_EMISSAO"   ,"X3_TAMANHO")   , GetSx3Cache("E2_EMISSAO"     ,"X3_DECIMAL")  })
	aAdd(aStruct, { "E2_VENCTO "    , "D"                                  , GetSx3Cache("E2_VENCTO"    ,"X3_TAMANHO")   , GetSx3Cache("E2_VENCTO"      ,"X3_DECIMAL")  })
	aAdd(aStruct, { "E2_VALOR"      , GetSx3Cache("E2_VALOR"    ,"X3_TIPO"), GetSx3Cache("E2_VALOR"     ,"X3_TAMANHO")   , GetSx3Cache("E2_VALOR"       ,"X3_DECIMAL")  })
	aAdd(aStruct, { "E2_XANIVEL"    , GetSx3Cache("E2_XANIVEL"  ,"X3_TIPO"), GetSx3Cache("E2_XANIVEL"   ,"X3_TAMANHO")   , GetSx3Cache("E2_XANIVEL"     ,"X3_DECIMAL")  })
	aAdd(aStruct, { "E2_MOEDA"      , GetSx3Cache("E2_MOEDA"    ,"X3_TIPO"), GetSx3Cache("E2_MOEDA"     ,"X3_TAMANHO")   , GetSx3Cache("E2_MOEDA"       ,"X3_DECIMAL")  })
	aAdd(aStruct, { "E2_TXMOEDA"    , GetSx3Cache("E2_TXMOEDA"  ,"X3_TIPO"), GetSx3Cache("E2_TXMOEDA"   ,"X3_TAMANHO")   , GetSx3Cache("E2_TXMOEDA"     ,"X3_DECIMAL")  })
	aAdd(aStruct, { "VALORREL"      , GetSx3Cache("E2_VALOR"    ,"X3_TIPO"), GetSx3Cache("E2_VALOR"     ,"X3_TAMANHO")   , GetSx3Cache("E2_VALOR"       ,"X3_DECIMAL")  })
	aAdd(aStruct, { "E2_FILZ12"     , GetSx3Cache("E2_FILIAL"   ,"X3_TIPO"), GetSx3Cache("E2_FILIAL"    ,"X3_TAMANHO")   , GetSx3Cache("E2_FILIAL"      ,"X3_DECIMAL") })
	aAdd(aStruct, { "E2_RECNO"      , "N", 10, 0 })
	aAdd(aStruct, { "Z12_RECNO"     , "N", 10, 0 })
	aAdd(aStruct, { "E2_CRIADOR"    , "C", 20, 0 })

	For nX := 2 To Len(aStruct)
		AAdd(aColumns,FWBrwColumn():New())
		aColumns[Len(aColumns)]:SetData( &("{||"+aStruct[nX][1]+"}") )
		aColumns[Len(aColumns)]:SetTitle(RetTitle(aStruct[nX][1]))
		aColumns[Len(aColumns)]:SetSize(aStruct[nX][3])
		aColumns[Len(aColumns)]:SetDecimal(aStruct[nX][4])
		IF(aStruct[nX][1]=="VALORREL")
			aColumns[Len(aColumns)]:SetPicture(PesqPict("SE2","E2_VALOR"))
			aColumns[Len(aColumns)]:SetTitle(RetTitle("E2_VALOR"))
		ElseIf (aStruct[nX][1]=="E2_CRIADOR")
			aColumns[Len(aColumns)]:SetPicture("@!")
			aColumns[Len(aColumns)]:SetTitle("Criador")
		ElseIf (aStruct[nX][1]=="E2_RECNO")
			aColumns[Len(aColumns)]:SetTitle("E2_RECNO")
		ElseIf (aStruct[nX][1]=="Z12_RECNO")
			aColumns[Len(aColumns)]:SetTitle("Z12_RECNO")
		ElseIf (aStruct[nX][1]=="E2_FILZ12")
			aColumns[Len(aColumns)]:SetPicture(PesqPict("SE2","E2_FILIAL"))
			aColumns[Len(aColumns)]:SetTitle("FILIAL ORIG")
		Else
			aColumns[Len(aColumns)]:SetPicture(PesqPict("SE2",aStruct[nX][1]))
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
	Local cOrigem   := "SE2"
	Local aAprovs := AllApr((cCabAlias)->E2_FILZ12,(cCabAlias)->E2_PREFIXO,(cCabAlias)->E2_NUM,(cCabAlias)->E2_PARCELA,(cCabAlias)->E2_TIPO,(cCabAlias)->E2_FORNECE,(cCabAlias)->E2_LOJA,cOrigem,(cCabAlias)->E2_FILIAL,1)

	lAprOK    := AprovZ12((cCabAlias)->Z12_RECNO)

	//Chamado 001027 (MIT044): o título pode ter sido transferido a outro aprovador (ou analisado) depois que a tela foi aberta
	If !lAprOK
		FWAlertWarning("O título " + AllTrim((cCabAlias)->E2_PREFIXO) + "/" + AllTrim((cCabAlias)->E2_NUM) + "/" + AllTrim((cCabAlias)->E2_PARCELA) + ;
			" não está mais pendente para você: foi transferido para outro aprovador ou já foi analisado. Nada foi gravado e ele sai da sua lista.", "ZFINF050")
		Reclock( cCabAlias , .F. )
		(cCabAlias)->(DbDelete())
		(cCabAlias)->(MsUnlock())
		Return Nil
	EndIf

	nCountZ12 := fTotZ12((cCabAlias)->E2_FILZ12,(cCabAlias)->E2_PREFIXO,(cCabAlias)->E2_NUM,(cCabAlias)->E2_PARCELA,(cCabAlias)->E2_TIPO,(cCabAlias)->E2_FORNECE,(cCabAlias)->E2_LOJA,cOrigem,(cCabAlias)->E2_FILIAL)
	nCountNVL := fTNVZ12((cCabAlias)->E2_FILZ12,(cCabAlias)->E2_PREFIXO,(cCabAlias)->E2_NUM,(cCabAlias)->E2_PARCELA,(cCabAlias)->E2_TIPO,(cCabAlias)->E2_FORNECE,(cCabAlias)->E2_LOJA,cOrigem,(cCabAlias)->E2_XANIVEL,(cCabAlias)->E2_FILIAL)
	
	if(nCountZ12==0)
		SE2->(DbSetOrder(1)) //-- E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA
		If SE2->(DbSeek((cCabAlias)->(E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA)))
			
			Reclock( "SE2" , .F. )
				SE2->E2_XSTAPRO := "A" //IIF(Alltrim((cCabAlias)->E2_TIPO) == "PA",IIF(fVldMovPa((cCabAlias)->E2_FILIAL,(cCabAlias)->E2_PREFIXO,(cCabAlias)->E2_NUM,(cCabAlias)->E2_PARCELA,(cCabAlias)->E2_TIPO,(cCabAlias)->E2_FORNECE,(cCabAlias)->E2_LOJA),"A","B"),"A")
				SE2->E2_XBLOCKP := IIf(Posicione("SA2",1,xFilial("SA2")+(cCabAlias)->(E2_FORNECE+E2_LOJA),"A2_XMSBLOQ")=="1","B"," ") //PCCRFO - 15/09/2026 - Bloqueio Administrativo (ID 006)
				SE2->E2_XDTAPRO := dDataBase
				//SE2->E2_XUAPROV := __cUserID
				SE2->E2_XVLRORI := (cCabAlias)->VALORREL
				cMsg := SE2->E2_XHISTAL 																+ CRLF 
				cMsg += " APROVAÇÃO - TITULO MANUAL - Data: " + DTOC(dDataBase)
				cMsg += " - Hora:" + TIME() + " - Usuario: " + Substr(cUsuario,7,15) 					+ CRLF
				cMsg += " Valor: "+AllTrim(TransForm((cCabAlias)->VALORREL,PesqPict("SE2","E2_VALOR"))) + CRLF
				cMsg += " Status: APROVADO "  															+ CRLF
				cMsg += " ------------------------------------------------------------ "  				+ CRLF
				SE2->E2_XHISTAL := cMsg
			SE2->(MsUnlock())

			FMailAprRep(cCodUser,1,aAprovs)

		Endif
	Endif

	IF(nCountNVL==0)

		SE2->(DbSetOrder(1)) //-- E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA
		If SE2->(DbSeek((cCabAlias)->(E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA)))
			aNextInfo := NextNVL((cCabAlias)->E2_FILZ12,(cCabAlias)->E2_PREFIXO,(cCabAlias)->E2_NUM,(cCabAlias)->E2_PARCELA,(cCabAlias)->E2_TIPO,(cCabAlias)->E2_FORNECE,(cCabAlias)->E2_LOJA,cOrigem,(cCabAlias)->E2_FILIAL)
			If !EMPTY(aNextInfo)
				Reclock( "SE2" , .F. )
				SE2->E2_XANIVEL := aNextInfo[1]
				SE2->E2_XUAPROV := aNextInfo[2]
				cMsg := SE2->E2_XHISTAL + CRLF
				//PCCRFO - 24/08/2026 - Chamado 000807
				cMsg += " Aprovado por:"+__cUserID+"-"+UsrRetName(__cUserID)+" - Data: "+DTOC(dDataBase)+" - Hora:"+Time()	+ CRLF
				cMsg += " ------------------------------------------------------------ "									+ CRLF
				cMsg += " Proximo Aprovador:"+aNextInfo[2]+"-"+UsrRetName(aNextInfo[2])+" Status: AGUARDANDO APROVAÇÃO " 	+ CRLF
				cMsg += " ------------------------------------------------------------ "									+ CRLF
				SE2->E2_XHISTAL := cMsg
				SE2->(MsUnlock())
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
		//FWAlertSuccess("Titulos Aprovados com Sucesso", "ZFINF050")
		//oBrowse:Refresh()
		//oBrowse:GoTop(.T.)
	Else
		FWAlertWarning("Nenhum título foi aprovado", "ZFINF050")
	EndIf

Return Nil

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

	Local aArea		:= FwGetArea()
	Local cAliasTrb := GetNextAlias()
	Local mSQL 		:= ""
	Local nZ12Count := 0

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

	FwRestArea(aArea)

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

	Local aArea		:= FwGetArea()
	Local cAliasTrb := GetNextAlias()
	Local mSQL 		:= ""
	Local nZ12Count := 0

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

	FwRestArea(aArea)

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

	IF FWAlertYesNo("Confirma reprovação do Títulos selecionados? Sim / Não", "ZFINF050")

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
	Local cOrigem  := "SE2"
	Local lAprOK   := .F.
	Local aAprovs := AllApr((cCabAlias)->E2_FILZ12,(cCabAlias)->E2_PREFIXO,(cCabAlias)->E2_NUM,(cCabAlias)->E2_PARCELA,(cCabAlias)->E2_TIPO,(cCabAlias)->E2_FORNECE,(cCabAlias)->E2_LOJA,cOrigem,(cCabAlias)->E2_FILIAL,2)

	//Chamado 001027 (MIT044): o título pode ter sido transferido a outro aprovador (ou analisado) depois que a tela foi aberta
	If !ReprvZ12((cCabAlias)->Z12_RECNO)
		FWAlertWarning("O título " + AllTrim((cCabAlias)->E2_PREFIXO) + "/" + AllTrim((cCabAlias)->E2_NUM) + "/" + AllTrim((cCabAlias)->E2_PARCELA) + ;
			" não está mais pendente para você: foi transferido para outro aprovador ou já foi analisado. Nada foi gravado e ele sai da sua lista.", "ZFINF050")
		Reclock( cCabAlias , .F. )
		(cCabAlias)->(DbDelete())
		(cCabAlias)->(MsUnlock())
		Return Nil
	EndIf
	SE2->(DbSetOrder(1)) //-- E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA
	If SE2->(DbSeek((cCabAlias)->E2_FILIAL+(cCabAlias)->(E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA)))
		Reclock( "SE2" , .F. )

		SE2->E2_XDTREPR := dDataBase
		SE2->E2_XSTAPRO := "R"
		cMsg := SE2->E2_XHISTAL + CRLF 	+ " REPROVADO - TITULO MANUAL - Data: " + DTOC(dDATABASE)
		cMsg +=	" - Hora:" + TIME() 	+ " - Usuario: "+Substr(cUsuario,7,15) 						+ CRLF
		cMsg +=	" Valor: " + AllTrim(TransForm((cCabAlias)->VALORREL,PesqPict("SE2","E2_VALOR"))) 	+ CRLF
		cMsg += " Status: REPROVADO "																+ CRLF
		cMsg += " ------------------------------------------------------------ "  					+ CRLF
		SE2->E2_XHISTAL := cMsg

		SE2->E2_XOBSREP := SE2->E2_XOBSREP + cMGetTXT + CRLF
		if(SE2->E2_XVLRORI == 0)
			SE2->E2_XVLRORI := (cCabAlias)->VALORREL
		Endif
		SE2->(MsUnlock())

		FMailAprRep(cCodUser,2,aAprovs)

		lAprOK := .T.

		Reclock( cCabAlias , .F. )
		(cCabAlias)->(DbDelete())
		(cCabAlias)->(MsUnlock())

	Endif

	IF lAprOK
		FWAlertSuccess("Titulos Reprovados com Sucesso", "ZFINF050")
		//oBrowse:Refresh()
		//oBrowse:GoTop(.T.)
	Else
		FWAlertWarning("Nenhum título foi reprovado", "ZFINF050")
	EndIf

Return Nil

//------------------------------------------------------------------
/*/{Protheus.doc} FMailAprRep
Envio de Email de Aprovado/Reprovado
@author 	Wanderley M Silva
@since 		27/03/2023
@history	24/08/2024,	Plinio Ribeiro,	Chamado 000807
@version 	1.0
@type 		Static Function
/*/
//------------------------------------------------------------------- 
STATIC Function FMailAprRep(cUser,nType,aAprovs)

	Local cCC       := ""
	Local cCorpo    := ""
	Local cObsMail  := ""
	Local cTipo     := IIF(nType==1,"APROVACAO","REPROVACAO")
	Local cAssunto  := "[WF INTERNO CAOA] "+cTipo+" DE TITULO AP MANUAL Nro."+Alltrim(SE2->E2_NUM)
	Local cCriador  := SE2->(FWLeUserlg("E2_USERLGI"))
	Local cGrpCaoa  := SuperGetMV( "CMV_GRPWFL" ,,"")

	Local cIdCriador:= GetUserIDlByLogin(cCriador)

	Local cPara     := AllTrim(UsrRetMail(cIdCriador))
	Local cNomeUser := AllTrim(UsrRetName(cIdCriador))
	Local cMailSup  := ""
	Local nI        := 0

	Local aSuperior := FWSFUsrSup(cIdCriador)

	If !Empty(aSuperior)
		cMailSup  := FWSFAllUsers({aSuperior[1]})[1,5]
	EndIf

	If !Empty(cMailSup)
		cPara	+= ";" + AllTrim(cMailSup)
	EndIf

	For nI := 1 To Len(aAprovs)
		cCC += GetUserEmailByLogin(aAprovs[nI]) + ";"
	Next

	If !Empty(cGrpCaoa)
		cCC += AllTrim(cGrpCaoa) + ";"
	EndIf

	cSubst:= U_GetSubst(cUser)

	If !Empty(cSubst)
		cCC += AllTrim(UsrRetMail(cSubst)) + ";"
	EndIf

	If Right(cCC,1) == ";"
		cCC := Left(cCC,Len(cCC)-1)
	EndIf

	cCorpo := "Olá, "+ cNomeUser +" <br>"
	cCorpo += "<br>"
	cCorpo += IIF(nType==1,"Aprovação","Reprovação")+" de título manual AP, o qual foi submetido a análise de gestores!<br>"
	cCorpo += "<br>"
	cCorpo += "Informações do título AP manual: <br><br>"

	cCorpo := "<table border='1' cellspacing='0' cellpadding='4' style='border-collapse:collapse;font-family:Arial;font-size:12px;'>"

	cCorpo += "<tr><td><b>Empresa do grupo</b></td><td>" + SE2->E2_FILIAL + "</td></tr>"
	cCorpo += "<tr><td><b>Filial</b></td><td>" + SE2->E2_FILORIG + "</td></tr>"
	cCorpo += "<tr><td><b>Número do registro AP</b></td><td>" + SE2->E2_NUM + "</td></tr>"
	cCorpo += "<tr><td><b>Parcela AP</b></td><td>" + SE2->E2_PARCELA + "</td></tr>"
	cCorpo += "<tr><td><b>Código do fornecedor</b></td><td>" + SE2->E2_FORNECE + "</td></tr>"
	cCorpo += "<tr><td><b>Loja do fornecedor</b></td><td>" + SE2->E2_LOJA + "</td></tr>"
	cCorpo += "<tr><td><b>Nome do fornecedor</b></td><td>" + SE2->E2_NOMFOR + "</td></tr>"
	cCorpo += "<tr><td><b>Emissão</b></td><td>" + Dtoc(SE2->E2_EMISSAO) + "</td></tr>"
	cCorpo += "<tr><td><b>Vencimento</b></td><td>" + Dtoc(SE2->E2_VENCTO) + "</td></tr>"
	cCorpo += "<tr><td><b>Vencimento real</b></td><td>" + Dtoc(SE2->E2_VENCREA) + "</td></tr>"
	cCorpo += "<tr><td><b>Valor</b></td><td>" + AllTrim(Transform(SE2->E2_VALOR, PesqPict("SE2", "E2_VALOR"))) + "</td></tr>"
	cCorpo += "<tr><td><b>Tipo Protheus</b></td><td>" + SE2->E2_TIPO + "</td></tr>"
	cCorpo += "<tr><td><b>Tipo CAOA</b></td><td>" + SE2->E2_XTPSAP + "</td></tr>"
	cCorpo += "<tr><td><b>Natureza financeiro</b></td><td>" + SE2->E2_NATUREZ + "</td></tr>"
	cCorpo += "<tr><td><b>Natureza CAOA</b></td><td>" + SE2->E2_XTNATUR + "</td></tr>"
	cCorpo += "<tr><td><b>Histórico de inclusão CAOA</b></td><td>" + SE2->E2_HIST + "</td></tr>"
	cCorpo += "<tr><td><b>Observações e justificativas </b></td><td>" + SE2->E2_XOBSJUT + "</td></tr>"
	If nType == 2
		cCorpo += "<tr><td><b>Observações Reprovação </b></td><td>" + SE2->E2_XOBSREP + "</td></tr>"
	EndIf
	cCorpo += "<tr><td><b>Historico de Alçadas </b></td><td>" + SE2->E2_XHISTAL + "</td></tr>"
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
@history	24/08/2024,	Plinio Ribeiro,	Chamado 000807
@version 	1.0
@type 		Static Function
/*/
//------------------------------------------------------------------- 
STATIC Function FMailNext(cUser)

	Local cCC       := ""
	Local cCorpo    := ""
	Local cObsMail  := ""
	Local cAssunto  := "[WF INTERNO CAOA] TITULO AP MANUAL AGUARDANDO ANALISE Nro."+Alltrim(SE2->E2_NUM)
	Local cCriador  := SE2->(FWLeUserlg("E2_USERLGI"))
	Local cGrpCaoa  := SuperGetMV( "CMV_GRPWFL" ,,"")

	Local cIdCriador:= GetUserIDlByLogin(cCriador)

	Local cPara     := AllTrim(UsrRetMail(cUser))
	Local cNomeUser := AllTrim(UsrRetName(cUser))
	Local cMailSup  := ""

	Local aSuperior := FWSFUsrSup(cIdCriador)

	cCC := AllTrim(UsrRetMail(cIdCriador))

	If !Empty(aSuperior)
		cMailSup  := FWSFAllUsers({aSuperior[1]})[1,5]
	EndIf

	If !Empty(cMailSup)
		cCC += ";"+AllTrim(cMailSup)
	EndIf

	cSubst:= U_GetSubst(cUser)

	If !Empty(cSubst)
		cCC += ";"+AllTrim(UsrRetMail(cSubst))
	EndIf

	If !Empty(cGrpCaoa)
		cCC += ";"+AllTrim(cGrpCaoa)
	EndIf

	cCorpo := "Olá, "+ cNomeUser +" <br>"
	cCorpo += "<br>"
	cCorpo += "Título manual AP aguardando análise de gestores!<br>"
	cCorpo += "<br>"
	cCorpo += "Informações do título AP manual: <br><br>"

	cCorpo := "<table border='1' cellspacing='0' cellpadding='4' style='border-collapse:collapse;font-family:Arial;font-size:12px;'>"

	cCorpo += "<tr><td><b>Empresa do grupo</b></td><td>" + SE2->E2_FILIAL + "</td></tr>"
	cCorpo += "<tr><td><b>Filial</b></td><td>" + SE2->E2_FILORIG + "</td></tr>"
	cCorpo += "<tr><td><b>Número do registro AP</b></td><td>" + SE2->E2_NUM + "</td></tr>"
	cCorpo += "<tr><td><b>Parcela AP</b></td><td>" + SE2->E2_PARCELA + "</td></tr>"
	cCorpo += "<tr><td><b>Código do fornecedor</b></td><td>" + SE2->E2_FORNECE + "</td></tr>"
	cCorpo += "<tr><td><b>Loja do fornecedor</b></td><td>" + SE2->E2_LOJA + "</td></tr>"
	cCorpo += "<tr><td><b>Nome do fornecedor</b></td><td>" + SE2->E2_NOMFOR + "</td></tr>"
	cCorpo += "<tr><td><b>Emissão</b></td><td>" + Dtoc(SE2->E2_EMISSAO) + "</td></tr>"
	cCorpo += "<tr><td><b>Vencimento</b></td><td>" + Dtoc(SE2->E2_VENCTO) + "</td></tr>"
	cCorpo += "<tr><td><b>Vencimento real</b></td><td>" + Dtoc(SE2->E2_VENCREA) + "</td></tr>"
	cCorpo += "<tr><td><b>Valor</b></td><td>" + AllTrim(Transform(SE2->E2_VALOR, PesqPict("SE2", "E2_VALOR"))) + "</td></tr>"
	cCorpo += "<tr><td><b>Tipo Protheus</b></td><td>" + SE2->E2_TIPO + "</td></tr>"
	cCorpo += "<tr><td><b>Tipo CAOA</b></td><td>" + SE2->E2_XTPSAP + "</td></tr>"
	cCorpo += "<tr><td><b>Natureza financeiro</b></td><td>" + SE2->E2_NATUREZ + "</td></tr>"
	cCorpo += "<tr><td><b>Natureza CAOA</b></td><td>" + SE2->E2_XTNATUR + "</td></tr>"
	cCorpo += "<tr><td><b>Histórico de inclusão CAOA</b></td><td>" + SE2->E2_HIST + "</td></tr>"
	cCorpo += "<tr><td><b>Observações e justificativas </b></td><td>" + SE2->E2_XOBSJUT + "</td></tr>"
	cCorpo += "<tr><td><b>Historico de Alçadas </b></td><td>" + SE2->E2_XHISTAL + "</td></tr>"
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
		ZFINFAPR((cCabAlias)->E2_FILZ12,(cCabAlias)->E2_PREFIXO,(cCabAlias)->E2_NUM,(cCabAlias)->E2_PARCELA,(cCabAlias)->E2_TIPO,(cCabAlias)->E2_FORNECE,(cCabAlias)->E2_LOJA,cOrigem,(cCabAlias)->E2_FILIAL)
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
	Local cStatus       :=""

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

	If (clAlias)->(! Eof())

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

		//oDlg:aControls[Len(oDlg:aControls)]:cCaption    := "Solicitação de Aprovação"
		//oDlg:aControls[Len(oDlg:aControls)]:cTitle 	    := "Solicitação de Aprovação"

		ACTIVATE MSDIALOG oDlg CENTERED

	Else
		Help(" ",1, 'Help','Aprovação', "Não há aprovadores para o titulos selecionado.", 3, 0 )
	EndIf

	(clAlias)->(dbCloseArea())

	FWRestArea(aArea)

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} fVldMovPa
Valida se o PA ja tem movimento bancario para atualização do status no financeiro
PA Gerados na rotina MATA121 por regra de negocio personalizada não tem dados de banco e nem movimento bancario

@author 	Wanderley M Silva
@since 		27/03/2023
@history 	20/08/2026,	Plinio Ribeiro,	Removido (Chamado 000807)
@version 	1.0
@type 		Static Function
/*/
//-------------------------------------------------------------------
/*
Static Function fVldMovPa(_cFlial,_cPREFIXO,_cNUM,_cPARCELA,_cTIPO,_cFORCLI,_cLOJA)

	Local lRet := .F.

	SE5->(DbSetOrder(7)) // Prefixo + Titulo + Parcela + E5_TIPO+Cli/For + Loja + Sequencia
	If SE5->(DbSeek(_cFlial+_cPREFIXO+_cNUM+_cPARCELA+_cTIPO+_cFORCLI+_cLOJA))
		lRet :=.T.
	Endif

Return lRet
*/


/*/{Protheus.doc} GetUserEmailByLogin
    Retorna o e-mail de um usuário a partir do login (posição 3) usando o FWSFAllUsers().
@param cLogin, caracter, login a ser pesquisado (exemplo: "TOTVS-CARLOS")
@return cEmail, caracter, e-mail correspondente ou string vazia se não encontrado.
/*/
Static Function GetUserEmailByLogin(cLogin)

	Local aUsers 	:= FWSFAllUsers()
	Local cEmail 	:= ""
	Local nI		:= 0

	For nI := 1 To Len(aUsers)
		If Upper(AllTrim(aUsers[nI][3])) == Upper(AllTrim(cLogin))
			cEmail := AllTrim(aUsers[nI][5])
			Exit
		EndIf
	Next nI

Return cEmail


/*/{Protheus.doc} GetUserIDlByLogin
    Retorna o ID de um usuário a partir do login (posição 3) usando o FWSFAllUsers().
@param cLogin, caracter, login a ser pesquisado (exemplo: "TOTVS-CARLOS")
@return cEmail, caracter, e-mail correspondente ou string vazia se não encontrado.
/*/
Static Function GetUserIDlByLogin(cLogin)

	Local aUsers	:= FWSFAllUsers()
	Local cID 		:= ""
	Local nI		:= 0

	For nI := 1 To Len(aUsers)
		If Upper(AllTrim(aUsers[nI][3])) == Upper(AllTrim(cLogin))
			cID := AllTrim(aUsers[nI][2])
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
	Local clAlias	:= GetNextAlias()
	Local cSql		:= ""
	Local aRet      := {}

	cSql := " SELECT Z12_NIVEL,Z12_APROVA "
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

		aRet := {( clAlias )->Z12_NIVEL,( clAlias )->Z12_APROVA}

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
	Local clAlias	:= GetNextAlias()
	Local cSql		:= ""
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
/*/{Protheus.doc} fAnlAllP
Inicia o processo de análise de todos os títulos em sequência, um por um.
@type User Function
@author Wanderley M Silva 
@since 04/08/2025
/*/
//-------------------------------------------------------------------
User Function fAnlAllP(cTempTable, oSay, oMarkBrowse)

	//--- Declaração de Variáveis ---
	Local aArea			As Array
	Local nAction 		As Number
	Local _cTempTable  	:= cTempTable
	Local _oSay        	:= oSay
	Local _oMarkBrowse 	:= oMarkBrowse

	//--- Inicialização de Variáveis ---
	aArea 	:= FwGetArea()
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

		FWAlertSuccess("Fim da sequencia de análise.", "ZFINF050")

	Else
		FWAlertWarning("Nenhum título disponivel para análise.", "Atenção")
	EndIf

	// Atualiza o browse principal ao final do processo
	_oMarkBrowse:Refresh()
	_oMarkBrowse:GoTop(.T.)

	FwRestArea(aArea)

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} fAnlSelP
Processa a análise apenas do título atualmente selecionado no browse.
@type User Function
@author Wanderley M Silva 
@since 04/08/2025
/*/
//-------------------------------------------------------------------
User Function fAnlSelP(cTempTable, oSay, oMarkBrowse)

	//--- Declaração de Variáveis ---
	Local _cTempTable  	:= cTempTable
	Local _oSay        	:= oSay
	Local _oMarkBrowse 	:= oMarkBrowse
	Local nAction 		:= 0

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
	EndIf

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
	Local aArea			As Array
	Local aSize			As Array
	Local _cAlias		As Character
	Local _cTempTable 	As Character
	Local cCriador 		As Character
	Local nOpc			As Number
	Local oDlg			As Object
	Local oFont			As Object
	Local oBtn1			As Object
	Local oBtn2			As Object
	Local oBtn3			As Object 
	Local oBtnProx 		As Object

	//--- Inicialização de Variáveis ---
	aArea    	:= FwGetArea()
	aSize    	:= MSADVSIZE()
	_cAlias  	:= "SE2"
	_cTempTable := cTempTable
	cCriador 	:= ""
	nOpc     	:= 3 // Padrão é "Próximo" caso o usuário feche a janela

	dbSelectArea("SE2")
	SE2->(dbGoTo((_cTempTable)->E2_RECNO))

	DEFINE FONT oFont NAME "Arial" SIZE 0, -12
	DEFINE MSDIALOG oDlg TITLE "Detalhes do Título - SE2" FROM aSize[7], 0 TO aSize[6], aSize[5] PIXEL

	// COLUNA 1
	@ 010,010 SAY "Prefixo:"            OF oDlg PIXEL SIZE 70,10
	@ 010,090 GET (_cAlias)->E2_PREFIXO WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 025,010 SAY "Título:"             OF oDlg PIXEL SIZE 70,10
	@ 025,090 GET (_cAlias)->E2_NUM     WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 040,010 SAY "Parcela:"            OF oDlg PIXEL SIZE 70,10
	@ 040,090 GET (_cAlias)->E2_PARCELA WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 055,010 SAY "Tipo:"               OF oDlg PIXEL SIZE 70,10
	@ 055,090 GET (_cAlias)->E2_TIPO    WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 070,010 SAY "Fornecedor:"         OF oDlg PIXEL SIZE 70,10
	@ 070,090 GET (_cAlias)->E2_FORNECE WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 085,010 SAY "Loja:"               OF oDlg PIXEL SIZE 70,10
	@ 085,090 GET (_cAlias)->E2_LOJA    WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 100,010 SAY "Nat Caoa:"           OF oDlg PIXEL SIZE 70,10
	@ 100,090 GET (_cAlias)->E2_XTNATUR WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 115,010 SAY "Natureza:"           OF oDlg PIXEL SIZE 70,10
	@ 115,090 GET (_cAlias)->E2_NATUREZ WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 130,010 SAY "Tipo Doc Caoa:"      OF oDlg PIXEL SIZE 70,10
	@ 130,090 GET (_cAlias)->E2_XTPSAP  WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 145,010 SAY "Moeda:"              OF oDlg PIXEL SIZE 70,10
	@ 145,090 GET STR((_cAlias)->E2_MOEDA,1)   WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 160,010 SAY "Status Aprov.:"      OF oDlg PIXEL SIZE 70,10
	@ 160,090 GET (_cAlias)->E2_XSTAPRO WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 175,010 SAY "Bloq. Pag Caoa:"     OF oDlg PIXEL SIZE 70,10
	@ 175,090 GET (_cAlias)->E2_XBLOCKP WHEN .F. OF oDlg PIXEL SIZE 90,10

	// COLUNA 2
	@ 010,210 SAY "Nome:"               OF oDlg PIXEL SIZE 70,10
	@ 010,290 GET (_cAlias)->E2_NOMFOR  WHEN .F. OF oDlg PIXEL SIZE 200,10

	@ 025,210 SAY "Emissão:"            OF oDlg PIXEL SIZE 70,10
	@ 025,290 GET Dtoc((_cAlias)->E2_EMISSAO) WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 040,210 SAY "Vencimento:"         OF oDlg PIXEL SIZE 70,10
	@ 040,290 GET Dtoc((_cAlias)->E2_VENCTO) WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 055,210 SAY "Venc. Real:"         OF oDlg PIXEL SIZE 70,10
	@ 055,290 GET Dtoc((_cAlias)->E2_VENCREA) WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 070,210 SAY "Valor:"              OF oDlg PIXEL SIZE 70,10
	@ 070,290 GET Transform((_cAlias)->E2_VALOR,"@E 999,999.99") WHEN .F. OF oDlg PIXEL SIZE 90,10

	@ 085,210 SAY "Histórico:"          OF oDlg PIXEL SIZE 70,10
	@ 085,290 GET (_cAlias)->E2_HIST    WHEN .F. OF oDlg PIXEL SIZE 200,10

	@ 100,210 SAY "Obs/Just Usu:"       OF oDlg PIXEL SIZE 70,10
	@ 100,290 GET (_cAlias)->E2_XOBSJUT WHEN .F. OF oDlg PIXEL SIZE 250,40

	@ 145,210 SAY "Hist. Alçada:"       OF oDlg PIXEL SIZE 70,10
	@ 145,290 GET (_cAlias)->E2_XHISTAL WHEN .F. OF oDlg PIXEL SIZE 250,40

	cCriador := FWLeUserlg("E2_USERLGI")
	//cCriador := cCriador + " - " + UsrRetName(cCriador)
	@ 190,210 SAY "Incluído por:"       OF oDlg PIXEL SIZE 70,10
	@ 190,290 GET cCriador  WHEN .F. OF oDlg PIXEL SIZE 200,10

	// BOTÕES COM A NOVA LÓGICA
	@ 240,050 BUTTON oBtn1 PROMPT "Aprovar"     SIZE 70, 12 PIXEL OF oDlg ACTION (nOpc := 1, oDlg:End())
	@ 240,140 BUTTON oBtn2 PROMPT "Reprovar"    SIZE 70, 12 PIXEL OF oDlg ACTION (nOpc := 2, oDlg:End())
	If nOpcApr == 2
		@ 240,230 BUTTON oBtnProx PROMPT "Próximo"  SIZE 70, 12 PIXEL OF oDlg ACTION (nOpc := 3, oDlg:End())
	EndIf
	@ 240,320 BUTTON oBtn4 PROMPT "Aprovadores" SIZE 70, 12 PIXEL OF oDlg ACTION ZFINAPRO(cTempTable,"SE2")
	@ 240,410 BUTTON oBtn3 PROMPT "Voltar"      SIZE 70, 12 PIXEL OF oDlg ACTION (nOpc := 4, oDlg:End())

	ACTIVATE MSDIALOG oDlg CENTERED
	RELEASE FONT oFont

	FwRestArea(aArea)

Return nOpc
