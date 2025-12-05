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
	Local nTamLote  := TAMSX3('W8_XLOTE')[1] +1
	Local nTamCase  := TAMSX3('W8_XCASE')[1]
	Local cCase     := Space(10)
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

	Do Case
		Case cParam == "ESTORNO"

			If Vazio(SW6->W6_XDOCFIL) = .F. .AND. Findfunction("U_ZEICF016") = .T.
				aDoc := U_ZEICF016(SW6->W6_HAWB, "FILHA")
				If Len(aDoc) > 0
					Aeval(aDoc, {|x| cErr += Alltrim(x[2]) + "/" + Alltrim(x[1])  + CRLF  })
					FWAlertError("Consta geração de notas de container para esse processo: " + CRLF + cErr, "PE_EICDI154")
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

		Case cParam == "ACOES_RELACIONADAS_PERSON" .AND. nTipoNF == 6
			aLstWork1   := {}
			aAreaSW8    := SW8->(GetArea())
			aAreaWK1    := Work1->(GetArea())
			nW          := 0

			Work1->(dbGoTop())
			While Work1->(!EOF())

				If Work1->XPROC == "S"
					Work1->(DBSkip())
					Loop
				EndIf			

				// cQuerySZM := " SELECT "
				// cQuerySZM += "     SD1.D1_DOC "
				// cQuerySZM += "   , SD1.D1_SERIE "
				// cQuerySZM += "   , SD1.D1_COD "
				// cQuerySZM += "   , SD1.D1_VUNIT "
				// cQuerySZM += "   , SD1.D1_XCASE "
				// cQuerySZM += "   , SD1.D1_XCONT "
				// cQuerySZM += "   , SD1.D1_QUANT "
				// cQuerySZM += "   , SD1.D1_VALFRE "	
				// cQuerySZM += "   , SD1.D1_SEGURO "	
				// cQuerySZM += "   , SD1.D1_CIF "	
				// cQuerySZM += "   , SD1.D1_DESPESA "	
				// cQuerySZM += "   , SD1.D1_II "	
				// cQuerySZM += "   , SD1.D1_VALIPI "	
				// cQuerySZM += "   , SD1.D1_VALICM "	
				// cQuerySZM += "   , SD1.D1_VALIMP5 "	
				// cQuerySZM += "   , SD1.D1_VALIMP6 "					
				// cQuerySZM += "   , SD1.D1_BASEIPI "	
				// cQuerySZM += "   , SD1.D1_BASEICM "	
				// cQuerySZM += "   , SD1.D1_BASIMP6 "	
				// cQuerySZM += "   , SD1.D1_BASIMP5 "	
				// cQuerySZM += "   , SD1.D1_TOTAL "
				// cQuerySZM += " FROM "
				// cQuerySZM += "    " + RetSqlName("SD1") + " SD1 (NOLOCK) "
				// cQuerySZM += "     INNER JOIN " + RetSqlName("SF1") + " SF1 (NOLOCK) "
				// cQuerySZM += "        ON  SF1.F1_FILIAL  = SD1.D1_FILIAL "
				// cQuerySZM += "        AND SF1.F1_DOC     = SD1.D1_DOC "
				// cQuerySZM += "        AND SF1.F1_SERIE   = SD1.D1_SERIE "
				// cQuerySZM += "        AND SF1.F1_FORNECE = SD1.D1_FORNECE "
				// cQuerySZM += "        AND SF1.F1_LOJA    = SD1.D1_LOJA "
				// cQuerySZM += "        AND SF1.D_E_L_E_T_ = ' ' "
				// cQuerySZM += " WHERE "
				// cQuerySZM += "        SD1.D1_FILIAL  = '" + xFilial("SD1") + "' "
				// cQuerySZM += "    AND SF1.F1_HAWB    = '" + SW6->W6_HAWB   + "' "
				// cQuerySZM += "    AND SF1.F1_TIPO_NF = 5 "
				// cQuerySZM += "    AND SD1.D1_XCONHEC = '" + PadR(AllTrim(SW6->W6_HAWB) + AllTrim(WORK1->WKPOSICAO), TamSX3("D1_XCONHEC")[1]) + "' "
				// cQuerySZM += "    AND SD1.D_E_L_E_T_ = ' ' "
				// cQuerySZM := ChangeQuery(cQuerySZM)
				// cAliSZM   := MPSysOpenQuery(cQuerySZM)

				// (cAliSZM)->(dbGoTop())

				// lIncWORK1 := .F.

				// While (cAliSZM)->(!Eof())

				// 	aLinTRB  := {}
				// 	nValItem := Round(((cAliSZM)->D1_TOTAL - (cAliSZM)->D1_II) / (cAliSZM)->D1_QUANT, 2)

				// 	For nW := 1 To Len(aDBF_Stru)
				// 		Do Case
				// 			Case aDBF_Stru[nW, 1] = "WKQTDE"
				// 				aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSZM)->D1_QUANT})
				// 			Case aDBF_Stru[nW, 1] = "WKFOB_R"
				// 				aAdd(aLinTRB, {aDBF_Stru[nW, 1], nValItem})
				// 			Case aDBF_Stru[nW, 1] = "WKVALMERC"
				// 				aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSZM)->D1_CIF + (cAliSZM)->D1_II + (cAliSZM)->D1_DESPESA})
				// 			Case aDBF_Stru[nW, 1] = "WV_XCASE"
				// 				aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSZM)->D1_XCASE})
				// 			Case aDBF_Stru[nW, 1] = "WV_XCONT"
				// 				aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSZM)->D1_XCONT})
				// 			Case aDBF_Stru[nW, 1] = "WKFRETE"
				// 				aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSZM)->D1_VALFRE})	
				// 			Case aDBF_Stru[nW, 1] = "WKSEGURO"
				// 				aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSZM)->D1_SEGURO})	
				// 			Case aDBF_Stru[nW, 1] = "WKCIF"
				// 				aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSZM)->D1_CIF})	
				// 			Case aDBF_Stru[nW, 1] = "WKOUT_DESP"
				// 				aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSZM)->D1_DESPESA})
				// 			Case aDBF_Stru[nW, 1] = "WKIPIBASE"
				// 				aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSZM)->D1_BASEIPI})	
				// 			Case aDBF_Stru[nW, 1] = "WKBASEICMS"
				// 				aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSZM)->D1_BASEICM})	
				// 			Case aDBF_Stru[nW, 1] = "WKBASPIS"
				// 				aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSZM)->D1_BASIMP6})	
				// 			Case aDBF_Stru[nW, 1] = "WKBASCOF"								
				// 				aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSZM)->D1_BASIMP5})	
				// 			Case aDBF_Stru[nW, 1] = "WKIIVAL"
				// 				aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSZM)->D1_II})	
				// 			Case aDBF_Stru[nW, 1] = "WKIPIVAL"
				// 				aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSZM)->D1_VALIPI})	
				// 			Case aDBF_Stru[nW, 1] = "WKVL_ICM"
				// 				aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSZM)->D1_VALICM})	
				// 			Case aDBF_Stru[nW, 1] = "WKVLRPIS"
				// 				aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSZM)->D1_VALIMP6})	
				// 			Case aDBF_Stru[nW, 1] = "WKVLRCOF"								
				// 				aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSZM)->D1_VALIMP5})	
				// 			Otherwise
				// 				aAdd(aLinTRB, {aDBF_Stru[nW, 1], &("Work1->" + aDBF_Stru[nW, 1])})	
				// 		EndCase
				// 	Next

				RecLock("Work1", .F.)
				Work1->(DBDelete())
				Work1->(MsUnlock())


				cQuerySZM := " SELECT "
				cQuerySZM += "     SD1.D1_DOC "
				cQuerySZM += "   , SD1.D1_SERIE "
				cQuerySZM += "   , SD1.D1_COD "
				cQuerySZM += "   , SD1.D1_VUNIT "
				cQuerySZM += "   , SD1.D1_XCASE "
				cQuerySZM += "   , SD1.D1_XCONT "
				cQuerySZM += "   , SD1.D1_QUANT "
				cQuerySZM += "   , SD1.D1_VALFRE "	
				cQuerySZM += "   , SD1.D1_SEGURO "	
				cQuerySZM += "   , SD1.D1_CIF "	
				cQuerySZM += "   , SD1.D1_DESPESA "	
				cQuerySZM += "   , SD1.D1_II "	
				cQuerySZM += "   , SD1.D1_VALIPI "	
				cQuerySZM += "   , SD1.D1_VALICM "	
				cQuerySZM += "   , SD1.D1_VALIMP5 "	
				cQuerySZM += "   , SD1.D1_VALIMP6 "					
				cQuerySZM += "   , SD1.D1_BASEIPI "	
				cQuerySZM += "   , SD1.D1_BASEICM "	
				cQuerySZM += "   , SD1.D1_BASIMP6 "	
				cQuerySZM += "   , SD1.D1_BASIMP5 "	
				cQuerySZM += "   , SD1.D1_TOTAL "
				cQuerySZM += "   , SWN.WN_QUANT "
				cQuerySZM += "   , SWN.WN_FOB_R "
				cQuerySZM += "   , SWN.WN_PRECO "
				cQuerySZM += "   , SWN.WN_VALOR "
				cQuerySZM += "   , SWN.WN_FRETE "
				cQuerySZM += "   , SWN.WN_SEGURO "
				cQuerySZM += "   , SWN.WN_CIF "
				cQuerySZM += "   , SWN.WN_DESPESA "
				cQuerySZM += "   , SWN.WN_IPIBASE "
				cQuerySZM += "   , SWN.WN_BASEICM "
				cQuerySZM += "   , SWN.WN_BASPIS "
				cQuerySZM += "   , SWN.WN_BASCOF "
				cQuerySZM += "   , SWN.WN_IIVAL "
				cQuerySZM += "   , SWN.WN_IPIVAL "
				cQuerySZM += "   , SWN.WN_VL_ICM "
				cQuerySZM += "   , SWN.WN_VLRPIS "
				cQuerySZM += "   , SWN.WN_VLRCOF "
				cQuerySZM += "   , SWN.WN_ICMS_A"
				cQuerySZM += " FROM "
				cQuerySZM += "    " + RetSqlName("SD1") + " SD1 (NOLOCK) "
				cQuerySZM += "     INNER JOIN " + RetSqlName("SF1") + " SF1 (NOLOCK) "
				cQuerySZM += "        ON  SF1.F1_FILIAL  = SD1.D1_FILIAL "
				cQuerySZM += "        AND SF1.F1_DOC     = SD1.D1_DOC "
				cQuerySZM += "        AND SF1.F1_SERIE   = SD1.D1_SERIE "
				cQuerySZM += "        AND SF1.F1_FORNECE = SD1.D1_FORNECE "
				cQuerySZM += "        AND SF1.F1_LOJA    = SD1.D1_LOJA "
				cQuerySZM += "        AND SF1.D_E_L_E_T_ = ' ' "
				cQuerySZM += "     INNER JOIN " + RetSqlName("SWN") + " SWN (NOLOCK) "
				cQuerySZM += "        ON  SWN.WN_FILIAL  = '" + xFilial("SWN") + "' "
				cQuerySZM += "        AND SWN.WN_HAWB    = '" + SW6->W6_HAWB   + "' "
				cQuerySZM += "        AND SWN.WN_TIPO_NF = SF1.F1_TIPO_NF "
				cQuerySZM += "        AND SWN.WN_PRODUTO = SD1.D1_COD "
				cQuerySZM += "        AND SWN.WN_DOC     = SD1.D1_DOC "
				cQuerySZM += "        AND SWN.WN_SERIE   = SD1.D1_SERIE "
				cQuerySZM += "        AND RTRIM(SWN.WN_HAWB) || RTRIM(SWN.WN_ITEM) = RTRIM(SD1.D1_XCONHEC) "				
				cQuerySZM += "        AND SWN.D_E_L_E_T_ = ' ' "
				cQuerySZM += " WHERE "
				cQuerySZM += "        SD1.D1_FILIAL  = '" + xFilial("SD1") + "' "
				cQuerySZM += "    AND SF1.F1_HAWB    = '" + SW6->W6_HAWB   + "' "
				cQuerySZM += "    AND SF1.F1_TIPO_NF = 5 "
				cQuerySZM += "    AND SD1.D1_XCONHEC = '" + PadR(AllTrim(SW6->W6_HAWB) + AllTrim(WORK1->WKPOSICAO), TamSX3("D1_XCONHEC")[1]) + "' "
				cQuerySZM += "    AND SD1.D_E_L_E_T_ = ' ' "

				cQuerySZM := ChangeQuery(cQuerySZM)
				cAliSWN   := MPSysOpenQuery(cQuerySZM)
				cFilSWN   := FWxFilial("SA2")

				(cAliSWN)->(dbGoTop())

				lIncWORK1 := .F.

				While (cAliSWN)->(!Eof())				    
					aLinTRB  := {}
					nValItem := Round(((cAliSWN)->D1_TOTAL - (cAliSWN)->D1_II) / (cAliSWN)->D1_QUANT, 2)

					For nW := 1 To Len(aDBF_Stru)
						Do Case
							Case aDBF_Stru[nW, 1] = "WKQTDE"
								aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_QUANT})
							Case aDBF_Stru[nW, 1] = "WKSLDDISP"
								aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_QUANT})
							Case aDBF_Stru[nW, 1] = "WKFOB_R"
								aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_FOB_R})
							Case aDBF_Stru[nW, 1] = "WKPRECO"
								aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_PRECO})
							Case aDBF_Stru[nW, 1] = "WKVALMERC"
								aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_VALOR})
							Case aDBF_Stru[nW, 1] = "WV_XCASE"
								aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->D1_XCASE})
							Case aDBF_Stru[nW, 1] = "WV_XCONT"
								aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->D1_XCONT})
							Case aDBF_Stru[nW, 1] = "WKFRETE"
								aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_FRETE})	
							Case aDBF_Stru[nW, 1] = "WKSEGURO"
								aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_SEGURO})	
							Case aDBF_Stru[nW, 1] = "WKCIF"
								aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_CIF})	
							Case aDBF_Stru[nW, 1] = "WKOUT_DESP"
								aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_DESPESA})
							// Case aDBF_Stru[nW, 1] = "WKIPIBASE"
							// 	aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_IPIBASE})	
							// Case aDBF_Stru[nW, 1] = "WKBASEICMS"
							// 	aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_BASEICM})	
							// Case aDBF_Stru[nW, 1] = "WKBASPIS"
							// 	aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_BASPIS})	
							// Case aDBF_Stru[nW, 1] = "WKBASCOF"								
							// 	aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_BASCOF})	
							Case aDBF_Stru[nW, 1] = "WKIIVAL"
								aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_IIVAL})	
							Case aDBF_Stru[nW, 1] = "WKICMS_A"
								aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_ICMS_A})
							// Case aDBF_Stru[nW, 1] = "WKIPIVAL"
							// 	aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_IPIVAL})	
							// Case aDBF_Stru[nW, 1] = "WKVL_ICM"
							// 	aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_VL_ICM})	
							// Case aDBF_Stru[nW, 1] = "WKVLRPIS"
							// 	aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_VLRPIS})	
							// Case aDBF_Stru[nW, 1] = "WKVLRCOF"								
							// 	aAdd(aLinTRB, {aDBF_Stru[nW, 1], (cAliSWN)->WN_VLRCOF})	
							Otherwise
								aAdd(aLinTRB, {aDBF_Stru[nW, 1], &("Work1->" + aDBF_Stru[nW, 1])})	
						EndCase
					Next				

					aAdd(aLinTRB, {"XPROC"   , "S"          })
					aAdd(aLstWork1, aLinTRB)
					lIncWORK1 := .T.

					(cAliSWN)->(DBSkip())
				End

				(cAliSWN)->(DbCloseArea())

				If !lIncWORK1
					RecLock("Work1", .F.)
					Work1->XPROC := "S"
					Work1->(MsUnlock())
				EndIf
				
				Work1->(DBSkip())
			End

			For nT := 1 to Len(aLstWork1)
				RecLock("Work1", .T.)
				For nW := 1 To Len(aLstWork1[nT])
					&("Work1->" + aLstWork1[nT, nW, 1]) := aLstWork1[nT, nW, 2]
				Next
				Work1->(MsUnlock())
			Next

			// (cAliSWN)->(dbGoTop())

			// While (cAliSWN)->(!Eof())

			// 	SA2->(MsSeek(cFilSWN+(cAliSWN)->WN_FORNECE + (cAliSWN)->WN_LOJA))

			// 	RecLock("Work1", .T.)
			// 	Work1->WKSTATUS   := " "
			// 	Work1->WK_NFE     := (cAliSWN)->WN_DOC
			// 	Work1->WK_NOTA    := (cAliSWN)->WN_DOC
			// 	Work1->WK_SE_NFE  := (cAliSWN)->WN_SERIE
			// 	Work1->WKTEC      := (cAliSWN)->WN_TEC
			// 	Work1->WKEX_NCM   := (cAliSWN)->WN_EX_NCM
			// 	Work1->WKEX_NBM   := (cAliSWN)->WN_EX_NBM
			// 	Work1->WKQTDE     := (cAliSWN)->WN_QUANT
			// 	Work1->WKSLDDISP  := (cAliSWN)->WN_QUANT
			// 	Work1->WKPRECO    := (cAliSWN)->WN_PRECO
			// 	Work1->WKPO_NUM   := (cAliSWN)->WN_PO_EIC
			// 	Work1->TRB_ALI_WT := "SWN"
			// 	Work1->TRB_REC_WT := (cAliSWN)->(Recno())
			// 	//AWR 14/04/2000
			// 	IF !EMPTY((cAliSWN)->WN_QTSEGUM) .AND.;
			// 		EasyGParam("MV_UNIDCOM",,2) == 2 .AND. lMV_EASYSIM
			// 		Work1->WKQTDE := (cAliSWN)->WN_QTSEGUM
			// 	ENDIF
			// 	Work1->WKCOD_I    := (cAliSWN)->WN_PRODUTO
			// 	Work1->WKVALMERC  := (cAliSWN)->WN_VALOR
			// 	Work1->WK_CFO     := (cAliSWN)->WN_CFO
			// 	Work1->WK_OPERACA := (cAliSWN)->WN_OPERACA
			// 	Work1->WKICMS_A   := (cAliSWN)->WN_ICMS_A
			// 	Work1->WKDESCR    := (cAliSWN)->WN_DESCR
			// 	Work1->WKUNI      := (cAliSWN)->WN_UNI
			// 	Work1->WKIPITX    := (cAliSWN)->WN_IPITX
			// 	Work1->WKIPIVAL   := (cAliSWN)->WN_IPIVAL
			// 	Work1->WKVLDEVII  := (cAliSWN)->WN_VLDEVII
			// 	Work1->WKVLDEIPI  := (cAliSWN)->WN_VLDEIPI				
			// 	Work1->WKIITX     := (cAliSWN)->WN_IITX
			// 	Work1->WKIIVAL    := (cAliSWN)->WN_IIVAL
			// 	Work1->WKPRUNI    := (cAliSWN)->WN_PRUNI
			// 	Work1->WKVL_ICM   := (cAliSWN)->WN_VL_ICM
			// 	Work1->WKVLFECP   := (cAliSWN)->WN_VLFECP
			// 	Work1->WKBASEICMS := (cAliSWN)->WN_BASEICM
			// 	Work1->WKPESOL    := (cAliSWN)->WN_PESOL
			// 	Work1->WKSEGURO   := (cAliSWN)->WN_SEGURO
			// 	Work1->WKCIF      := (cAliSWN)->WN_CIF
			// 	Work1->WKOUT_DESP := (cAliSWN)->WN_DESPESA
			// 	Work1->WKFRETE    := (cAliSWN)->WN_FRETE
			// 	Work1->WKOUT_D_US := (cAliSWN)->WN_OUTR_US
			// 	Work1->WKIPIBASE  := (cAliSWN)->WN_IPIBASE
			// 	Work1->WKFOB_R    := (cAliSWN)->WN_FOB_R
			// 	Work1->WK_CC      := (cAliSWN)->WN_CC
			// 	Work1->WKSI_NUM   := (cAliSWN)->WN_SI_NUM
			// 	Work1->WKFORN     := (cAliSWN)->WN_FORNECE
			// 	Work1->WKNOME     := SA2->A2_NOME  //TRP-26/10/07
			// 	Work1->WKLOJA     := (cAliSWN)->WN_LOJA
			// 	Work1->WKPOSICAO  := (cAliSWN)->WN_ITEM
			// 	Work1->WKADICAO   := (cAliSWN)->WN_ADICAO
			// 	Work1->WKPGI_NUM  := (cAliSWN)->WN_PGI_NUM
			// 	Work1->WKRATEIO   := (cAliSWN)->WN_RATEIO
			// 	Work1->WKINVOICE  := (cAliSWN)->WN_INVOICE
			// 	Work1->WKOUTDESP  := (cAliSWN)->WN_OUT_DES
			// 	Work1->WKINLAND   := (cAliSWN)->WN_INLAND
			// 	Work1->WKPACKING  := (cAliSWN)->WN_PACKING
			// 	Work1->WKDESCONT  := (cAliSWN)->WN_DESCONT

			// 	If (cAliSWN)->(FieldPos("WN_AC")) # 0    // GFP - 20/09/2013 - Novo Layout NFE - (Nota técnica da NFe - 2013-005)
			// 		Work1->WKAC := (cAliSWN)->WN_AC
			// 	EndIf

			// 	If (cAliSWN)->(FieldPos("WN_NVE")) # 0    // GFP - 20/09/2013 - Novo Layout NFE - (Nota técnica da NFe - 2013-005)
			// 		Work1->WKNVE := (cAliSWN)->WN_NVE
			// 	EndIf

			// 	If (cAliSWN)->(FieldPos("WN_AFRMM")) # 0    // GFP - 23/09/2013 - Novo Layout NFE - (Nota técnica da NFe - 2013-005)
			// 		Work1->WKAFRMM := (cAliSWN)->WN_AFRMM
			// 	EndIf

			// 	IF Work1->WKRATEIO == 0
			// 		nValor_R        :=DITRANS((SW6->W6_FOB_TOT+MDespesas),2)
			// 		Work1->WKRATEIO := Work1->WKFOB_R/nValor_R
			// 	ENDIF

			// 	Work1->WKVLACRES := (cAliSWN)->WN_VLACRES
			// 	Work1->WKVLDEDUC := (cAliSWN)->WN_VLDEDUC
			// 	Work1->WKDESPCIF  := Work1->WKCIF-Work1->WKFOB_R-Work1->WKFRETE-Work1->WKSEGURO-Work1->WKVLACRES+Work1->WKVLDEDUC // Bete - 25/07/04 - Inclusao de acrescimos e deducoes na base de impostos
			// 	IF (cAliSWN)->(FIELDPOS("WN_DESPICM")) # 0
			// 		Work1->WKDESPICM  := (cAliSWN)->WN_DESPICM
			// 		IF lLerNota                                                               // rs 03/02/06 - Inclusao da despesas base de icms no custo realizado apos a geracao da primeira NFE
			// 			nSomaBaseICMS+=(cAliSWN)->WN_DESPICM
			// 		ENDIF
			// 	ENDIF

			// 	Work1->WKVLUPIS  := (cAliSWN)->WN_VLUPIS
			// 	Work1->WKBASPIS  := (cAliSWN)->WN_BASPIS
			// 	Work1->WKPERPIS  := (cAliSWN)->WN_PERPIS
			// 	Work1->WKVLRPIS  := (cAliSWN)->WN_VLRPIS
			// 	Work1->WKVLUCOF  := (cAliSWN)->WN_VLUCOF
			// 	Work1->WKBASCOF  := (cAliSWN)->WN_BASCOF
			// 	Work1->WKPERCOF  := (cAliSWN)->WN_PERCOF
			// 	Work1->WKVLRCOF  := (cAliSWN)->WN_VLRCOF
			// 	Work1->WKALCOFM  := (cAliSWN)->WN_ALCOFM
			// 	Work1->WKVLCOFM  := (cAliSWN)->WN_VLCOFM
			// 	Work1->WKALPISM  := (cAliSWN)->WN_ALPISM
			// 	Work1->WKVLPISM  := (cAliSWN)->WN_VLPISM
			// 	Work1->WKALFECP  := (cAliSWN)->WN_ALFECP
			// 	Work1->WKVLFECP  := (cAliSWN)->WN_VLFECP 
			// 	Work1->WK_LOTE   := (cAliSWN)->WN_LOTECTL
			// 	Work1->WKDTVALID := SToD((cAliSWN)->WN_DTVALID)
			// 	Work1->WKDTFBLT  := SToD((cAliSWN)->WN_DFABRI )
			// 	Work1->WKSEQ_ADI := (cAliSWN)->WN_SEQ_ADI
			// 	Work1->WKPREDICM := (cAliSWN)->WN_PREDICM
			// 	Work1->WKDESCONI := (cAliSWN)->WN_DESCONI
			// 	Work1->WKVLRIOF  := (cAliSWN)->WN_VLRIOF
			// 	Work1->WKDESPADU := (cAliSWN)->WN_DESPADU
			// 	Work1->WKALUIPI  := (cAliSWN)->WN_ALUIPI
			// 	Work1->WKQTUIPI  := (cAliSWN)->WN_QTUIPI
			// 	Work1->WKQTUPIS  := (cAliSWN)->WN_QTUPIS
			// 	Work1->WKQTUCOF  := (cAliSWN)->WN_QTUCOF
			// 	Work1->WKNOTAOR  := (cAliSWN)->WN_DOCORI
			// 	Work1->WKSERIEOR := (cAliSWN)->WN_SERORI
			// 	Work1->XPROC	 := "S"
			// 	Work1->(MsUnlock())

			// 	(cAliSWN)->(DBSkip())
			// End

			// (cAliSWN)->(DbCloseArea())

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
			RestArea(aAreaSW8)
			Work1->(DBGoTop())

		Case cParam == "GERA_MAINWND" .AND. nTipoNF == 5

			aLstWork1 := {}
			aAreaSW8  := SW8->(GetArea())
			aAreaWK1  := Work1->(GetArea())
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
				cQuerySZM += "    " + RetSqlName("SZM") + " SZM (NOLOCK) "
				cQuerySZM += " WHERE "
				cQuerySZM += "        SZM.ZM_FILIAL  = '" + xFilial("SZM")   + "' "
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

			cLog     := "Produto; Container Novo; Caixa Novo; Container Original; Caixa Original; Percentual; Percentual Novo; Valor Unitário; Valor II Atual; Valor II Novo; Quantidade; Quantidade Original; PO Num;IPI Original; IPI Novo" + CRLF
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

				cLog += Work1->WKCOD_I  + ";"
				cLog += Work1->WV_XCONT + ";"
				cLog += Work1->WV_XCASE + ";"
				cLog += cCaixa          + ";"
				cLog += cCont           + ";"
				cLog += cValToChar(aLstWork1[nT, nTotItem, 2]) + ";"
				cLog += cValToChar(nPerItem) + ";"
				cLog += cValToChar(Work1->WKVALMERC) + ";"
				cLog += cValToChar(Work1->WKIIVAL) +  ";"

				Work1->WKVL_ICM   := fRatValCp("WKVL_ICM"  , nPerItem, aDBF_Stru)
				Work1->WKIPIVAL   := fRatValCp("WKIPIVAL"  , nPerItem, aDBF_Stru)
				Work1->WKVLDEVII  := fRatValCp("WKVLDEVII" , nPerItem, aDBF_Stru)
				Work1->WKVLDEIPI  := fRatValCp("WKVLDEIPI" , nPerItem, aDBF_Stru)
				Work1->WKIIVAL    := fRatValCp("WKIIVAL"   , nPerItem, aDBF_Stru)
				Work1->WKRATEIO   := fRatValCp("WKRATEIO"  , nPerItem, aDBF_Stru)
				Work1->WKPESOL    := fRatValCp("WKPESOL"   , nPerItem, aDBF_Stru)
				Work1->WKSEGURO   := fRatValCp("WKSEGURO"  , nPerItem, aDBF_Stru)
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

				cLog += cValToChar(Work1->WKIIVAL) + ";"
				cLog += cValToChar(aLstWork1[nT, nColQOri, 2]) +  ";"
				cLog += cValToChar(Work1->WKQTDE) +  ";"
				cLog += Work1->WKPO_NUM + ";"
				cLog += StrTran(cValToChar(Work1->WKIPIVAL)                             , ".", ",") +  ";"
				cLog += StrTran(cValToChar(fRatValCp("WKIPIVAL"  , nPerItem, aDBF_Stru)), ".", ",") +  ";"
				cLog += CRLF

				Work1->(MsUnlock())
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
				nValUni := NOROUND(SD1->D1_TOTAL/SD1->D1_QUANT,5)
				nTotal  := noround(SD1->D1_QUANT * nValUni,2)
				If ( cEmpSD1 == "2010" .And. cFilSD1 == "2001" ) //Empresa Anapolis
					RECLOCK("SD1",.F.)
						SD1->D1_XCONT 	:= IIF( !EMPTY( SD1->D1_XCONT  ),SD1->D1_XCONT  , WORK1->WN_XCONT )	
						SD1->D1_CHASSI	:= IIF( !EMPTY( SD1->D1_CHASSI ),SD1->D1_CHASSI	, WORK1->WN_XVIN  )
						SD1->D1_CORINT	:= IIF( !EMPTY( SD1->D1_CORINT ),SD1->D1_CORINT	, SWN->WN_CORINT  )
						SD1->D1_COREXT	:= IIF( !EMPTY( SD1->D1_COREXT ),SD1->D1_COREXT	, SWN->WN_COREXT  )
						SD1->D1_OPCION	:= IIF( !EMPTY( SD1->D1_OPCION ),SD1->D1_OPCION	, SWN->WN_OPCION  )
						SD1->D1_ANOFAB	:= IIF( !EMPTY( SD1->D1_ANOFAB ),SD1->D1_ANOFAB	, RIGHT(SWN->WN_ANOFAB,2))
						SD1->D1_XANOFAB	:= IIF( !EMPTY( SD1->D1_XANOFAB),SD1->D1_XANOFAB, SWN->WN_ANOFAB )
						SD1->D1_ANOMOD	:= IIF( !EMPTY( SD1->D1_ANOMOD ),SD1->D1_ANOMOD	, SWN->WN_ANOMOD )
						SD1->D1_XCASE   := IIF( !EMPTY( SD1->D1_XCASE  ),SD1->D1_XCASE  , WORK1->WV_XCASE )
						SD1->D1_XCONHEC := IIF( !EMPTY( SD1->D1_XCONHEC),SD1->D1_XCONHEC, cConhec         )
					MSUNLOCK()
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

		Case cParam == "ALTERA_INDICE"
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
			
		Case cParam == "QUEBROU_NF"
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
				SC7->(dbSetOrder(1))
				nPosPed   := AScan(aItens[1],{|x| x[1] == "D1_PEDIDO"})
				nPosItem  := AScan(aItens[1],{|x| x[1] == "D1_ITEMPC"})
				nPosLocal := AScan(aItens[1],{|x| x[1] == "D1_LOCAL"})
				If nPosPed <> 0 .AND.  nPosItem <> 0  .AND. nPosLocal <> 0
					cChaveSC7 := FWxFilial('SC7')+aItens[01,nPosPed,2]+aItens[01,nPosItem,2]
					If SC7->(MsSeek(cChaveSC7))
						IF Empty(SC7->C7_NUMSC)
							aItens[01,nPosLocal,2] := GetAdvFVal("SB1", "B1_LOCREC", FWxFilial('SB1')+SC7->C7_PRODUTO, 1, "" )
						EndIf
					EndIF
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
			//Array aItem vem do fonte padrão cuidado ao manipular a variavel			
			cCase := SUBSTR(WORK1->WN_XLOTE,nTamLote,nTamCase)
			
			Aadd( aItem, { "D1_XCONT"	, WORK1->WN_XCONT , ".T." })
			Aadd( aItem, { "D1_CHASSI"	, WORK1->WN_XVIN  , ".T." })
			Aadd( aItem, { "D1_XCASE"	, WORK1->WV_XCASE , ".T." })
			Aadd( aItem, { "D1_XCONHEC"	, PadR(AllTrim(SW6->W6_HAWB) + AllTrim(WORK1->WKPOSICAO), TamSX3("D1_XCONHEC")[1]) , ".T." })

			If ( AllTrim(FwCodEmp()) == "2010" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Anapolis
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
Descricao / Objetivo:   Função para remoção de caracteres especiais do unitizador,
os caracteres removidos são baseados nos criterios da função padrão WmsVlStr
=====================================================================================
*/
Static Function zRetEspUni(cConteudo)
	Local cCarEsp		:= "!@#$%¨&*()+{}^~´`][;.>,<=/¢¬§ªº'?*|"+'"'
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

	nRet := Round(&("Work1->"+cCpo) * nPerc, aStru[nLoc, 4])
Return(nRet)
