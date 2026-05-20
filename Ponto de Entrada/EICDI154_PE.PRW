#INCLUDE "TOTVS.CH"
#INCLUDE "TOPCONN.CH"

/*/{Protheus.doc} EICDI154
PE para quebra de nota.
EIC010 - Quebra NF CHASSI-CONTAINER
@type function
@version 1.00
@author Rafael Garcia
@since 07/02/2019
@return logical, TRUE se executado com sucesso ou FALSE se houver erro.
@history 16/10/2025, Luiz Alves Felizardo, Adicionado rotina para distribuir os valores dos impostos e totais do item proporcionalmente a quantidade quebrada.
@see https://start.caoatec.com.br/now/sow/record/incident/fad5d7f33b85ea10f6e903f136e45a79
*/
user function EICDI154
	Local lRet 	:= .T.

	Local aArea	:= GetArea()
	Local aAreaSWV	:= SWV->(GetArea())
	Local aAreaSD1	:= SD1->(GetArea())
	Local aAreaSW8	:= SW8->(GetArea())
	Local aAreaZZ8  := ZZ8->(GetArea())
	Local cParam 	:= IIF(Type("PARAMIXB") == "A", Upper(PARAMIXB[1]), IIF(Type("PARAMIXB") == "C", Upper(PARAMIXB), ""))
	Local aDoc 	    := {}
	Local cErr      := ""
	Local cChave	:= ""
	Local cSC7Local := ""
	Local nTamLote  := TAMSX3('W8_XLOTE')[1] +1
	Local nTamCase  := TAMSX3('W8_XCASE')[1]
	Local cCase     := Space(10)
	Local _cGrpMot  := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001")) // GAP474 - ANAPOLIS


	Local nZ        := 0
	Local nW        := 0
	Local nT        := 0
	Local aLstWork1 := 0

	static lQuebra    :=.f.
	Static aContainers
	Static cCONT      := ""
	STATIC cVin	      := ""
	Static cQuebr     :="N"
	Static cCaseQbr   := ""
	Static cTpQbr     := "N" //N - Nao quebra; C - Container; X - Caixa
	Static cSerNFMae  := ""
	Static cLogPE     := ""

	cLogPE += VarInfo("PARAMIXB", PARAMIXB, , .F.)

	Do Case
		Case cParam == "ESTORNO"
			/*Begin Sequence 
				//   Se ainda não foi transmitida(ou não autorizada), pode cancelar
				if SF1->F1_FIMP $ 'N' .Or. EMPTY(SF1->F1_DAUTNFE)  
					//dDtLim := (dDtLim+dDtAtu)
					_dDtLim := ( _dDtAtu +_nDtLim )
					Break 
				Else
					//dDtLim := (dDtLim+SF1->F1_DAUTNFE)
					_dDtLim := ( SF1->F1_DAUTNFE + _nDtLim)
				Endif

				//   Até dia anterior do prazo pode cancelar sem precisar ver o horário
				//if ( dDtAtu < dDtLim  .and. SF1->F1_DAUTNFE < dDtLim )  
				if ( _dDtAtu < _dDtLim  .and. SF1->F1_DAUTNFE < _dDtLim )  
					Break 
				Endif
				// No dia do prazo pode cancelar até o horário permitido
				if ( _dDtLim == _dDtAtu ) .and. (  _cHrAtu  <= SF1->F1_HAUTNFE )
					Break 
				Endif
				_lRet := .F. 
			End  Sequence 
			
			If !_lRet .AND. (AllTrim(FWCodFil()) $ _cGrpMot)          // GAP474 - ANAPOLIS     //AllTrim(FwCodEmp()) == "2010" //Anápolis
			    _cMens := "Documento passa do Prazo de 24 Horas da autorização, não é permitido seguir com o cancelamento !"
				FWAlertWarning(_cMens, "ATENCAO")  //deixar help padrão
				Break 
    		EndIf 

			If !_lRet .AND. (AllTrim(FWCodFil()) $ _cGrpMot)          //AllTrim(FwCodEmp()) <> "2010" //Anápolis
                IF _dDtLim > _nDias
					_cMens := "Documento passa do Prazo de 24 Horas da autorização, não é permitido seguir com o cancelamento !"
					FWAlertWarning(_cMens, "ATENCAO")  //deixar help padrão
					Break 
                EndIf
    		EndIf 			
			*/
			If Vazio(SW6->W6_XDOCFIL) = .F. .AND. Findfunction("U_ZEICF016") = .T.
				aDoc := U_ZEICF016(SW6->W6_HAWB, "FILHA")
				If Len(aDoc) > 0
					Aeval(aDoc, {|x| cErr += Alltrim(x[2]) + "/" + Alltrim(x[1])  + CRLF  })
					FWAlertError("Consta geracao de notas de container para esse processo: " + CRLF + cErr, "PE_EICDI154")
					lRet := .F.
				EndIf
			Endif

		Case cParam == "GRAVA_WN"

			SW8->(dbSetOrder(6))//W8_FILIAL+W8_HAWB+W8_INVOICE+W8_PO_NUM+W8_POSICAO+W8_PGI_NUM

			SWN->WN_XCONT := WORK1->WN_XCONT
			SWN->WN_XVIN  := WORK1->WN_XVIN
			SWN->WN_XLOTE := zRetEspUni( WORK1->WN_XLOTE )

			If SW8->(dbSeek(xFilial("SW8") + SW6->W6_HAWB + WORK1->WKINVOICE + SUBSTR(Work1->WKPO_NUM + SPACE(AVSX3("WN_PO_EIC",3)),1,AVSX3("WN_PO_EIC",3)) + Work1->WKPOSICAO + Work1->WKPGI_NUM) )
				cChave := SW8->W8_XCHAVE
			EndIf

			SWV->(DbOrderNickName("CMVSWV01"))
			IF SWV->(dbSeek(xFilial("SWV") + SW6->W6_HAWB + WORK1->WKINVOICE + Work1->WKPGI_NUM + SUBSTR(Work1->WKPO_NUM + SPACE(AVSX3("WN_PO_EIC",3)),1,AVSX3("WN_PO_EIC",3)) + Work1->(WKPOSICAO+WKCOD_I+WK_LOTE)      ))
				SWN->WN_CORINT := SWV->WV_XCORIN
				SWN->WN_COREXT := SWV->WV_XCOREX
				SWN->WN_OPCION := SWV->WV_XOPC
				SWN->WN_ANOFAB := SWV->WV_XANOFB
				SWN->WN_ANOMOD := SWV->WV_XANOMD
				SWN->WN_XMOTOR := SWV->WV_XMOTOR
				SWN->WN_XCHAVE := cChave
				SWN->WN_XSERMO := SWV->WV_XSERMO
			EndIf

		Case cParam == "WORK1_NFFILHA"


		Case cParam == "ACOES_RELACIONADAS_PERSON" .AND. nTipoNF == 6
			aLstWork1   := {}
			aAreaSW8    := SW8->(GetArea())
			aAreaWK1    := Work1->(GetArea())
			cSD1Table   := RetSqlName("SD1")
			cSF1Table   := RetSqlName("SF1")
			cSWNTable   := RetSqlName("SWN")
			cSW7Table   := RetSqlName("SW7")
			cF1Filial   := FWxFilial("SF1")
			nW          := 0

			Work1->(dbGoTop())
			While Work1->(!EOF())

				If Work1->XPROC == "S"
					Work1->(DBSkip())
					Loop
				EndIf			

				cQuerySZM := " SELECT " + CRLF
				cQuerySZM += "     SD1.D1_DOC " + CRLF
				cQuerySZM += "   , SD1.D1_SERIE " + CRLF
				cQuerySZM += "   , SD1.D1_XCASE " + CRLF
				cQuerySZM += "   , SD1.D1_XCONT " + CRLF
				cQuerySZM += "   , SW7.W7_PESO " + CRLF
				cQuerySZM += "   , SWN.*" + CRLF
				cQuerySZM += " FROM " + CRLF
				cQuerySZM += "    " + cSD1Table + " SD1 (NOLOCK) " + CRLF
				cQuerySZM += "     INNER JOIN " + cSF1Table + " SF1 (NOLOCK) " + CRLF
				cQuerySZM += "        ON  SF1.F1_FILIAL  = SD1.D1_FILIAL " + CRLF
				cQuerySZM += "        AND SF1.F1_DOC     = SD1.D1_DOC " + CRLF
				cQuerySZM += "        AND SF1.F1_SERIE   = SD1.D1_SERIE " + CRLF
				cQuerySZM += "        AND SF1.F1_FORNECE = SD1.D1_FORNECE " + CRLF
				cQuerySZM += "        AND SF1.F1_LOJA    = SD1.D1_LOJA " + CRLF
				cQuerySZM += "        AND SF1.D_E_L_E_T_ = ' ' " + CRLF
				cQuerySZM += "     INNER JOIN " + cSWNTable + " SWN (NOLOCK) " + CRLF
				cQuerySZM += "        ON  SWN.WN_FILIAL  = SF1.F1_FILIAL " + CRLF
				cQuerySZM += "        AND SWN.WN_HAWB    = SF1.F1_HAWB " + CRLF
				cQuerySZM += "        AND SWN.WN_TIPO_NF = SF1.F1_TIPO_NF " + CRLF
				cQuerySZM += "        AND SWN.WN_PRODUTO = SD1.D1_COD " + CRLF
				cQuerySZM += "        AND SWN.WN_DOC     = SD1.D1_DOC " + CRLF
				cQuerySZM += "        AND SWN.WN_SERIE   = SD1.D1_SERIE " + CRLF
				cQuerySZM += "        AND SWN.WN_ITEM    = SD1.D1_ITEMPC " + CRLF
				cQuerySZM += "        AND RTRIM(SWN.WN_HAWB) || RTRIM(SWN.WN_ITEM) = RTRIM(SD1.D1_XCONHEC) " + CRLF
				cQuerySZM += "        AND SWN.D_E_L_E_T_ = ' ' " + CRLF
				cQuerySZM += "     INNER JOIN " + cSW7Table + " SW7 (NOLOCK) " + CRLF
				cQuerySZM += "        ON  SW7.W7_FILIAL  = SWN.WN_FILIAL " + CRLF
				cQuerySZM += "        AND SW7.W7_PO_NUM  = SWN.WN_PO_EIC " + CRLF
				cQuerySZM += "        AND SW7.W7_HAWB    = SWN.WN_HAWB " + CRLF
				cQuerySZM += "        AND SW7.W7_COD_I   = SWN.WN_PRODUTO " + CRLF
				cQuerySZM += "        AND RTRIM(SW7.W7_HAWB) || RTRIM(SW7.W7_POSICAO) = RTRIM(SD1.D1_XCONHEC)"
				cQuerySZM += "        AND SW7.D_E_L_E_T_ = ' ' " + CRLF
				cQuerySZM += " WHERE "  + CRLF
				cQuerySZM += "        SD1.D1_FILIAL  = '" + cF1Filial + "' " + CRLF
				cQuerySZM += "    AND SF1.F1_HAWB    = '" + SW6->W6_HAWB   + "' " + CRLF
				cQuerySZM += "    AND SF1.F1_TIPO_NF = 5 " + CRLF
				cQuerySZM += "    AND SD1.D1_XCONHEC = '" + PadR(AllTrim(SW6->W6_HAWB) + AllTrim(WORK1->WKPOSICAO), TamSX3("D1_XCONHEC")[1]) + "' " + CRLF
				cQuerySZM += "    AND SD1.D_E_L_E_T_ = ' ' " + CRLF

				cQuerySZM := ChangeQuery(cQuerySZM)
				cAliSWN   := MPSysOpenQuery(cQuerySZM)
				cFilSWN   := FWxFilial("SA2")

				(cAliSWN)->(dbGoTop())

				If (cAliSWN)->(Eof())
					aLinTRB  := {}

					For nW := 1 To Len(aDBF_Stru)
						aAdd(aLinTRB, {aDBF_Stru[nW, 1], &("Work1->" + aDBF_Stru[nW, 1])})	
					Next

					aAdd(aLinTRB, {"XPROC"   , "S"          })
					aAdd(aLstWork1, aLinTRB)
				Else
					While (cAliSWN)->(!Eof())

						If !(AllTrim((cAliSWN)->D1_XCASE) $ AllTrim((cAliSWN)->WN_XLOTE))
							(cAliSWN)->(DBSkip())
							Loop
						EndIf

						aLinTRB  := {}

						For nW := 1 To Len(aDBF_Stru)
							Do Case
								Case aDBF_Stru[nW, 1] = "WKQTDE"
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_QUANT})
								Case aDBF_Stru[nW, 1] = "WKSLDDISP"
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_QUANT})
								Case aDBF_Stru[nW, 1] = "WKFOB_R"
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_FOB_R})
								Case aDBF_Stru[nW, 1] = "WKFOBR_ORI"
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_FOB_R})
								Case aDBF_Stru[nW, 1] = "WKPRUNI"
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_PRECO})
								Case aDBF_Stru[nW, 1] = "WKVALMERC"
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_VALOR})
								Case aDBF_Stru[nW, 1] = "WV_XCASE"
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->D1_XCASE})
								Case aDBF_Stru[nW, 1] = "WV_XCONT"
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->D1_XCONT})
								Case aDBF_Stru[nW, 1] = "WKFRETE"
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_FRETE})	
								Case aDBF_Stru[nW, 1] = "WKPESOL"
									If lMV_NF_MAE .And. nTipoNF==6
										aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->W7_PESO})
									Else
										aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_PESOL})
									EndIf
								Case aDBF_Stru[nW, 1] = "WKSEGURO"
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_SEGURO})	
								Case aDBF_Stru[nW, 1] = "WKCIF"
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_CIF   })	
								Case aDBF_Stru[nW, 1] = "WKDESPCIF"
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], Round((cAliSWN)->(WN_CIF-WN_FOB_R-WN_FRETE-WN_SEGURO-WN_VLACRES+WN_VLDEDUC),2)})
								Case aDBF_Stru[nW, 1] = "WKIITX"
								 	aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_IITX  })
								Case aDBF_Stru[nW, 1] = "WKIIVAL"
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_IIVAL})	
								Case aDBF_Stru[nW, 1] = "WKBASEICMS"
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_BASEICM})					 				
								Case aDBF_Stru[nW, 1] = "WKICMS_A"
								 	aAdd(aLinTRB, {aDBF_Stru[nW, 1], 0}) //, (cAliSWN)->WN_ICMS_A})
								Case aDBF_Stru[nW, 1] = "WKVL_ICM"
								 	aAdd(aLinTRB, {aDBF_Stru[nW, 1], 0}) //, (cAliSWN)->WN_VL_ICM})
								Case aDBF_Stru[nW, 1] = "WKOUT_DESP"
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], 0}) //(cAliSWN)->WN_DESPESA})
								Case aDBF_Stru[nW, 1] = "WKVLDEVII"
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], 0}) //(cAliSWN)->WN_VLDEVII})
								Case aDBF_Stru[nW, 1] = "WKDESPICM"
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], 0}) //(cAliSWN)->WN_DESPICM})
								Case aDBF_Stru[nW, 1] = "WKVLACRES" .AND. lAcresDeduc
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_VLACRES})
								Case aDBF_Stru[nW, 1] = "WKVLDEDUC" .AND. lAcresDeduc
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_VLDEDUC})
								Case aDBF_Stru[nW, 1] = "WKVLUPIS"
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], 0}) //(cAliSWN)->WN_VLUPIS})
								Case aDBF_Stru[nW, 1] = "WKBASPIS"
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], 0}) //(cAliSWN)->WN_BASPIS})
								Case aDBF_Stru[nW, 1] = "WKPERPIS"
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], 0}) //(cAliSWN)->WN_PERPIS})
								Case aDBF_Stru[nW, 1] = "WKVLRPIS"
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], 0}) //(cAliSWN)->WN_VLRPIS})
								Case aDBF_Stru[nW, 1] = "WKVLUCOF"
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], 0}) //(cAliSWN)->WN_VLUCOF})
								Case aDBF_Stru[nW, 1] = "WKBASCOF"
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], 0}) //(cAliSWN)->WN_BASCOF})
								Case aDBF_Stru[nW, 1] = "WKPERCOF"
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], 0}) //(cAliSWN)->WN_PERCOF})
								Case aDBF_Stru[nW, 1] = "WKVLRCOF"
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], 0}) //(cAliSWN)->WN_VLRCOF})
								Case aDBF_Stru[nW, 1] = "WKIPIBASE"
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], 0}) //(cAliSWN)->WN_IPIBASE})
								Case aDBF_Stru[nW, 1] = "WKIPIVAL"
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], 0}) //(cAliSWN)->WN_VALIPI})
								Case aDBF_Stru[nW, 1] = "WKRECMAE"
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->R_E_C_N_O_})
								Otherwise
									aAdd(aLinTRB, {aDBF_Stru[nW, 1], &("Work1->" + aDBF_Stru[nW, 1])})	
							EndCase
						Next
						aAdd(aLinTRB, {"XPROC", "S"})
						aAdd(aLstWork1, aLinTRB)

						(cAliSWN)->(DBSkip())
					End
				EndIf
				
				(cAliSWN)->(DbCloseArea())
				RecLock("Work1", .F.)
				Work1->(DBDelete())
				Work1->(MsUnlock())				

				Work1->(DBSkip())
			End

			cLogData := ""
			For nT := 1 To Len(aDBF_Stru)
				cLogData += aDBF_Stru[nT, 1] + ";"
			End
			cLogData += CRLF

			For nT := 1 to Len(aLstWork1)
				RecLock("Work1", .T.)
				For nW := 1 To Len(aLstWork1[nT])
					If aLstWork1[nT, nW, 1] $ "QTDORI|PERCITEM"
						Loop
					EndIf
					cLogData += StrTran(cValToChar(aLstWork1[nT, nW, 2]),".",",") + ";"
					&("Work1->" + aLstWork1[nT, nW, 1]) := aLstWork1[nT, nW, 2]
				Next
				cLogData += CRLF
				Work1->(MsUnlock())
			Next

			MemoWrite("C:\TEMP\EICDI154_QUEBRA_NOTA_FILHA_" + DToS(dDataBase) + "_" + StrTran(Time(),":", "") + ".csv", cLogData)

			nFOB_R    := 0
			nFreteNew := 0
			nSEGURO   := 0
			nCIFNew   := 0
			MDI_OUTR  := 0
			nNBM_II   := 0
			nNBM_IPI  := 0
			nNBM_ICMS := 0
			nNBM_PIS  := 0
			nNBM_COF  := 0

			Work1->(DBGoTop())
			While Work1->(!EOF())
				nFOB_R   +=Work1->WKFOB_R
				nFreteNew+=Work1->WKFRETE
				nSEGURO  +=Work1->WKSEGURO
				nCIFNew  +=Work1->WKCIF
				MDI_OUTR +=Work1->WKOUT_DESP
				nNBM_II  +=Work1->WKIIVAL
				nNBM_IPI +=Work1->WKIPIVAL
				nNBM_ICMS+=Work1->WKVL_ICM
				nNBM_PIS +=Work1->WKVLRPIS
				nNBM_COF +=Work1->WKVLRCOF

				Work1->(DBSkip())
			End

			Work1->(DBSETORDER(7))

			RestArea(aAreaSW8)
			Work1->(DBGoTop())
			Work2->(DBGoTop())

		Case cParam == "GERA_MAINWND" .AND. nTipoNF == 5

			aLstWork1 := {}
			aAreaSW8  := SW8->(GetArea())
			aAreaWK1  := Work1->(GetArea())
			cZMTable  := RetSqlName("SZM")
			cFilSZM   := FWxFilial("SZM")
			nW        := 0
			cLog      := ""

			Work1->(dbGoTop())
			While Work1->(!EOF())

				If AllTrim(WORK1->WK_NFE) != "" .OR. Work1->XPROC == "S"
					Work1->(DBSkip())
					Loop
				EndIf

				cCaixa    := Work1->WV_XCONT
				cCont     := Work1->WV_XCASE

				cQuerySZM := " SELECT "
				cQuerySZM += "     SZM.ZM_QTDE "
				cQuerySZM += "   , SZM.ZM_CASE "
				cQuerySZM += "   , SZM.ZM_CONT "
				cQuerySZM += " FROM "
				cQuerySZM += "    " + cZMTable + " SZM (NOLOCK) "
				cQuerySZM += " WHERE "
				cQuerySZM += "        SZM.ZM_FILIAL  = '" + cFilSZM          + "' "
				cQuerySZM += "    AND SZM.ZM_INVOICE = '" + Work1->WKINVOICE + "' "
				cQuerySZM += "    AND SZM.ZM_PROD    = '" + Work1->WKCOD_I   + "' "
				cQuerySZM += "	  AND SZM.ZM_POSICAO = '" + Work1->WKPOSICAO + "' "
				cQuerySZM += "    AND SZM.D_E_L_E_T_ = ' ' "
				cQuerySZM := ChangeQuery(cQuerySZM)
				cAliSZM   := MPSysOpenQuery(cQuerySZM)

				(cAliSZM)->(dbGoTop())

				lIncWORK1 := .F.
				nQtdOri   := Work1->WKQTDE
				nQtdTot   := 0

				While (cAliSZM)->(!Eof())

					aLinTRB := {}

					For nW := 1 To Len(aDBF_Stru)
						Do Case
							Case aDBF_Stru[nW, 1] = "WKQTDE"
								nQtdTot += (cAliSZM)->ZM_QTDE
								aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSZM)->ZM_QTDE})

							Case aDBF_Stru[nW, 1] = "WV_XCASE"
								aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSZM)->ZM_CASE})

							Case aDBF_Stru[nW, 1] = "WV_XCONT"
								aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSZM)->ZM_CONT})

							Case aDBF_Stru[nW, 1] = "WN_XCONT"
								aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSZM)->ZM_CONT})							

							Case aDBF_Stru[nW, 1] = "WN_XLOTE"
								cLoteLin := Left(Work1->WN_XLOTE, AvSx3("WN_XLOTE", 3))
								cLoteLin := AllTrim(cLoteLin) + AllTrim((cAliSZM)->ZM_CASE)
								aAdd(aLinTRB, {aDBF_Stru[nW, 1], cLoteLin})

							Case aDBF_Stru[nW, 1] = "WKVALMERC"
								aAdd(aLinTRB, {aDBF_Stru[nW, 1], Work1->WKPRUNI * (cAliSZM)->ZM_QTDE})

							Otherwise
								aAdd(aLinTRB, {aDBF_Stru[nW, 1], &("Work1->" + aDBF_Stru[nW, 1])})	
						EndCase
					Next

					nPerc := Round(((cAliSZM)->ZM_QTDE * 100) / Work1->WKQTDE, 2)
					aAdd(aLinTRB, {"QTDORI"  , Work1->WKQTDE})
					aAdd(aLinTRB, {"XPROC"   , "S"          })
					aAdd(aLinTRB, {"PERCITEM", nPerc        })

					aAdd(aLstWork1, aLinTRB)

					lIncWORK1 := .T.

					(cAliSZM)->(DBSkip())
				End

				(cAliSZM)->(DbCloseArea())

				If lIncWORK1
					RecLock("Work1", .F.)
					Work1->(DBDelete())
					Work1->(MsUnlock())
				Else
					RecLock("Work1", .F.)
					Work1->XPROC := "S"
					Work1->(MsUnlock())
				EndIf
				
				Work1->(DBSkip())
			End

			cLog := ""
			For nT := 1 To Len(aDBF_Stru)
				cLog += aDBF_Stru[nT, 1] + ";"
			End
			cLog += "QTDORI;PERCITEM;" + CRLF

			For nT := 1 to Len(aLstWork1)
				RecLock("Work1", .T.)
				For nW := 1 To Len(aLstWork1[nT])
					If aLstWork1[nT, nW, 1] $ "QTDORI|PERCITEM"
						Loop
					EndIf

					&("Work1->" + aLstWork1[nT, nW, 1]) := aLstWork1[nT, nW, 2]
				Next

				nTotItem := Len(aLstWork1[nT])
				nPerItem := aLstWork1[nT, nTotItem, 2] / 100 

				Work1->WKVL_ICM   := fRatValCp("WKVL_ICM"  , nPerItem, aDBF_Stru)
				Work1->WKIPIVAL   := fRatValCp("WKIPIVAL"  , nPerItem, aDBF_Stru)
				Work1->WKVLDEVII  := fRatValCp("WKVLDEVII" , nPerItem, aDBF_Stru)
				Work1->WKVLDEIPI  := fRatValCp("WKVLDEIPI" , nPerItem, aDBF_Stru)
				Work1->WKIIVAL    := fRatValCp("WKIIVAL"   , nPerItem, aDBF_Stru)
				Work1->WKRATEIO   := fRatValCp("WKRATEIO"  , nPerItem, aDBF_Stru)
				Work1->WKPESOL    := fRatValCp("WKPESOL"   , nPerItem, aDBF_Stru)
				Work1->WKPESOBR   := fRatValCp("WKPESOBR"  , nPerItem, aDBF_Stru)
				Work1->WKRATPESO  := fRatValCp("WKRATPESO" , nPerItem, aDBF_Stru)
				Work1->WKSEGURO   := fRatValCp("WKSEGURO"  , nPerItem, aDBF_Stru)
				Work1->WKRATPESO  := fRatValCp("WKRATPESO" , nPerItem, aDBF_Stru)
				Work1->WKRATQTDE  := fRatValCp("WKRATQTDE" , nPerItem, aDBF_Stru)
				Work1->WKCIF      := fRatValCp("WKCIF"     , nPerItem, aDBF_Stru)
				Work1->WKOUT_DESP := fRatValCp("WKOUT_DESP", nPerItem, aDBF_Stru)
				Work1->WKFRETE    := fRatValCp("WKFRETE"   , nPerItem, aDBF_Stru)
				Work1->WKIPIBASE  := fRatValCp("WKIPIBASE" , nPerItem, aDBF_Stru)
				Work1->WKDESCONT  := fRatValCp("WKDESCONT" , nPerItem, aDBF_Stru)
				Work1->WKFOB_R    := fRatValCp("WKFOB_R"   , nPerItem, aDBF_Stru)
				Work1->WKVLUPIS   := fRatValCp("WKVLUPIS"  , nPerItem, aDBF_Stru)
				Work1->WKBASPIS   := fRatValCp("WKBASPIS"  , nPerItem, aDBF_Stru)
				Work1->WKVLRPIS   := fRatValCp("WKVLRPIS"  , nPerItem, aDBF_Stru)
				Work1->WKVLUCOF   := fRatValCp("WKVLUCOF"  , nPerItem, aDBF_Stru)
				Work1->WKBASCOF   := fRatValCp("WKBASCOF"  , nPerItem, aDBF_Stru)
				Work1->WKVLRCOF   := fRatValCp("WKVLRCOF"  , nPerItem, aDBF_Stru)
				Work1->WKVLCOFM   := fRatValCp("WKVLCOFM"  , nPerItem, aDBF_Stru)
				Work1->WKVLPISM   := fRatValCp("WKVLPISM"  , nPerItem, aDBF_Stru)
				Work1->WKVLRIOF   := fRatValCp("WKVLRIOF"  , nPerItem, aDBF_Stru)
				Work1->WKDESCONI  := fRatValCp("WKDESCONI" , nPerItem, aDBF_Stru)
				Work1->WKDESPADU  := fRatValCp("WKDESPADU" , nPerItem, aDBF_Stru)
				Work1->WKVLRIOF   := fRatValCp("WKVLRIOF"  , nPerItem, aDBF_Stru)
				Work1->WKDESPICM  := fRatValCp("WKDESPICM" , nPerItem, aDBF_Stru)
				Work1->WKBASEICMS := fRatValCp("WKBASEICMS", nPerItem, aDBF_Stru)

				nColQOri := Len(aLstWork1[nT]) - 2

				Work1->(MsUnlock())

				For nW := 1 To Len(aDBF_Stru)
					cLog += StrTran(cValToChar(&(aDBF_Stru[nW, 1])), ".", ",") + ";"
				End
				nColQOri := Len(aLstWork1[nT]) - 2
				nColPerc := nColQOri + 2
				cLog += StrTran(cValToChar(aLstWork1[nT, nColQOri, 2]), ".", ",") + ";"
				cLog += StrTran(cValToChar(aLstWork1[nT, nColPerc, 2]), ".", ",") + ";"
				cLog += CRLF				
			Next

			nFOB_R    := 0
			nFreteNew := 0
			nSEGURO   := 0
			nCIFNew   := 0
			MDI_OUTR  := 0
			nNBM_II   := 0
			nNBM_IPI  := 0
			nNBM_ICMS := 0
			nNBM_PIS  := 0
			nNBM_COF  := 0

			Work1->(DBGoTop())
			While Work1->(!EOF())
				nFOB_R   +=Work1->WKFOB_R
				nFreteNew+=Work1->WKFRETE
				nSEGURO  +=Work1->WKSEGURO
				nCIFNew  +=Work1->WKCIF
				MDI_OUTR +=Work1->WKOUT_DESP
				nNBM_II  +=Work1->WKIIVAL
				nNBM_IPI +=Work1->WKIPIVAL
				nNBM_ICMS+=Work1->WKVL_ICM
				nNBM_PIS +=Work1->WKVLRPIS
				nNBM_COF +=Work1->WKVLRCOF

				Work1->(DBSkip())
			End

			Work1->(DBSETORDER(7))
			Work1->(dbGoTop())

			MemoWrite("c:\temp\EICDI154_QuebraNota_" + DToS(dDataBase) + "_" + StrTran(Time(),":", "") + ".csv", cLog)

			RestArea(aAreaSW8)

		Case cParam == "GRAVA_SWN_EI2"
			nRecSD1 := SD1->(Recno())
			aOrd    := SaveOrd("SD1")
			cConhec := PadR(AllTrim(SW6->W6_HAWB) + AllTrim(WORK1->WKPOSICAO), TamSX3("D1_XCONHEC")[1])
			cEmpSD1 := AllTrim(FwCodEmp())
			cFilSD1 := AllTrim(FwFilial())

			SD1->(DbSetOrder(1))
			cChaveSD1 := FWxFilial("SD1")+SWN->WN_DOC+SWN->WN_SERIE+SWN->WN_FORNECE+SWN->WN_LOJA+SWN->WN_PRODUTO+STRZERO(SWN->WN_LINHA,4)
			If SD1->(MsSeek(cChaveSD1))
				nValUni := NoRound(SD1->D1_TOTAL/SD1->D1_QUANT, 5)
				nTotal  := NoRound(SD1->D1_QUANT * nValUni    , 2)
				If ( AllTrim(FWCodFil()) $ _cGrpMot) // GAP474 - ANAPOLIS
					RECLOCK("SD1",.F.)
						SD1->D1_XCONT 	:= IIF(!Empty(SD1->D1_XCONT  ), SD1->D1_XCONT  , WORK1->WN_XCONT         )	
						SD1->D1_CHASSI	:= IIF(!Empty(SD1->D1_CHASSI ), SD1->D1_CHASSI , WORK1->WN_XVIN          )
						SD1->D1_CORINT	:= IIF(!Empty(SD1->D1_CORINT ), SD1->D1_CORINT , SWN->WN_CORINT          )
						SD1->D1_COREXT	:= IIF(!Empty(SD1->D1_COREXT ), SD1->D1_COREXT , SWN->WN_COREXT          )
						SD1->D1_OPCION	:= IIF(!Empty(SD1->D1_OPCION ), SD1->D1_OPCION , SWN->WN_OPCION          )
						SD1->D1_ANOFAB	:= IIF(!Empty(SD1->D1_ANOFAB ), SD1->D1_ANOFAB , Right(SWN->WN_ANOFAB, 2))
						SD1->D1_XANOFAB	:= IIF(!Empty(SD1->D1_XANOFAB), SD1->D1_XANOFAB, SWN->WN_ANOFAB          )
						SD1->D1_ANOMOD	:= IIF(!Empty(SD1->D1_ANOMOD ), SD1->D1_ANOMOD , SWN->WN_ANOMOD          )
						SD1->D1_XCASE   := IIF(!Empty(SD1->D1_XCASE  ), SD1->D1_XCASE  , WORK1->WV_XCASE         )
						SD1->D1_XCONHEC := IIF(!Empty(SD1->D1_XCONHEC), SD1->D1_XCONHEC, cConhec                 )
					SD1->(MSUNLOCK())
				Else
					RECLOCK("SD1",.F.)
						SD1->D1_VUNIT   := nValUni
						SD1->D1_TOTAL   := nTotal
						SD1->D1_XCONT   := WORK1->WN_XCONT	
						SD1->D1_CHASSI  := WORK1->WN_XVIN
						SD1->D1_XCASE   := WORK1->WV_XCASE
						SD1->D1_XCONHEC := cConhec
					MSUNLOCK()
				EndIf
			endif

			SD1->(dbGoTo(nRecSD1))
			RestOrd(aOrd)

		Case cParam == 'WORK_BROWSES'
			aAdd(TB_Campos2,{ "WN_XCONT" ,"",AvSx3("WN_XCONT", 5),AvSx3("WN_XCONT", 6) })
			aAdd(TB_Campos2,{ "WV_XCASE" ,"",AvSx3("WV_XCASE", 5),AvSx3("WV_XCASE", 6) })			
			aAdd(TB_Campos2,{ "WN_XVIN"  ,"",AvSx3("WN_XVIN" , 5),AvSx3("WN_XVIN" , 6) })
			aAdd(TB_Campos2,{ "WN_XLOTE" ,"",AvSx3("WN_XLOTE", 5),AvSx3("WN_XLOTE", 6) })

		Case cParam == "ADD_ESTRU_WORK1"
			AAdd( aDBF_Stru, {"WV_XCONT", "C", AvSx3("WV_XCONT", 3), 0} )
			AAdd( aDBF_Stru, {"WV_XVIN" , "C", AvSx3("WV_XVIN" , 3), 0} )
			AAdd( aDBF_Stru, {"WV_XCASE", "C", AvSx3("WV_XCASE", 3), 0} )

			AAdd( aDBF_Stru, {"WN_XCONT", "C", AvSx3("WN_XCONT", 3), 0} )
			AAdd( aDBF_Stru, {"WN_XVIN"	, "C", AvSx3("WN_XVIN" , 3), 0} )
			AAdd( aDBF_Stru, {"WN_XLOTE", "C", AvSx3("WN_XLOTE", 3), 0} )

			AAdd( aDBF_Stru, {"XPROC"   , "C", 1                   , 0} )

		Case cParam == 'LER_SF1_SWN'
			WORK1->WN_XCONT := SWV->WV_XCONT
			WORK1->WN_XVIN  := SWV->WV_XVIN
			WORK1->WN_XLOTE := zRetEspUni( Alltrim(SWV->WV_LOTE)+Alltrim(SWV->WV_XCASE) )
			WORK1->WV_XCASE := SWV->WV_XCASE

		Case cParam == "GRV_WORK1"
			WORK1->WV_XCONT := IIF(EMPTY(WORK1->WV_XCONT), SWV->WV_XCONT, WORK1->WV_XCONT)
			WORK1->WV_XVIN  := IIF(EMPTY(WORK1->WV_XVIN ), SWV->WV_XVIN , WORK1->WV_XVIN )
			WORK1->WV_XCASE := IIF(EMPTY(WORK1->WV_XCASE), SWV->WV_XCASE, WORK1->WV_XCASE)

			WORK1->WN_XCONT := IIF(EMPTY(WORK1->WN_XCONT), SWV->WV_XCONT, WORK1->WV_XCONT)
			WORK1->WN_XVIN  := IIF(EMPTY(WORK1->WN_XVIN ), SWV->WV_XVIN , WORK1->WV_XVIN )
			WORK1->WN_XLOTE := IIF(EMPTY(WORK1->WN_XLOTE), zRetEspUni( Alltrim(SWV->WV_LOTE)+Alltrim(SWV->WV_XCASE) ), WORK1->WN_XLOTE)

		Case cParam == "PESONEW"

			RecLock("WORK1",.F.)
			WORK1->WN_XCONT := IIF(EMPTY(WORK1->WN_XCONT), SW8->W8_XCONT                         , WORK1->WN_XCONT)
			WORK1->WN_XVIN  := IIF(EMPTY(WORK1->WN_XVIN ), SW8->W8_XVIN                          , WORK1->WN_XVIN )
			WORK1->WV_XCONT := IIF(EMPTY(WORK1->WV_XCONT), SW8->W8_XCONT                         , WORK1->WV_XCONT)
			WORK1->WV_XVIN  := IIF(EMPTY(WORK1->WV_XVIN ), SW8->W8_XVIN                          , WORK1->WV_XVIN )
			WORK1->WN_XLOTE := IIF(EMPTY(WORK1->WN_XLOTE), zRetEspUni( SW8->(W8_XLOTE+W8_XCASE) ), WORK1->WN_XLOTE)
			WORK1->WV_XCASE := IIF(EMPTY(WORK1->WV_XCASE), SW8->W8_XCASE                         , WORK1->WV_XCASE)
			WORK1->(MsUnLock())

			cCodProd := WORK1->WKCOD_I
			nRecWrk1 := WORK1->(Recno())

			While WORK1->(!Eof())

				If WORK1->WKCOD_I != cCodProd
					WORK1->(DBSkip())
					Loop
				EndIf

				RecLock("WORK1",.F.)
				WORK1->WN_XCONT := IIF(EMPTY(WORK1->WN_XCONT), SW8->W8_XCONT                         , WORK1->WN_XCONT)
				WORK1->WN_XVIN  := IIF(EMPTY(WORK1->WN_XVIN ), SW8->W8_XVIN                          , WORK1->WN_XVIN )
				WORK1->WV_XCONT := IIF(EMPTY(WORK1->WV_XCONT), SW8->W8_XCONT                         , WORK1->WV_XCONT)
				WORK1->WV_XVIN  := IIF(EMPTY(WORK1->WV_XVIN ), SW8->W8_XVIN                          , WORK1->WV_XVIN )
				WORK1->WN_XLOTE := IIF(EMPTY(WORK1->WN_XLOTE), zRetEspUni( SW8->(W8_XLOTE+W8_XCASE) ), WORK1->WN_XLOTE)
				WORK1->WV_XCASE := IIF(EMPTY(WORK1->WV_XCASE), SW8->W8_XCASE                         , WORK1->WV_XCASE)
				WORK1->(MsUnLock())				

				WORK1->(DBSkip())
			End

			WORK1->(DBGoTo(nRecWrk1))

		Case cParam == "CRIA_INDICE"
			lQuebra := .F.
			cTpQbr  := "N"

			DBSelectArea("ZZ8")
			ZZ8->(DBSetOrder(1))//ZZ8_FILIAL+Z88_CODIGO

			If ZZ8->(MsSeek(xFilial("ZZ8") + SW6->W6_XTIPIMP))
				If ZZ8->ZZ8_QBNF <> '4'
					lQuebra:= .T.
					If ZZ8->ZZ8_QBNF = "5"
						cTpQbr  := "X"
						cCpoind := "WV_XCONT+WV_XCASE"
					Else
						cTpQbr  := "C"
						cCpoInd := "WKFORN" + If(EICLoja(), "+WKLOJA", "") + "+WK_CFO+WKACMODAL+WK_OPERACA+WV_XCONT+WV_XVIN"
					EndIf
				EndIf
			EndIf

		Case cParam == "ALTERA_INDICE" .AND. nTipoNF == 5
			if lQuebra
				Work1->(DBSETORDER(7))
			endif
		Case cParam == 'VALNFE'
			//if MsgYesNo("Deseja quebrar as nots por Chassi/Container?") Passou aqui primeiro
			cQuebr    := "S"
			nWK1Ordem := 7
			//ENDIF
		Case cParam == 'QUEBRA_NF'
			cCONT    := Work1->WV_XCONT
			cVin     := Work1->WV_XVIN
			cCaseQbr := Work1->WN_XCONT + Work1->WV_XCASE

		Case cParam == "TEM_OUTRA_QUEBRA"
			if lQuebra
				lquebra_espe:= .t.
			endif
			
		Case cParam == "QUEBROU_NF" //.AND. nTipoNF == 5
			WORK1->(dbSetOrder(7))

			cArqLog := ""

			If cTpQbr = "X"
				lQuebrou_NF := .F.
				IF nItem >= GetMV("MV_NUMITEN")
					lQuebrou_NF := .T.
					cCaseQbr    := Work1->(WV_XCONT+WV_XCASE)
					IF !EMPTY(CNUMERO)
						cNumero          := NxtSx5Nota(cSerie, .T., GetNewPar("MV_TPNRNFS","1"))
						WORK1->WK_NFE    := CNUMERO
						WORK1->WK_SE_NFE := CSERIE
					endif						
				Else
					cChaveAtu := Work1->(WV_XCONT+WV_XCASE)
					If cChaveAtu != cCaseQbr
						cCaseQbr := Work1->(WV_XCONT+WV_XCASE)
						IF !EMPTY(CNUMERO)
							cNumero          := NxtSx5Nota(cSerie, .T., GetNewPar("MV_TPNRNFS","1"))
							WORK1->WK_NFE    := CNUMERO
							WORK1->WK_SE_NFE := CSERIE
						endif						
						lQuebrou_NF := .T.
					EndIf
				EndIf
			Else
				IF nItem >= GetMV("MV_NUMITEN") .OR.;
						cForn # Work1->WKFORN .OR.;
						nItem == 0 .OR.;
						cCFO # Work1->WK_CFO .OR.;
						(lIntDraw .AND. Work1->WKACMODAL # cACModal) .OR.;
						(lQuebraOperacao .AND. cOperacao # Work1->WK_OPERACA) .OR.;
						Work1->WV_XCONT # cCONT .OR.;
						Work1->WV_XVIN # cVin

					cCONT := Work1->WV_XCONT
					cVin  := Work1->WV_XVIN
					IF !EMPTY(CNUMERO)
						cNumero:= NxtSx5Nota(cSerie, .T., GetNewPar("MV_TPNRNFS","1"))
						WORK1->WK_NFE:=CNUMERO
						WORK1->WK_SE_NFE:=CSERIE
					endif
					lQuebrou_NF := .T.
				ELSE
					lQuebrou_NF := .F.
				ENDIF
			EndIf
		Case cParam == "ANTES_GRAVA_SD1"
			
			IF Type("aItens") == "A" .AND. Len(aItens) > 0
				
				cSC7Local := ""
				
				nPosPed   := AScan(aItens[1],{|x| x[1] == "D1_PEDIDO"})
				nPosItem  := AScan(aItens[1],{|x| x[1] == "D1_ITEMPC"})
				nPosLocal := AScan(aItens[1],{|x| x[1] == "D1_LOCAL"})
				
				If nPosPed <> 0 .AND.  nPosItem <> 0  .AND. nPosLocal <> 0
				
					cSC7Local := fGetSC7(aItens[01,nPosPed,2] ,  aItens[01,nPosItem,2] )
					aItens[01,nPosLocal,2] := cSC7Local
				
				EndIF
			
			EndIF

			IF  Type("aItem") <> "U" .AND. cQuebr=="S"
				nRecSD1 := SD1->(Recno())
				aOrd := SaveOrd("SD1")
				SD1->(DbSetOrder(1))
				lAchou := .F.
				lAchou := ValVeic()

				SD1->(dbGoTo(nRecSD1))
				RestOrd(aOrd)
			Endif
		Case cParam == "GRAVACAO_SD1" //Ponto de Entrada para preencher a Array que ira gerar os itens do Documento de entrada
			//Array aItem vem do fonte padrÃ£o cuidado ao manipular a variavel			
			cCase := SUBSTR(WORK1->WN_XLOTE,nTamLote,nTamCase)
			
			Aadd( aItem, { "D1_XCONT"	, WORK1->WN_XCONT , ".T." })
			Aadd( aItem, { "D1_CHASSI"	, WORK1->WN_XVIN  , ".T." })
			Aadd( aItem, { "D1_XCASE"	, WORK1->WV_XCASE , ".T." })
			Aadd( aItem, { "D1_XCONHEC"	, PadR(AllTrim(SW6->W6_HAWB) + AllTrim(WORK1->WKPOSICAO), TamSX3("D1_XCONHEC")[1]) , ".T." })

			If ( AllTrim(FWCodFil()) $ _cGrpMot) // GAP474 - ANAPOLIS
				Aadd( aItem, { "D1_CORINT"	, WORK1->WN_CORINT         , ".T." })
				Aadd( aItem, { "D1_COREXT"	, WORK1->WN_COREXT         , ".T." })
				Aadd( aItem, { "D1_OPCION"	, WORK1->WN_OPCION         , ".T." })
				Aadd( aItem, { "D1_ANOFAB"	, RIGHT(WORK1->WN_ANOFAB,2), ".T." })
				Aadd( aItem, { "D1_XANOFAB"	, WORK1->WN_ANOFAB         , ".T." })
				Aadd( aItem, { "D1_ANOMOD"	, WORK1->WN_ANOMOD         , ".T." })
			EndIf

		Case cParam = "NOTA_SERIE"
			If Type("cUltSerNF") = "U"
				Public cUltSerNF := ""
			EndIf

			lSerieCust := .T.
			If cUltSerNF = ""
			   lSerieCust := .F.
			Else
			   cSerie     := cUltSerNF
			EndIf

		Case cParam == "FINAL_GRAVA_NF"
			lNotaFilha := .F.
			If Type("cUltSerNF") = "U"
				Public cUltSerNF := ""
			Else
				cUltSerNF := ""
			EndIf

			aAreaSF1  := SF1->(GetArea())
			aAreaSD1  := SD1->(GetArea())
			cChaveSF1 := FWxFilial("SF1") + SW6->W6_HAWB + "6"

			SF1->(DBSetOrder(5)) //F1_FILIAL+F1_HAWB+F1_TIPO_NF+F1_DOC+F1_SERIE
			SF1->(MsSeek(cChaveSF1))

			SD1->(DBSetOrder(1)) //	D1_FILIAL+D1_DOC+D1_SERIE+D1_FORNECE+D1_LOJA+D1_COD+D1_ITEM
			While !SF1->(Eof()) .AND. SF1->(F1_FILIAL+F1_HAWB+F1_TIPO_NF) == cChaveSF1

				If !Empty(SF1->F1_XMSGADI)
					SF1->(DBSkip())
					Loop
				EndIf

				aImp      := {"D1_II", "D1_VALIPI", "D1_VALIMP6", "D1_VALPIS", "D1_VALCOF"}
				aTotImp   := {0,0,0,0,0}
				cMsg      := ""
				lMsg      := .F.
				cChaveSD1 := FWxFilial("SD1") + SD1->(D1_FILIAL+SD1->D1_DOC+D1_SERIE+D1_FORNECE+D1_LOJA)

				SD1->(MsSeek(cChaveSD1))
				While SD1->(!Eof()) .AND. SD1->(D1_FILIAL+SD1->D1_DOC+D1_SERIE+D1_FORNECE+D1_LOJA) == cChaveSD1

					For nZ := 1 to Len(aImp)
						aTotImp[nZ] += &("SD1->" + aImp[nZ])
					Next

					If RecLock("SD1", .F.)
						SD1->D1_NFORI   := ""
						SD1->D1_SERIORI := ""
						SD1->D1_ITEMORI := ""
						SD1->(MsUnLock())
					EndIF
					SD1->(DBSkip())
				End

				For nZ := 1 to Len(aImp)
					cMsg +=  " - " + Alltrim(FWX3Titulo(aImp[nZ])) + ": " + Alltrim((Transform( aTotImp[nZ], PesqPict("SD1", aImp[nZ])))) + ", "
				Next

				cMsg := SubStr(cMsg, 1, Len(cMsg)-1 )

				RecLock("SF1", .F.)
				SF1->F1_XMSGADI := cMsg
				SF1->F1_VALBRUT := SF1->F1_VALMERC + SF1->F1_II
				SF1->(MsUnlock())

				SF1->(DBSkip())
			End

			RestArea(aAreaSD1)
			RestArea(aAreaSF1)

			If ExistBlock("GRVDI154")
				ExecBlock("GRVDI154", .F., .F.)
			EndIf

			MemoWrite("c:\temp\EICDI154_FinalizaNota_" + DToS(dDataBase) + "_" + StrTran(Time(),":", "") + ".log", cLogPE)

		Case cParam == "ANTES_ESTORNO_NOTA"
			xEstNFVei()

		Otherwise

	End Case

	RestArea(aAreaZZ8)
	RestArea(aAreaSW8)
	RestArea(aAreaSD1)
	RestArea(aAreaSWV)
	RestArea(aArea)

Return lRet

Static Function xEstNFVei()

	Local aArea 	:= GetArea()
	Local aAreaSWN	:= SWN->(GetArea())

	dbSelectArea("SWN")
	SWN->(dbSetOrder(3))//WN_FILIAL+WN_HAWB+WN_TIPO_NF

	If SWN->(dbSeek(SW6->(W6_FILIAL + W6_HAWB)))
		While SWN->(!Eof()) .and. SWN->(WN_FILIAL + WN_HAWB) == SW6->(W6_FILIAL + W6_HAWB)
			xExecVEI()
			SWN->(dbSkip())
		EndDo
	EndIf


	RestArea(aAreaSWN)
	RestArea(aArea)

Return

Static Function xExecVEI()

	Local aArea 	:= GetArea()
	Local aAreaSF1	:= SF1->(GetArea())
	Local aAreaVVF	:= VVF->(GetArea())

	Local xAutoCab := {} // Campos Cabecalho

	Local cBkpFunName := FunName()
	Local nBkpModulo  := nModulo

	Private lMsHelpAuto := .T.
	Private lMsErroAuto := .F.

	dbSelectArea("SF1")
	dbSelectArea("VVF")

	SF1->(dbSetOrder(1))//F1_FILIAL+F1_DOC+F1_SERIE+F1_FORNECE+F1_LOJA+F1_TIPO
	VVF->(dbSetOrder(6))//VVF_FILIAL+VVF_NUMNFI+VVF_SERNFI+VVF_CODFOR+VVF_LOJA

	cChaveF1 := SWN->(WN_FILIAL + WN_DOC + WN_SERIE + WN_FORNECE + WN_LOJA )

	If SF1->(MsSeek(cChaveF1))
		cChaveVVF := SF1->(F1_FILIAL + F1_DOC + F1_SERIE + F1_FORNECE + F1_LOJA )
		
		If VVF->(MsSeek(cChaveVVF))

			SetFunName('VEIXA001')
			nModulo := 11

			aAdd(xAutoCab, { 'VVF_CODFOR' , SF1->F1_FORNECE , NIL } )
			aAdd(xAutoCab, { 'VVF_LOJA'   , SF1->F1_LOJA    , NIL } )
			aAdd(xAutoCab, { 'VVF_NUMNFI' , SF1->F1_DOC     , NIL } )
			aAdd(xAutoCab, { 'VVF_SERNFI' , SF1->F1_SERIE   , NIL } )

			MSExecAuto(;
				{ |a,b,c,d,e,f,g,h,i| ;
				VEIXX000(a       ,b         ,c      ,d   ,e      ,f       ,g         ,h          ,i      ) },;
				xAutoCab,{}        ,{}     ,5   ,"0"    ,        ,.f.       ,           ,       )

			SetFunName(cBkpFunName)
			nModulo := nBkpModulo

			If lMsErroAuto
				MostraErro()
			Else
				MsgInfo("Movimento cancelado com sucesso.")
			EndIf

		EndIf
	EndIF

	RestArea(aAreaVVF)
	RestArea(aAreaSF1)
	RestArea(aArea)

Return

/*
=====================================================================================
Programa.:              zRetEspUni
Autor....:              CAOA - Fagner Ferraz Barreto
Data.....:              13/07/2021
Descricao / Objetivo:   FunÃ§Ã£o para remoÃ§Ã£o de caracteres especiais do unitizador,
os caracteres removidos sÃ£o baseados nos criterios da funÃ§Ã£o padrÃ£o WmsVlStr
=====================================================================================
*/
Static Function zRetEspUni(cConteudo)
	Local cCarEsp		:= "!@#$%Â¨&*()+{}^~Â´`][;.>,<=/Â¢Â¬Â§ÂªÂº'?*|"+'"'
	Local nI			:= 0

	//Retirando caracteres
	For nI := 1 To Len(cCarEsp)
		cConteudo := StrTran(cConteudo, SubStr(cCarEsp, nI, 1), "")
	Next nI

Return cConteudo


/*
=====================================================================================
Programa.:              ValVeic
Autor....:              CAOA - Fagner Ferraz Barreto
Data.....:              11/03/2022
Descricao / Objetivo:
=====================================================================================
*/
Static Function ValVeic()
	Local cAlias := Alias()
	Local lRet   := .T.
	Local aBind   := {}
	Static _cQry := ''

	If _cQry == Nil

		_cQry += "SELECT COUNT(SWN.WN_FILIAL) QUANT  "
		_cQry += "	FROM " + RetSqlName("SWN") + " SWN "
		_cQry += "	INNER JOIN "
		_cQry += "	     " + RetSqlName("SD1") + " SD1 ON  SD1.D1_FILIAL  =  ?"
		_cQry += "										AND SD1.D1_DOC     = SWN.WN_DOC "
		_cQry += "										AND SD1.D1_SERIE   = SWN.WN_SERIE "
		_cQry += "										AND SD1.D1_FORNECE = SWN.WN_FORNECE "
		_cQry += "										AND SD1.D1_LOJA    = SWN.WN_LOJA "
		_cQry += "										AND SD1.D1_COD     = SWN.WN_PRODUTO "
		_cQry += "										AND SD1.D1_ITEM    = SWN.WN_LINHA "
		_cQry += "										AND (SD1.D1_XCONT  = ?"
		_cQry += "										 OR  SD1.D1_CHASSI = ?"
		_cQry += "										AND SD1.D_E_L_E_T_ = ?"
		_cQry += "	WHERE   SWN.WN_FILIAL  = ?"
		_cQry += "		AND SWN.WN_TIPO_NF IN ('1','3','5') "
		_cQry += "		AND SWN.WN_INVOICE = ?"
		_cQry += "		AND SWN.WN_PO_EIC  = ?"
		_cQry += "		AND SWN.WN_PGI_NUM = ?"
		_cQry += "		AND SWN.WN_ITEM    = ?"
		_cQry += "		AND SWN->WN_HAWB   = ?"
		_cQry += "		AND SWN.D_E_L_E_T_ = ?"

		If lLote
			_cQry += "	AND Trim(SWN->WN_LOTECTL) = ?"
		ENDIF
	Endif

	Aadd(aBind,xFilial("SD1")  )
	Aadd(aBind,WORK1->WV_XCONT )
	Aadd(aBind,WORK1->WV_XVIN  )
	Aadd(aBind,Space(1)		   )
	Aadd(aBind,xFilial('SWN')  )
	Aadd(aBind,WORK1->WKINVOICE)
	Aadd(aBind,WORK1->WKPO_NUM )
	Aadd(aBind,WORK1->WKPGI_NUM)
	Aadd(aBind,WORK1->WKPOSICAO)
	Aadd(aBind,SW6->W6_HAWB    )
	Aadd(aBind,Space(1)        )
	If lLote
		Aadd(aBind,AllTrim(WORK1->WK_LOTE))
	ENDIF

	DbUseArea(.T., "TOPCONN", TCGenQry2(,, _cQry, aBind), 'QSWN', .F., .T.)
	lRet := QSWN->QUANT > 0
	QSWN->(DbCloseArea())
	aSize(aBind,0)
	aBind := Nil
	If !Empty(cAlias)
		dbSelectArea(cAlias)
	EndIf
	
Return lRet

Static Function fRatValCp(cCpo, nPerc, aStru)

	Local nRet := 0
	Local nLoc := 0

	nLoc := aScan(aStru, {|x| x[1] = cCpo})
	If nLoc = 0
		Return(nRet)
	EndIf

	If nPerc = 100 .OR. nPerc = 0 
		nRet := &("Work1->"+cCpo)
	Else
		nRet := Round(&("Work1->"+cCpo) * nPerc, aStru[nLoc, 4])
	EndIf
Return(nRet)

/*/{Protheus.doc} fGetSC7
Funcao para Pegar o Aramzem no Cadastro de Produto
@type function
@version 1.00
@author Reinaldo Rabelo
@since 02/04/2026
@param  _cNum  -- Numero do Pedido SC7
		_cItem -- Item do Pedido SC7
@return Caracter, Retorna o Armazem de recebimento na SB1 -- B1_LOCREC
@history 
@see 
*/
Static Function fGetSC7(_cNum, _cItem)
Local _cAliasC7 := GetNextAlias()
Local _cRet     := ""

BeginSql Alias _cAliasC7

SELECT SB1.B1_LOCREC, SC7.C7_NUM, SC7.C7_ITEM  
    FROM %Table:SC7% SC7
        INNER JOIN %Table:SB1% SB1
            ON  SB1.B1_FILIAL  = %xFilial:SB1%
            AND SB1.B1_COD     = SC7.C7_PRODUTO
            AND SB1.%notDel% 
    WHERE   SC7.C7_FILIAL  = %xFilial:SC7%
        AND SC7.C7_NUM     = %Exp:AllTrim(_cNum)%
        AND SC7.C7_ITEM    = %Exp:_cItem%
        AND SC7.C7_NUMSC   <> ' '
        AND SC7.%notDel% 
EndSql

If (_cAliasC7)->(!Eof())
	_cRet := (_cAliasC7)->B1_LOCREC
EndIf

if Select(_cAliasC7)>0
	(_cAliasC7)->(DbCloseArea())
EndIf

Return _cRet
