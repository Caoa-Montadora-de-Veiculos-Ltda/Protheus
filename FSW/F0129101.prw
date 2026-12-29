#INCLUDE "Protheus.Ch"

/*/{Protheus.doc} F0129101

Esta rotina tem como finalidade preencher os campos E1_XTPSAP/E2_XTPSAP na geração de titulos
por outras rotinas.

@author 	Gilvan Reis
@since  	23/10/25
@           SIGAFIN
@return  	Retorna ED_XTIPO     
@history    usado como gatilho no E2_NATUREZ 
            usado como gatilho no E1_NATUREZ 
/*/
User function F0129101(_Id)

	Local aArea    := FWGetArea()
	Local cAlias   := ""
	Local _QRY     := ""
	Local _QRYE2   := ""
	Local _QRYE1   := ""
	Local cTpcont  := ""

	IF _Id == "CNTA300" //Titulos provisorios Gerados via Inlusão do contrato
		
		DbSelectArea("SED")
		SED->(DbSetOrder(1))

		cTpcont := Alltrim(Posicione("CN1",1,xFilial("CN1") + CN9->CN9_TPCTO,"CN1_ESPCTR"))

		If cTpcont == "1" //Compra

			IF SED->(dbSeek(xFilial("SED") +  SE2->E2_NATUREZ))
				SE2->E2_XTPSAP := SED->ED_XTIPO
			Endif 

		EndIf

		If cTpcont == "2" //Venda

			IF SED->(dbSeek(xFilial("SED") +  SE1->E1_NATUREZ))
				SE1->E1_XTPSAP := SED->ED_XTIPO
			Endif 

		EndIf

		SED->(DbCloseArea())

	Endif

    IF _Id == "CNTA121" //Titulo Gerado via Medicao

		lVenda  := Cn121RetSt( "VENDA"  , 0, /*cPlan*/, /*cContra*/, .T., oModel )
		lCompra := Cn121RetSt( "COMPRA" , 0, /*cPlan*/, /*cContra*/, .F., oModel ) 

		oModelcxn  := oModel:GetModel('CXNDETAIL') 

		If lVenda 

			IF !Empty(M->E1_NATUREZ)

			    SED->(dbSetOrder(1))
				IF SED->(dbSeek(xFilial("SED") +  M->E1_NATUREZ))
					M->E1_XTPSAP := SED->ED_XTIPO
				Endif   

			Else

				/* Busco a natureza informada no campo CN9_NATURE, caso o campo não contenha a informação, 
				   busco no parâmetro: MV_CNNATMD */

				CN9->(DbSetOrder(1))
				DbSelectArea("CN9")
				IF Dbseek(xFilial("CN9") + oModelcxn:GetValue("CXN_CONTRA") + oModelcxn:GetValue("CXN_REVISA"))

					SED->(dbSetOrder(1))
					IF SED->(dbSeek(xFilial("SED") +  AvKey(CN9->CN9_NATURE,"ED_CODIGO")))
						M->E1_XTPSAP := SED->ED_XTIPO
					Endif 

				Else

					_NatDefaul := GetMv("MV_CNNATMD")

					SED->(dbSetOrder(1))
					IF SED->(dbSeek(xFilial("SED") +  AvKey(_NatDefaul,"ED_CODIGO")))
						M->E1_XTPSAP := SED->ED_XTIPO
					Endif 
						                                                                                                                                  
				Endif
			EndIf
   		Endif 

		If lCompra

			IF !Empty(M->E2_NATUREZ)

				SED->(dbSetOrder(1))
				IF SED->(dbSeek(xFilial("SED") +  M->E2_NATUREZ))
					M->E2_XTPSAP := SED->ED_XTIPO
				Endif   

				Else

				/* Busco a natureza informada no campo CN9_NATURE, caso o campo não contenha a informação, 
				busco no parâmetro: MV_CNNATMD */

				CN9->(DbSetOrder(1))
				DbSelectArea("CN9")
				IF Dbseek(xFilial("CN9") + oModelcxn:GetValue("CXN_CONTRA") + oModelcxn:GetValue("CXN_REVISA"))

					SED->(dbSetOrder(1))
					IF SED->(dbSeek(xFilial("SED") +  AvKey(CN9->CN9_NATURE,"ED_CODIGO")))
						M->E2_XTPSAP := SED->ED_XTIPO
					Endif 

				Else

					_NatDefaul := GetMv("MV_CNNATMD")

					SED->(dbSetOrder(1))
					IF SED->(dbSeek(xFilial("SED") +  AvKey(_NatDefaul,"ED_CODIGO")))
						M->E2_XTPSAP := SED->ED_XTIPO
					Endif 
																																							
				Endif
			EndIf
		Endif
	Endif

	If _Id == "MATA094"//Titulo gerado após a aprovação da medição de contrato

		IF SCR->CR_TIPO == "IM"

			SED->(dbSetOrder(1))
			IF SED->(dbSeek(xFilial("SED") +  M->E2_NATUREZ))
				M->E2_XTPSAP := SED->ED_XTIPO
			Endif

		EndIf

	Endif

	IF _Id $ "MATA100/MATA103" //Titulo Gerado via Doc. Entrada

		IF SF1->F1_TIPO $ "N/C"

			_QRYE2 := GetNextAlias()

			BeginSQL alias _QRYE2
				
				SELECT R_E_C_N_O_ NUMREC
				FROM %Table:SE2% SE2

				WHERE SE2.%NotDel%
				AND SE2.E2_FILIAL  = %xFilial:SE2%
				AND SE2.E2_PREFIXO = %Exp:SF1->F1_SERIE%
				AND SE2.E2_NUM     = %Exp:SF1->F1_DOC%
				AND SE2.E2_FORNECE = %Exp:SF1->F1_FORNECE%
				AND SE2.E2_LOJA    = %Exp:SF1->F1_LOJA%
			EndSQL

			(_QRYE2)->(DbGoTop())

			While (_QRYE2)->(!EOF())
						
				DbSelectArea("SE2")
				SE2->(DbGoTo((_QRYE2)->NUMREC))
				RecLock("SE2",.F.)					
				If !Empty(SE2->E2_NATUREZ) .and. SED->(DBSeek(xFilial("SED") + SE2->E2_NATUREZ))
					If !Empty(SED->ED_XTIPO)
						SE2->E2_XTPSAP := SED->ED_XTIPO 
					EndIf
				EndIf
				SE2->(MsUnlock())
					
					(_QRYE2)->(DbSkip())
			Enddo
			(_QRYE2)->(DbCloseArea())

		Endif

		If SF1->F1_TIPO $ "D"

			_QRYE1 := GetNextAlias()

			BeginSQL alias _QRYE1
			
				SELECT R_E_C_N_O_  NUMREC
				FROM %Table:SE1% SE1
				WHERE SE1.%NotDel%
				
				AND SE1.E1_FILIAL  = %xFilial:SE1%
			    AND SE1.E1_PREFIXO = %Exp:SF1->F1_SERIE%
				AND SE1.E1_NUM     =  %Exp:SF1->F1_DOC%
				AND SE1.E1_TIPO    = 'NCC'
				AND SE1.E1_CLIENTE = %Exp:SF1->F1_FORNECE%
				AND SE1.E1_LOJA    = %Exp:SF1->F1_LOJA%
			EndSQL

			(_QRYE1)->(DbGoTop())

			While (_QRYE1)->(!EOF())
				
				DbSelectArea("SE1")
				SE1->(DbGoTo((_QRYE1)->NUMREC))
				RecLock("SE1",.F.)
				//Chamado 001087 - NCC da devolução: Tipo CAOA "DV" e campos CAOA da NF de origem
				//(antes regravava o tipo pela natureza, que trazia o "PC" da venda)
				If FindFunction("U_F0120802")
					U_F0120802()
				ElseIf !Empty(SE1->E1_NATUREZ) .and. SED->(DBSeek(xFilial("SED") + SE1->E1_NATUREZ))
					If !Empty(SED->ED_XTIPO)
						SE1->E1_XTPSAP := SED->ED_XTIPO
					EndIf
				EndIf
				SE1->(MsUnlock())
				
				(_QRYE1)->(DbSkip())
			Enddo
			(_QRYE1)->(DbCloseArea())

		EndIf
    Endif

	IF _Id $ "MATA460/MATA460A/MATA461" //Doc. saida - Dev. compras - Geração GNRE

		If SF2->F2_TIPO == "N"

			_QRY := GetNextAlias()

			BeginSQL alias _QRY
				SELECT R_E_C_N_O_ NUMREC,
				       E1_CLIENTE CLI,
					   E1_LOJA LOJ
				FROM %Table:SE1% SE1
				WHERE SE1.%NotDel%
				AND SE1.E1_FILIAL  = %xFilial:SE1%
				AND SE1.E1_PREFIXO = %Exp:SF2->F2_SERIE%
				AND SE1.E1_NUM     = %Exp:SF2->F2_DOC%
				AND SE1.E1_TIPO    = 'NF'
			EndSQL

			(_QRY)->(DbGoTop())

			While (_QRY)->(!EOF())
				
				SE1->(DbGoTo((_QRY)->NUMREC))
				RecLock("SE1",.F.)
	
				If !Empty(SE1->E1_NATUREZ) .and. SED->(DBSeek(xFilial("SED") + SE1->E1_NATUREZ))
					If !Empty(SED->ED_XTIPO)
						SE1->E1_XTPSAP := SED->ED_XTIPO //Tipo Caoa
					EndIf
				EndIf
				SE1->(MsUnlock())

				fTitImp() //Verifica se gerou titulo de impostos ICMS a pagar

				(_QRY)->(DbSkip())
			Enddo

			(_QRY)->(DbCloseArea())

		ElseIf SF2->F2_TIPO $ "D/B"

			_QRY := GetNextAlias()

			SD2->(DBSeek(xFilial("SD2")+SF2->F2_DOC+SF2->F2_SERIE+SF2->F2_CLIENTE+SF2->F2_LOJA))

			BeginSQL alias _QRY
				SELECT R_E_C_N_O_ NUMREC
				FROM %Table:SE2% SE2
				WHERE SE2.%NotDel%
				AND SE2.E2_FILIAL  = %xFilial:SE2%
				AND SE2.E2_PREFIXO = %Exp:SF2->F2_SERIE%
				AND SE2.E2_NUM     = %Exp:SF2->F2_DOC%
				AND SE2.E2_TIPO    = 'NDF'
			EndSQL

			(_QRY)->(DbGoTop())

			While (_QRY)->(!EOF())
				
				SE2->(DbGoTo((_QRY)->NUMREC))
				RecLock("SE2",.F.)
				If !Empty(SE2->E2_NATUREZ) .and. SED->(DBSeek(xFilial("SED") + SE2->E2_NATUREZ))
					If !Empty(SED->ED_XTIPO)
						SE2->E2_XTPSAP := SED->ED_XTIPO
					EndIf
				EndIf
				SE2->(MsUnlock())

				(_QRY)->(DbSkip())
			Enddo
			(_QRY)->(DbCloseArea())

		Endif
	Endif

	IF _Id == "MATA953" //Apuracao de ICMS

		cAlias := Alltrim(PARAMIXB[1])

		If cAlias == "SE2"

			SED->(dbSetOrder(1))
			IF SED->(DBSeek(xFilial("SED") + SE2->E2_NATUREZ))
				(cAlias)->E2_XTPSAP	:= SED->ED_XTIPO
			Endif

		Endif

	Endif

	If _Id == "FINA090"//Baixa a pagar automatica - Gera titulos de retenção

		//Busca caso tenha os titulos filhos do titulo principal para incluir o tipo Caoa
		fTitpai(SE2->E2_PREFIXO+SE2->E2_NUM+SE2->E2_PARCELA+SE2->E2_TIPO+SE2->E2_FORNECE+SE2->E2_LOJA, SE2->E2_FILIAL)

	Endif

	If _Id == "FINA290"//Fatura a pagar

		SED->(dbSetOrder(1))
		IF SED->(DBSeek(xFilial("SED") + SE2->E2_NATUREZ))
			SE2->E2_XTPSAP	:= SED->ED_XTIPO
		Endif

	Endif

	If _Id == "FINA565"//Liquidação

	    SED->(dbSetOrder(1))
		IF SED->(DBSeek(xFilial("SED") + SE2->E2_NATUREZ))
			SE2->E2_XTPSAP	:= SED->ED_XTIPO
		Endif

	Endif

	FwRestarea(aArea)
	 
Return Nil

/*
{Protheus.doc} fTitImp
Verifica se o titulo principal gerou titulo de imposto ICMS GNRE
@author    Gilvan Reis
@since     23/01/2026
*/

Static Function fTitImp()

Local cFornST   := ""
Local cLojaST   := ""
Local nTamTpDoc := TamSX3("F6_TIPODOC")[1]
Local nTamForn	:= TamSX3("A2_COD")[1]
Local nTamLoja	:= TamSX3("A2_LOJA")[1]
Local cMVRECST	:= SuperGetMv("MV_RECEST",.F.,"")
Local aFornGNRE := StrToKarr(cMVRECST, ";")

	If Len(aFornGNRE) >= 2
		cFornST := PadR(aFornGNRE[1], nTamForn)
		cLojaST := PadR(aFornGNRE[2], nTamLoja)
	EndIf

	cFilSF6	:= xFilial("SF6")
	cFilSE2	:= xFilial("SE2")
	DbSelectArea("SF6")
	SF6->(DbsetOrder(3))
	If SF6->(DbSeek(cFilSF6+"2"+PadR(SF2->F2_TIPO,nTamTpDoc)+SF2->F2_DOC+SF2->F2_SERIE+SF2->F2_CLIENTE+SF2->F2_LOJA))

		While !SF6->(Eof()) .AND. cFilSF6 == SF6->F6_FILIAL .AND. SF6->F6_OPERNF=="2";
		                    .AND. SF6->F6_TIPODOC == PadR(SF2->F2_TIPO,nTamTpDoc) ; 
							.AND. SF6->F6_DOC== SF2->F2_DOC .AND. SF6->F6_SERIE == SF2->F2_SERIE ;
							.AND. SF6->F6_CLIFOR==SF2->F2_CLIENTE .AND.	SF6->F6_LOJA  == SF2->F2_LOJA

			DbSelectArea("SE2")
			SE2->(DbsetOrder(1))
			If SE2->(DbSeek(cFilSE2+Alltrim(SF6->F6_NUMERO)))

				Do While SE2->(!Eof()).And. SE2->E2_FILIAL == cFilSE2 .AND. alltrim(SE2->E2_PREFIXO+SE2->E2_NUM)==Alltrim(SF6->F6_NUMERO)

					If SE2->E2_ORIGEM=="MATA460A" .And. Alltrim(SE2->E2_TIPO)=="TX" .AND. cFornST+cLojaST==ALLTRIM(SE2->E2_FORNECE+SE2->E2_LOJA)
						
						DbSelectArea("SED")
						SED->(dbSetOrder(1))
						If SED->(DBSeek(xFilial("SED") + SE2->E2_NATUREZ))
							If !Empty(SED->ED_XTIPO)
								RecLock("SE2",.F.)
									SE2->E2_XTPSAP := SED->ED_XTIPO
								SE2->(MsUnlock())
							EndIf
						Endif
					   SE2->(DbSkip())					
					Endif
				EndDo
			EndIf

			SF6->(DbSkip())
		EndDo
	EndIf

Return Nil

/*/fTitpai

	Busca caso tenha os titulos filhos do titulo principal para incluir o historico

	@author Gilvan Reis
	@since 28/01/2026
/*/

Static Function fTitpai(_ChavePai, _Filial)

	Local cAliasTx := GetNextAlias()

	BeginSQL alias cAliasTx

    SELECT R_E_C_N_O_ NUMREC
    FROM %Table:SE2% SE2

    WHERE SE2.%NotDel%
    AND SE2.E2_FILIAL = %Exp:_Filial%
    AND SE2.E2_TITPAI = %Exp:_ChavePai%

	EndSQL

	(cAliasTx)->(DbGoTop())

	While (cAliasTx)->(!EOF())

		SE2->(DbGoTo((cAliasTx)->NUMREC))

		SED->(dbSetOrder(1))
		If SED->(DBSeek(xFilial("SED") + SE2->E2_NATUREZ))
			If !Empty(SED->ED_XTIPO)
				RecLock("SE2",.F.)
				SE2->E2_XTPSAP := SED->ED_XTIPO
				SE2->(MsUnlock())
			EndIf
		Endif

		(cAliasTx)->(DbSkip())

	Enddo
	
	(cAliasTx)->(DbCloseArea())

Return
