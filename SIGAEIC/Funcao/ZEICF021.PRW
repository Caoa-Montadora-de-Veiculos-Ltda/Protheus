#Include "TOTVS.Ch"
#Include "TopConn.Ch"
#Include "FWEditPanel.Ch"

Class InvoiceAntecipada
	Data aItens     as Array
	Data aSaldoW3W5 as Array
	Data aConsumo   as Array

	Method New() Constructor
	Method Quantidade()
	Method Consome(cProduto, nQuantidade, cItem, cFornecedor, cForloj, cPoNum, cInvoice)	
EndClass

Method New() Class InvoiceAntecipada
	Self:aItens     := {}
	Self:aSaldoW3W5 := {}
	Self:aConsumo   := {}
Return Self
Method Quantidade() Class InvoiceAntecipada
	
	Local nX          as Numeric
	Local nQuantidade as Numeric

	For nX := 1 To Len(Self:aItens)
		nQuantidade++
	Next

Return nQuantidade

Class ItensInvoiceAntecipada
	Data cItem          as String
	Data cInvoice       as String
	Data cNCM           as String		
	Data cEX            as String		
	Data cCodigo        as String	
	Data nQuantidade    as Numeric	
	Data nValorUnitario as Numeric
	Data cContainer     as String	
	Data cCaixa         as String		
	Data nPesoLiquido   as Numeric	     
	Data cPurchaseOrder as String
	Data cConhecimento  as String	
	Data cNavio         as String
	Data nRec           as Numeric

	Method New() Constructor	
EndClass

Method New() Class ItensInvoiceAntecipada
	Self:cItem          := ""
	Self:cInvoice       := ""
	Self:cNCM           := ""
	Self:cEX            := ""
	Self:cCodigo        := ""
	Self:nQuantidade    := 0
	Self:nValorUnitario := 0
	Self:cContainer     := ""
	Self:cCaixa         := ""
	Self:nPesoLiquido   := 0
	Self:cPurchaseOrder := ""
	Self:cConhecimento  := ""
	Self:cNavio         := ""
	Self:nRec           := 0
Return Self

Method Consome(cProduto,nQuantidade, cItem, cFornecedor, cForloj, cPoNum, cInvoice) Class InvoiceAntecipada
	
	Local nX        := 0   as Numeric
	Local lRet      := .F. as Logical
	Local nQtdBaixa := 0   as Numeric
	Local lAchou    := .F. as Numeric

	For nX := 1 To Len(Self:aSaldoW3W5)

		If Self:aSaldoW3W5[nX]:cProduto <> cProduto
			Loop
		EndIf

		lAchou := .T.

		If nQuantidade <= 0
			Exit
		EndIf

		If Self:aSaldoW3W5[nX]:nSaldoAtu <= 0
			Loop
		EndIf

		If Self:aSaldoW3W5[nX]:nSaldoAtu >= nQuantidade
			nQtdBaixa := nQuantidade
		ElseIf Self:aSaldoW3W5[nX]:nSaldoAtu < nQuantidade
			nQtdBaixa := Self:aSaldoW3W5[nX]:nSaldoAtu
		EndIf

		Self:aSaldoW3W5[nX]:nSaldoAtu -= nQtdBaixa
		nQuantidade -= nQtdBaixa

		oConsumo := Consumo():New()
			oConsumo:nRecW3W5  := Self:aSaldoW3W5[nX]:nRecW3W5
			oConsumo:nQuant    := nQtdBaixa
			oConsumo:nReg      := Self:aSaldoW3W5[nX]:nReg
			oConsumo:cTipo     := Self:aSaldoW3W5[nX]:cTipo
			oConsumo:cItem     := cItem
			oConsumo:cProduto  := cProduto
		aAdd(Self:aConsumo, oConsumo)

		lRet := .T.
	Next

	If !lAchou
		U_FCMVEIC0101("Produto nao localizado nos saldos SW3/SW5 " + cProduto, Val(cItem), AllTrim(cProduto), cFornecedor, cForloj, "R", AllTrim(cPoNum), , cInvoice)	
		lRet := .F.
	EndIf

	If nQuantidade > 0
		U_FCMVEIC0101("Nao ha saldo suficiente para o produto " + cProduto, Val(cItem), AllTrim(cProduto), cFornecedor, cForloj, "R", AllTrim(cPoNum), , cInvoice)	
		lRet := .F.
	EndIf
Return lRet

Class SaldoW3W5

	Data cProduto   as Numeric
	Data nRecW3W5   as Numeric
	Data nSaldoOri  as Numeric
	Data nSaldoAtu  as Numeric
	Data nReg       as Numeric
	Data cPGI_NUM   as String
	Data cTipo      as String

	Method New() Constructor	
EndClass

Method New() Class SaldoW3W5
	Self:cProduto  := ""
	Self:nRecW3W5  := 0
	Self:nSaldoOri := 0
	Self:nSaldoAtu := 0
	Self:nReg      := 0
	Self:cPGI_NUM  := ""
	Self:cTipo     := ""
Return Self

Class Consumo
	Data cProduto   as Numeric
	Data nRecW3W5   as Numeric
	Data nQuant     as Numeric
	Data nReg       as Numeric
	Data cTipo      as String	
	Data cItem      as String

	Method New() Constructor	
EndClass

Method New() Class Consumo
	Self:cProduto  := ""
	Self:nRecW3W5  := 0
	Self:nQuant    := 0
	Self:nReg      := 0
	Self:cTipo     := ""
	Self:cItem     := ""
Return Self

/*/{Protheus.doc} ZEICF021
Importa o inventario modelo 1 e 5
@type function
@version 1.00
@author Reinaldo Rabelo
@since 02/09/22
@param cINTCSV, character, Arquivo CSV a ser importado
@param cPoNum, character, Numero da PO
@param nLayout, numeric, Layout a ser importado
/*/
User Function ZEICF021(cINTCSV,cPoNum,nLayout) //	

	Local aLinha		:= {}
	Local lRetorno		:= .T.
	Local lRet 			:= .T.
	Local nY 			:= 0
	Local nLinha		:= 0
	Local nPos			:= 0
	Local nRec 			:= 0 
	Local cLinhaIT		:= ""
	Local cLoteHyudai   := SUPERGETMV( "CMV_EICHYU",.F., "" )  //Ajuste no Lote da Invoice antecipada para Hyundai
	Local cLote2Hyudai	:= SUPERGETMV( "CMV_EICHY2",.F., "" )  //Ajuste no Lote da Invoice antecipada para Hyundai se necessario
	Local cLote3Hyudai	:= SUPERGETMV( "CMV_EICHY3",.F., "" )  //Ajuste no Lote da Invoice antecipada para Hyundai se necessario

	Private lErro		:= .F.	
	Private lCapaOK     := .F.
	Private aDados		:= {}
	Private cFornecedor	:= ""
	Private cForloj		:= ""
	Private cInvoice	:= ""
	Private cPedido 	:= ""
	Private cIncoterm	:= ""
	Private cFreInc		:= ""
	Private cSegInc		:= ""
	Private cWKSZM      := "WKSZM"
	Private lOk_Anu		:= "2-Nao"
	Private dDtInvoice	:= dDataBase
	Private nVlrFre		:= 0
	Private nVlrSeg		:= 0
	Private nVlrInland	:= 0
	Private nVlrPack	:= 0
	Private nVlrDesc	:= 0
	Private nVlOutD		:= 0
	Private nLay		:= 1
	Private oInvAnt     := InvoiceAntecipada():New()

	Default cPoNum      := ""
	Default nLayOut     := 5

	aInvoice := {}
	nLay     := nLayOut //Tipo do Layout
	
	cLoteHyudai := Alltrim(cLoteHyudai) + alltrim(cLote2Hyudai) + alltrim(cLote3Hyudai)

	If Empty(cINTCSV) //Verifica o caminho do arquivo
		U_FCMVEIC0101("Caminho do arquivo em Branco!",,,,"R",,,)
		MsgInfo("Caminho do arquivo em Branco!" + CRLF +  "Para ver um log do resultado clique no botao 'Log' ")
		Return(.F.)
	EndIF

	DBSelectArea('SW2') //Capa de Purchase Order
	SW2->(DbSetOrder(1))
 
	If !Empty(cPoNum) .and. !SW2->(MsSeek(FwXFilial('SW2')+cPoNum))
		U_FCMVEIC0101("Numero da Purchase Order Nao Encontrado",,,,"R",cPoNum,,)
		MsgInfo("Numero da Purchase Order " + Alltrim(cPoNum) + " Nao Encontrado" + CRLF +  "Para ver um log do resultado clique no botao 'Log' ")
		Return(.F.)
	EndIf

	/*
		Lay-out do arquivo de importacao
		[01] SEQUENCIA DO ITEM
		[02] NUMERO DA INVOICE
		[03] NCM
		[04] EX
		[05] CODIGO PRODUTO
		[06] QUANTIDADE
		[07] VALOR UNITARIO
		[08] CONTAINER
		[09] CAIXA
		[10] PESO LIQUIDO
		[11] NUMERO DA PURCHASE ORDER
		[12] CONHECIMENTO EMBARQUE
		[13] NAVIO
	*/

	FT_FUse(cINTCSV) //Abre o arquivo .csv
	FT_FGotop()

	MontaSZM() //Monta tabela SZM

	nTotLin := FT_FLastRec()

	ProcRegua(nTotLin)
	While !FT_FEof() //Grava linha a linha as info na WKSZM
		nLinha++
		
		IncProc("Importando linha do arquivo de inventario: " + cValToChar(nLinha) + "...")
		
		cLinhaIT := FT_FReadLn() //Traz todas as informacoes da linha do arquivo
		lErro    := .F.

		If  Empty(cLinhaIT)                                      .Or. ; //Se a linha estiver vazia ou conter as info abaixo, pular linha
			cLinhaIT                == ";"                       .Or. ;
			SubStr(cLinhaIT,1,10)   == "Engine No."              .Or. ;
			cLinhaIT                == "CASE;MODEL;VIN-CODE;ENGINE;COLOR;SPECOP;KEYNO;T/MNO;"
			FT_FSkip()
			Loop
		EndIF

		aLinha 	 := {}
		cLinhaIT := StrTran(cLinhaIT,';;','; ;')
		cLinhaIT := StrTran(cLinhaIT,';;','; ;')
		aLinha   := StrTokArr(cLinhaIT, ";") //Distribui todas as informacoes da linha para cada posicao do array
    
		cInvoice := aLinha[02] //Num do invoice
	
		if !Empty(cPoNum) .and. alltrim(cPoNum) <> alltrim(aLinha[11]) //VALIDACAO DE PO NUM
			FT_FSkip()
			loop
		Endif
	
		If (Len(aLinha) <> 13 .and. nLay == 5) .or. (Len(aLinha) <> 12 .and. nLay == 1) //Valida o comprimento do array aLinha com o tipo de layout
			U_FCMVEIC0101("Layout da linha invalido!",nLinha,,cFornecedor,cForloj,"R",,,cInvoice)
			lRetorno := .F.
		EndIF
		
		If Empty(AllTrim(aLinha[5])) //Valida cod de produto preenchido
			U_FCMVEIC0101("Codigo de produto em branco!",nLinha,,cFornecedor,cForloj,"R",AllTrim(cPoNum),,cInvoice)
			lRetorno := .F.
		EndIf

		if nLay <> 5
			aLinha := aClone( fAjuArr(aLinha,nLay) ) //Reposiciona array aLinha e obtém valores de: cod prod + NCM + ExNCM
		EndIf

		aLinha[11] := Padr(aLinha[11],TamSx3("W2_PO_NUM")[1], " ")
		
		If !SW2->(MsSeek(FwXFilial('SW2') + aLinha[11]))
			U_FCMVEIC0101("Numero da Purchase Order Nao Encontrado",nLinha,,cFornecedor,cForloj,"R",aLinha[11],,cInvoice)
			lRetorno := .F.
		else
			cFornecedor	:= SW2->W2_FORN
			cForloj		:= SW2->W2_FORLOJ
			cPedido 	:= SW2->W2_PO_SIGA
			if (cFornecedor +cForloj) $  cLoteHyudai
				aLinha[09]	 := fAjutCaixa(aLinha[09])
			endif
			
		EndIf

		nRec     := SetSZM(aLinha, cFornecedor, cForloj, cPedido) //Grava info na tab temp WKSZM
		nPos     := aScan(aDados, {|x| AllTrim(Upper(x[4])) == UPPER(ALLTRIM(aLinha[5])) .and. AllTrim(Upper(x[8])) == UPPER(ALLTRIM(aLinha[11]))})
		nQuant   := FormatCToN(aLinha[06])
		nValor   := FormatCToN(aLinha[07])
		nSaldo   := FormatCToN(aLinha[06])
		nPesLiq  := FormatCToN(aLinha[10])
		oItemAtu := ItensInvoiceAntecipada():New()
			oItemAtu:cItem          := aLinha[1]
			oItemAtu:cInvoice       := cInvoice
			oItemAtu:cNCM           := aLinha[3]
			oItemAtu:cEX            := aLinha[4]
			oItemAtu:cCodigo        := aLinha[5]
			oItemAtu:nQuantidade    := nQuant
			oItemAtu:nValorUnitario := nValor
			oItemAtu:cContainer     := aLinha[8]
			oItemAtu:cCaixa         := aLinha[9]
			oItemAtu:nPesoLiquido   := nPesLiq
			oItemAtu:cPurchaseOrder := aLinha[11]
			oItemAtu:cConhecimento  := aLinha[12]
			oItemAtu:cNavio         := aLinha[13]
			oItemAtu:nRec           := nRec

		cPoNum := aLinha[11]

		aAdd(oInvAnt:aItens, oItemAtu)

		FT_FSkip()	
	End

	FT_FUse()

	nY := 1
	If oInvAnt:Quantidade() == 0
		U_FCMVEIC0101("Layout da linha invalido!",nLinha,,cFornecedor,cForloj,"R",,,cInvoice)
		lRetorno := .F.
	EndIf

	dbSelectArea("EW4")
	EW4->(dbSetOrder(1))
		
	dbSelectArea("SA5")
	SA5->(dbSetOrder(2))

	cInvoice := Padr(oInvAnt:aItens[1]:cInvoice,  TamSX3("EW4_INVOIC")[1] )

	If EW4->( MsSeek( xFilial("EW4") + cInvoice ) )
		conout('Invoice ja cadastrada anterioemnte')
		U_FCMVEIC0101("Numero da Invoice ja existe!", nLinha,, EW4->EW4_FORN, EW4->EW4_FORLOJ, "R", AllTrim(cPoNum),,cInvoice)
		lRetorno := .F.
	Endif

	lErro := !lRetorno 
	
	lRet  := Val1Dados() // Unificando os Layout da Montadora com Barueri

	SetArea()

	If lRet 
		CMV01Capa()
	Else
		lErro := .T.
	EndIf
		
	If lCapaOK .and. !lErro
		CMV01GravaInv()
		zGrvArq()
			
		// renomeia arquivo .csv
		If lOk
			fRename(cINTCSV,Subs(cINTCSV,1,At(".CSV",Upper(cINTCSV))-1)+".OK")
		EndIf

		MsgInfo("Integracao concluida com sucesso!" + CRLF +  "Para ver um log do resultado clique no botao 'Log' ")
	Else
		If lErro
			MsgStop("Integracao Cancelada Consulta Log!")	
		Else
			MsgStop("Integracao Cancelada pelo Usuario!")
		EndIf
	EndIf

Return(lRetorno)

/*/{Protheus.doc} Val1Dados
Valida os dados de saldo dos itens da invoice
@type function
@version 1.00
@author Luiz Alves Felizardo
@since 1/12/2026
@return logical, True - Processado com sucesso
                 False - Erro no processamento
/*/
Static Function Val1Dados()

	Local lRet 		  := .T.
	Local lErro 	  := .F.
	Local lAux 		  := .F.
	Local cAliasW3 	  := "TBLW3"
	Local cAliasSaldo := "TBWS5"
	Local cProduto 	  := ""
	Local cTipo 	  := ""
	Local cPGI_NUM    := ""
	Local nY 		  := 1
	Local aTotal      := {0,0}
	Local aSaldos     := {}
	Local nTotLin     := Len(oInvAnt:aItens)

	ProcRegua(nTotLin)

	For nY := 1 to len(oInvAnt:aItens)

		IncProc("Validando saldo do item " + cValToChar(nY) + " de " + cValToChar(nTotLin) + " - Produto: " + oInvAnt:aItens[nY]:cCodigo)

		cPoNum	 := oInvAnt:aItens[nY]:cPurchaseOrder
		cProduto := oInvAnt:aItens[nY]:cCodigo
		cNCM     := oInvAnt:aItens[nY]:cNCM
		cEX      := oInvAnt:aItens[nY]:cEX
		aTotal   := QrySaldo( cAliasSaldo , cProduto)
		QrySW3(cAliasW3, cProduto)

		nLinha := nY

		If (cAliasw3)->(eof())
			U_FCMVEIC0101("Item " + AllTrim(cProduto) + " nao existe no pedido " + AllTrim(cPoNum) ,nLinha,AllTrim(cProduto) ,cFornecedor,cForloj,"R",AllTrim(cPoNum), , cInvoice)
			lErro := .T.
		EndIf

		If Empty(GetAdvFVal("SYD", "YD_TEC", FwXFilial("SYD") + cNCM + cEX, 1, " ")) == .T.
			U_FCMVEIC0101("NCM + Ex nao cadastrado: " + cNCM + cEX + " nao encontrado no sistema!", nLinha,AllTrim(cProduto),cFornecedor,cForloj,"R",cPoNum,,cInvoice)
			lErro := .T.
		EndIf
		
		While (cAliasw3)->(!Eof())
			
			cTipo    := (cAliasW3)->W3_FLUXO 
			cPGI_NUM := (cAliasW3)->W5_PGI_NUM
			
			If (cAliasW3)->W5_SALDO_Q <= 0 .AND. (cAliasW3)->W3_SALDO_Q <= 0
				(cAliasW3)->(DbSkip())
				Loop
			EndIf

			nLoc := aScan(aSaldos, {|x| x:nRecW3W5 == IIf(cTipo == "7", (cAliasW3)->W5_REG, (cAliasW3)->W3_REG)})
			If nLoc == 0
				oSaldo := SaldoW3W5():New()
					oSaldo:nRecW3W5  := IIf(cTipo == "7", (cAliasW3)->SW5REC    , (cAliasW3)->SW3REC    )
					oSaldo:nSaldoOri := IIf(cTipo == "7", (cAliasW3)->W5_SALDO_Q, (cAliasW3)->W3_SALDO_Q)
					oSaldo:nSaldoAtu := IIf(cTipo == "7", (cAliasW3)->W5_SALDO_Q, (cAliasW3)->W3_SALDO_Q)
					oSaldo:nReg      := IIf(cTipo == "7", (cAliasW3)->W5_REG    , (cAliasW3)->W3_REG    )
					oSaldo:cPGI_NUM  := cPGI_NUM
					oSaldo:cTipo     := cTipo
					oSaldo:cProduto  := cProduto

				aAdd(oInvAnt:aSaldoW3W5, oSaldo)
			EndIf

			(cAliasW3)->(DbSkip())
		End

		If lErro
			lAux := .T.
		EndIf
	Next

	lErro := lAux
	lRet := !lErro

Return lRet

/*/{Protheus.doc} FormatCToN
Transforma valor do tipo character para numeric, removendo pontos e substituindo virgula por ponto
@type function
@version 1.00 
@author Luiz Alves Felizardo
@since 02/06/2026
@param cValor, character, Valor a ser formatado
@return numeric, valor formatado para tipo numerico
/*/
Static Function FormatCToN(cValor as character) as numeric
	
	Local cRet := ""
	
	cValor := StrTran(cValor, ".", "" )
	cValor := StrTran(cValor, ",", ".")
	cRet   := Val(cValor)

Return cRet


//-------------------------------------------------------------------------------


//-------------------------------------------------------------------------------
Static Function QrySaldo(cAliasSaldo,cProduto)
Local cQuery := ''

cQuery += CRLF +  " Select " 
cQuery += CRLF +  "		sum(SW3.W3_SALDO_Q) as W3_SALDO_P, "
cQuery += CRLF +  "		sum(NVL(SW5.W5_SALDO_Q, 0 ) ) as W5_SALDO_P , "
cQuery += CRLF +  "      sum(NVL(EW5.EW5_QTDE  , 0 ) ) as EW5_QTDE, "
cQuery += CRLF +  "      sum(SW3.W3_SALDO_Q - NVL(EW5.EW5_QTDE  , 0 ) ) as W3_SALDO,"
cQuery += CRLF +  "      sum(NVL(SW5.W5_SALDO_Q, 0 ) - NVL(EW5.EW5_QTDE  , 0 )) as W5_SALDO "
cQuery += CRLF +  " FROM " + RetSqlName("SW3") + " SW3 " 

cQuery += CRLF +  " 	LEFT OUTER JOIN " + RetSqlName("SW5") + " SW5   " 
cQuery += CRLF +  " 		ON	SW5.W5_FILIAL  = '" + FwXFilial('SW5') + "' " 
cQuery += CRLF +  " 		AND	SW5.W5_PO_NUM  = SW3.W3_PO_NUM " 
cQuery += CRLF +  " 		AND	SW5.W5_SI_NUM  = SW3.W3_SI_NUM " 
cQuery += CRLF +  " 		AND	SW5.W5_FORN	   = SW3.W3_FORN " 
cQuery += CRLF +  " 		AND	SW5.W5_FORLOJ  = SW3.W3_FORLOJ " 
cQuery += CRLF +  " 		AND	SW5.W5_COD_I   = SW3.W3_COD_I " 
cQuery += CRLF +  " 		AND	SW5.W5_POSICAO = SW3.W3_POSICAO " 
cQuery += CRLF +  " 		AND	SW5.D_E_L_E_T_ = ' ' " 
cQuery += CRLF +  " 		AND SW5.W5_SALDO_Q > 0 "

cQuery += CRLF +  "LEFT OUTER JOIN " + RetSqlName("EW5") + " EW5 " 
cQuery += CRLF +  "		ON	EW5.EW5_FILIAL  = '" + FwXFilial('EW5') + "' "  
cQuery += CRLF +  "		AND	EW5.EW5_PO_NUM  = SW3.W3_PO_NUM "
cQuery += CRLF +  "		AND	EW5.EW5_SI_NUM  = SW3.W3_SI_NUM "
cQuery += CRLF +  "		AND	EW5.EW5_FORN	= SW3.W3_FORN "
cQuery += CRLF +  "		AND	EW5.EW5_FORLOJ  = SW3.W3_FORLOJ "
cQuery += CRLF +  "		AND	EW5.EW5_COD_I   = SW3.W3_COD_I "
cQuery += CRLF +  "		AND	EW5.EW5_POSICA  = SW3.W3_POSICAO "
cQuery += CRLF +  "		AND	EW5.D_E_L_E_T_ = ' '  "

cQuery += CRLF +  " WHERE	SW3.W3_FILIAL  = '" + FwXFilial('SW3') + "' " 
cQuery += CRLF +  "     	AND SW3.W3_SEQ 	   = 0 " 
cQuery += CRLF +  "  	AND	SW3.W3_FORN	   = '" + cFornecedor + "' " 
cQuery += CRLF +  "  	AND	SW3.W3_FORLOJ  = '" + cForloj     + "' " 
cQuery += CRLF +  "  	AND	SW3.W3_PO_NUM  = '" + cPoNum      + "' " 
cQuery += CRLF +  " 		AND SW3.W3_COD_I   = '" + cProduto    + "' " 
cQuery += CRLF +  " 		AND	SW3.D_E_L_E_T_ = ' ' " 
cQuery += CRLF +  " ORDER BY W3_COD_I , W3_SALDO_Q DESC , SW5.W5_SALDO_Q DESC " 

//MemoWrite("C:\TEMP\"+FunName()+"1.SQL",cQuery)
//cQuery := ChangeQuery(cQuery)
IF Select(cAliasSaldo) > 0
	(cAliasSaldo)->(DbCloseArea())
	fErase(cAliasSaldo+GetDbExtension())
EndIf

dbUseArea(.F.,"TOPCONN",TcGenQry(,,cQuery ),cAliasSaldo,.T.,.T.)


Return iif((cAliasSaldo)->(!eof()), {(cAliasSaldo)->W3_SALDO , (cAliasSaldo)->W5_SALDO}, {0,0})


//-------------------------------------------------------------------------------


//-------------------------------------------------------------------------------
Static Function QrySW3(cAliasW3,cProduto)
Local cQuery := ''

cQuery += CRLF +  " SELECT " 
cQuery += CRLF +  " 	SW3.W3_FILIAL,  " 
cQuery += CRLF +  " 	SW3.W3_FLUXO, " 
cQuery += CRLF +  " 	SW3.W3_PO_NUM, " 
cQuery += CRLF +  " 	SW3.W3_COD_I, " 
cQuery += CRLF +  " 	SW3.W3_QTDE, " 
cQuery += CRLF +  " 	SW5.W5_REG, "
cQuery += CRLF +  " 	SW3.W3_REG, "
cQuery += CRLF +  " 	NVL(SW5.W5_QTDE,SW3.W3_QTDE) AS W5_QTDE,  " 
cQuery += CRLF +  " 	SW3.W3_SALDO_Q as SALDO_W3, " 
cQuery += CRLF +  "  NVL(SW5.W5_SALDO_Q, 0 ) AS SALDO_W5 ,"
cQuery += CRLF +  "  NVL(EW5.EW5_QTDE  , 0 ) AS EW5_QTDE ,
cQuery += CRLF +  "  (SW3.W3_SALDO_Q - NVL(EW5.EW5_QTDE  , 0 )) AS W3_SALDO_Q ,
cQuery += CRLF +  "  (NVL(SW5.W5_QTDE  , 0 ) - NVL(EW5.EW5_QTDE  , 0 )) AS W5_SALDO_Q ,
cQuery += CRLF +  "  NVL(SW5.W5_POSICAO,' ') AS W5_POSICAO, 
cQuery += CRLF +  " 	NVL(SW5.W5_PGI_NUM,' ') as W5_PGI_NUM , " 
cQuery += CRLF +  " 	SW3.R_E_C_N_O_ as SW3REC, " 
cQuery += CRLF +  " 	SW5.R_E_C_N_O_ as SW5REC, " 
cQuery += CRLF +  " 	W3_FILIAL || W3_PO_NUM || W3_CC || W3_SI_NUM || W3_COD_I || LPAD(TRIM(CAST(W3_REG AS VARCHAR(4))),4,' ') ||  LPAD(TRIM(CAST(W3_SEQ AS VARCHAR(2))),2,' ') AS CHVW3, " 
cQuery += CRLF +  "	NVL(W5_FILIAL || W5_PO_NUM || W5_COD_I || LPAD(TRIM(CAST(W5_SEQ AS VARCHAR(2))),2,' ') || W5_SI_NUM||LPAD(TRIM(CAST(W5_REG AS VARCHAR(4))),4,' ')|| W5_CC||W5_FABR ||W5_FABLOJ, ' ') AS CHVW5 " 
cQuery += CRLF +  " FROM " + RetSqlName("SW3") + " SW3 " 

cQuery += CRLF +  " 	LEFT OUTER JOIN " + RetSqlName("SW5") + " SW5   " 
cQuery += CRLF +  " 		ON	SW5.W5_FILIAL  = '" + FwXFilial('SW5') + "' " 
cQuery += CRLF +  " 		AND	SW5.W5_PO_NUM  = SW3.W3_PO_NUM " 
cQuery += CRLF +  " 		AND	SW5.W5_SI_NUM  = SW3.W3_SI_NUM " 
cQuery += CRLF +  " 		AND	SW5.W5_FORN	   = SW3.W3_FORN " 
cQuery += CRLF +  " 		AND	SW5.W5_FORLOJ  = SW3.W3_FORLOJ " 
cQuery += CRLF +  " 		AND	SW5.W5_COD_I   = SW3.W3_COD_I " 
cQuery += CRLF +  " 		AND	SW5.W5_POSICAO = SW3.W3_POSICAO " 
cQuery += CRLF +  " 		AND	SW5.D_E_L_E_T_ = ' ' " 
cQuery += CRLF +  " 		AND SW5.W5_SALDO_Q > 0 "

cQuery += CRLF +  "LEFT OUTER JOIN " + RetSqlName("EW5") + " EW5 " 
cQuery += CRLF +  "		ON	EW5.EW5_FILIAL  = '" + FwXFilial('EW5') + "' "  
cQuery += CRLF +  "		AND	EW5.EW5_PO_NUM  = SW3.W3_PO_NUM "
cQuery += CRLF +  "		AND	EW5.EW5_SI_NUM  = SW3.W3_SI_NUM "
cQuery += CRLF +  "		AND	EW5.EW5_FORN	= SW3.W3_FORN "
cQuery += CRLF +  "		AND	EW5.EW5_FORLOJ  = SW3.W3_FORLOJ "
cQuery += CRLF +  "		AND	EW5.EW5_COD_I   = SW3.W3_COD_I "
cQuery += CRLF +  "		AND	EW5.EW5_POSICA  = SW3.W3_POSICAO "
cQuery += CRLF +  "		AND	EW5.D_E_L_E_T_ = ' '  "

cQuery += CRLF +  " WHERE	SW3.W3_FILIAL  = '" + FwXFilial('SW3') + "' " 
cQuery += CRLF +  "     	AND SW3.W3_SEQ 	   = 0 " 
cQuery += CRLF +  "  	AND	SW3.W3_FORN	   = '" + cFornecedor + "' " 
cQuery += CRLF +  "  	AND	SW3.W3_FORLOJ  = '" + cForloj     + "' " 
cQuery += CRLF +  "  	AND	SW3.W3_PO_NUM  = '" + cPoNum      + "' " 
cQuery += CRLF +  " 		AND SW3.W3_COD_I   = '" + cProduto    + "' " 
cQuery += CRLF +  " 		AND	SW3.D_E_L_E_T_ = ' ' " 
cQuery += CRLF +  " ORDER BY W3_COD_I , W3_SALDO_Q DESC , SW5.W5_SALDO_Q DESC " 

//MemoWrite("C:\TEMP\"+FunName()+".SQL",cQuery)
//cQuery := ChangeQuery(cQuery)
IF Select(cAliasW3) > 0
	(cAliasW3)->(DbCloseArea())
	fErase(cAliasW3+GetDbExtension())
EndIf

dbUseArea(.F.,"TOPCONN",TcGenQry(,,cQuery ),cAliasW3,.T.,.T.)

Return

/*/{Protheus.doc} SetArea
Processa os dados da invoice, 
buscando os saldos disponiveis nas tabelas SW3 e SW5, 
e organizando as informacoes para gravacao nas tabelas de integracao
@type function
@version 1.00  
@author Luiz Alves Felizardo
@since 02/06/2026
/*/
Static Function SetArea()

	Local nX 	     := 1
	Local nY 	     := 1
	Local cPesoB     := 0
	Local cCC        := ""
	Local cSI  	     := ""
	Local cPO  	     := ""
	Local cPOS 	     := ""
	Local cPGI 	     := ""
	Local cFabLoj    := ""
	Local cSeq 	     := ""
	Local cReg 	     := ""
	Local cFabri     := ""
	Local cSerMo     := ""
	Local cChave     := ""
	Local cProduto   := ""
	Local Ctipo      := ""
	Local cAuxChave  := ""
	Local lIncl 	 := .T.

	DBSelectArea('SW5')
	DBSelectArea('SW3')

	SW5->(DBSetOrder(3))
	SW3->(DBSetOrder(1))

	ProcRegua(Len(oInvAnt:aItens))
	
	For nY := 1 To Len(oInvAnt:aItens)	

		IncProc("Processando saldo do item " + cValToChar(nY) + " de " + cValToChar(Len(oInvAnt:aItens)) + " - Produto: " + oInvAnt:aItens[nY]:cCodigo)				

		cPoNum   := oInvAnt:aItens[nY]:cPurchaseOrder
		cProduto := oInvAnt:aItens[nY]:cCodigo
		nQuant   := oInvAnt:aItens[nY]:nQuantidade
		cInvoice := oInvAnt:aItens[nY]:cInvoice		

		If !oInvAnt:Consome(cProduto, nQuant, oInvAnt:aItens[nY]:cItem, cFornecedor, cForloj, AllTrim(cPoNum), cInvoice)
			lErro := .T.			
			Loop
		EndIf

		For nX := 1 To Len(oInvAnt:aConsumo)

			If oInvAnt:aConsumo[nX]:cProduto != cProduto .OR. oInvAnt:aConsumo[nX]:cItem != oInvAnt:aItens[nY]:cItem
				Loop
			EndIf

			cTipo    := oInvAnt:aConsumo[nX]:cTipo
	
			if  cTipo == "7"
				SW5->(DBGoTo(oInvAnt:aConsumo[nX]:nRecW3W5))
				cCC  	:= SW5->W5_CC
				cSI  	:= SW5->W5_SI_NUM
				cPO  	:= SW5->W5_PO_NUM
				cPOS 	:= SW5->W5_POSICAO
				cPGI 	:= SW5->W5_PGI_NUM
				cFabLoj := SW5->W5_FABLOJ
				cSeq 	:= SW5->W5_SEQ
				cReg 	:= SW5->W5_REG
				cPesoB	:= SW5->W5_PESO_BR
				cFabri  := SW5->W5_FABR
			else
				SW3->(DBGoTo(oInvAnt:aConsumo[nX]:nRecW3W5))
				cCC  	:= SW3->W3_CC
				cSI  	:= SW3->W3_SI_NUM
				cPO  	:= SW3->W3_PO_NUM
				cPOS 	:= SW3->W3_POSICAO 
				cPGI 	:= SW3->W3_PGI_NUM
				cFabLoj := SW3->W3_FABLOJ
				cSeq 	:= SW3->W3_SEQ
				cReg 	:= SW3->W3_REG
				cPesoB	:= SW3->W3_PESO_BR
				cFabri  := SW3->W3_FABR
			EndIf

			cAuxChave := cInvoice + cPO + cProduto + cSI + cPOS + cValToChar(cReg)
			
			WKEW5->(DBSetOrder(1))
			lIncl := !WKEW5->(MsSeek(cAuxChave))

			fUpdSZM(oInvAnt:aItens[nY]:nRec, cPos, cFornecedor, cForloj)

			WKEW5->(RecLock("WKEW5", lIncl))
			WKEW5->EW5_QTDE += oInvAnt:aConsumo[nX]:nQuant

			if lIncl
				WKEW5->EW5_INVOIC	:=	cInvoice
				WKEW5->EW5_COD_I	:=	cProduto
				WKEW5->EW5_PRECO	:=	oInvAnt:aItens[nY]:nValorUnitario
				WKEW5->EW5_FORN		:=	cFornecedor
				WKEW5->EW5_FORLOJ	:=	cForloj
				WKEW5->EW5_CC		:=	cCC
				WKEW5->EW5_SI_NUM	:=	cSI
				WKEW5->EW5_PO_NUM	:=	cPO
				WKEW5->EW5_POSICA	:=	cPOS
				WKEW5->EW5_PGI_NU	:=	cPGI
				WKEW5->EW5_FABLOJ	:=	cFabLoj
				WKEW5->EW5_SEQ		:=	cSeq
				WKEW5->EW5_REG		:=	cReg
				WKEW5->EW5_PESOL	:=	oInvAnt:aItens[nY]:nPesoLiquido
				WKEW5->EW5_PESOB	:=	oInvAnt:aItens[nY]:nPesoLiquido
				WKEW5->EW5_FABR		:=	cFabri
				WKEW5->EW5_NCM		:=  oInvAnt:aItens[nY]:cNCM
				WKEW5->EW5_EXNCM    :=  oInvAnt:aItens[nY]:cEX
				WKEW5->EW5_XSERMO   :=  cSerMo
				WKEW5->EW5_XHOUSE	:=	zRetCarUni(oInvAnt:aItens[nY]:cConhecimento)
				WKEW5->EW5_XNAVIO	:=	zRetCarUni(oInvAnt:aItens[nY]:cNavio)
				WKEW5->EW5_XCASE	:=	zRetCarUni(oInvAnt:aItens[nY]:cCaixa)
				WKEW5->EW5_XCONT	:=	zRetCarUni(oInvAnt:aItens[nY]:cContainer)
				WKEW5->EW5_XCHAV2	:=  cChave

				If nLay == 1
					WKEW5->EW5_XLOTE :=	zRetCarUni(oInvAnt:aItens[nY]:cLote) + zRetCarUni(oInvAnt:aItens[nY]:cCase)
				EndIf

				If cTipo == "1"
					lAnuente := .T.
					WKEW5->EW5_XFLUXO := "1"
					lOk_Anu		      := "1-Sim"
				Else
					WKEW5->EW5_XFLUXO := "2"
				EndIf
			EndIf	
			WKEW5->(MSUnlock())			
		Next
	Next nX				
Return 

Static Function CMV01GravaInv()
  	Local nTotInv	:= 0
	Local nI        := 1
	Local cSeqEW5	:= StrZero(1,TamSX3("EW5_XITEW5")[1])
	Local aBind     as array
	Local cInvoice  := ""
	Local cHouse 	:= ""
	Local cNavio 	:= ""
	Local nTotLin   := 0
	Local cFilEW5   := FWxFilial("EW5")

	aBind := {}

	WKEW5->(DbGotop())
	WKEW5->(DbEval({|| nTotLin++}))
	WKEW5->(DbGotop())
	
	dbSelectAre('SW2')
	SW2->(dbSetOrder(1))
	
	dbSelectArea("EW4")
	DbSetOrder(1)

	dbSelectArea("EW5")
	DbSetOrder(3)

	Begin Transaction

		ProcRegua(nTotLin)
		nLinha := 0 
			
		While !WKEW5->(EOF())

			nLinha++

			IncProc("Gravando Invoice " + WKEW5->EW5_INVOIC + " - " + WKEW5->EW5_COD_I + " (Linha " + cValToChar(nLinha) + " de " + cValToChar(nTotLin) + " )")

			cInvoice := WKEW5->EW5_INVOIC
			cHouse 	 := WKEW5->EW5_XHOUSE
			cNavio 	 := WKEW5->EW5_XNAVIO
			nTotalFOB := 0

			While cInvoice == WKEW5->EW5_INVOIC
				
				lAchou := .F.

				If EW5->(MsSeek(cFilEW5 + WKEW5->(EW5_PGI_NU + EW5_INVOIC + EW5_FORN + EW5_FORLOJ + EW5_PO_NUM + EW5_POSICA) ) )
					While EW5->(!Eof()) .AND.;
						cFilEW5 +WKEW5->(EW5_PGI_NU + EW5_INVOIC + EW5_FORN + EW5_FORLOJ + EW5_PO_NUM + EW5_POSICA) == EW5->(EW5_FILIAL + EW5_PGI_NU + EW5_INVOIC + EW5_FORN + EW5_FORLOJ + EW5_PO_NUM + EW5_POSICA)

						If WKEW5->EW5_REG != EW5->EW5_REG
							Loop
						EndIf

						EW5->( RecLock( "EW5" , .F. ) )
						EW5->EW5_QTDE += WKEW5->EW5_QTDE
						EW5->(MSUnlock())

						lAchou := .T.

						EW5->(DBSkip())
					End
				EndIf
				
				If !lAchou
					EW5->(RecLock("EW5",.T.))
					EW5->EW5_FILIAL	:= cFilEW5
					EW5->EW5_INVOIC	:= WKEW5->EW5_INVOIC //cInvoice
					EW5->EW5_FORN	:= WKEW5->EW5_FORN
					EW5->EW5_FORLOJ	:= WKEW5->EW5_FORLOJ
					EW5->EW5_CC		:= WKEW5->EW5_CC
					EW5->EW5_SI_NUM	:= WKEW5->EW5_SI_NUM
					EW5->EW5_PO_NUM	:= WKEW5->EW5_PO_NUM
					EW5->EW5_POSICA	:= WKEW5->EW5_POSICA
					EW5->EW5_PGI_NU	:= WKEW5->EW5_PGI_NU
					EW5->EW5_COD_I	:= WKEW5->EW5_COD_I
					EW5->EW5_QTDE 	:= WKEW5->EW5_QTDE
					EW5->EW5_PRECO	:= WKEW5->EW5_PRECO
					EW5->EW5_FABLOJ	:= WKEW5->EW5_FABLOJ
					EW5->EW5_SEQ	:= WKEW5->EW5_SEQ
					EW5->EW5_REG	:= WKEW5->EW5_REG
					EW5->EW5_PESOL	:= WKEW5->EW5_PESOL
					EW5->EW5_PESOB	:= WKEW5->EW5_PESOB
					EW5->EW5_FABR	:= WKEW5->EW5_FABR
					EW5->EW5_XLOTE	:= WKEW5->EW5_XLOTE
					EW5->EW5_XCASE	:= WKEW5->EW5_XCASE
					EW5->EW5_XCONT	:= WKEW5->EW5_XCONT
					EW5->EW5_XVIN	:= WKEW5->EW5_XVIN
					EW5->EW5_XMOTOR	:= WKEW5->EW5_XMOTOR
					EW5->EW5_XCHAVE	:= WKEW5->EW5_XCHAVE
					EW5->EW5_XOPC	:= WKEW5->EW5_XOPC
					EW5->EW5_XANOFB	:= WKEW5->EW5_XANOFB
					EW5->EW5_XANOMD	:= WKEW5->EW5_XANOMD
					EW5->EW5_XCORIN	:= WKEW5->EW5_XCORIN
					EW5->EW5_XCOREX	:= WKEW5->EW5_XCOREX
					EW5->EW5_XSERMO	:= WKEW5->EW5_XSERMO

					If WKEW5->EW5_XFLUXO == "1"
						EW5->EW5_XFLUXO := "1"
					Else
						EW5->EW5_XFLUXO := "2"
					EndIF
					EW5->EW5_XITEW5 := cSeqEW5

					EW5->(MSUnlock())
					cSeqEW5 := Soma1(cSeqEW5)
				Endif

				nTotalFOB := nTotalFOB + Round( WKEW5->EW5_QTDE * WKEW5->EW5_PRECO , 2 )
		
				IF aScan( aInvoice, { |x| x[1] ==  cInvoice } )== 0
					AAdd(aInvoice, {cInvoice,cHouse,cNavio})
				EndIF
					
				if zAtuNcmW3() == .T.
					U_FCMVEIC0101("Atualizado NCM + ExNCM na W3",, WKEW5->EW5_COD_I, WKEW5->EW5_FORN, WKEW5->EW5_FORLOJ, "A", WKEW5->EW5_PO_NUM, WKEW5->EW5_POSICA, cInvoice)
				EndIF
		
				//atualiza a PLI
				CMV01AtulizaPLI()
				//EndIf
				
				WKEW5->(dbSkip())
			EndDo

			nTotInv	:= nTotalFOB + IIF(cFreInc == "Sim",0,nVlrFre) + IIF(cSegInc == "Sim",0,nVlrSeg) + nVlrInland - nVlrDesc + nVlOutD + nVlrPack
			EW4->(RecLock("EW4",.T.))
			EW4->EW4_FILIAL	:=	xFilial("EW4")
			EW4->EW4_INVOIC	:=	cInvoice
			EW4->EW4_DT_EMI	:=	dDtInvoice
			EW4->EW4_FORN	:=	SW2->W2_FORN
			EW4->EW4_FORLOJ	:=	SW2->W2_FORLOJ
			EW4->EW4_MOEDA	:=	SW2->W2_MOEDA
			EW4->EW4_INCOTE	:=	cIncoterm
			EW4->EW4_COND_P	:=	SW2->W2_COND_PA
			EW4->EW4_DIAS_P	:=	SW2->W2_DIAS_PA
			EW4->EW4_FREINC	:=	IIF(cFreInc == "Sim","1","2")
			EW4->EW4_SEGINC	:=	IIF(cSegInc == "Sim","1","2")
			EW4->EW4_RATPOR	:=	IIF(cRateado == "Peso","1",IIF(cRateado == "Preço","2","3"))
			EW4->EW4_FOBTOT	:=	nTotalFOB
			EW4->EW4_FRETEI	:=	nVlrFre
			EW4->EW4_SEGURO	:=	nVlrSeg
			EW4->EW4_INLAND	:=	nVlrInland
			EW4->EW4_PACKIN	:=	nVlrPack
			EW4->EW4_DESCON	:=	nVlrDesc
			EW4->EW4_TOTINV	:=	nTotInv
			EW4->EW4_OK_SHP	:= 	lOk_SHP
			EW4->EW4_AGENTE	:= 	Sw2->W2_Agente
			EW4->EW4_Usr_AU	:=	SubStr(cUsuario, 7, 15)
			EW4->EW4_U_Ok_A	:=	SubStr(cUsuario, 7, 15)
			
			If lOk_Shp == "1"
				EW4->EW4_DT_Lib	:=	dDataBase
			EndIF

			EW4->EW4_Agt_OK	:= 	lAgt_Ok

			If lOk_Shp="1"
				EW4->EW4_D_Ok_A	:=	dDataBase
			EndIF

			IF EW4->(FieldPos("EW4_XHOUSE")) > 0
				EW4->EW4_XHOUSE :=  aInvoice[nI][02]
			EndIF

			IF EW4->(FieldPos("EW4_XNAVIO")) > 0
				EW4->EW4_XNAVIO :=  aInvoice[nI][03]
			EndIF

			If lAnuente
				EW4->EW4_XFLUXO := "1"
			Else
				EW4->EW4_XFLUXO := "2"
			EndIF
			EW4->(MSUnlock())

			//Apagando a SZD
			SZD->(MsSeek(xFilial("SZD")+cInvoice))

			While SZD->(!EOF())
				Reclock("SZD",.F.)
				SZD->(dbDelete())
				SZD->(MsUnlock())
				SZD->(MsSeek(xFilial("SZD")+cInvoice))
			End

			//Gravando a SZD
			For nI := 1 To Len(aSZD)
				SZD->(RecLock("SZD",.T.))
				SZD->ZD_FILIAL	:= xFilial("SZD")
				SZD->ZD_CHAVE   := aSZD[nI,02]
				SZD->ZD_LOTE    := aSZD[nI,03]
				SZD->ZD_CAIXA   := aSZD[nI,04]
				SZD->ZD_QTDE    := aSZD[nI,05]
				SZD->(MSUnlock())
			Next
		
		EndDo
		lOk := .T.
		
		if !lOk
			MsgAlert("Existe inconsistencia de valores verifique o Logs", "Atenção")
		EndIf
		
	End Transaction

	WKEW5->(dbSetOrder(1))
Return


//----------------------------------------------------------------------------------


//----------------------------------------------------------------------------------

Static Function zAtuNcmW3()
	Local lOk := .T.
	Local cmd := ""

	cmd := CRLF + " UPDATE " + RetSqlName("SW3") + " SET "
	cmd += CRLF + "	W3_TEC    = '" + WKEW5->EW5_NCM   + "', "
	cmd += CRLF + "	W3_EX_NCM = '" + WKEW5->EW5_EXNCM + "' "
	cmd += CRLF + " WHERE D_E_L_E_T_ = ' ' "
	cmd += CRLF + " AND W3_FILIAL = '" + FwXfilial("SW3") + "' "
	cmd += CRLF + " AND W3_PO_NUM = '" + WKEW5->EW5_PO_NUM + "' "
	cmd += CRLF + " AND W3_COD_I  = '" + WKEW5->EW5_COD_I + "' "

	If TcSQLExec(cmd) < 0
		FWAlertError("Erro na rotina zAtuNcmW3(): " + TcSqlError(), "CMVEIC01" )
		lOk := .F.
	EndIF

Return lOk

//----------------------------------------------------------------------------------


//----------------------------------------------------------------------------------

Static Function CMV01AtulizaPLI()

	Local cFilSW5  := FWxFilial("SW5")
	Local cFilSW3  := FWxFilial("SW3")
	LOCAL cOrdSw3  := SW3->(IndexOrd())
	LOCAL nSw3Recno:= SW3->(Recno())
	LOCAL bSw3Valid:= {|| 	SW3->(!EOF())	                                       .AND.;
							SW3->W3_FILIAL  == cFilSW3                             .AND.;
							SW3->W3_PO_NUM	== EW5->EW5_PO_NUM                     .AND.;
							SW3->W3_FORN	== EW5->EW5_FORN                       .AND.;
							IIF(EICLoja(), SW3->W3_FORLOJ == EW5->EW5_FORLOJ, .T.) .AND.;
							SW3->W3_POSICAO == EW5->EW5_POSICA}
	
	SW3->(DBSetOrder(8))
	
	If SW3->(MsSeek(cFilSW3+EW5->EW5_PO_NUM+EW5->EW5_POSICA))
		cPli := ""
		
		While eval(bSw3Valid)
		
			If SW3->W3_SEQ <> 1
				SW3->(dbSkip())
				Loop
			EndIF

			//EW5->EW5_PGI_NU := SW3->W3_PGI_NUM
			SW5->(dbSetOrder(8))
			If SW5->(MsSeek(cFilSW5+EW5->EW5_PGI_NU+EW5->EW5_PO_NUM+EW5->EW5_POSICA))
				SW5->(RecLock("SW5"),.F.)
				SW5->W5_INVANT := EW5->EW5_INVOIC
				SW5->(MSUnlock())
			EndIF

			Exit
		End
	EndIF

	SW3->(DBSetOrder(cOrdSw3))
	SW3->(DBGoTo(nSw3Recno))
Return(.T.)

Static Function CMV01Capa()
	Local oDlg2
	Local cDados := substr(cInvoice,1,20)
	Local nCo1:=1, nCo2:=6, nCo3:=20 , nCo4:=26
	Local nOffP12 :=3//@ticket 1247174 - T09025 - Rubens Torquette Junior  Alteração por problema da ChoiceBar que foi para o topo da tela na P12
	Local nLarg := 100
	Local nAlt  := 2
	If Empty(cIncoterm)
		cIncoterm := Space(03)
	EndIF
	
	IF Len(aInvoice) > 1
		cDados := 'VARIAS'
	EndIF

	Define MSDialog oDlg2 Title "Informar dados da " + cTitulo From 0,0 TO 25,70 Of oMainWnd
		@ 0.2 + nOffP12,nCo1	Say "Invoice:"
		@ 0.2 + nOffP12,nCo2	MSGet cDados Picture "@!" SIZE nLarg,nAlt When .F. Of oDlg2
		@ 0.2 + nOffP12,nCo3	Say "Incoterm:"
		@ 0.2 + nOffP12,nCo4	MSGet cIncoterm F3 "SYJ" Picture "@!" VALID (ExistCPO("SYJ")) Of oDlg2
		@ 1.4 + nOffP12,nCo1	Say "Frete Incl S/N?" SIZE 4,2 Of oDlg2
		@ 1.4 + nOffP12,nCo2	Combobox cFreInc ITEMS {"Sim","Não"} When .T. SIZE 40,12 Of oDlg2
		@ 1.4 + nOffP12,nCo3	Say "Seg Incl S/N?" SIZE 4,2 Of oDlg2
		@ 1.4 + nOffP12,nCo4	Combobox cSegInc ITEMS {"Sim","Não"} When .T. SIZE 40,12 Of oDlg2
		@ 2.6 + nOffP12,nCo1	Say "Vlr Frete:"
		@ 2.6 + nOffP12,nCo2	MSGet nVlrFre Picture cPicVlr VALID (nVlrFre >= 0) Of oDlg2
		@ 2.6 + nOffP12,nCo3	Say "Vlr Seguro:"
		@ 2.6 + nOffP12,nCo4	MSGet nVlrSeg Picture cPicVlr VALID (nVlrSeg >= 0) of oDlg2
		@ 3.8 + nOffP12,nCo1	Say "Inland:"
		@ 3.8 + nOffP12,nCo2	MSGet nVlrInland Picture cPicVlr VALID (nVlrInland >= 0) Of oDlg2
		@ 3.8 + nOffP12,nCo3	Say "Packing:"
		@ 3.8 + nOffP12,nCo4	MSGet nVlrPack Picture cPicVlr VALID (nVlrPack >= 0) Of oDlg2
		@ 5.0 + nOffP12,nCo1	Say "Desconto:"
		@ 5.0 + nOffP12,nCo2	MSGet nVlrDesc Picture cPicVlr VALID (nVlrDesc >= 0) Of oDlg2
		@ 5.0 + nOffP12,nCo3	Say "Outras Desp:"
		@ 5.0 + nOffP12,nCo4	MSGet nVlOutD Picture cPicVlr VALID (nVlOutD >= 0) of oDlg2
		@ 6.2 + nOffP12,nCo1	Say "Rateado por:" SIZE 4,2 Of oDlg2
		@ 6.2 + nOffP12,nCo2	Combobox cRateado ITEMS {"Peso","Preço","Quantidade"} When .T. SIZE 80,12 Of oDlg2
		@ 6.2 + nOffP12,nCo3	Say "Data Invoice:"
		@ 6.2 + nOffP12,nCo4	MSGet dDtInvoice VALID !Empty(dDtInvoice) SIZE 50,08 of oDlg2
		@ 7.4 + nOffP12,nCo1	Say "Ok Agente:" SIZE 4,2 Of oDlg2
		@ 7.4 + nOffP12,nCo2	Combobox lAgt_Ok ITEMS {"1-Sim", "2-Não"} When .T. SIZE 40,12 Of oDlg2
		@ 7.4 + nOffP12,nCo1 + nOffP12+15	Say "Data Liberação:"
		@ 7.4 + nOffP12,nCo2 + nOffP12+15	MsGet dAgt_Ok Picture "@E" When lAgt_Ok="1" SIZE 80,12 Of oDlg2
		@ 8.6 + nOffP12,nCo1	Say "Ok Ship:" SIZE 4,2 Of oDlg2
		@ 8.6 + nOffP12,nCo2	Combobox lOk_Shp ITEMS {"1-Sim", "2-Não"} When .T. SIZE 40,12 Of oDlg2
		@ 8.6 + nOffP12,nCo1 + nOffP12+15	Say "Ok Ship:"
		@ 8.6 + nOffP12,nCo2 + nOffP12+15	MsGet	dOk_Shp Picture "@E" When lOk_Shp="1"  SIZE 80,12 Of oDlg2
	    @ 9.6 + nOffP12,nCo1	Say "Itens Anuente:" SIZE 8,2 Of oDlg2
		@ 9.6 + nOffP12,nCo2	MSGet lOk_Anu  When .F. SIZE 40,12 Of oDlg2
	Activate MSDialog oDlg2 ON INIT EnchoiceBar(oDlg2,{|| IIF(CMV01ValCapa(),(lCapaOK := .T.,oDlg2:End()),)},{|| lCapaOk := .F. ,oDlg2:End() },) Centered

Return

//----------------------------------------------------------------------------------


//----------------------------------------------------------------------------------

Static Function CMV01ValCapa()
	Local lRet := .T.

	If Empty(cIncoterm)
		MsgStop("Incoterm em Branco!")
		lRet := .F.
	Else
		If !ExistCPO("SYJ",cIncoterm)
			lRet := .F.
		EndIF
	EndIF

	If nVlrFre < 0
		MsgStop("Frete não pode ser negativo!")
		lRet := .F.
	EndIF

	If nVlrSeg < 0
		MsgStop("Seguro não pode ser negativo!")
		lRet := .F.
	EndIF

	If nVlrInland < 0
		MsgStop("InLand não pode ser negativo!")
		lRet := .F.
	EndIF

	If nVlrPack < 0
		MsgStop("Packing não pode ser negativo!")
		lRet := .F.
	EndIF

	If nVlrDesc  < 0
		MsgStop("Desconto não pode ser negativo!")
		lRet := .F.
	EndIF

	If nVlOutD < 0
		MsgStop("Valor de Outras Despesas não pode ser negativo!")
		lRet := .F.
	EndIF

	If Empty(cFreInc)
		MsgStop("Informe se frete é incluso!")
		lRet := .F.
	EndIF

	If Empty(cSegInc)
		MsgStop("Informe se seguro é incluso!")
		lRet := .F.
	EndIF

	If Empty(cRateado)
		MsgStop("Informe a forma de rateio!")
		lRet := .F.
	EndIF

	If Empty(dDtInvoice)
		MsgStop("Informe a data da Invoice!")
		lRet := .F.
	EndIF

Return lRet

//----------------------------------------------------------------------------------


//----------------------------------------------------------------------------------

Static Function MontaSZM() //Verificar se a tabela SZM existe e cria ela caso necessário.
	
	Local aStrut1   := {}
	Local nArea	    := Select()
	Local cArqSZM_1 := soma1(cWKSZM)
	Local cArqSZM_2 := soma1(cArqSZM_1)
	
	If Select(cWKSZM) > 0
		(cWKSZM)->(dbCloseArea())
	EndIF

	dbselectArea("SX3")
	dbsetOrder(1)
	MsSeek("SZM")

	While !SX3->(Eof()) .And. SX3->X3_ARQUIVO == "SZM"
		If !(SX3->X3_CAMPO $ "ZM_FILIAL")// .And. X3Uso(SX3->X3_USADO)
			AADD(aStrut1, {X3_CAMPO, X3_TIPO, X3_TAMANHO, X3_DECIMAL})
		EndIF
		SX3->(DbSkip())
	End

	cArqSZM := CriaTrab(aStrut1, .T.)
	
	If File(cArqSZM_1+OrdBagExt())
		fErase(cArqSZM_1+OrdBagExt())
	EndIF
	
	If File(cArqSZM_2+OrdBagExt())
		fErase(cArqSZM_2+OrdBagExt())
	EndIF
	
	dbUseArea(.t.,,cArqSZM,cWKSZM,.T.,.F.)

	dbSelectArea(nArea)

Return

//----------------------------------------------------------------------------------


//----------------------------------------------------------------------------------

Static Function SetSZM(aLinha,cFornecedor,cForloj,cPedido) //Grava informações na SZM
Local nRec := 0

Default cFornecedor := ""
Default cForloj 	:= ""
Default cPedido := ""

	RecLock('WKSZM',.T.)
	WKSZM->ZM_FILIAL := FwXFilial('SZM')
	WKSZM->ZM_INVOICE:= aLinha[02]
	WKSZM->ZM_NAVIO  :=zRetCarUni(aLinha[13])
	WKSZM->ZM_BL     :=aLinha[12]
	WKSZM->ZM_CONT   :=zRetCarUni(aLinha[08])
	WKSZM->ZM_LOTE   := iif(nLay == 1,zRetCarUni(Alltrim(aLinha[11])) ,' ' )
	WKSZM->ZM_CASE   :=zRetCarUni(aLinha[09])
	WKSZM->ZM_PROD   := aLinha[05]
	WKSZM->ZM_DESCR  := Posicione("SB1", 1, FwxFilial("SB1") + Alltrim(aLinha[05]), "B1_DESC")
	WKSZM->ZM_QTDE   := val(aLinha[06])
	WKSZM->ZM_UNIT   := iif(nLay == 1 , zRetCarUni(Alltrim(aLinha[14])) + zRetCarUni(Alltrim(aLinha[09])),' ' )
	WKSZM->ZM_DOC    := ""
	WKSZM->ZM_SERIE  := ""
	WKSZM->ZM_FORNEC := cFornecedor
	WKSZM->ZM_LOJA   := cForloj
	WKSZM->ZM_ITEM   := StrZero( Val( aLinha[01] ), 4 )
	WKSZM->ZM_EMIS   := date()
	WKSZM->ZM_CNPJ   := ""
	WKSZM->ZM_PO_NUM := aLinha[11]
	WKSZM->ZM_LOGERR := ""
	WKSZM->ZM_POSICAO:= ""
	WKSZM->ZM_PO_SIGA:= cPedido
	//aLinha[07] //Valor Unitario
	//aLinha[10] //Peso liquido
	WKSZM->(MsUnlock())
	
	nRec := WKSZM->(RECNO())
Return nRec 

//----------------------------------------------------------------------------------


//----------------------------------------------------------------------------------

Static Function fUpdSZM(nReg,cPos,cForn,cLoja)
	Local aArea := GetArea()

	If nReg > 0

		DbSelectArea('WKSZM')
		WKSZM->(DbGoto(nReg))
		RecLock('WKSZM', .F.)
			WKSZM->ZM_POSICAO 	:= cPos
			WKSZM->ZM_FORNEC	:= cForn
			WKSZM->ZM_LOJA		:= cLoja	
		WKSZM->(MsUnlock())

	EndIf

	RestArea(aArea)

Return

//----------------------------------------------------------------------------------


//----------------------------------------------------------------------------------
Static Function zGrvArq()
	Local lLimpaAnt:= .F.
	Local cErr	:= ""
	//Local _nStatus := 0
	
	DbSelectArea('WKSZM') 
	WKSZM->(DBGOTOP())
	//lLimpaAnt = .F. //Isso deve ser retirado.
	
	ProcRegua(WKSZM->(Reccount()))

	While WKSZM->(!Eof())

		IncProc("Gravando arquivo " + cWKSZM + " - Invoice: " + WKSZM->ZM_INVOICE + " (Linha " + cValToChar(WKSZM->(Recno())) + " de " + cValToChar(WKSZM->(Reccount())) + " )" )
	
		If lLimpaAnt = .F. //Alterado conforme GAP 082 - SZM.R_E_C_D_E_L_ = SZM.R_E_C_N_O_ 
			//TcSqlExec("DELETE FROM " + RetSqlName("SZM") + " WHERE D_E_L_E_T_ = '*' AND ZM_INVOICE = '" + WKSZM->ZM_INVOICE + "' "   )
			TcSqlExec("UPDATE " + RetSqlName("SZM") + " SZM SET SZM.D_E_L_E_T_ = '*', SZM.R_E_C_D_E_L_ = SZM.R_E_C_N_O_  WHERE ZM_FILIAL = '" + FwXfilial("SZM") + "' AND ZM_INVOICE = '" + WKSZM->ZM_INVOICE+ "' ")
		
		lLimpaAnt = .T.
		EndIf

		RecLock("SZM", .T.)
			SZM->ZM_FILIAL := WKSZM->ZM_FILIAL 
			SZM->ZM_INVOICE:= WKSZM->ZM_INVOICE
			SZM->ZM_NAVIO  := WKSZM->ZM_NAVIO  
			SZM->ZM_BL     := WKSZM->ZM_BL     
			SZM->ZM_CONT   := WKSZM->ZM_CONT   
			SZM->ZM_LOTE   := WKSZM->ZM_LOTE   
			SZM->ZM_CASE   := WKSZM->ZM_CASE   
			SZM->ZM_PROD   := WKSZM->ZM_PROD   
			SZM->ZM_DESCR  := WKSZM->ZM_DESCR  
			SZM->ZM_QTDE   := WKSZM->ZM_QTDE   
			SZM->ZM_UNIT   := WKSZM->ZM_UNIT   
			SZM->ZM_DOC    := WKSZM->ZM_DOC    
			SZM->ZM_SERIE  := WKSZM->ZM_SERIE  
			SZM->ZM_FORNEC := WKSZM->ZM_FORNEC 
			SZM->ZM_LOJA   := WKSZM->ZM_LOJA   
			SZM->ZM_ITEM   := WKSZM->ZM_ITEM   
			SZM->ZM_EMIS   := WKSZM->ZM_EMIS   
			SZM->ZM_CNPJ   := WKSZM->ZM_CNPJ   
			SZM->ZM_PO_NUM := WKSZM->ZM_PO_NUM 
			SZM->ZM_LOGERR := WKSZM->ZM_LOGERR 
			SZM->ZM_POSICAO:= WKSZM->ZM_POSICAO
			SZM->ZM_PO_SIGA:= WKSZM->ZM_PO_SIGA
		SZM->(MsUnlock())
		
		WKSZM->(DBSKIP( ))
	EndDo

	If cErr <> ""
		ApMsgStop("Erros encontrados: " + cErr, "CMVEIC01")
	EndIF
Return

//----------------------------------------------------------------------------------


//----------------------------------------------------------------------------------

Static Function fAjuArr(aLinha,nLayOut)
Local aAux   := ARRAY(13)
Local cProd  := " "
Local cNCM   := " "
Local cEXNCM := " "

Default nLayOut := 5

if nLayOut == 1
	cProd  := PadR(StrTran(aLinha[05],'-'),TamSx3("B1_COD"    )[1], " ")
	cNCM   := Posicione('SB1',1,xFilial('SB1') + cProd, "B1_POSIPI")
	cEXNCM := Posicione('SB1',1,xFilial('SB1') + cProd, "B1_EX_NCM")

	aAux[01] := aLinha[04] //SEQ
	aAux[02] := aLinha[02] //INVOICE
	aAux[03] := cNCM       //NCM 
	aAux[04] := cEXNCM     //EX
	aAux[05] := cProd      //CODIGO PRODUTO
	aAux[06] := aLinha[06] //QUANTIDADE
	aAux[07] := aLinha[07] //VALOR UNITARIO
	aAux[08] := aLinha[09] //CONTAINER
	aAux[09] := aLinha[10] //CAIXAS
	aAux[10] := "0"        // PESO LIQUIDO
	aAux[11] := aLinha[11] //NUMERO DA PURCHASE ORDER
	aAux[12] := aLinha[03] //CONHECIMENTO EMBARQUE SW6
	aAux[13] := aLinha[08] //NAVIO SW6
	aadd(aAux,aLinha[01])
Else
	aAux := aClone(aLinha)
endIf

Return aAux


Static Function zRetCarUni(cConteudo)
	Local cCarEsp		:= "!@#$%¨&()+{}^~´`][;.>,<=/¢¬§ªº'?|"+'"'
	Local nI			:= 0

	//Retirando caracteres
	For nI := 1 To Len(cCarEsp)
		cConteudo := StrTran(cConteudo, SubStr(cCarEsp, nI, 1), "")
	Next nI

Return cConteudo

Static Function fAjutCaixa(cCase)

cCase := alltrim(cCase)
If Len(cCase) < 3 .and. Type(cCase) == "N"
	cCase := strzero(val(cCase),3)
endif

Return cCase

/*/{Protheus.doc} ProcessaSaldo
Atualiza o saldo dos itens.
@type function
@version 1.00
@author Luiz Alves Felizardo
@since 12/01/2026
@param aTargetItem, array, Array destino a ser atualizado
@param aSourceSaldo, array, Array fonte do saldo
@param cTipo, character, Tipo da movimenta��o (E ou S)
/*/
Static Function ProcessaSaldo(aTargetItem, aSourceSaldo, cTipo)
    
	Local nQtdNecessaria := aTargetItem[10]
	Local nY             := 0

	For nY := 1 To Len(aSourceSaldo)
		If nQtdNecessaria <= 0
			Exit
		EndIf

		aTargetItem[10] += aSourceSaldo[nY][4]
		aTargetItem[12] -= aSourceSaldo[nY][4]

		If aSourceSaldo[nY][4] >= nQtdNecessaria
			// Saldo supre a necessidade ou sobra
			aSourceSaldo[nY][4] -= nQtdNecessaria
		Else
			// Saldo insuficiente, consome tudo que tem
			aSourceSaldo[nY][4] -= aSourceSaldo[nY][4]
		EndIf		

		nQtdNecessaria  -= aSourceSaldo[nY][4]
		aTargetItem[16] := aTargetItem[10]
		aTargetItem[13] := cTipo
		aTargetItem[14] := aSourceSaldo[nY][6] // Rec
		aTargetItem[15] := aSourceSaldo[nY][5] // Chave
		aTargetItem[18] := aSourceSaldo[nY][7] // cPGI_NUM
	Next

    aTargetItem[19] := .T.             // Marcado como processado
Return Nil

/*
Layout == 1
  CKD
	LAYOUT 
	[01] LOTE
	[02] INVOICE
	[03] CONHECIMENTO EMBARQUE SW6
	[04] SEQ
	[05] CODIGO PRODUTO
	[06] QUANTIDADE
	[07] VALOR UNITARIO
	[08] NAVIO SW6
	[09] CONTAINER
	[10] CAIXAS
	[11] PO
	[12] unitizador

Layout == 5 e Geral

	Lay-out do arquivo de importacao
	[01] SEQUENCIA DO ITEM
	[02] NUMERO DA INVOICE
	[03] NCM
	[04] EX
	[05] CODIGO PRODUTO
	[06] QUANTIDADE
	[07] VALOR UNITARIO
	[08] CONTAINER
	[09] CAIXA
	[10] PESO LIQUIDO
	[11] NUMERO DA PURCHASE ORDER
	[12] CONHECIMENTO EMBARQUE
	[13] NAVIO
*/
