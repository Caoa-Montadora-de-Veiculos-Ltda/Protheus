#INCLUDE "TOTVS.CH"
#INCLUDE "PROTHEUS.CH"
#INCLUDE 'TBICONN.CH'
#INCLUDE 'TOPCONN.CH'

/*/{Protheus.doc} F0119902
    Inclui título para condições com Pagamento Antecipado (PA)
    @type  Function
    @author Gilvan Reis
    @since 20/01/2025
    @version version
    @see MATA120, MT120ABU 
/*/
User Function F0119902(cNumPedido, cCondPagto,aRecnoSE2RA, lCarregaTotal, cCodForn, cCodLoja,aRatCTBPC,aAdtPC,cCondPAdt)

	Local aRotinaBKP
	Local aArea
	Local cBkpMv
	Local _cPerg   As Character
	Local nTotPed := 0 as Numeric
	local nTotalGr := 0 as Numeric
	Private _dCondPar
	Private _nCondVlr
	Private lFoiCanc	:=	.F.	//MIT041_ID44

	If Empty(cNumPedido)
		Help(,1,"C7_NUM")
	Else
		aRotinaBKP	:= aClone(aRotina)
		aArea		:= GetArea()
		cBkpMv		:= ""
		_dCondVct	:= CTOD("")
		_nCondVlr	:= 0
		nTotalGr := getTotalGr(xFilial("SE2"),cNumPedido,cCodForn,cCodLoja)
		nTotPed := U_fRetTotPed(xFilial("SC7"),cNumPedido,cCodForn,cCodLoja)-nTotalGr
		IF Posicione("SE4",1,xFilial("SE4")+cCondPagto,"E4_TIPO") == "8"
			aParcelas   := Condicao(nTotPed, cCondPagto)
			If Len(aParcelas) > 0
				_dCondVct  := aParcelas[1][1]
				_nCondVlr  := aParcelas[1][2]
			Endif
		Else
				_dCondVct  := CTOD("")
				_nCondVlr  := nTotPed
		Endif

		//=======================
		//chamada da rotina FINA050 para inclusão do PA sem dados bancarios
		//======================

		Begin Transaction

			cBkpMv := MVPAGANT

			MVPAGANT := "  "

			_cPerg := "FIN050"

			SetMVValue(_cPerg,"MV_PAR05",2)
			SetMVValue(_cPerg,"MV_PAR09",2)

			Pergunte(_cPerg,.F.)

			FinA050(,,3)

			MVPAGANT := cBkpMv

			If ! lFoiCanc	// 000711
				F011TRILHA("Inclusão")	// MIT041_ID44
			Endif
		End Transaction

		RestArea(aArea)
		aSize(aArea,0)
		aArea := nil

		aRotina:= aClone(aRotinaBKP)
		aSize(aRotinaBKP,0)
		aRotinaBKP:= nil

		Pergunte("MTA120",.F.)

	Endif
Return .T.

/*/{Protheus.doc} F0119908

Inclui o vinculo Pedido x Financeiro FIE

@author Gilvan Reis
@since 02/04/2025
@Obs 
/*/

User Function F0119908(_Fil,_Cart,_NumPed,_Prefix,_NumTit,_Parcel,_Tipo,_Fornece,_Loja,_Valor)

	FIE->(dbSetOrder(3))
	If FIE->(MsSeek(_Fil+_Cart+_Fornece+_Loja+_Prefix+_NumTit+_Parcel+_Tipo+_NumPed))
		RecLock( "FIE", .F. )
	Else
		RecLock( "FIE", .T. )
	Endif

	FIE->FIE_FILIAL	:= xFilial( "FIE" )
	FIE->FIE_CART	:= _Cart
	FIE->FIE_PEDIDO	:= _NumPed
	FIE->FIE_PREFIX	:= _Prefix
	FIE->FIE_NUM	:= _NumTit
	FIE->FIE_PARCEL	:= _Parcel
	FIE->FIE_TIPO	:= _Tipo
	FIE->FIE_FORNEC	:= _Fornece
	FIE->FIE_LOJA	:= _Loja
	FIE->FIE_VALOR	:= _Valor
	FIE->FIE_SALDO	:= _Valor
	FIE->FIE_FILORI := cFilAnt

	FIE->( MsUnLock() )

Return .T.

/*/{Protheus.doc} F0119903

Se chamado pelo pedido de compra, replica dados do PC no titulo financeiro

@author Gilvan Reis
@since 02/04/2025
@Obs Funcao acionada por X3_RELACAO de cada campo
/*/

User Function F0119903(nId)

	Local cNomFor	:= ""
	Local _RetInfo
	local cFunName	:= FunName()

	Local cAliasE2  := GetNextAlias()

	If cFunName == "MATA121"

		If nId == 1 //E2_NUM - U_F0119903(1)

			_RetInfo := PADL(SC7->C7_NUM,TamSX3("E2_NUM")[1],"0")

		elseif nId == 2 //E2_FORNECE - U_F0119903(2)

			_RetInfo := SC7->C7_FORNECE

		elseif nId == 3 //E2_LOJA U_F0119903(3)

			_RetInfo := SC7->C7_LOJA

		elseif nId == 4 //E2_XPEDCOM U_F0119903(4)

			_RetInfo := SC7->C7_NUM

		elseif nId == 5 //E2_HIST U_F0119903(5)

			cNomFor := Alltrim(Posicione("SA2",1,xFilial("SA2")+SC7->C7_FORNECE+SC7->C7_LOJA,"A2_NOME"))

			_RetInfo := "ADIANT A FORN.: "+ cNomFor + " - PC: "+SC7->C7_NUM

		elseif nId == 6 //E2_TIPO - U_F0119903(6)

			_RetInfo := "PA"

		elseif nId == 7 //E2_NOMFOR U_F0119903(9)

			_RetInfo := Alltrim(Posicione("SA2",1,xFilial("SA2")+SC7->C7_FORNECE+SC7->C7_LOJA,"A2_NOME"))

		elseif nId == 9 //E2_EMISSAO

			_RetInfo := Date()//CTOD("")

		elseif nId == 17 //E2_PARCELA U_F0119903(17)

    		BeginSQL alias cAliasE2

				SELECT MAX(SE2.E2_PARCELA) PARCELA
				FROM %Table:SE2% SE2    
				WHERE SE2.E2_FILIAL   = %xFilial:SE2%  
				AND SE2.E2_XPEDCOM  = %Exp:SC7->C7_NUM%
				AND SE2.E2_FORNECE  = %Exp:SC7->C7_FORNECE%   
				AND SE2.E2_LOJA     = %Exp:SC7->C7_LOJA%  
				AND SE2.E2_TIPO     = "PA"

			EndSQL
			
			_RetInfo := If(!Eof(), SOMA1((cAliasE2)->PARCELA), "01" )

			(cAliasE2)->(dbCloseArea())
		
		ElseIF IsInCallStack("U_F0119902")
		
			If nId == 8 .OR. nId == 15  //E2_VALOR, E2_VLCRUZ U_F0119903(8) E (15)
				_RetInfo := _nCondVlr
			ElseIf nId == 10 //E2_VENCTO,E2_VENCREA U_F0119903(10)
				_RetInfo := _dCondVct
			EndIF
		
		EndIF

    /* ----- ADCIONADO EM 05/05/2025 - ID EIC08 ----- */
		// POR - EDUARDO FILHO (TOTVS HUB)
		// EICLC100 - GERAR TITULO PROVISORIO DA CARTA DE CREDITO
	ElseIf cFunName == "EICLC100"

		If nId == 1 //E2_NUM

			IF Val(SWC->WC_LC_NUM) > 0
				_RetInfo := StrZero(Val(SWC->WC_LC_NUM),TamSX3("E2_NUM")[1],0)
			ELSE
				_RetInfo := SUBSTR(SWC->WC_LC_NUM,1,TamSX3("E2_NUM")[1])
			ENDIF

		elseif nId == 5 //E2_HIST

			_RetInfo := "EIC - TITULO PROVISORIO REF. CARTA DE CREDITO NUM. - " + SWC->WC_LC_NUM

		elseif nId == 6 //E2_TIPO

			_RetInfo := "PR "

		elseif nId == 8 //E2_VALOR

			_RetInfo := SWC->WC_VLR_ABE

		elseif nId == 9 //E2_EMISSAO

			_RetInfo := SWC->WC_DT_EMI

		elseif nId == 10 //E2_VECNTO

			_RetInfo := SWC->WC_DT_VEN

		elseif nId == 11 //E2_VENCREA

			_RetInfo := SWC->WC_DT_VEN

		elseif nId == 12 //E2_XLC

			_RetInfo := SWC->WC_LC_NUM

		elseif nId == 14 //E2_PREFIXO

			_RetInfo := "EIC"

		elseif nId == 15 //E2_VLCRUZ

			_RetInfo := SWC->WC_VLR_ABE

		elseif nId == 16 //E2_MOEDA

			_RetInfo := fRetMoeda()

		elseif nId == 17 //E2_PARCELA
           
		    _RetInfo := " "

		ENDIF
    /* ----- ADCIONADO EM 05/05/2025 - ID EIC08 ----- */
		// POR - EDUARDO FILHO (TOTVS HUB)
		// U_EIC08D - GERAR TITULO DESPESAS DA CARTA DE CREDITO
	ElseIf cFunName == "U_EIC08D"

		If nId == 1 //E2_NUM

			IF Val(Z15->Z15_DESP) > 0
				_RetInfo := StrZero(Val(Z15->Z15_DESP),TamSX3("E2_NUM")[1],0)
			ELSE
				_RetInfo := SUBSTR(Z15->Z15_DESP,1,TamSX3("E2_NUM")[1])
			ENDIF

		elseif nId == 2 //E2_FORNECE

			_RetInfo := Z15->Z15_FORN

		elseif nId == 3 //E2_LOJA

			_RetInfo := "01" //Z15->Z15_LOJAF

		elseif nId == 5 //E2_HIST

			_RetInfo := "EIC - TITULO REF. A DESPESA DA CARTA DE CREDITO NUM. - " + SWC->WC_LC_NUM + " | DESPESA - " + Z15->Z15_DESP

		elseif nId == 6 //E2_TIPO

			_RetInfo := "TX "

		elseif nId == 7 //E2_NOMFOR

			_RetInfo := Alltrim(Posicione("SA2",1,xFilial("SA2")+Z15->Z15_FORN+"01","A2_NOME"))

		elseif nId == 8 //E2_VALOR

			_RetInfo := Z15->Z15_VDESP

		elseif nId == 9 //E2_EMISSAO

			_RetInfo := Z15->Z15_DATA

		elseif nId == 10 //E2_VECNTO

			_RetInfo := Z15->Z15_DTVENC

		elseif nId == 11 //E2_VENCREA

			_RetInfo := Z15->Z15_DTVENC

		elseif nId == 12 //E2_XLC

			_RetInfo := Z15->Z15_LC

		elseif nId == 13 //E2_XDSPEIC

			_RetInfo := Z15->Z15_DESP

		elseif nId == 14 //E2_PREFIXO

			_RetInfo := "EIC"

		elseif nId == 15 //E2_VLCRUZ

			_RetInfo := Z15->Z15_VDESP

		elseif nId == 16 //E2_MOEDA

			_RetInfo := 1
		
		elseif nId == 17 //E2_PARCELA
           
		    _RetInfo := " "

		ENDIF

    /* ----- ADCIONADO EM 16/10/2025 - ID EIC06 e 09 ----- */
		// POR - EDUARDO FILHO (TOTVS HUB)
		// EECAF500 - GERAR TITULO IOF E TARIFA DO CAMBIO 3/4
	ElseIf cFunName == "EECAF500"
		If nId == 1 //E2_NUM

			_RetInfo :=  SUBSTR((EEQ->EEQ_NRINVO),1,TamSX3("E2_NUM")[1])

		elseif nId == 2 //E2_FORNECE

			_RetInfo := EEQ->EEQ_FORN

		elseif nId == 3 //E2_LOJA

			_RetInfo := EEQ->EEQ_FOLOJA

		elseif nId == 5 //E2_HIST

			IF cBtn = "Manutenção de Câmbio Tipo 3/4 - IOF"
				_RetInfo := "IOF - CAMBIO 3/4 - " + EEQ->EEQ_NRINVO
			ELSEIF cBtn = "Manutenção de Câmbio Tipo 3/4 - TARIFA"
				_RetInfo := "TARIFA - CAMBIO 3/4 - " + EEQ->EEQ_NRINVO
			ENDIF

		elseif nId == 6 //E2_TIPO

			_RetInfo := "TX "

		elseif nId == 7 //E2_NOMFOR

			_RetInfo := Alltrim(Posicione("SA2",1,xFilial("SA2")+EEQ->EEQ_FORN+"01","A2_NOME"))

		elseif nId == 8 //E2_VALOR

			_RetInfo := EEQ->EEQ_VL

		elseif nId == 9 //E2_EMISSAO

			_RetInfo := EEQ->EEQ_EMISSA

		elseif nId == 10 //E2_VECNTO

			_RetInfo := EEQ->EEQ_VCT

		elseif nId == 11 //E2_VENCREA

			_RetInfo := EEQ->EEQ_VCT

		elseif nId == 13 //E2_XDSPEIC

			_RetInfo := Alltrim(Str(EEQ->(RECNO())))

		elseif nId == 14 //E2_PREFIXO

			_RetInfo := "EIC"

		elseif nId == 15 //E2_VLCRUZ

			_RetInfo := EEQ->EEQ_VL

		elseif nId == 16 //E2_MOEDA

			_RetInfo := 1
		
		elseif nId == 17 //E2_PARCELA
           
		    _RetInfo := " "

		ENDIF

	Elseif FWisInCallStack("U_F0122310")

		if nId == 14 //E2_PREFIXO
			_RetInfo := "EIC"
		elseif nId == 17
			_RetInfo := "01"
		Endif

	Endif
    /* ----- ADCIONADO EM 05/05/2025 - ID EIC08 ----- */
	// POR - EDUARDO FILHO (TOTVS HUB)
	//CASO NAO ENCONTRE A FUNÇÃO RETORNA VALOR PADRAO
	If _RetInfo = Nil
		If nId == 1 //E2_NUM

			_RetInfo := ""

		elseif nId == 2 //E2_FORNECE

			_RetInfo := ""

		elseif nId == 3 //E2_LOJA

			_RetInfo := ""

		elseif nId == 4 //E2_XPEDCOM U_F0119903(4)

			_RetInfo := ""

		elseif nId == 5 //E2_HIST

			_RetInfo := ""

		elseif nId == 6 //E2_TIPO

			_RetInfo := ""

		elseif nId == 7 //E2_NOMFOR

			_RetInfo := ""

		elseif nId == 8 //E2_VALOR

			_RetInfo := 0

		elseif nId == 9 //E2_EMISSAO

			_RetInfo := CTOD("")

		elseif nId == 10 //E2_VECNTO

			_RetInfo := CTOD("")

		elseif nId == 11 //E2_VENCREA

			_RetInfo := CTOD("")

		elseif nId == 12 //E2_XLC

			_RetInfo := ""

		elseif nId == 13 //E2_XDSPEIC

			_RetInfo := ""

		elseif nId == 14 //E2_XDSPEIC

			_RetInfo := ""

		elseif nId == 15 //E2_VLCRUZ

			_RetInfo := 0

		elseif nId == 16 //E2_MOEDA

			_RetInfo := 1

		elseif nId == 17 //E2_PARCELA
           
		    _RetInfo := " "

		ENDIF
	Endif
Return _RetInfo

/*/{Protheus.doc} F0119904

Valida se o campo E2_VALOR digitado diverge do total do pedido.

@author Gilvan Reis
@since 04/04/2025
@Obs Funcao acionada por X3_VLDUSER 
/*/

User Function F0119904()

	Local lRet       := .T.
	Local nSldTitFin := 0
	Local nTotped    := Iif(FunName() == "MATA121", U_fRetTotPed(xFilial("SC7"), SC7->C7_NUM, SC7->C7_FORNECE, SC7->C7_LOJA)/*aValores[TOTPED]*/,0)

	If E2_VALOR > nTotped .AND. FunName() == "MATA121"

		FWAlertError("O valor digitado deve ser igual ou menor que o valor total do pedido, verifique !!"+CRLF+CRLF+;
			"Valor do pedido: "+Alltrim(Transform(nTotped, "@E 999,999,999.99")), "Valor incorreto")
		lRet := .F.
	Endif

	If lRet .AND. FunName() == "MATA121" 

		nSldTitFin  := fGetSaldoFin()

		If E2_VALOR > (nTotped - nSldTitFin)

			FWAlertError("O valor digitado ultrapassa o saldo diponivel para gerar titulos para este pedido, verifique !!"+CRLF+CRLF+;
				"Valor em titulos (PA): "+Alltrim(Transform(nSldTitFin, "@E 999,999,999.99"))+CRLF+CRLF+;
				"Valor disponivel para gerar (PA): "+Alltrim(Transform((nTotped - nSldTitFin), "@E 999,999,999.99")), "Valor incorreto")
			lRet := .F.

		endif

	EndIF

Return lRet

/*/{Protheus.doc} F0119905

Valida o campo E2_TIPO

@author Gilvan Reis
@since 04/04/2025
@Obs Funcao acionada por X3_VLDUSER 
/*/

User Function F0119905()

	Local lRet      := .T.
	Local cGrupVal  := SuperGetMv("FS_C011997",.F.,"002327|002331|002332|002311")
	Local cCodUsr   := RetCodUsr()

	If Alltrim(M->E2_TIPO) == "PA" .AND. (FunName() $ "FINA050/FINA750") .And. !(cCodUsr) $ (cGrupVal)
		Help( ,, 'Help',, "Obrigatoriamente devido a regras de negocios da Caoa, documentos do tipo PA devem ser incluidos via rotina pedido de compras MATA121", 1, 0 )
		lRet    := .F.
	Endif

	If FunName() == "MATA121" .AND. Alltrim(M->E2_TIPO) <> "PA"
		Help( ,, 'Help',, "Documentos incluidos via rotina de adiantamento devem obrigatoriamente ser do tipo PA", 1, 0 )
		lRet    := .F.
	EndIf

Return lRet

/*/{Protheus.doc} fGetSaldoFin

Retorna o saldo dos titulos relacionados a um pedido de compra

@author Gilvan Reis
@since 16/07/2025
/*/

Static Function fGetSaldoFin()

	Local cAliasSld  := GetNextAlias()
	Local cRetSaldo  := 0

	BeginSQL alias cAliasSld

        SELECT SUM(E2_VALOR) SOMAVAL
        FROM %Table:SE2% SE2          
            
        WHERE SE2.%NotDel%
        AND SE2.E2_FILORIG = %Exp:SC7->C7_FILIAL%  
        AND SE2.E2_XPEDCOM = %Exp:SC7->C7_NUM%
        AND SE2.E2_FORNECE = %Exp:SC7->C7_FORNECE% 
        AND SE2.E2_LOJA    = %Exp:SC7->C7_LOJA% 
        FETCH FIRST 1 ROWS ONLY 

	EndSQL

	(cAliasSld)->(DbGoTop())

	IF (cAliasSld)->(!EOF())

		cRetSaldo := (cAliasSld)->SOMAVAL

	Endif

	(cAliasSld)->(DbCloseArea())

Return cRetSaldo

/*/{Protheus.doc} fGetSldRel

Retorna o saldo disponivel de um pedido para vinculação com PA

@author Gilvan Reis
@since 16/07/2025
/*/

Static Function fGetSldRel(_NumPed)

	Local cAliasVin  := GetNextAlias()
	Local cNumTit    := SE2->E2_NUM
	Local cRetSaldo  := 0

	BeginSQL alias cAliasVin

        SELECT SUM(FIE_VALOR) SOMVINC
        FROM %Table:FIE% FIE          
            
        WHERE FIE.%NotDel%
        AND   FIE.FIE_FILIAL = %xFilial:FIE%
        AND   FIE.FIE_PEDIDO = %Exp:_NumPed%
        AND   FIE.FIE_NUM    = %Exp:cNumTit%
        FETCH FIRST 1 ROWS ONLY 

	EndSQL

	(cAliasVin)->(DbGoTop())

	IF (cAliasVin)->(!EOF())

		cRetSaldo := (cAliasVin)->SOMVINC

	Endif

	(cAliasVin)->(DbCloseArea())

Return cRetSaldo

/*/{Protheus.doc} F0119906

Exclui um titulo PA do financeiro

@author Gilvan Reis
@since 11/04/2025
/*/

User Function F0119906(_Prefixo,_Numero,_Parcela,_Tipo,_Fornece,_Loja,_Nome,_Emiss,;
		_Venct,_Valor,_Saldo,_Hist,_FilOrig,_E2RECNO,_cPedComp)

	Local aArea             := FWGetArea()
	Local aArray            := {}
//	Local nAux              := 0
//	Local aLogAuto          := {}
	Local cLogRet           := ""
	Local cStartPath    	:= GetSrvProfString("Startpath", "\")
	Local cAliasE2  		:= GetNextAlias()

	Private lMSHelpAuto     := .T.
	//Private lAutoErrNoFile  := .T.
	Private lMsErroAuto     := .F.

	If !Empty(_E2RECNO)

		DbSelectArea("SE5")
		DbSetOrder(7)
		If !SE5->(DbSeek(xFilial("SE5") + _Prefixo + _Numero + _Parcela + _Tipo + _Fornece + _Loja))

			SE2->(dbGoTo(_E2RECNO))

			BeginSQL alias cAliasE2

				SELECT E2_PARCELA PARCELA
				FROM %Table:SE2% SE2    
				WHERE SE2.%NotDel%   
				AND SE2.E2_FILIAL   = %xFilial:SE2%  
				AND SE2.E2_XPEDCOM  = %Exp:SC7->C7_NUM%
				AND SE2.E2_FORNECE  = %Exp:SC7->C7_FORNECE%   
				AND SE2.E2_LOJA     = %Exp:SC7->C7_LOJA%  
				AND SE2.E2_TIPO     = "PA"
				ORDER BY E2_PARCELA DESC 
			EndSQL

			If (cAliasE2)->(!EOF()) .AND. SE2->E2_PARCELA <> (cAliasE2)->PARCELA
				FWAlertInfo("Primeira parcela a ser excluída é a "+(cAliasE2)->PARCELA+" !","EXCLUIR")
			Else

				IF MsgYesNo("Confirma a exclusão do titulo: "+Alltrim(_Numero)+" ?")

					Begin Transaction

						//Exclui o vinculo do PA x FIN
						U_fDesvinPA(_FilOrig,"P",_Fornece,_Loja,_Prefixo,_Numero,_Parcela,_Tipo,_cPedComp,.F.)

						DbSelectArea("SE2")
						SE2->(DbSetOrder(1))
						SE2->(dbGoTo(_E2RECNO))

						aArray := { { "E2_PREFIXO" , SE2->E2_PREFIXO        , NIL },;
							{ "E2_NUM"     , SE2->E2_NUM            , NIL },;
							{ "E2_TIPO"    , SE2->E2_TIPO           , NIL },;
							{ "E2_PARCELA" , SE2->E2_PARCELA        , NIL },;
							{ "E2_NATUREZ" , SE2->E2_NATUREZ        , NIL },;
							{ "E2_FORNECE" , SE2->E2_FORNECE        , NIL },;
							{ "E2_CONTAD"  , SE2->E2_CONTAD         , NIL },;
							{ "E2_LOJA"    , SE2->E2_LOJA           , NIL },;
							{ "E2_HIST"    , "EXCLUIDO VIA MATA120" , NIL },;
							{ "E2_EMISSAO" , SE2->E2_EMISSAO        , NIL },;
							{ "E2_VENCTO"  , SE2->E2_VENCTO         , NIL },;
							{ "E2_VENCREA" , SE2->E2_VENCREA        , NIL },;
							{ "E2_VALOR"   , SE2->E2_VALOR          , NIL }}

						MsExecAuto( { |x,y,z| FINA050(x,y,z)},aArray,,5) // 5 - Exclusão

						If lMsErroAuto
	/*/
							aLogAuto := GetAutoGRLog()

							For nAux := 1 To Len(aLogAuto)
								cLogRet += aLogAuto[nAux] + CRLF
							Next
	/*/
							cLogRet := MostraErro(cStartPath+'F0119902.log') + CRLF
							FWAlertError("Não foi possivel exluir o titulo, verifique: "+CRLF+CRLF+;
								cLogRet, "TITULO NÃO EXCLUIDO")

							DisarmTransaction()

						Else
							FWAlertSuccess("Titulo excluido com sucesso !", "TOTVS")
							F011TRILHA("Exclusão")	// MIT041_ID44
						Endif

					End Transaction

				Endif
			End

			(cAliasE2)->(dbCloseArea())

		Else
			FWAlertInfo("Título com movimentação bancária não pode ser excluído por esta rotina, consulte posição !","EXCLUIR")
		Endif
	Else
		FWAlertInfo("Posicione sobre um titulo para excluir !","EXCLUIR")
	Endif

	FWRestArea(aArea)

Return .T.

/*/{Protheus.doc} fDesvinPA

Exclui a vinculacao do PA com o financeiro

@author Gilvan Reis
@since 11/04/2025
/*/
User Function fDesvinPA(_Fil,_Cart,_Fornece,_Loja,_Prefix,_Numero,_Parcela,_Tipo,_NumPed,lexcvinc)

	Local aAreaFIE := GetArea("FIE")

	FIE->(dbSetOrder(3))
	If FIE->(MsSeek(_Fil+_Cart+_Fornece+_Loja+_Prefix+_Numero+_Parcela+_Tipo+_NumPed))
		RecLock( "FIE" )
		FIE->( DbDelete() )
		FIE->( MsUnLock() )

		IF lexcvinc
			FWAlertSuccess("O título: "+Alltrim(_Numero)+" foi desvinculado do pedido: "+(_NumPed)+". "+;
				"Proceda com a exclusão junto ao financeiro.", "TOTVS")
		Endif
	Endif

	RestArea(aAreaFIE)

Return

//EIC08 - BUSCA MOEDA VIEGNTE DO P.O. E RETORNA PARA GERAR O TITULO.
Static Function fRetMoeda()

	Local nMoeda := 1
	Local cQryMoeda := ""
	Local cAliasMoeda := GetNextAlias()

	//SWC -> SYH -> SW2
	cQryMoeda :=	" SELECT "
	cQryMoeda +=	" SYF.YF_MOEFAT  AS MOEDAPO "
	cQryMoeda +=	" FROM " + RetSqlName("SWC") + " SWC "
	cQryMoeda +=	" LEFT JOIN " + RetSqlName("SYH") + " SYH ON SYH.D_E_L_E_T_ = ' ' AND SYH.YH_FILIAL = SWC.WC_FILIAL AND SYH.YH_LC_NUM = SWC.WC_LC_NUM "
	cQryMoeda +=	" LEFT JOIN " + RetSqlName("SW2") + " SW2 ON SW2.D_E_L_E_T_ = ' ' AND SW2.W2_FILIAL = SYH.YH_FILIAL AND SW2.W2_PO_NUM = SYH.YH_PO_GI "
	cQryMoeda +=	" LEFT JOIN " + RetSqlName("SYF") + " SYF ON SYF.D_E_L_E_T_ = ' ' AND SYF.YF_MOEDA = SW2.W2_MOEDA "
	cQryMoeda +=	" WHERE 1=1 "
	cQryMoeda +=	" AND SWC.D_E_L_E_T_ = ' ' "
	cQryMoeda +=	" AND SWC.WC_FILIAL = '"+SWC->WC_FILIAL+"' "
	cQryMoeda +=	" AND SWC.WC_LC_NUM  = '"+SWC->WC_LC_NUM+"' "

	TCQUERY cQryMoeda NEW ALIAS (cAliasMoeda)

	IF (cAliasMoeda)->(!EOF())
		nMoeda := (cAliasMoeda)->MOEDAPO
	ENDIF

	(cAliasMoeda)->(DbCloseArea())

Return nMoeda


/*/{Protheus.doc} F011TRILHA()
Prepara dados para a gravação da trilha no padrão já existente
@author totvs.bandeira
@since 13/04/2026
@version 1.0
@Obs   MIT041_ID44
/*/
Static Function F011TRILHA(cDescMov)
	Local _cDoc       :=  SC7->C7_NUM
	Local _aMens      :=  {}
	Local _NumReg     :=  SC7->(RecNo())
	Local cCampoatu   :=  "E2_XPEDCOM"
	Local _cMens      := ""
	Local _cVar1      := ""
//    Local _cVar2      := SE2->E2_XPEDCOM  //Conteudo Alterado
	Local _cVar2      := cDescMov + " Título : "+ALLTRIM(SE2->(E2_PREFIXO+"/"+E2_NUM+"/"+E2_TIPO+"/"+E2_PARCELA+"/"+;
		AllTrim(Transform(SE2->E2_VALOR,PesqPict( "SE2", "E2_VALOR")))))

	cRevisObj   := "000" //CN9->CN9_REVISA  // variavel publica CRIADA no F0140501
	_cMens      :=  "Alterações no adiantamento"

	AAdd( _aMens,{   _cMens,;
		""                  ,;  //numero do item
	_NumReg            , ;  //Registro do item
	"A"                , ;  //Tipo de Operação
	cCampoatu          , ;  //Campo
	_cVar1             , ;  //Conteudo anterior
	_cVar2             , ;  //Conteudo Alterado
	RetTitle(cCampoatu), ;  //Conteudo Titulo
	_cVar2, ;
		RETCODUSR(), ;
		Date(), ;
		Time() ;
		})

//	U_ApvAudiF15(_aMens,_cDoc,"PC", .T./*_lGeral*/,_cVar2,/*_lCtr*/)
	lbkInclui	:=	INCLUI
	If cDescMov == "Inclusão"
		INCLUI := .T.
		lRevisao := .F.
	Endif
//	U_ApvAudiF15(_aMens,_cDoc,"PC", .T./*_lGeral*/,,/*_lCtr*/)
	U_ApvAudiF15(_aMens,_cDoc,"PC", /*_lGeral*/,_cVar2,/*_lCtr*/)
	INCLUI := lbkInclui

RETURN Nil

/*/{Protheus.doc} getTotalGr
    Função para retornar o total de parcelas de um pedido de compra
    @param cFilPed - Filial do pedido de compra
    @param cPedCmp - Numero do pedido de compra
    @param cCodFor - Codigo do fornecedor
    @param cLoja - Loja do pedido de compra
    @return nTotalGr - Total de parcelas do pedido de compra
*/
static function getTotalGr(cFilPed as Character, cPedCmp as Character, cCodFor as Character, cLoja as Character) as Numeric
    local nTotalGr := 0 as Numeric
    local cQuery := "" as Character
    local oQuery := nil as Object
    local cAlias := "" as Character

    cQuery := "SELECT sum(SE2.E2_VALOR) as TOTAL "
    cQuery += " FROM " + RetSqlName("SE2") + " SE2"
    cQuery += " WHERE SE2.D_E_L_E_T_ = ' ' "
    cQuery += " AND SE2.E2_FILIAL  = ? "
    cQuery += " AND SE2.E2_XPEDCOM = ? "
    cQuery += " AND SE2.E2_FORNECE = ? "
    cQuery += " AND SE2.E2_LOJA    = ? "
    oQuery := FWExecStatement():new(cQuery)
    oQuery:setString(1, cFilPed)
    oQuery:setString(2, cPedCmp)
    oQuery:setString(3, cCodFor)
    oQuery:setString(4, cLoja)
    cAlias := oQuery:openAlias()
    oQuery:destroy()
    nTotalGr := (cAlias)->TOTAL

    (cAlias)->(DbCloseArea())

return nTotalGr
