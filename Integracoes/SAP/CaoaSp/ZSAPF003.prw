#include "totvs.ch"
#include "protheus.ch"
#include "topconn.ch"
#include "tbiconn.ch"
#include "xmlxfun.ch"

/*/{Protheus.doc} ZSAPF003
Integracao de Contas a Pagar com SA
@type function
@version 1.00
@author indefinido
@since 00/00/0000
@param aParam, array, {Grupo de Empresa, Filial, Recno}
/*/
User Function ZSAPF003( aParam )
	
	Local   oWsdl         := Nil
	Local   cUser		  := ""
	Local   cPass		  := ""
	Local   cURLProxy	  := ""
	Local   nPortProxy	  := ""
	Local   cUserProxy	  := ""
	Local   cPassProxy	  := ""
	Local   cUrl		  := ""
	Local   cHeadRet	  := ""
	Local   cAutorizat	  := ""
	Local   cTimeIni	  := ""
	Local   cTimeFin	  := ""
	Local   cTimeProc	  := ""
	Local   _cEmpresa	  := ""  
	Local   _cFilial	  := ""
	Local   _cDivisao	  := ""
	Local   cIDLote		  := ""
	Local   cUltimoCT2	  := ""
	Local   cGeraPorNF	  := ""
	Local   cFrete		  := ""
	Local   cZ7Filial	  := ""
	Local   cZ7Tabela	  := ""
	Local   cZ7Chave	  := ""
	Local   cZ7Sequen	  := ""
	Local   cRequest 	  := ""
	Local   cOrigEst 	  := ""
	Local   cQ 			  := ""
	Local   cSD1 		  := ""
	Local   cSeq 		  := ""
	Local   cSD2 		  := ""
	Local   cFilAntSav 	  := ""
	Local   cOrigRet 	  := ""
	Local   cEmpJob 	  := ""
	Local   cFilJob 	  := ""
	Local   cDocSAP 	  := ""
	Local   cChaveTit 	  := ""
	Local   cParc 		  := ""
	Local   cDocSAPDev 	  := ""
	Local   cRefSAP 	  := ""
	Local   cHttpError 	  := ""
	Local   nNum		  := 0
	Local   nNumEst		  := 0
	Local   nDiasErro	  := 0
	Local   nCount		  := 0
	Local   nValRet		  := 0
	Local   nDiasAguar	  := 0
	Local   nRecRep		  := 0
	Local   nRegSE2		  := 0
	Local   nCnt		  := 0
	Local   nPos		  := 0
	Local   nI			  := 0
	Local   nJ			  := 0
	Local   nStatuHttp	  := 0
	Local   nTimeOut	  := 120
	Local   lIsDigParc 	  := .T.
	Local   lInvSinal 	  := .F.
	Local   lContinua 	  := .F.
	Local   lSE2 		  := .F.
	Local   lAdt 		  := .F.
	Local   lDev 		  := .F.
	Local   aAccountEstGL := {}
	Local   aAreaSE2 	  := {}
	Local   aAux		  := {}
	Local   aOps		  := {}
	Local   aHeadOut	  := {}
	Local   aDocHeader	  := {}
	Local   aAccountGL	  := {}
	Local   aAccPayabl	  := {}
	Local   aAccountWT	  := {}
	Local   xPostRet	  := nil
	Local   xRet 		  := Nil
	Local   cMsgSoap      := ""
	Local   cTabSE2       := RetSQLName("SE2")
	Local   cTabCT2       := RetSQLName("CT2")
	Local   cTabCV3       := RetSQLName("CV3")

	Private cAliasQry	  := ""
	Private cAliasQry1	  := ""
	Private lIsBlind	  := (IsBlind() .OR. Type("__LocalDriver") == "U") .and. type('httpheadin->main') == 'U'
	Private cMVTX         := ""
	Private cMVISS        := ""
	Private cMVINS        := ""
	Private cMVPIS        := ""
	Private cMVCOF        := ""
	Private cMVCSLL       := ""
	Private lIsSAPJob     := FWIsInCallStack("U_ZJOBSAP01")
	Private lMsgConOut    := .F.

	If !Empty(aParam)
		If ValType(aParam[1][1]) == "C"
			cEmpJob := aParam[1][1]
		Endif	
		If ValType(aParam[1][2]) == "C"
			cFilJob := aParam[1][2]
		Endif
		If ValType(aParam[1][3] ) == "N"
			nRecRep := aParam[1][3]
		Endif

		IF lIsBlind .AND. !lIsSAPJob
			RpcSetType(3)
			If !RpcSetEnv( cEmpJob , cFilJob )
				fMsgConOut("[ZSAPF002] Erro na abertura da filial(" + cFilJob + ") e grupo de empresa(" + cEmpJob + ") : " + DTOC(Date()) + " - " + TIME() )
				RpcClearEnv()
				Return
			EndIf

			IF nRecRep == 0
				If !LockByName("ZSAPF002") 
					fMsgConOut("JOB ja em Execucao : ZSAPF002 " + DTOC(Date()) + " - " + TIME() )
					RpcClearEnv()
					Return
				Else
					fMsgConOut("Conexao realizada com sucesso : ZSAPF002 " + DTOC(Date()) + " - " + TIME() )
				EndIf
			ELSE
				fMsgConOut("Conexao realizada com sucesso : ZSAPF002 " + DTOC(Date()) + " - " + TIME() )
			ENDIF
		EndIF
	Endif	

	cQ := " SELECT "
	cQ += "     SZ7.Z7_FILIAL "
	cQ += "   , SZ7.Z7_CLIFOR"
	cQ += "   , SZ7.Z7_DOCORI"
	cQ += "   , SZ7.Z7_LOJA"
	cQ += "   , SZ7.Z7_LOTEINC"
	cQ += "   , SZ7.Z7_RECORI"
	cQ += "   , SZ7.Z7_SERORI"
	cQ += "   , SZ7.Z7_TIPONF"
	cQ += "   , SZ7.Z7_XCHAVE"
	cQ += "   , SZ7.Z7_XDTINC"
	cQ += "   , SZ7.Z7_XLOTE"
	cQ += "   , SZ7.Z7_XOPESAP"
	cQ += "   , SZ7.Z7_XSEQUEN"
	cQ += "   , SZ7.Z7_XSTATUS"
	cQ += "   , SZ7.Z7_XTABELA"
	cQ += "   , SZ7.R_E_C_N_O_ SZ7_RECNO "
	cQ += " FROM " + RetSqlName("SZ7") + " SZ7 "
	cQ += " WHERE SZ7.D_E_L_E_T_ <> '*' "
	cQ += "		AND ( "
	cQ += "					(SZ7.Z7_XTABELA = 'SF1' AND SZ7.Z7_TIPONF NOT IN ('B','D')) "
	cQ += "				OR 	(SZ7.Z7_XTABELA = 'SF2' AND SZ7.Z7_TIPONF = 'D') "
	cQ += "				OR 	 SZ7.Z7_XTABELA = 'SE2' "
	cQ += "			) "

	If nRecRep == 0
		cQ += "		AND (SZ7.Z7_XSTATUS = 'P' OR (SZ7.Z7_XSTATUS = 'E' AND SZ7.Z7_XDTINC >= '" + dTos( dDataBase - nDiasErro ) + "')) "
	Else
		cQ += " 	AND SZ7.R_E_C_N_O_ = " + AllTrim(Str(nRecRep)) + " AND (SZ7.Z7_XSTATUS = 'P' OR SZ7.Z7_XSTATUS = 'E') "
	EndIf

	cQ += " ORDER BY SZ7.R_E_C_N_O_ "

	cAliasNF := GetNextAlias()
	cQry     := ChangeQuery(cQry)

	MPSysOpenQuery(cQry, cAliasQry)

	DBSelectArea(cAliasQry)

	cAutorizat := encode64( AllTrim( cUser ) + ":" + AllTrim( cPass ) )

	aadd( aHeadOut	, 'Content-Type: text/xml; charset=UTF-8'								)
	aadd( aHeadOut	, 'SOAPAction: http://sap.com/xi/WebService/soap1.1'					)
	aadd( aHeadOut	, 'User-Agent: Mozilla/4.0 (compatible; Protheus ' + GetBuild() + ')'	)
	aadd( aHeadOut	, 'Authorization: Basic ' + cAutorizat									)

	cFilAntSav := cFilAnt
	SE2->(dbSetOrder(6))
	SD1->(DBSetOrder(1))
	SA2->(DBSetOrder(1))	
	SED->(dbSetOrder(1))
	SD2->(dbSetOrder(3))			

	While !(cAliasQry)->(EOF())
		
		If cFilAnt != (cAliasQry)->Z7_FILIAL
			cFilAnt := (cAliasQry)->Z7_FILIAL
			OpenFile(cEmpAnt + cFilAnt)
		EndIf	

		_cEmpresa	:= SuperGetMv("CMV_SAP001")   
		_cFilial	:= SuperGetMv("CMV_SAP002")
		_cDivisao	:= SuperGetMv("CMV_SAP003")
		cUser		:= AllTrim( SuperGetMv( "CAOASAPUSE"	, , "USER_TOTVS"		) )	// Usuario para autenticacao no WS SAP
		cPass		:= AllTrim( SuperGetMv( "CAOASAPPAS"	, , "Assa@caoa1"		) )	// Senha para autenticao no WS SAP
		cURLProxy	:= AllTrim( SuperGetMv( "CAOAPROXY"	, , "proxy.caoa.local"		) )	// Usuario Proxy da Rede Caoa
		nPortProxy	:= SuperGetMv( "CAOAPORT"	, , 8080 )								// Porta Proxy da Rede Caoa
		cUserProxy	:= AllTrim( SuperGetMv( "CAOAPROUSE"	, , "T-RODRIGO.SALOMAO"	) )	// Usuario do Proxy
		cPassProxy	:= AllTrim( SuperGetMv( "CAOAPROPAS"	, , "caoa2019**"		) )	// Senha do Proxy
		cDivisao	:= _cDivisao
		cGeraPorNF	:= AllTrim( SuperGetMv( "CAOASAP03B"	, , "SPED|RPS") )
		cFrete		:= AllTrim( SuperGetMv( "CAOASAP03C"	, , "CTE") )
		nDiasErro	:= SuperGetMv( "CAOASAP01C"	, , 3 )  // qtde de dias para reprocessar registros com status de erro
		nDiasAguar	:= SuperGetMv( "CAOASAP01D"	, , 3 )  // qtde de dias para reprocessar registros com status de aguardando
		cSD1		:= ""
		cSD2		:= ""
		cSeq		:= ""
		cRequest	:= ""
		cChaveTit	:= ""
		cDocSAP		:= ""
		cDocSAPDev	:= ""
		cRefSAP		:= ""
		cParc		:= ""
		nRegSE2		:= 0
		nCount		:= 0
		nValRet		:= 0
		lIsDigParc	:= .T.
		lSE2		:= .F.
		lAdt		:= .F.
		lInvSinal	:= .F.
		lContinua	:= .F.
		lDev		:= .F.
		cMVTX       := SuperGetMv("CAOASAP03E",,"2305")
		cMVISS      := SuperGetMv("CAOASAP03F",,"2304")
		cMVINS      := SuperGetMv("CAOASAP03G",,"2306")
		cMVPIS      := SuperGetMv("CAOASAP03H",,"2301")
		cMVCOF      := SuperGetMv("CAOASAP03I",,"2302")
		cMVCSLL     := SuperGetMv("CAOASAP03J",,"2303")	
		cFilSE2     := FWxFilial("SE2")
		cFilSD1     := FWxFilial("SD1")
		cFilSA2     := FWxFilial("SA2")
		cFilSED     := FWxFilial("SED")
		cFilSD2     := FWxFilial("SD2")

		// verifica se trata-se de nota de devolucao de compras
		If (cAliasQry)->Z7_XTABELA == "SF2" .and. (cAliasQry)->Z7_TIPONF == "D"
			lDev := .T.
			cOrigEst := SuperGetMv("CAOAORESTR",,"610-019/610-020/610-046/610-047")
			cOrigRet := SuperGetMv("CAOAORRETR",,"610-221/610-222")
		Elseif (cAliasQry)->Z7_XTABELA == "SF1" .and. !(cAliasQry)->Z7_TIPONF $ ("B/D")
			cOrigEst := SuperGetMv("CAOAORESTP",,"650-004/650-005")
			cOrigRet := SuperGetMv("CAOAORRETP",,"650-222/650-223/650-224/650-225")
		Elseif (cAliasQry)->Z7_XTABELA == "SE2"
			lSE2 := .T.
		Endif
		
		//Exclusão SAP
		If (cAliasQry)->Z7_XOPESAP == 2 // 05/09/19
			If (cAliasQry)->Z7_XSEQUEN <> '001' .and. !U_ZF13GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,(cAliasQry)->Z7_LOTEINC,.T.,,,,,,(cAliasQry)->SZ7_RECNO)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf
		Else
			If (cAliasQry)->Z7_XSEQUEN <> '001' .and. !U_ZF13GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,,.F.,(cAliasQry)->Z7_DOCORI,(cAliasQry)->Z7_SERORI,(cAliasQry)->Z7_TIPONF,(cAliasQry)->Z7_CLIFOR,(cAliasQry)->Z7_LOJA,(cAliasQry)->SZ7_RECNO)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf

			// verifica se tem registro de cancelamento associado com esta inclusao e neste caso, marca este e o registro de cancelamento
			// para nao ser enviado, pois se o registro jah foi cancelado/deletado, pode nao encontrar a contabilizacao e ate mesmo 
			// o proprio registro de inclusao
			If U_ZF18GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XLOTE,(cAliasQry)->SZ7_RECNO)
				(cAliasQry)->(dbSkip())
				LOOP
			EndIf
		Endif	
		
		//Exclusão SAP
		If (cAliasQry)->Z7_XOPESAP == 2
			cMsgSoap := U_ZF15GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,{{"motivoOperacao","2"}})
		EndIf
	
		If !lDev
			If !lSE2
				// posiciona SF1, usar goto pois registro pode estar deletado
				SF1->(dbGoto((cAliasQry)->Z7_RECORI))
				If SF1->F1_FORMUL == "S"
					If !U_ZF08GENSAP(SF1->F1_ESPECIE,SF1->F1_CHVNFE,SF1->F1_FIMP,SF1->F1_DOC,SF1->F1_SERIE)
						(cAliasQry)->(dbSkip())
						LOOP
					Endif
				Endif
			Else
				SE2->(dbGoto((cAliasQry)->Z7_RECORI))
				// titulos do eec, somente com moeda 1

				If !U_ZF01GENSAP()
					(cAliasQry)->(dbSkip())
					LOOP
				Endif
				If SE2->E2_TIPO == MVPAGANT
					lAdt := .T.
				Endif
			Endif
		Else
			// posiciona SF2, usar goto pois registro pode estar deletado
			SF2->(dbGoto((cAliasQry)->Z7_RECORI))
			If !U_ZF08GENSAP(SF2->F2_ESPECIE,SF2->F2_CHVNFE,SF2->F2_FIMP,SF2->F2_DOC,SF2->F2_SERIE)
				(cAliasQry)->(dbSkip())
				LOOP
			Endif
		Endif
	
		// para inclusao no sap eh obrigatorio que esteja contabilizado, para exclusao nao precisa desta verificacao, pois se presume que a contabilizacao jah tenha sido excluida
		If !lSE2
			If (cAliasQry)->Z7_XOPESAP == 1 .and. Empty(IIf(!lDev,SF1->F1_DTLANC,SF2->F2_DTLANC))
				(cAliasQry)->(dbSkip())
				Help("",1,"Envio movimento SAP",,"Nota Fiscal não contabilizada.",1,0)
				LOOP
			EndIf
		Else		
			// PA nao necessita de contabilizacao para envio ao SAP
			If (cAliasQry)->Z7_XOPESAP == 1 .and. !lAdt .and. !SE2->E2_LA == "S"
				(cAliasQry)->(dbSkip())
				Help("",1,"Envio movimento SAP",,"Título não contabilizado.",1,0)
				LOOP
			Endif
		Endif
		
		cTimeIni 	:= time()
	
		// verifica o titulo, se teve retencao, pois neste caso, a url de envio deve ser a mesma do cte. Somente titulos normais tem retencao, as devolucoes nao tem.
		If !lDev .and. !lSE2
			If !Empty(SF1->F1_DUPL)
				aAreaSE2 := SE2->(GetArea())
				// usar query, pois registro pode estar deletado na se2
				cQ := "SELECT MAX(SE2.R_E_C_N_O_) SE2_RECNO "
				cQ += "FROM " + cTabSE2 + " SE2 "
				cQ += "WHERE "
				cQ += "    SE2.E2_FILORIG = '" + SF1->F1_FILIAL  + "' "
				cQ += "AND SE2.E2_FORNECE = '" + SF1->F1_FORNECE + "' "
				cQ += "AND SE2.E2_LOJA    = '" + SF1->F1_LOJA    + "' "
				cQ += "AND SE2.E2_PREFIXO = '" + SF1->F1_SERIE   + "' "
				cQ += "AND SE2.E2_NUM     = '" + SF1->F1_DUPL    + "' "
				cQ += "AND SE2.E2_TIPO    = '" + MVNOTAFIS       + "' "
				
				if (cAliasQry)->Z7_XOPESAP == 2 //Se for exclusao, deve considerar somente os deletados
					cQ += "AND SE2.D_E_L_E_T_ = '*' "
				endif
				
				cAliasNF := GetNextAlias()
				cQ       := ChangeQuery(cQ)

				MPSysOpenQuery(cQ, cAliasQry1)

				DBSelectArea(cAliasQry1)
				
				If (cAliasQry1)->(!Eof()) .and. !Empty((cAliasQry1)->SE2_RECNO)
					SE2->(dbGoto((cAliasQry1)->SE2_RECNO))
					if !(AllTrim(SF1->F1_ESPECIE) $ "SPED/NFE")
						nValRet += SE2->E2_IRRF+SE2->E2_ISS+SE2->E2_INSS+SE2->E2_PIS+SE2->E2_COFINS+SE2->E2_CSLL
					Endif
				Endif
				
				(cAliasQry1)->(dbCloseArea())
				SE2->(RestArea(aAreaSE2))
			Endif
		Endif
		
		If !lSE2
			If (AllTrim(SF1->F1_ESPECIE) $ cFrete .or. !Empty(nValRet)) .and. !lDev
				cRequest := ""
			Else
				cRequest := "Request"
			Endif
		Else
			cRequest := "Request"
		Endif
	
		cUrl 		:= IIf((!lDev .and. !lSE2 .and. (AllTrim(SF1->F1_ESPECIE) $ cFrete .or. !Empty(nValRet))),AllTrim(SuperGetMv("CAOASAP03D")),AllTrim( SuperGetMv( "CAOASAP03A", , "http://10.120.40.141:53400/dir/wsdl?p=ic/7e57f79630be3849a4ebcfa108259ed4")))
		xPostRet	:= httpQuote( cUrl /*<cUrl>*/, "GET" /*<cMethod>*/, /*[cGETParms]*/, /*[cPOSTParms]*/, nTimeOut /*[nTimeOut]*/, aHeadOut /*[aHeadStr]*/, @cHeadRet /*[@cHeaderRet]*/ )
		nStatuHttp	:= 0
		nStatuHttp	:= httpGetStatus(@cHttpError)
		cTimeFin	:= time()
		cTimeProc	:= elapTime( cTimeIni, cTimeFin )
	
		fMsgConOut(" [SAP] [ZSAPF003] * * * * * Status da integracao * * * * *"									)
		fMsgConOut(" [SAP] [ZSAPF003] Inicio.......................: " + cTimeIni + " - " + dToC( dDataBase ) 	)
		fMsgConOut(" [SAP] [ZSAPF003] Fim..........................: " + cTimeFin + " - " + dToC( dDataBase ) 	)
		fMsgConOut(" [SAP] [ZSAPF003] Tempo de Processamento.......: " + cTimeProc 								)
		fMsgConOut(" [SAP] [ZSAPF003] URL..........................: " + cUrl									)
		fMsgConOut(" [SAP] [ZSAPF003] HTTP Method..................: " + "GET" 									)
		fMsgConOut(" [SAP] [ZSAPF003] Status Http (200 a 299 ok)...: " + AllTrim( str( nStatuHttp ) ) 			)
		fMsgConOut(" [SAP] [ZSAPF003] Retorno......................: " + AllTrim( xPostRet ) 					)
		fMsgConOut(" [SAP] [ZSAPF003] * * * * * * * * * * * * * * * * * * * * "									)
	
		if nStatuHttp >= 200 .and. nStatuHttp <= 299
			memoWrite( "\" + funName() + ".wsdl", xPostRet )
			
			// Cria o objeto da classe TWsdlManager
			oWsdl := TWsdlManager():New()
				oWsdl:bNoCheckPeerCert  := .T.
				oWsdl:lEnableOptAttr	:= .T.	// Habilita no comando SOAP de envio os atributos opcionais.
				oWsdl:lCheckInput		:= .F.	// Define se vai verificar as ocorrências dos parâmetros de entrada da mensagem SOAP que será enviada, quando essa não for uma mensagem personalizada.
				oWsdl:lUseNSPrefix		:= .T.	// Define se vai usar prefixo de namespace antes dos nomes das tags na mensagem SOAP que será enviada.
				oWsdl:nTimeout          := 180
				oWsdl:SetAuthentication( cUser, cPass )
	
			lOk := oWsdl:GetAuthentication( cUser, cPass )
			if !lOk
				MsgStop( oWsdl:cError , "SetAuthentication ERROR" )
				fCloseFun(cAliasQry, cFilAntSav, cFilAnt)
				Return
			endif
		
			// Faz o parse de uma URL
			xRet := oWsdl:ParseFile( "\" + funName() + ".wsdl" )
			If !xRet
				fMsgConOut( "Erro: " + oWsdl:cError )
				fCloseFun(cAliasQry, cFilAntSav, cFilAnt)
				Return
			EndIf
		
			cZ7Filial	:= (cAliasQry)->Z7_FILIAL
			cZ7Tabela	:= (cAliasQry)->Z7_XTABELA
			cZ7Chave	:= (cAliasQry)->Z7_XCHAVE
			cZ7Sequen	:= (cAliasQry)->Z7_XSEQUEN
			
			aOps := oWsdl:ListOperations()
			If Len( aOps ) == 0
				fMsgConOut( "Erro: " + oWsdl:cError )
				fCloseFun(cAliasQry, cFilAntSav, cFilAnt)
				Return
			EndIf
		
			// Define a operação
			xRet := oWsdl:SetOperation( IIf((!lDev .and. (AllTrim(SF1->F1_ESPECIE) $ cFrete .or. !Empty(nValRet))),aOps[1][1],aOps[3][1])) // "CriaDocumento"
			If !xRet
				fMsgConOut( "Erro: " + oWsdl:cError )
				fCloseFun(cAliasQry, cFilAntSav, cFilAnt)
				Return
			EndIf
		
			If (cAliasQry)->Z7_XOPESAP <> 2
				If !lDev
					If !lSE2
						// verifica se gerou financeiro
						If !Empty(SF1->F1_DUPL)
							If SE2->(MsSeek(cFilSE2 + SF1->F1_FORNECE + SF1->F1_LOJA + SF1->F1_SERIE + SF1->F1_DUPL))
								While SE2->(!Eof()) .and. cFilSE2 + SF1->F1_FORNECE+SF1->F1_LOJA+SF1->F1_SERIE+SF1->F1_DUPL == ;
									SE2->E2_FILIAL+SE2->E2_FORNECE+SE2->E2_LOJA+SE2->E2_PREFIXO+SE2->E2_NUM
									If SE2->E2_TIPO == MVNOTAFIS
										lContinua := .T.
										if !(AllTrim(SF1->F1_ESPECIE) $ "SPED/NFE")
											nValRet += SE2->E2_IRRF+SE2->E2_ISS+SE2->E2_INSS+SE2->E2_PIS+SE2->E2_COFINS+SE2->E2_CSLL
										endif
										If Empty(nRegSE2)
											nRegSE2 := SE2->(Recno())
										Endif
									Endif
									SE2->(dbSkip())
								Enddo
							Endif
							// reposiciona no 1 registro novamente
							If !Empty(nRegSE2)
								SE2->(dbGoto(nRegSE2))
							Endif	
						Endif
						
						If !lContinua
							(cAliasQry)->(dbSkip())
							Loop
						Endif
					
						// posiciona fornecedor
						SA2->(MsSeek(cFilSA2 + SF1->F1_FORNECE + SF1->F1_LOJA))
						
						// verifica se fornecedor jah foi enviado ao sap
						If Empty(SA2->A2_XCDSAP)
							U_ZF12GENSAP(	(cAliasQry)->Z7_FILIAL		,;	// Filial
							(cAliasQry)->Z7_XTABELA		,;	// Tabela
							(cAliasQry)->Z7_XCHAVE		,;	// Chave
							(cAliasQry)->Z7_XSEQUEN		,;	// Sequencia
							"E"				,;	// Status
							"Fornecedor sem código SAP gravado."+CRLF	,;	// Retorno
							""		)	// XML Envio
							(cAliasQry)->(dbSkip())
							Help("",1,"Envio movimento SAP",,"Fornecedor sem código SAP gravado.",1,0)
							Loop
						Endif
					
					// posiciona itens da nota
					If SD1->(MsSeek(cFilSD1 + SF1->F1_DOC + SF1->F1_SERIE + SF1->F1_FORNECE + SF1->F1_LOJA))
						cSD1 := SD1->D1_FILIAL + SD1->D1_DOC + SD1->D1_SERIE + SD1->D1_FORNECE + SD1->D1_LOJA
						// reposiciona no 1 registro
						SD1->(MsSeek(cFilSD1 + SF1->F1_DOC + SF1->F1_SERIE + SF1->F1_FORNECE + SF1->F1_LOJA))
					Endif
				Else
					nRegSE2 := SE2->(Recno())
					lContinua := .T.
					
					// posiciona fornecedor
					SA2->(MsSeek(cFilSA2 + SE2->E2_FORNECE + SE2->E2_LOJA))
					
					// verifica se fornecedor jah foi enviado ao sap
					If Empty(SA2->A2_XCDSAP)
						U_ZF12GENSAP(	(cAliasQry)->Z7_FILIAL		,;	// Filial
						(cAliasQry)->Z7_XTABELA		,;	// Tabela
						(cAliasQry)->Z7_XCHAVE		,;	// Chave
						(cAliasQry)->Z7_XSEQUEN		,;	// Sequencia
						"E"				,;	// Status
						"Fornecedor sem código SAP gravado."+CRLF	,;	// Retorno
						""		)	// XML Envio
						(cAliasQry)->(dbSkip())
						Help("",1,"Envio movimento SAP",,"Fornecedor sem código SAP gravado.",1,0)
						Loop
					Endif
				Endif
			Else
				If !Empty(SF2->F2_DUPL)
					If SE2->(MsSeek(cFilSE2+SF2->F2_CLIENTE+SF2->F2_LOJA+SF2->F2_SERIE+SF2->F2_DUPL))
						While SE2->(!Eof()) .and. cFilSE2+SF2->F2_CLIENTE+SF2->F2_LOJA+SF2->F2_SERIE+SF2->F2_DUPL == ;
							SE2->E2_FILIAL+SE2->E2_FORNECE+SE2->E2_LOJA+SE2->E2_PREFIXO+SE2->E2_NUM
							If SE2->E2_TIPO == "NDF" //MV_CPNEG // nao usar mv_cpneg, pois vem mais de um tipo nesta variavel
								lContinua := .T.
								If Empty(nRegSE2)
									nRegSE2 := SE2->(Recno())
								Endif
							Endif
							SE2->(dbSkip())
						Enddo
					Endif
					// reposiciona no 1 registro novamente
					If !Empty(nRegSE2)
						SE2->(dbGoto(nRegSE2))
					Endif	
				Endif
				
				If !lContinua
					(cAliasQry)->(dbSkip())
					Loop
				Endif
				
				// posiciona fornecedor
				SA2->(MsSeek(cFilSA2+SF2->F2_CLIENTE+SF2->F2_LOJA))
				
				// verifica se fornecedor jah foi enviado ao sap
				If Empty(SA2->A2_XCDSAP)
					U_ZF12GENSAP(	(cAliasQry)->Z7_FILIAL		,;	// Filial
					(cAliasQry)->Z7_XTABELA		,;	// Tabela
					(cAliasQry)->Z7_XCHAVE		,;	// Chave
					(cAliasQry)->Z7_XSEQUEN		,;	// Sequencia
					"E"				,;	// Status
					"Fornecedor sem código SAP gravado."+CRLF	,;	// Retorno
					""		)	// XML Envio
					(cAliasQry)->(dbSkip())
					Help("",1,"Envio movimento SAP",,"Fornecedor sem código SAP gravado.",1,0)
					Loop
				Endif
				
				// posiciona itens da nota
				If SD2->(MsSeek(cFilSD2+SF2->F2_DOC+SF2->F2_SERIE+SF2->F2_CLIENTE+SF2->F2_LOJA))
					cSD2 := SD2->D2_FILIAL+SD2->D2_DOC+SD2->D2_SERIE+SD2->D2_CLIENTE+SD2->D2_LOJA
					
					// reposiciona no 1 registro
					SD2->(MsSeek(cFilSD2+SF2->F2_DOC+SF2->F2_SERIE+SF2->F2_CLIENTE+SF2->F2_LOJA))
					// posiciona pedido
					SC6->(cFilSC6+SD2->D2_PEDIDO)
				Endif
			Endif
			
			// posiciona natureza
			SED->(MsSeek(cFilSED+SE2->E2_NATUREZ))
			
			cIDLote		:= (cAliasQry)->Z7_XLOTE
			aAux		:= {}
			aDocHeader	:= {} // tag DocumentHeader
			aAccountGL	:= {} // tag AccountGL
			aAccPayabl	:= {} // tag AccountPayable
			aAccountWT	:= {} // tag AccountWT -> Sera preenchido apenas em casos de retencao
			aAccountEstGL := {}
			
			If !lSE2
				If !lDev
					cDocSAP := U_ZF07GENSAP(IIf(!Empty(SD1->D1_PEDIDO),SD1->D1_PEDIDO,SF1->F1_DOC))
					cRefSAP := U_ZF07GENSAP(SF1->F1_DOC)
				Else
					cDocSAP := U_ZF07GENSAP(SD2->D2_NFORI) // FormatDocSAP(SF2->F2_DOC)
					cRefSAP := cDocSAP
					cDocSAPDev := U_ZF07GENSAP(SF2->F2_DOC)
				Endif
			Else
				cDocSAP := U_ZF07GENSAP(SE2->E2_NUM)
				cRefSAP := cDocSAP
			Endif
			
			aadd( aAux , { "empresa"					, _cEmpresa/*left( AllTrim( IIf(!lDev,IIf(!lSE2,SF1->F1_FILIAL,SE2->E2_FILIAL),SF2->F2_FILIAL) ) , 4 )*/ }  )	// tag empresa
			aadd( aAux , { "divisao"					, _cDivisao } )											// tag divisao
			aadd( aAux , { "filial"						, _cFilial/*right( AllTrim( IIf(!lDev,IIf(!lSE2,SF1->F1_FILIAL,SE2->E2_FILIAL),SF2->F2_FILIAL) ) , 4 )*/ } )		// tag filial
			aadd( aAux , { "dataDocumento"				, left( fwTimeStamp( 5 , SE2->E2_EMISSAO ) , 10 ) } )	// tag dataDocumento
			aadd( aAux , { "tipoDocumento"				, SED->ED_XTIPO } )														// tag TipoDocumento
			aadd( aAux , { "dataLancamentoDocumento"	, left( fwTimeStamp( 5 , SE2->E2_EMIS1 )  , 10 ) } )		// tag dataLancamentoDocumento
			aadd( aAux , { "numeroDocumentoReferencia"	, IIf(!lDev,IIf(!lSE2,AllTrim(cRefSAP)+IIf(!Empty(SF1->F1_SERIE),"/"+AllTrim(SF1->F1_SERIE),""),AllTrim(cRefSAP)+IIf(!Empty(SE2->E2_PREFIXO),"/"+AllTrim(SE2->E2_PREFIXO),"")),AllTrim(cDocSAPDev)+IIf(!Empty(SF2->F2_SERIE),"/"+AllTrim(SF2->F2_SERIE),"")) } )							// tag numeroDocumentoReferencia
			aadd( aAux , { "chaveCabecalho1"			, IIf(!lDev,IIf(!lSE2,IIf(Empty(SD1->D1_CHASSI),AllTrim(cDocSAP)+IIf(!Empty(SF1->F1_SERIE),"/"+AllTrim(SF1->F1_SERIE),""),AllTrim(SD1->D1_CHASSI)),AllTrim(cDocSAP)+IIf(!Empty(SE2->E2_PREFIXO),"/"+AllTrim(SE2->E2_PREFIXO),"")),IIf(Empty(SC6->C6_CHASSI),AllTrim(cDocSAP)+IIf(!Empty(SD2->D2_SERIORI),"/"+AllTrim(SD2->D2_SERIORI),""),AllTrim(SC6->C6_CHASSI))) } )											// tag chaveCabecalho1
			aadd( aAux , { "chaveCabecalho2"			, " " } )																// tag chaveCabecalho2
			aadd( aAux , { "textoCabecalhoDocumento"	, " " } )																// tag textoCabecalhoDocumento
			aadd( aAux , { "motivoOperacao"				, IIf(!lAdt,"1","3") } )																// tag motivoOperacao
			
			if SE2->E2_MOEDA <> 1
				aadd( aAux , { "dataconversao" , left( fwTimeStamp( 5 , SE2->E2_EMIS1 ) , 10 ) } )				// tag dataconversao
			endif
			
			aadd( aDocHeader , aAux )
			
			cUltimoCT2	:= ""
			
			nNum := 0
			nNumEst := 0

			If !lAdt
				cQ := " SELECT MAX(CT2.CT2_SEQUEN) CT2_SEQUEN "
				cQ += " FROM " + cTabCT2 + " CT2 " + CRLF
				cQ += " INNER JOIN " + cTabCV3 + " CV3 " + CRLF
				cQ += " ON TRIM(CV3.CV3_RECDES) = TRIM(CT2.R_E_C_N_O_) "
				cQ += " AND CV3.D_E_L_E_T_ <> '*' "
				cQ += " AND CT2.D_E_L_E_T_ <> '*' " + CRLF
				cQ += " WHERE " + CRLF
				If !lSE2
					If !lDev
						cQ += "     CV3.CV3_KEY LIKE '" + cSD1 + "%'  "
						cQ += " AND CV3.CV3_TABORI = 'SD1' "
						cQ += " AND CT2.CT2_TPSALD = '1' "
						cQ += " AND CT2.CT2_LP = '650' "
					Else
						cQ += "     CV3.CV3_KEY LIKE '" + cSD2 + "%'  "
						cQ += " AND CV3.CV3_TABORI = 'SD2' "
						cQ += " AND CT2.CT2_TPSALD = '1' "
						cQ += " AND CT2.CT2_LP = '610' "
					Endif
				Else
					cQ += "     CV3.CV3_RECORI = '" + cValToChar(SE2->(Recno())) + "' "
					cQ += " AND CV3.CV3_TABORI = 'SE2' "
					cQ += " AND CT2.CT2_TPSALD = '1' "
					cQ += " AND CT2.CT2_LP IN ('510','511') "
				Endif
				If !lSE2
					cQ += " AND SUBSTR(CT2.CT2_ORIGEM,1,7) NOT IN " + FormatIn(cOrigRet,"/") + " "
				Endif
				
				cAliasQry1 := GetNextAlias()
				cQry       := ChangeQuery(cQry)

				MPSysOpenQuery(cQry, cAliasQry1)

				DBSelectArea(cAliasQry1)
				
				If !(cAliasQry1)->(EOF()) .and. !Empty((cAliasQry1)->CT2_SEQUEN)
					cSeq := (cAliasQry1)->CT2_SEQUEN
				Endif
				
				(cAliasQry1)->(dbCloseArea())
				
				cQ := " SELECT DISTINCT " + CRLF
				cQ += "    CT2.CT2_LINHA , " + CRLF
				cQ += "    CT2.CT2_DC	 , " + CRLF
				cQ += "    CT2.CT2_DEBITO, " + CRLF
				cQ += "    CT2.CT2_CREDIT, " + CRLF
				cQ += "    CT2.CT2_HIST  , " + CRLF
				cQ += "    CT2.CT2_CLVLDB, " + CRLF
				cQ += "    CT2.CT2_CLVLCR, " + CRLF
				cQ += "    CT2.CT2_VALOR , " + CRLF
				cQ += "    CT2.CT2_HIST  , " + CRLF
				cQ += "    CT2.CT2_CCC   , " + CRLF
				cQ += "    CT2.CT2_CCD   , " + CRLF
				cQ += "    CT2.CT2_ORIGEM, " + CRLF
				cQ += "    CT2.CT2_AT01CR, " + CRLF
				cQ += "    CT2.CT2_AT01DB  " + CRLF
				cQ += " FROM "
				cQ += "    " + cTabCT2 + " CT2 " + CRLF
				cQ += "    INNER JOIN " + cTabCV3 + " CV3 " + CRLF
				cQ += "    ON  TRIM(CV3.CV3_RECDES) = TRIM(CT2.R_E_C_N_O_) "
				cQ += "    AND CV3.D_E_L_E_T_ <> '*' "
				cQ += "    AND CT2.D_E_L_E_T_ <> '*' " + CRLF
				cQ += " WHERE " + CRLF
				If !lSE2
					If !lDev
						cQ += "     CV3.CV3_KEY LIKE '" + cSD1 + "%'  "
						cQ += " AND CV3.CV3_TABORI = 'SD1' "
						cQ += " AND CT2.CT2_TPSALD = '1' "
						cQ += " AND CT2.CT2_LP = '650' "
					Else
						cQ += "     CV3.CV3_KEY LIKE '" + cSD2 + "%'  "
						cQ += " AND CV3.CV3_TABORI = 'SD2' "
						cQ += " AND CT2.CT2_TPSALD = '1' "
						cQ += " AND CT2.CT2_LP = '610' "
					Endif
				Else
					cQ += "     CV3.CV3_RECORI = '" + cValToChar(SE2->(Recno())) + "' "
					cQ += " AND CV3.CV3_TABORI = 'SE2' "
					cQ += " AND CT2.CT2_TPSALD = '1' "
					cQ += " AND CT2.CT2_LP IN ('510','511') "
				Endif
				cQ += " AND CT2.CT2_SEQUEN = '"+cSeq+"' "
				If !lSE2
					cQ += " AND SUBSTR(CT2.CT2_ORIGEM,1,7) NOT IN "+FormatIn(cOrigRet,"/")+" "
				Endif
				cQ += " ORDER BY CT2.CT2_LINHA "
				
				cAliasQry1 := GetNextAlias()
				cQry       := ChangeQuery(cQry)

				MPSysOpenQuery(cQry, cAliasQry1)

				DBSelectArea(cAliasQry1)

				// se nao achar contabilizacao, nao prossegue
				If (cAliasQry1)->(Eof())
					(cAliasQry1)->(dbCloseArea())
					U_ZF12GENSAP(	cZ7Filial		,;	// Filial
								cZ7Tabela		,;	// Tabela
								cZ7Chave		,;	// Chave
								cZ7Sequen		,;	// Sequencia
								"E"				,;	// Status
								"Movimento contabilizado com inconsistência."+CRLF	,;	// Retorno
								""		)	// XML Envio
					(cAliasQry)->(dbSkip())
					Help("",1,"Envio movimento SAP",,"Movimento contabilizado com inconsistência.",1,0)
					LOOP
				EndIf
				
				while !(cAliasQry1)->(EOF())
					
					//****************************************
					// Inicio aAccountGL
					//****************************************
					aAux := {}
					
					// desconsidera esta linha/valor do accountgl pois deverah aparecer no aAccPayabl
					//If IIf(!lDev,!Empty((cAliasQry1)->CT2_AT01CR),!Empty((cAliasQry1)->CT2_AT01DB))
					If !Empty((cAliasQry1)->CT2_AT01CR) .or. !Empty((cAliasQry1)->CT2_AT01DB)
						//nAtiv := (cAliasQry1)->CT2_VALOR+nValRet
						If !Empty((cAliasQry1)->CT2_AT01CR)
							lInvSinal := .T.
							//nAtiv := (cAliasQry1)->CT2_VALOR * -1
							//ElseIf !Empty((cAliasQry1)->CT2_AT01DB)
							//nAtiv := (cAliasQry1)->CT2_VALOR
						Endif
						(cAliasQry1)->(DBSkip())
						Loop
					Endif
					
					If !Subs((cAliasQry1)->CT2_ORIGEM,1,7) $ cOrigEst
						nNum++
					Else
						nNumEst++
					Endif
					//aadd( aAux , { "numeroItemDocumentoContabilidade" , AllTrim( str( (cAliasQry1)->CT2RECNO ) ) } )	// numeroItemDocumentoContabilidade
					aadd( aAux , { "numeroItemDocumentoContabilidade" , AllTrim(STR(IIf(!Subs((cAliasQry1)->CT2_ORIGEM,1,7) $ cOrigEst,nNum,nNumEst))) } )	// numeroItemDocumentoContabilidade
					
					if (cAliasQry1)->CT2_DC == "1"
						aadd( aAux , { "contaRazaoContabilidadeGeral" , AllTrim( (cAliasQry1)->CT2_DEBITO ) } )					// contaRazaoContabilidadeGeral
					elseif (cAliasQry1)->CT2_DC == "2"
						aadd( aAux , { "contaRazaoContabilidadeGeral" , AllTrim( (cAliasQry1)->CT2_CREDIT ) } )					// contaRazaoContabilidadeGeral
					endif
					
					aadd( aAux , { "divisao"		, _cDivisao } )										// divisao
					aadd( aAux , { "textoItem"	, (cAliasQry1)->CT2_HIST } )											// textoItem
					
					//if (!lDev .and. AllTrim( SF1->F1_ESPECIE ) $ cGeraPorNF) .or. lDev
					//aadd( aAux , { "numeroAtribuicao"						, AllTrim(IIf(!lDev,SF1->F1_DOC,SF2->F2_DOC)) } )											//	numeroAtribuicao
					aadd( aAux , { "numeroAtribuicao"						, AllTrim(cDocSAP) } )											//	numeroAtribuicao
					//else
					//	aadd( aAux , { "numeroAtribuicao"		, "" } )
					//endif
					
					if (cAliasQry1)->CT2_DC == "1"
						if !empty( (cAliasQry1)->CT2_CCD )
							aadd( aAux , { "centroCusto"		, AllTrim( (cAliasQry1)->CT2_CCD ) } )
						else
							aadd( aAux , { "centroCusto"		, " " } )
						endif
					elseif (cAliasQry1)->CT2_DC == "2"
						if !empty( (cAliasQry1)->CT2_CCC )
							aadd( aAux , { "centroCusto"		, AllTrim( (cAliasQry1)->CT2_CCC ) } )
						else
							aadd( aAux , { "centroCusto"		, " " } )
						endif
					endif
					
					if (cAliasQry1)->CT2_DC == "1"
						if !empty( (cAliasQry1)->CT2_CLVLDB ) .and. Empty((cAliasQry1)->CT2_CCD)
							aadd( aAux , { "centroLucro"		, AllTrim( (cAliasQry1)->CT2_CLVLDB ) } )
						else
							aadd( aAux , { "centroLucro"		, " " } )
						endif
					elseif (cAliasQry1)->CT2_DC == "2"
						if !empty( (cAliasQry1)->CT2_CLVLCR ) .and. Empty((cAliasQry1)->CT2_CCC)
							aadd( aAux , { "centroLucro"		, AllTrim( (cAliasQry1)->CT2_CLVLCR ) } )
						else
							aadd( aAux , { "centroLucro"		, " " } )
						endif
					endif
					
					aadd( aAux , { "tipoDocumento"				, SED->ED_XTIPO } )														// tag TipoDocumento
					
					aadd( aAux , { "numeroOrdem"			, " " } )													// numeroOrdem
					aadd( aAux , { "segmento"				, " " } )													// segmento
					
					if (cAliasQry1)->CT2_DC == "1"
						aadd( aAux , { "montanteMoedaPagamento"	, AllTrim( str( (cAliasQry1)->CT2_VALOR ) ) } )						// montanteMoedaPagamento
					elseif (cAliasQry1)->CT2_DC == "2"
						aadd( aAux , { "montanteMoedaPagamento"	, AllTrim( str( ( (cAliasQry1)->CT2_VALOR * -1 ) ) ) } )				// montanteMoedaPagamento
					endif
					
					If !Subs((cAliasQry1)->CT2_ORIGEM,1,7) $ cOrigEst
						aadd( aAccountGL , aAux )
					Else
						aadd( aAccountEstGL , aAux )
					Endif
					
					//****************************************
					// Fim aAccountGL
					//****************************************
					
					cUltimoCT2 := (cAliasQry1)->CT2_LINHA
					
					(cAliasQry1)->(DBSkip())
				enddo
				
				(cAliasQry1)->(dbCloseArea())
				
				// nao encontrou contabilizacao, ou a mesma nao atendeu a regra
				If Empty(aAccountGL) .and. Empty(aAccountEstGL)
					(cAliasQry)->(dbSkip())
					Help("",1,"Envio movimento SAP",,"Movimento contabilizado com inconsistência.",1,0)
					LOOP
				EndIf
				
			Endif
			
			//nNum++ // 05/09/19
			
			//****************************************
			// Inicio aAccPayabl
			//****************************************
			// reposiciona no 1 registro novamente
			SE2->(dbSetOrder(6))
			If !Empty(nRegSE2)
				SE2->(dbGoto(nRegSE2))
			Endif	
			cChaveTit := IIf(lSE2,SE2->E2_FILIAL+SE2->E2_FORNECE+SE2->E2_LOJA+SE2->E2_PREFIXO+SE2->E2_NUM,IIf(!lDev,xFilial("SE2")+SF1->F1_FORNECE+SF1->F1_LOJA+SF1->F1_SERIE+SF1->F1_DUPL,xFilial("SE2")+SF2->F2_CLIENTE+SF2->F2_LOJA+SF2->F2_SERIE+SF2->F2_DUPL))
			While SE2->(!Eof()) .and. cChaveTit == SE2->E2_FILIAL+SE2->E2_FORNECE+SE2->E2_LOJA+SE2->E2_PREFIXO+SE2->E2_NUM
				If !lSE2 // para titulo nao precisa fazer a verificao abaixo, pois o registro a ser processado eh o que estah posicionado, nao serao todas as parcelas
					If !SE2->E2_TIPO == IIf(!lDev,MVNOTAFIS,"NDF")
						SE2->(dbSkip())
						Loop
					Endif
				Endif		
			
				nNum++
				aAux := {}
				//aadd( aAux , { "idExterno"								, "T"+(cAliasQry)->Z7_XTABELA+(cAliasQry)->Z7_TIPONF+SE2->E2_PARCELA+AllTrim(str(IIf(!lDev,SF1->(Recno()),SF2->(Recno()))))})
				aadd( aAux , { "idExterno"								, "T"+AllTrim(str((cAliasQry)->SZ7_RECNO))})
				//aadd( aAux , { "numeroItemDocumentoContabilidade"		, AllTrim( str( (cAliasQry)->CT2RECNO ) ) } )
				aadd( aAux , { "numeroItemDocumentoContabilidade"		, AllTrim(STR(nNum)) } )
				aadd( aAux , { "numeroContaFornecedor"					, AllTrim( SA2->A2_CGC ) } )
				aadd( aAux , { "chaveReferenciaParceiroNegocios1"		, IIf(!lDev,IIf(!lSE2,SD1->D1_PLACA," ")," ") } )
				aadd( aAux , { "chaveReferenciaParceiroNegocios2"		, " " } )
				aadd( aAux , { "chaveReferenciaParceiroNegocios3"		, left( IIf(!lDev,IIf(!lSE2,SF1->F1_XUSR," ")," ") , 20 ) } )
				aadd( aAux , { "empresa"								, _cEmpresa/*left( AllTrim( IIf(!lDev,IIf(!lSE2,SF1->F1_FILIAL,SE2->E2_FILIAL),SF2->F2_FILIAL) ) , 4 )*/ } )
				aadd( aAux , { "divisao"								, _cDivisao } )											//	divisao
				aadd( aAux , { "dataBaseCalculoVencimento"				, left( fwTimeStamp( 5 , SE2->E2_EMISSAO ) , 10 ) } )	//	dataBaseCalculoVencimento
				aadd( aAux , { "diasDesconto1"							, AllTrim( str( SE2->E2_VENCTO - SE2->E2_EMISSAO ) ) } )	//	diasDesconto1
				aadd( aAux , { "formaPagamento"							, " " } )																//	formaPagamento
				aadd( aAux , { "chaveBloqueioPagamento"					, "A" } )																//	chaveBloqueioPagamento
				
				// tratamento para campo de parcela
				//cParc := IIf(Empty(SE2->E2_PARCELA),"1",AllTrim(Str(Val(SE2->E2_PARCELA))))
				If Empty(SE2->E2_PARCELA)
					cParc := "1"
				Else	
					For nCnt := 1 To Len(SE2->E2_PARCELA)
						If !IsDigit(Subs(SE2->E2_PARCELA,nCnt,1))
							lIsDigParc := .F.
							Exit
						Endif
						If lIsDigParc
							cParc := IIf(Empty(SE2->E2_PARCELA),"1",AllTrim(Str(Val(SE2->E2_PARCELA))))
						Else
							cParc := SE2->E2_PARCELA
						Endif	
					Next
				Endif	
				
				/*
				If !lSE2
					if (!lDev .and. !AllTrim( SF1->F1_ESPECIE ) $ cFrete) .or. lDev
						//cDocSAP := U_ZF07GENSAP(IIf(!lDev,SD1->D1_PEDIDO,SD2->D2_PEDIDO))
						//aadd( aAux , { "numeroAtribuicao"		, IIf(!lDev,SD1->D1_PEDIDO,SD2->D2_PEDIDO)+"-"+cParc } )
						aadd( aAux , { "numeroAtribuicao"		, AllTrim(cDocSAP)+"-"+cParc } )
						
					else
						//aadd( aAux , { "numeroAtribuicao"		, AllTrim(SF1->F1_DOC) } )
						aadd( aAux , { "numeroAtribuicao"		, AllTrim(cDocSAP)+"-"+cParc } )
					endif
				Else
					//aadd( aAux , { "numeroAtribuicao"		, AllTrim(SE2->E2_NUM) } )
					aadd( aAux , { "numeroAtribuicao"		, AllTrim(cDocSAP)+"-"+cParc } )
				Endif
				*/
				aadd( aAux , { "numeroAtribuicao"		, AllTrim(cDocSAP)+"-"+cParc } )
				aadd( aAux , { "textoITem"								, " " } )																//	textoITem
				aadd( aAux , { "filial"									, _cFilial/*right( AllTrim( IIf(!lDev,IIf(!lSE2,SF1->F1_FILIAL,SE2->E2_FILIAL),SF2->F2_FILIAL) ) , 4 )*/ } )				//	filial
				
				//If !lSE2
				If !lAdt
					if !lSE2 .and. AllTrim(SF1->F1_ESPECIE) $ "SPED/NFE"
						aadd( aAux , { "montanteMoedaPagamento"	, AllTrim( str( IIf(lInvSinal,(SE2->E2_VALOR)*-1,SE2->E2_VALOR)) ) } )														//	montanteMoedaPagamento
					else
						//aadd( aAux , { "montanteMoedaPagamento"	, AllTrim( str( IIf(lInvSinal,nAtiv * -1,nAtiv)) ) } )														//	montanteMoedaPagamento
						aadd( aAux , { "montanteMoedaPagamento"	, AllTrim( str( IIf(lInvSinal,(SE2->E2_VALOR+SE2->E2_IRRF+SE2->E2_ISS+SE2->E2_INSS+SE2->E2_PIS+SE2->E2_COFINS+SE2->E2_CSLL)*-1,(SE2->E2_VALOR+SE2->E2_IRRF+SE2->E2_ISS+SE2->E2_INSS+SE2->E2_PIS+SE2->E2_COFINS+SE2->E2_CSLL))) ) } )														//	montanteMoedaPagamento
					endif
				Else
					//aadd( aAux , { "montanteMoedaPagamento"	, AllTrim( str( (SE2->E2_VALOR+nValRet) ) ) } )														//	montanteMoedaPagamento
					aadd( aAux , { "montanteMoedaPagamento"	, AllTrim( str( (SE2->E2_VALOR+SE2->E2_IRRF+SE2->E2_ISS+SE2->E2_INSS+SE2->E2_PIS+SE2->E2_COFINS+SE2->E2_CSLL) ) ) } )														//	montanteMoedaPagamento
				Endif
				
				//if lSE2 //AllTrim(SE2->E2_TIPO) == MVPAGANT
				if lAdt
					aadd( aAux , { "codigoRazaoEspecial"	, "F" } )																			//	codigoRazaoEspecial
				else
					aadd( aAux , { "codigoRazaoEspecial"	, " " } )																			//	codigoRazaoEspecial
				endif
				
				if SE2->E2_MOEDA <> 1
					aadd( aAux , { "moeda"	, " " } )																						//	moeda
					aadd( aAux , { "taxacambio"	, AllTrim(Str(SE2->E2_TXMOEDA)) } )																// taxacambio
				endif
				
				If lSE2
					if !empty(SE2->E2_CLVL)
						aadd( aAux , { "centroLucro"		, AllTrim(SE2->E2_CLVL) } )
					else
						aadd( aAux , { "centroLucro"		, " " } )
					endif
				Endif
				
				aadd( aAccPayabl , aAux )
				//****************************************
				// Fim aAccPayabl
				//****************************************
				
				// AccountWT
				IF !Empty(SE2->E2_IRRF)
					TagAccWT(nNum,"TX ",SE2->E2_BASEIRF,SE2->E2_IRRF,@aAccountWT,GetMv("CAOASAP03E",,"2305"),lSE2)
				Endif
				
				IF !Empty(SE2->E2_ISS)
					TagAccWT(nNum,"ISS",SE2->E2_BASEISS,SE2->E2_ISS,@aAccountWT,GetMv("CAOASAP03F",,"2304"),lSE2)
				Endif
				
				IF !Empty(SE2->E2_INSS)
					TagAccWT(nNum,"INS",SE2->E2_BASEINS,SE2->E2_INSS,@aAccountWT,GetMv("CAOASAP03G",,"2306"),lSE2)
				Endif
				
				IF !Empty(SE2->E2_PIS)
					TagAccWT(nNum,"TX ",SE2->E2_BASEPIS,SE2->E2_PIS,@aAccountWT,GetMv("CAOASAP03H",,"2301"),lSE2)
				Endif
				
				IF !Empty(SE2->E2_COFINS)
					TagAccWT(nNum,"TX ",SE2->E2_BASECOF,SE2->E2_COFINS,@aAccountWT,GetMv("CAOASAP03I",,"2302"),lSE2)
				Endif
				
				IF !Empty(SE2->E2_CSLL)
					TagAccWT(nNum,"TX ",SE2->E2_BASECSL,SE2->E2_CSLL,@aAccountWT,GetMv("CAOASAP03J",,"2303"),lSE2)
				Endif

				If lSE2 // para titulo, considerar somente a parcela que estah gerada na sz7
					Exit
				Endif	
			
				SE2->(dbSkip())
		
			enddo
			
			aComplex := oWsdl:NextComplex()
			while ValType( aComplex ) == "A"
				//varinfo( "aComplex", aComplex )
				
				nOccurs := 1
				
				If aComplex[2] == "documentos"
					nOccurs := IIf(!Empty(aAccountGL) .and. !Empty(aAccountEstGL),2,1) //1
				ElseIf aComplex[2] == "DocumentHeader"
					nOccurs := 1
				ElseIf aComplex[2] == "AccountGL"
					If !Empty(aAccountGL) .and. !Empty(aAccountEstGL)
						If aComplex[5] == "ContasAPagar"+cRequest+"#1.documentos#1"
							nOccurs := len( aAccountGL )
						Elseif aComplex[5] == "ContasAPagar"+cRequest+"#1.documentos#2"
							nOccurs := len( aAccountEstGL )
						Endif
					Elseif !Empty(aAccountGL)
						nOccurs := len( aAccountGL )
					Elseif !Empty(aAccountEstGL)
						nOccurs := len( aAccountEstGL )
					Else
						nOccurs := 0
					Endif
				ElseIf aComplex[2] == "AccountPayable"
					If aComplex[5] == "ContasAPagar"+cRequest+"#1.documentos#1"
						nOccurs := len( aAccPayabl ) //nTit
					Else
						nOccurs := 0
					Endif
				ElseIf aComplex[2] == "AccountWT"
					//nOccurs := len( aAccountWT )
					If aComplex[5] == "ContasAPagar"+cRequest+"#1.documentos#1"
						nOccurs := len( aAccountWT )
					Else
						nOccurs := 0
					Endif
				EndIf
				
				xRet := oWsdl:SetComplexOccurs( aComplex[1], nOccurs )
				If xRet == .F.
					conout( "Erro ao definir elemento " + aComplex[2] + ", ID " + cValToChar( aComplex[1] ) + ", com " + cValToChar( nOccurs ) + " ocorrencias" )
					Return
				EndIf
				
				aComplex := oWsdl:NextComplex()
			EndDo
			
			aSimple := oWsdl:SimpleInput()
			//varinfo( " ", aSimple )
			
			cMsgLogs	:= " "
			
			//cMsgLogs += varinfo( "aDocHeader"	, aDocHeader )
			//cMsgLogs += varinfo( "aAccountGL"	, aAccountGL )
			//cMsgLogs += varinfo( "aAccPayabl"	, aAccPayabl )
			//cMsgLogs += varinfo( "aAccountWT"	, aAccountWT )
			//cMsgLogs += varinfo( "aSimple"		, aSimple )
			memoWrite( "\cMsgLogs.txt", cMsgLogs )
			
			lContinua := .T.
			
			nCount := IIf(!Empty(aAccountGL) .and. !Empty(aAccountEstGL),2,1)
			For nCnt:=1 To nCount
				for nI := 1 to len( aDocHeader )
					for nJ := 1 to len( aDocHeader[ nI ] )
						If nCnt == 2
							If aDocHeader[nI][nJ][1] == "tipoDocumento"
								aDocHeader[nI][nJ][2] := "WZ"
							Endif
						Endif
						nPos := 0
						If nCnt == 1
							nPos := aScan( aSimple, {|aVet| aVet[2] == aDocHeader[ nI , nJ, 1 ] .and. aVet[5] == "ContasAPagar"+cRequest+"#1.documentos#1.DocumentHeader#" + AllTrim( str( nI ) ) } )
						Else
							nPos := aScan( aSimple, {|aVet| aVet[2] == aDocHeader[ nI , nJ, 1 ] .and. aVet[5] == "ContasAPagar"+cRequest+"#1.documentos#2.DocumentHeader#" + AllTrim( str( nI ) ) } )
						Endif
						if nPos > 0
							xRet := oWsdl:SetValue( aSimple[nPos][1], aDocHeader[ nI , nJ, 2 ] )
							
							If !xRet
								U_ZF12GENSAP(	cZ7Filial		,;	// Filial
								cZ7Tabela		,;	// Tabela
								cZ7Chave		,;	// Chave
								cZ7Sequen		,;	// Sequencia
								"E"				,;	// Status
								"Erro no campo: " + aDocHeader[ nI , nJ, 1 ] + " Conteudo: " + aDocHeader[ nI , nJ, 2 ] + " Erro: " + oWsdl:cError	,;	// Retorno
								""		)	// XML Envio
								
								lContinua := .F.
							EndIf
						endif
					next
				next
			Next
			
			//cMsgSoap1 := " "
			//cMsgSoap1 := oWsdl:GetSoapMsg()
			
			//memoWrite( "\cMsgSoap1.txt", cMsgSoap1 )
			
			If !lContinua
				(cAliasQry)->(dbSkip())
				LOOP
			Endif
			
			//If !lSE2
			If !lAdt
				aAccountSavGL := aClone(aAccountGL)
				For nCnt:=1 To nCount
					If nCnt == 2
						aAccountGL := aClone(aAccountEstGL)
					Endif
					for nI := 1 to len( aAccountGL )
						for nJ := 1 to len( aAccountGL[ nI ] )
							If nCnt == 2
								If aAccountGL[nI][nJ][1] == "tipoDocumento"
									aAccountGL[nI][nJ][2] := "WZ"
								Endif
							Endif
							nPos := 0
							//nPos := aScan( aSimple, {|aVet| aVet[2] == "numeroItemDocumentoContabilidade" .and. aVet[5] == "ContasAPagar"+cRequest+"#1.documentos#1.AccountGL#" + AllTrim( str( nI ) ) } )	// numeroItemDocumentoContabilidade
							If nCnt == 1
								nPos := aScan( aSimple, {|aVet| aVet[2] == aAccountGL[ nI , nJ, 1 ] .and. aVet[5] == "ContasAPagar"+cRequest+"#1.documentos#1.AccountGL#" + AllTrim( str( nI ) ) } )
							Else
								nPos := aScan( aSimple, {|aVet| aVet[2] == aAccountGL[ nI , nJ, 1 ] .and. aVet[5] == "ContasAPagar"+cRequest+"#1.documentos#2.AccountGL#" + AllTrim( str( nI ) ) } )
							Endif
							if nPos > 0
								xRet := oWsdl:SetValue( aSimple[nPos][1], aAccountGL[ nI , nJ, 2 ] )
								
								If !xRet
									U_ZF12GENSAP(	cZ7Filial		,;	// Filial
									cZ7Tabela		,;	// Tabela
									cZ7Chave		,;	// Chave
									cZ7Sequen		,;	// Sequencia
									"E"				,;	// Status
									"Erro no campo: " + aAccountGL[ nI , nJ, 1 ] + " Conteudo: " + aAccountGL[ nI , nJ, 2 ] + " Erro: " + oWsdl:cError	,;	// Retorno
									""				)	// XML Envio
									
									lContinua := .F.
								EndIf
							EndIf
						next
					next
				Next
				aAccountGL := aClone(aAccountSavGL)
				
				If !lContinua
					(cAliasQry)->(dbSkip())
					LOOP
				Endif
				
			Endif
			
			//cMsgSoap2 := " "
			//cMsgSoap2 := oWsdl:GetSoapMsg()
			
			//memoWrite( "\cMsgSoap2.txt", cMsgSoap2 )
			
			for nI := 1 to len( aAccPayabl )
				for nJ := 1 to len( aAccPayabl[ nI ] )
					nPos := 0
					nPos := aScan( aSimple, {|aVet| aVet[2] == aAccPayabl[ nI , nJ, 1 ] .and. aVet[5] == "ContasAPagar"+cRequest+"#1.documentos#1.AccountPayable#" + AllTrim( str( nI ) ) } )
					
					if nPos > 0
						// Tratamento para a tag numeroItemDocumentoContabilidade do nó AccountPayable ficar na sequencia do nó AccountGL
						//if aAccPayabl[ nI , nJ, 1 ] == "numeroItemDocumentoContabilidade"
						//	cUltimoCT2 := soma1( cUltimoCT2 )
						//	aAccPayabl[ nI , nJ, 2 ] := cUltimoCT2
						//endif
						
						xRet := oWsdl:SetValue( aSimple[nPos][1], aAccPayabl[ nI , nJ, 2 ] )
						If !xRet
							U_ZF12GENSAP(	cZ7Filial		,;	// Filial
							cZ7Tabela		,;	// Tabela
							cZ7Chave		,;	// Chave
							cZ7Sequen		,;	// Sequencia
							"E"				,;	// Status
							"Erro no campo: " + aAccPayabl[ nI , nJ, 1 ] + " Conteudo: " + aAccPayabl[ nI , nJ, 2 ] + " Erro: " + oWsdl:cError	,;	// Retorno
							""				)	// XML Envio
							
							lContinua := .F.
						EndIf
					EndIf
				next
			next
			
			If !lContinua
				(cAliasQry)->(dbSkip())
				LOOP
			Endif
			
			for nI := 1 to len( aAccountWT )
				for nJ := 1 to len( aAccountWT[ nI ] )
					nPos := 0
					nPos := aScan( aSimple, {|aVet| aVet[2] == aAccountWT[ nI , nJ, 1 ] .and. aVet[5] == "ContasAPagar"+cRequest+"#1.documentos#1.AccountWT#" + AllTrim( str( nI ) ) } )
					if nPos > 0
						xRet := oWsdl:SetValue( aSimple[nPos][1], aAccountWT[ nI , nJ, 2 ] )
						
						If !xRet
							U_ZF12GENSAP(	cZ7Filial		,;	// Filial
							cZ7Tabela		,;	// Tabela
							cZ7Chave		,;	// Chave
							cZ7Sequen		,;	// Sequencia
							"E"				,;	// Status
							"Erro no campo: " + aAccountWT[ nI , nJ, 1 ] + " Conteudo: " + aAccountWT[ nI , nJ, 2 ] + " Erro: " + oWsdl:cError	,;	// Retorno
							""				)	// XML Envio
							
							lContinua := .F.
						EndIf
					EndIf
				next
			next
			
			If !lContinua
				(cAliasQry)->(dbSkip())
				LOOP
			Endif
			
			//cMsgSoap3 := " "
			//cMsgSoap3 := oWsdl:GetSoapMsg()
			
			//memoWrite( "\cMsgSoap3.txt", cMsgSoap3 )
			
			// Define o valor de cada parâmeto necessário
			nPos := 0
			nPos := aScan( aSimple, {|aVet| aVet[2] == "sistema" } )
			if nPos > 0 .and. lContinua
				xRet := oWsdl:SetValue( aSimple[nPos][1], "TOTVS" )	//sistema
				If !xRet
					U_ZF12GENSAP(	cZ7Filial										,;	// Filial
					cZ7Tabela										,;	// Tabela
					cZ7Chave										,;	// Chave
					cZ7Sequen										,;	// Sequencia
					"E"												,;	// Status
					"Erro no campo: sistema Erro: " + oWsdl:cError	,;	// Retorno
					""												)	// XML Envio
					
					lContinua := .F.
				EndIf
			EndIf
			
			nPos := 0
			nPos := aScan( aSimple, {|aVet| aVet[2] == "data" } )
			if nPos > 0 .and. lContinua
				xRet := oWsdl:SetValue( aSimple[nPos][1], left( fwTimeStamp( 5 ) , 10 ) )	//data
				If !xRet
					U_ZF12GENSAP(	cZ7Filial										,;	// Filial
					cZ7Tabela										,;	// Tabela
					cZ7Chave										,;	// Chave
					cZ7Sequen										,;	// Sequencia
					"E"												,;	// Status
					"Erro no campo: data Conteudo: " + left( fwTimeStamp( 5 ) , 10 ) + " Erro: " + oWsdl:cError	,;	// Retorno
					""												)	// XML Envio
					
					lContinua := .F.
				EndIf
			EndIf
			
			nPos := 0
			nPos := aScan( aSimple, {|aVet| aVet[2] == "hora" } )
			if nPos > 0 .and. lContinua
				xRet := oWsdl:SetValue( aSimple[nPos][1], Time() )	//hora
				If !xRet
					U_ZF12GENSAP(	cZ7Filial									,;	// Filial
					cZ7Tabela									,;	// Tabela
					cZ7Chave									,;	// Chave
					cZ7Sequen									,;	// Sequencia
					"E"											,;	// Status
					"Erro no campo: hora Erro: " + oWsdl:cError	,;	// Retorno
					""											)	// XML Envio
					
					lContinua := .F.
				EndIf
			EndIf
			
			nPos := 0
			nPos := aScan( aSimple, {|aVet| aVet[2] == "idLote" } )
			if nPos > 0 .and. lContinua
				xRet := oWsdl:SetValue( aSimple[nPos][1], AllTrim(Str(Val(cIDLote))) )	//idLote
				If !xRet
					U_ZF12GENSAP(	cZ7Filial										,;	// Filial
					cZ7Tabela										,;	// Tabela
					cZ7Chave										,;	// Chave
					cZ7Sequen										,;	// Sequencia
					"E"												,;	// Status
					"Erro no campo: idLote Erro: " + oWsdl:cError	,;	// Retorno
					""												)	// XML Envio
					
					lContinua := .F.
				EndIf
			EndIf
			
			If !lContinua
				(cAliasQry)->(dbSkip())
				LOOP
			Endif
			
			oWsdl:lRemEmptyTags := .T. // remove tags vazias
			
			// Exibe a mensagem que será enviada
			cMsgSoap := ""
			cMsgSoap := oWsdl:GetSoapMsg()
			
			//memoWrite( "\cMsgSoap.txt", cMsgSoap )
			
			//conout( cMsgSoap )
			
			cMsgSoap	:= fwNoAccent( cMsgSoap )
			cMsgSoap	:= encodeUtf8( cMsgSoap )
			
		Endif
		
		memoWrite( "\cMsgSoap.txt", cMsgSoap )
		
		conout( cMsgSoap )
		
		If !Empty(cMsgSoap)
			
			// Envia a mensagem SOAP ao servidor
			xRet := oWsdl:SendSoapMsg( cMsgSoap /*cMsg*/)
			//xRet := oWsdl:SendSoapMsg( /*cMsg*/ )
			if !xRet
				conout( "Erro: " + oWsdl:cError )
				
				U_ZF12GENSAP(	cZ7Filial		,;	// Filial
				cZ7Tabela		,;	// Tabela
				cZ7Chave		,;	// Chave
				cZ7Sequen		,;	// Sequencia
				"E"				,;	// Status
				oWsdl:cError	,;	// Retorno
				cMsgSoap		)	// XML Envio
			else
				// Recupera os elementos de retorno, já parseados
				cResp := ""
				cResp := oWsdl:GetParsedResponse()
				memoWrite( "\response.txt", cResp )
				
				U_ZF12GENSAP(	cZ7Filial	,;	// Filial
				cZ7Tabela	,;	// Tabela
				cZ7Chave	,;	// Chave
				cZ7Sequen	,;	// Sequencia
				"A"			,;	// Status
				cResp		,;	// Retorno
				cMsgSoap	)	// XML Envio
				
				//Exclusão SAP
				If !(cAliasQry)->Z7_XOPESAP == 2
					// se envio foi com sucesso, verifica se jah tem registro gerado de cancelamento na sz7, e caso tenha grava o xml para envio
					U_ZF17GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,cMsgSoap)
				Endif
			endif
		Endif
	else
		U_ZF12GENSAP((cAliasQry)->Z7_FILIAL,(cAliasQry)->Z7_XTABELA,(cAliasQry)->Z7_XCHAVE,(cAliasQry)->Z7_XSEQUEN,"E","Conxao Erro: " +AllTrim( str( nStatuHttp )) + " -- " + AllTrim( cHttpError )  ,cMsgSoap)
	endif
	(cAliasQry)->(DBSkip())
Enddo
(cAliasQry)->(DbClosearea())

cFilAnt := cFilAntSav

IF lIsBlind
	Conout("Conexão finalizada com sucesso : CMVSAP03 " + DTOC(dDATABASE) + " - " + TIME() )
	RpcClearEnv()
Endif

return

//-------------------------------------------------------------------
//
//-------------------------------------------------------------------
Static Function xEncCGC(cxFil)

Local cRet := ""
Local cNextAlias := GetNextAlias()

If Select(cNextAlias) > 0
	(cNextAlias)->(DbClosearea())
Endif

BeginSql Alias cNextAlias
	SELECT SM0.M0_CGC
	FROM SYS_COMPANY SM0
	WHERE SM0.%NotDel%
	AND SM0.M0_CODFIL = %Exp:cxFil%
	ORDER BY M0_CGC
EndSql

While (cNextAlias)->(!EOF())
	cRet := (cNextAlias)->M0_CGC
	Exit
	(cNextAlias)->(dbSkip())
EndDo

(cNextAlias)->(DbClosearea())

return cRet

Static Function TagAccWT(nNum, cImp, nBaseImp, nValImp, aAccountWT, cNat, lSE2)

	Local aAreaSE2  := SE2->(GetArea())
	Local aAreaSED  := SED->(GetArea())
	Local cChave    := SE2->E2_PREFIXO+SE2->E2_NUM
	Local cChavePai := SE2->E2_PREFIXO+SE2->E2_NUM+SE2->E2_PARCELA+SE2->E2_TIPO+SE2->E2_FORNECE+SE2->E2_LOJA
	Local aAux      := {}
	Local cParc     := ""
	Local cFilSE2   := FWxFilial("SE2")
	Local cFilSED   := FWxFilial("SED")

	//Só considera retenção para notas entrada com especie diferente de SPED 
	if !lSE2 .and. AllTrim(SF1->F1_ESPECIE) $ "SPED/NFE"
		Return
	endif

		cMVTX       := SuperGetMv("CAOASAP03E",,"2305")
		cMVISS      := SuperGetMv("CAOASAP03F",,"2304")
		cMVINS      := SuperGetMv("CAOASAP03G",,"2306")
		cMVPIS      := SuperGetMv("CAOASAP03H",,"2301")
		cMVCOF      := SuperGetMv("CAOASAP03I",,"2302")
		cMVCSLL     := SuperGetMv("CAOASAP03J",,"2303")

	Do Case
		Case cNat == SuperGetMv("CAOASAP03E",,"2305") // ir
			cParc := SE2->E2_PARCIR
		Case cNat == SuperGetMv("CAOASAP03F",,"2304") // iss
			cParc := SE2->E2_PARCISS
		Case cNat == SuperGetMv("CAOASAP03G",,"2306") // inss
			cParc := SE2->E2_PARCINS
		Case cNat == SuperGetMv("CAOASAP03H",,"2301") // pis
			cParc := SE2->E2_PARCPIS
		Case cNat == SuperGetMv("CAOASAP03I",,"2302") // cofins
			cParc := SE2->E2_PARCCOF
		Case cNat == SuperGetMv("CAOASAP03J",,"2303") // csll
			cParc := SE2->E2_PARCSLL
	EndCase

	SED->(DBSetOrder(1))
	SE2->(DBSetOrder(1))
	If SE2->(MsSeek(cFilSE2 + cChave + cParc))
		While SE2->(!Eof());
			.AND. cFilSE2 + cChave + cParc == SE2->E2_FILIAL+SE2->E2_PREFIXO+SE2->E2_NUM+SE2->E2_PARCELA
			
			If SE2->E2_TIPO == cImp .and. AllTrim(SE2->E2_NATUREZ) == AllTrim(cNat) .and. Subs(SE2->E2_TITPAI,1,Len(cChavePai)) == cChavePai
				If SED->(MsSeek(cFilSED + SE2->E2_NATUREZ))
					aadd(aAux,{"numeroItemDocumentoContabilidade"		, AllTrim(STR(nNum))})
					aadd(aAux,{"CodCategoriaImpostoRF"					, SED->ED_XCATIM})
					aadd(aAux,{"CodImpostoRF"							, SED->ED_XCODIM})
					aadd(aAux,{"MontanteBaseIRF"						, AllTrim(str(nBaseImp))})
					aadd(aAux,{"MontanteIRFManualmente"					, AllTrim(Str(nValImp))})
					aadd(aAccountWT,aAux )
					Exit
				Endif
			Endif
			
			SE2->(dbSkip())
		Enddo
	Endif

	SED->(RestArea(aAreaSED))
	SE2->(RestArea(aAreaSE2))
Return()

/*/{Protheus.doc} xZSAPF03
chamada via job por arquivo .INI
@type function
@version 1.00
@author indefinido
@since 00/00/0000
@param xParam1, character, Grupo de Empresa
@param xParam2, character, Filial
@param xParam3, character, Recno do registro a ser processado
/*/
User function xZSAPF03(xParam1 as character, xParam2 as character, xParam3 as character)

	Default xParam1 := '01'
	Default xParam2 := '2010022001'
	Default xParam3 := '1023159'

    U_ZSAPF003({{xParam1,xParam2,Val(xParam3)}})

Return()

/*/{Protheus.doc} fMsgConOut
Exibe ou nao a mensagem no console, conforme configuração do MV CAOASAP01G
@type function
@version 1.00
@author Luiz Alves Felizardo
@since 23/04/2026
@param cMsg, character, Mensagem a ser exibida no console
/*/
Static Function fMsgConOut(cMsg as Character)
	If lMsgConOut
		ConOut(cMsg)
	EndIf
Return

/*/{Protheus.doc} fCloseFun
Fecha os alias e se necessario reseta conexao RPC
@type function
@type function
@version 1.00 
@author desconhecido
@since 00/00/0000
@param cAliasQry, character, Alias do cursor a ser fechado
@param cFilSav, character, Filial antes de processar a integracao
@param cFilAtu, character, Filial atual
/*/
Static Function fCloseFun(cAliasQry as character, cFilSav as character, cFilAtu as character)

	Default cAliasQry := ""
	Default cFilAtu   := cFilAnt
	Default cFilSav   := cFilAnt

	If Select(cAliasQry) > 0
		(cAliasQry)->(DBCloseArea())
	EndIf

	If lIsBlind .AND. !lIsSapJob
		RpcClearEnv()
	EndIf

	If cFilSav != cFilAtu
		OpenFile(cEmpAnt + cFilSav)
	EndIf
Return
