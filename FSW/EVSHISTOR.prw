#include "Totvs.ch"
#include "Protheus.ch"
#Include "TOPCONN.CH"

/*/{Protheus.doc} EVSHISTOR

Grava historicos padrao SE1/SE2 de acordo com a rotina de origem do titulo.

MIT - ID39_REQ193_ZRFI130_campos_em_massa_V2.0

@author Gilvan Reis
@since 25/08/2025
@history 	06/02/2026, Ronaldo Dantas,	Ajustes para SimpleLock()
@history 	03/12/2026, Joni Praia, Chamado 001035: historico sem o caractere "|", que e o separador do layout do TAF
            (a barra deslocava as colunas do T154 e o titulo era rejeitado na integracao com o TAF)
@return  	NIL
@obs        Acionado via ponto de entrada:

            - M460FIM / MT103FIM / FA050GRV / FA040INC

@history    -
/*/

User Function EVSHISTOR(cRotOrig)

	Local aArea    := { SD1->(FwGetArea()), SD2->(FwGetArea()), SE1->(FwGetArea()), SE2->(FwGetArea()), SA1->(FwGetArea()), SA2->(FwGetArea()), SED->(FwGetArea()), FwGetArea() }
	Local _QRYN    := GetNextAlias()
	Local _QRYE2   := GetNextAlias()
	Local _QRYE1   := GetNextAlias()
	Local _QRYD    := GetNextAlias()
	Local cPedCom  := ""
	Local cSolCom  := ""
	Local cNfori   := ""

	SED->(DBSetOrder(1)) //ED_FILIAL+ED_CODIGO
	SD2->(DBSetOrder(3)) //D2_FILIAL+D2_DOC+D2_SERIE+D2_CLIENTE+D2_LOJA+D2_COD+D2_ITEM

	Do Case
		//Documento de Saída por Pedido de Venda
		Case (cRotOrig $ "MATA460/MATA460A/MATA461")

			If SF2->F2_TIPO == "N"

				BeginSQL alias _QRYN
					SELECT R_E_C_N_O_ NUMREC
					FROM %Table:SE1% SE1
					WHERE SE1.%NotDel%
					  AND SE1.E1_FILIAL  = %xFilial:SE1%
					  AND SE1.E1_PREFIXO = %Exp:SF2->F2_SERIE%
					  AND SE1.E1_NUM     = %Exp:SF2->F2_DOC%
					  AND SE1.E1_TIPO    = 'NF'
				EndSQL

				(_QRYN)->(DbGoTop())

				While (_QRYN)->(!EOF())
					SE1->(DbGoTo((_QRYN)->NUMREC))
					RecLock("SE1",.F.)
					// Trecho Excluido abaixo pelo chamado do Guidi 000620 - Wanderley Silva
                    //SE1->E1_HIST := "PV Nº "+SE1->E1_PEDIDO+" | NF Nº "+SE1->E1_NUM+" | CLIENTE: "+SE1->E1_CLIENTE+": "+AllTrim(Posicione("SA1",1,xFilial("SA1")+SE1->E1_CLIENTE+SE1->E1_LOJA,"A1_NOME"))
					If !Empty(SE1->E1_NATUREZ) .and. SED->(DBSeek(xFilial("SED") + SE1->E1_NATUREZ))
						If !Empty(SED->ED_XTIPO)
							SE1->E1_XTPSAP := SED->ED_XTIPO //Tipo Caoa
						EndIf
					EndIf
					SE1->(MsUnlock())
					(_QRYN)->(DbSkip())
				Enddo
				(_QRYN)->(DbCloseArea())

			ElseIf SF2->F2_TIPO $ "D/B"

				//Posiciona no primeiro item da nota fiscal
				SD2->(DBSeek(xFilial("SD2")+SF2->F2_DOC+SF2->F2_SERIE+SF2->F2_CLIENTE+SF2->F2_LOJA))

				BeginSQL alias _QRYD
					SELECT R_E_C_N_O_ NUMREC
					FROM %Table:SE2% SE2
					WHERE SE2.%NotDel%
					  AND SE2.E2_FILIAL  = %xFilial:SE2%
					  AND SE2.E2_PREFIXO = %Exp:SF2->F2_SERIE%
					  AND SE2.E2_NUM     = %Exp:SF2->F2_DOC%
					  AND SE2.E2_TIPO    = 'NDF'
				EndSQL

				(_QRYD)->(DbGoTop())

				While (_QRYD)->(!EOF())
					SE2->(DbGoTo((_QRYD)->NUMREC))
					RecLock("SE2",.F.)
					If SF2->F2_TIPO == "D"
						SE2->E2_HIST := "NF. ORIGEM: "+SD2->D2_NFORI+"/"+SD2->D2_SERIORI //Gravar histório conforme solicitado no chamado 000534 - Reinaldo Dias
					Else
				  		SE2->E2_HIST := "PV Nº "+SC5->C5_NUM+" - NF Nº "+SE2->E2_NUM+" - CLIENTE: "+SE2->E2_FORNECE+": "+AllTrim(Posicione("SA2",1,xFilial("SA2")+SE2->E2_FORNECE+SE2->E2_LOJA,"A2_NOME"))
					Endif
					If !Empty(SE2->E2_NATUREZ) .and. SED->(DBSeek(xFilial("SED") + SE2->E2_NATUREZ))
						If !Empty(SED->ED_XTIPO)
							SE2->E2_XTPSAP := SED->ED_XTIPO //Tipo Caoa
						EndIf
					EndIf
					SE2->(MsUnlock())

					(_QRYD)->(DbSkip())
				Enddo
				(_QRYD)->(DbCloseArea())

			Endif

		//Documento de Entrada
		Case (cRotOrig $ "MATA100/MATA103")

			IF SF1->F1_TIPO $ "N/C"

				//Retorna os pedidos de compra amarrados ao Doc
				cPedCom := fRetPedCom(SF1->F1_FILIAL, SF1->F1_DOC, SF1->F1_SERIE, SF1->F1_FORNECE, SF1->F1_LOJA)

				//Retorna as solicitacaoes de compra amarradas aos pedidos
				If !Empty(cPedCom)
					cSolCom := fRetSolCom(SF1->F1_FILIAL, cPedCom)
				Endif

				cPedCom := Substr(cPedCom,1,Len(cPedCom)-1)
				cSolCom := Substr(cSolCom,1,Len(cSolCom)-1)

				IF Empty(cSolCom)
					cSolCom := "N/A"
				Endif

				IF Empty(cPedCom)
					cPedCom := "N/A"
				Endif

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
					SE2->E2_HIST := "SC Nº: "+ cSolCom +" - PC Nº: "+ cPedCom +" - NF Nº "+ SF1->F1_DOC +" - FORNEC: "+SF1->F1_FORNECE+": "+AllTrim(Posicione("SA2",1,xFilial("SA2")+SF1->F1_FORNECE + SF1->F1_LOJA,"A2_NOME"))
					If !Empty(SE2->E2_NATUREZ) .and. SED->(DBSeek(xFilial("SED") + SE2->E2_NATUREZ))
						If !Empty(SED->ED_XTIPO)
							SE2->E2_XTPSAP := SED->ED_XTIPO //Tipo Caoa
						EndIf
					EndIf
					SE2->(MsUnlock())
					fTitpai(SE2->E2_PREFIXO+SE2->E2_NUM+SE2->E2_PARCELA+SE2->E2_TIPO+SE2->E2_FORNECE+SE2->E2_LOJA, SE2->E2_FILIAL, cSolCom, cPedCom )
					(_QRYE2)->(DbSkip())
				Enddo
				(_QRYE2)->(DbCloseArea())

			ElseIf SF1->F1_TIPO $ "D"

				cNfori := fRetNfori(SF1->F1_FILIAL, SF1->F1_DOC, SF1->F1_SERIE, SF1->F1_FORNECE, SF1->F1_LOJA)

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
			        //SE1->E1_HIST := "NF ORIGEM: "+Alltrim(cNfori)+" | CLIENTE: "+SE1->E1_CLIENTE+": "+AllTrim(Posicione("SA1",1,xFilial("SA1")+SE1->E1_CLIENTE+SE1->E1_LOJA,"A1_NOME"))
					
                    // Trecho Excluido abaixo pelo chamado do Guidi 000620 - Wanderley Silva
                    //SE1->E1_HIST := "NF. ORIGEM: "+cNfori //Gravar histório conforme solicitado no chamado 000534 - Reinaldo Dias
					If !Empty(SE1->E1_NATUREZ) .and. SED->(DBSeek(xFilial("SED") + SE1->E1_NATUREZ))
						If !Empty(SED->ED_XTIPO)
							SE1->E1_XTPSAP := SED->ED_XTIPO //Tipo Caoa
						EndIf
					EndIf
					SE1->(MsUnlock())
					(_QRYE1)->(DbSkip())
				Enddo
				(_QRYE1)->(DbCloseArea())
			Endif

		//Conta a pagar - Titulo manual
		Case (cRotOrig $ "FINA050/FINA750")
			If IsBlind() .Or. Empty(SE2->E2_HIST)
				If Empty(SE2->E2_HIST)
					If SE2->(SimpleLock())						
						SE2->E2_HIST := "REGISTRO INCLUIDO MANUALMENTE " + "- Nº " + SE2->E2_NUM + " - FORNECE.: " + SE2->E2_FORNECE+" - "+AllTrim(Posicione("SA2",1,xFilial("SA2")+SE2->E2_FORNECE + SE2->E2_LOJA,"A2_NOME"))						
						SE2->(MsUnlock())
					EndIf				
					fTitDsd(SE2->E2_PREFIXO,SE2->E2_NUM,SE2->E2_TIPO,SE2->E2_FORNECE,SE2->E2_LOJA,SE2->E2_FILIAL)
				EndIf	
			EndIf
        //Conta a recebar - Titulo manual
		Case  (cRotOrig $ "FINA040/FINA740")
            If IsBlind() .Or. Empty(SE1->E1_HIST)
				If Empty(SE1->E1_HIST)
					If SE1->(SimpleLock())
						SE1->E1_HIST := "REGISTRO INCLUIDO MANUALMENTE " + "- Nº " + SE1->E1_NUM + " - CLIENTE: " + SE1->E1_CLIENTE+" - "+AllTrim(Posicione("SA1",1,xFilial("SA1")+SE1->E1_CLIENTE + SE1->E1_LOJA,"A1_NOME"))
						SE1->(MsUnlock())
					EndIf
				EndIf	
			EndIf	
            
		//Embarque Invoice / COMEX-EIC01
		Case (cRotOrig $ "EICFI400/EICDI501/EICAP100")
			cPrefixo := SWB->WB_PREFIXO
			cNumDup	 := SWB->WB_NUMDUP
			cParcela := SWB->WB_PARCELA
			cTipoTit := SWB->WB_TIPOTIT
			cFornece := SWB->WB_FORN
			cLoja	 := SWB->WB_LOJA
			cInvoice := SWB->WB_INVOICE
			cHawb  	 := SWB->WB_HAWB

			dbSelectArea("SE2")
			SE2->(dbSetOrder(1))
			If SE2->(DBSeek( xFilial("SE2") + cPrefixo + cNumDup + cParcela + cTipotit + cFornece + cLoja ))
				If SE2->(SimpleLock())
					If FindFunction("U_F0121601") .And. U_F0121601() .And. FindFunction("U_F0121602")
						If AllTrim(SE2->E2_TIPO) == "PA"
							SE2->E2_HIST := U_F0121602("LQ")
						Else
							SE2->E2_HIST := U_F0121602("IN")
						EndIf
					Else
						SE2->E2_HIST := "P: "+ALLTRIM(SWB->WB_HAWB)+" I: "+ALLTRIM(SWB->WB_INVOICE) + " "+ SWB->WB_FORN + SWB->WB_LOJA
					EndIf
					SE2->(MsUnLock())
				EndIf
			EndIf

	EndCase

	AEval(aArea, {|area| FwRestArea(area)})

Return Nil

/*/fRetPedCom

	Retorna os pedidos de compra vinculados ao doc entrada.

	@author Gilvan Reis
	@since 26/08/2025
/*/
Static Function fRetPedCom(_cFILIAL, _cDOC, _cSERIE, _cFORNECE, _cLOJA)

	Local cAliasPed  := GetNextAlias()
	Local cRetPedCom := ""

	BeginSQL alias cAliasPed

        SELECT DISTINCT(SD1.D1_PEDIDO) PEDCOM
        FROM %Table:SD1% SD1

        WHERE SD1.%NotDel%
        AND SD1.D1_FILIAL  = %Exp:_cFILIAL%
        AND SD1.D1_DOC     = %Exp:_cDOC%
        AND SD1.D1_SERIE   = %Exp:_cSERIE%
        AND SD1.D1_FORNECE = %Exp:_cFORNECE%
        AND SD1.D1_LOJA    = %Exp:_cLOJA%

	EndSQL

	(cAliasPed)->(DbGoTop())

	While (cAliasPed)->(!EOF())

		IF !Empty((cAliasPed)->PEDCOM)

			cRetPedCom += PEDCOM+"/"

		EndIf

		(cAliasPed)->(DbSkip())

	Enddo

	(cAliasPed)->(DbCloseArea())

Return cRetPedCom

/*/fRetSolCom

	Retorna as solicit. de compra vinculada aos pedidos de compra

	@author Gilvan Reis
	@since 26/08/2025
/*/

Static Function fRetSolCom(_cFISOL,_cPedCom)

	Local cAliasSol  := GetNextAlias()
	Local cRetSolCom := ""

	_cPedCom := '%' + FormatIn(Substr(_cPedCom,1,Len(_cPedCom)-1),"/") + '%'

	BeginSQL alias cAliasSol

        SELECT DISTINCT(C1_NUM) NUMSOL
        FROM %Table:SC1% SC1

        WHERE SC1.%NotDel%
        AND C1_FILIAL = %Exp:_cFISOL%
        AND C1_PEDIDO IN %Exp:_cPedCom%

	EndSQL

	(cAliasSol)->(DbGoTop())

	While (cAliasSol)->(!EOF())

		cRetSolCom += NUMSOL+"/"

		(cAliasSol)->(DbSkip())

	Enddo

	(cAliasSol)->(DbCloseArea())

Return cRetSolCom

/*/fRetPedCom

	Retorna os pedidos de compra vinculados ao doc entrada.

	@author Gilvan Reis
	@since 26/08/2025
/*/
Static Function fRetNfori(_cFILIAL, _cDOC, _cSERIE, _cFORNECE, _cLOJA)

	Local cAliasOrig := GetNextAlias()
	Local cRetNfori  := ""
	Local cNFOri

	BeginSQL alias cAliasOrig
        SELECT DISTINCT D1_NFORI,D1_SERIORI
        FROM %Table:SD1% SD1
        WHERE SD1.%NotDel%
        AND SD1.D1_FILIAL  = %Exp:_cFILIAL%
        AND SD1.D1_DOC     = %Exp:_cDOC%
        AND SD1.D1_SERIE   = %Exp:_cSERIE%
        AND SD1.D1_FORNECE = %Exp:_cFORNECE%
        AND SD1.D1_LOJA    = %Exp:_cLOJA%
	EndSQL

	(cAliasOrig)->(DbGoTop())

	While (cAliasOrig)->(!EOF())
		cNFOri    := Alltrim((cAliasOrig)->D1_NFORI)+"/"+Alltrim((cAliasOrig)->D1_SERIORI)
		cRetNfori += IIF(Empty(cRetNfori),cNFOri,", "+cNFOri)
		(cAliasOrig)->(DbSkip())
	Enddo

	(cAliasOrig)->(DbCloseArea())

Return(cRetNfori)

/*/fTitpai

	Busca caso tenha os titulos filhos do titulo principal para incluir o historico

	@author Gilvan Reis
	@since 26/08/2025
/*/

Static Function fTitpai(_ChavePai, _Filial, _SolCom, _PedCom)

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

		DbSelectArea("SE2")
		SE2->(DbGoTo((cAliasTx)->NUMREC))

		If !SE2->(EoF())
			RecLock("SE2",.F.)
			Replace E2_HIST WITH "SC Nº "+ _SolCom +" - PC Nº "+ _PedCom +" - NF Nº "+ SF1->F1_DOC +" - FORNEC: "+SF1->F1_FORNECE+": "+AllTrim(Posicione("SA2",1,xFilial("SA2")+SF1->F1_FORNECE + SF1->F1_LOJA,"A2_NOME"))
			MsUnlock()
		EndIf

		(cAliasTx)->(DbSkip())

	Enddo

	(cAliasTx)->(DbCloseArea())

Return

/*/fTitDsd

	Busca caso tenha os titulos filhos do titulo de desdobramento.

	@author Gilvan Reis
	@since 01/10/2025
/*/
Static Function fTitDsd(_Prefixo, _Num, _Tipo, _Fornece, _Loja,_Filial)

	Local cAliasDs := GetNextAlias()

	BeginSQL alias cAliasDs

    SELECT R_E_C_N_O_ NUMREC
    FROM %Table:SE2% SE2

    WHERE SE2.%NotDel%
    AND SE2.E2_FILIAL = %Exp:_Filial%
    AND SE2.E2_PREFIXO = %Exp:_Prefixo%
    AND SE2.E2_NUM = %Exp:_Num%
    AND SE2.E2_TIPO = %Exp:_Tipo%
    AND SE2.E2_FORNECE = %Exp:_Fornece%
    AND SE2.E2_LOJA = %Exp:_Loja%

	EndSQL

	(cAliasDs)->(DbGoTop())

	While (cAliasDs)->(!EOF())

		DbSelectArea("SE2")
		SE2->(DbGoTo((cAliasDs)->NUMREC))

		If !SE2->(EoF())
			RecLock("SE2",.F.)		
			If FWisInCallStack("U_F0122310") .and. Type("cF01223Hst") == "C" 
				SE2->E2_HIST := StrTran(cF01223Hst, "|", " - ") + " - FORN: " + SE2->E2_FORNECE + "-" + AllTrim( Posicione( "SA2"	,1	,xFilial("SA2")+SE2->E2_FORNECE+SE2->E2_LOJA	,"A2_NOME"	) )
			Else
				SE2->E2_HIST :=  "REGISTRO INCLUIDO MANUALMENTE " + "- Nº " + SE2->E2_NUM + " - FORNECE.: " + SE2->E2_FORNECE+" - "+AllTrim(Posicione("SA2",1,xFilial("SA2")+SE2->E2_FORNECE + SE2->E2_LOJA,"A2_NOME"))
			Endif
			MsUnlock()
		EndIf

		(cAliasDs)->(DbSkip())

	Enddo

	(cAliasDs)->(DbCloseArea())

Return
