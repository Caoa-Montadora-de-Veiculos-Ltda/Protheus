#Include "Protheus.ch"
#INCLUDE "FWMVCDEF.CH"
#INCLUDE "TOPCONN.CH"

/*/{Protheus.doc} 
Integr Delaer Net Contas a pagar Intes XML
@type staticfunction
@version 12.1.2410
@author Claudio Gudi 
@since 14/05/2025
@return array, botões da rotina
/*/
User Function xCadP20()

	Local oBrowse

	Private cTitulo	:= "Integração Delaernet"
	Private nErros	:= 0 	// Contador de Erros
	
	
	oBrowse := FWMBrowse():New()
	oBrowse:SetAlias("P20")
	oBrowse:SetDescription(cTitulo)

	oBrowse:AddLegend( "P20->P20_STATUS = '0' .OR. EMPTY(P20->P20_STATUS) " , "BLUE"  , "Não Processado" 	)
	oBrowse:AddLegend( "P20->P20_STATUS = '3'"                              , "RED"   , "Erro no Processamento"    )
	oBrowse:AddLegend( "P20->P20_STATUS = '1'"                              , "GREEN" , "Titulo a Receber Gerado"    )
	oBrowse:AddLegend( "P20->P20_STATUS = '2'"                              , "BLACK",  "Titulo a Receber Baixado"    )

	oBrowse:Activate()

Return Nil
/*/{Protheus.doc} MenuDef
Monta o menu do browse da rotina.
@type staticfunction
@version 12.1.2410
@author Claudio Gudi 
@since 14/05/2025
@return array, botões da rotina
/*/
Static Function MenuDef()
	Local aRot := {}

	//Adicionando opçõeals
	ADD OPTION aRot TITLE 'Visualizar'			   ACTION 'VIEWDEF.xCadP20'		OPERATION MODEL_OPERATION_VIEW ACCESS 0 //OPERATION 1
	ADD OPTION aRot TITLE 'Atualizar'			   ACTION 'VIEWDEF.xCadP20'		OPERATION MODEL_OPERATION_UPDATE ACCESS 0 //OPERATION 4
	//ADD OPTION aRot TITLE 'Proc. Posicionado'      ACTION 'u_xPrcP20'			OPERATION MODEL_OPERATION_UPDATE ACCESS 0	

Return aRot
/*/{Protheus.doc} ModoleDef
Monta o Model da tela.
@type staticfunction
@version 12.1.2410
@author Claudio Gudi 
@since 14/05/2025
@return object, objeto da classe MPFormModel
/*/
Static Function ModelDef()

	Local oModel := Nil
	Local oStP20 := FWFormStruct(1, "P20")

	oModel := MPFormModel():New("xCadP20",/*bPre*/, /*bPos*/,/*bCommit*/,/*bCancel*/)
	oModel:AddFields("FORMP20",/*cOwner*/,oStP20)

	oModel:SetDescription(cTitulo)
	oModel:GetModel("FORMP20"):SetDescription(cTitulo)

Return oModel
/*/{Protheus.doc} ViewDef
Monta a View da rotina.
@type staticfunction
@version 12.1.2410
@author Claudio Guidi 
@since 14/05/2025
@return object, objeto da classe FWFormView
/*/
Static Function ViewDef()

	Local oModel	:= FWLoadModel("xCadP20")
	Local oStP20	:= FWFormStruct(2, "P20")  
	Local oView		:= Nil

	oView := FWFormView():New()
	oView:SetModel(oModel)
	oView:AddField("VIEW_P20", oStP20, "FORMP20")
	oView:CreateHorizontalBox("TELA",100)
	oView:EnableTitleView('VIEW_P20', cTitulo )
	oView:SetOwnerView("VIEW_P20","TELA")

Return oView
/*/{Protheus.doc} xPrcP20

@type 		staticfunction
@version 	12.1.2410
@author 	Claudio Guidi 
@since 		14/05/2025
@return 	object, objeto da classe FWFormView
/*/
User Function xPrcP20(lShowYesNo)
	Local aRet		as logical

	Default lShowYesNo := .T.

	IF !lShowYesNo .OR. MsgYesNo("Confirma o processamento do item selecionado?")
		MsAguarde({|| aRet := xPrcP20()}, "Aguarde...", "Processando Registros...")
	ENDIF

Return(aRet)
/*/{Protheus.doc} xPrcP20
			Função utilizada para gravar a natureza e o banco do PA
@type 		staticfunction
@author 	TOTVS
@since 		14/05/2025
@version 	12.1.2410
/*/
Static Function xPrcP20()
	Local aVetor  			:= {}
	Local cNaturez			:= "" //GetMV('ES_NATURCP'	,.f.	,'99998')
	Local cCGC    			:= P20->P20_CGC		//GetCGC()
	Local dVencTit			:= P20->P20_DTBASE + Val( P20->P20_DIADES )
	Local nAux    			:= 0
	Local cTipo   			:= ""
	Local cCredit 			:= ""
	Local aBanco  			:= Separa( SuperGetMV("ES_BCOPA"	,.F.	,"")	,";" )
	//Local cEDXTipo			:= ""	
	Local cStaP19			:= ""
	Local cMsgHlp			:= ""
	Local cMsgSol			:= ""
	Local lJob				:= isBlind()
	Local aRet				:= {}
	Local cMsgRet 			:= ""
	Local _cBD	:= TcGetDb() //Identifica o tipo do Banco de Dados
	
	Private lMsHelpAuto 	:= .T.							
	Private lAutoErrNoFile 	:= .T.
	Private lMsErroAuto 	:= .F.

	IF EMPTY(cCGC)	
	
		cMsgRet := "Não encontrado CGC para este documento"

		RecLock("P20",.F.)
			P20->P20_STATUS := '3'
			P20->P20_LOG := cMsgRet
		P20->( MsUnlock() )

		aAdd( aRet	,.f.		)
		aAdd( aRet	,cMsgRet	)

	ELSE

		SA2->(DbSetOrder(3))
		IF SA2->(DbSeek(xFilial("SA2")+cCGC))

			_cQuery  := "SELECT "
			If Upper(_cBD) == "MSSQL"
				_cQuery  += " ISNULL(ED_CODIGO),'') EDCOD "
			Else
				_cQuery  += " NVL(ED_CODIGO,'') EDCOD " 
			Endif
			_cQuery += " FROM " +RetSqlName("SED") + " WHERE " 
			_cQuery += " ED_XTIPO = '"+aLLTRIM(P20->P20_TPDOC)+"' "
			_cQuery += " AND D_E_L_E_T_ = ' ' "
			_cQuery += " AND ED_FILIAL = '"+xFilial("SED")+"' "
			_cQuery += " AND ED_MSBLQL <> '1' "
			cNaturez:= MPSysExecScalar(_cQuery,"EDCOD")

			If Empty(cNaturez)
				cMsgRet	:= "Natureza não Cadastrada para o tipo Caoa"+P20->P20_TPDOC+"."

				FWAlertError(cMsgRet, "Inconsistências")
				
				aAdd( aRet	,.f.		)
				aAdd( aRet	,cMsgRet	)
				Return( aRet )
			Endif

			//cEDXTipo	:= Posicione("SED"	,1	,FWxFilial("SED")+cNaturez	,"ED_XTIPO")

			aVetor 		:=	{	{"E2_PREFIXO" ,P20->P20_TPDOC  					,Nil }	,;
								{"E2_NUM"     ,P20->P20_NUMDOC         			,Nil }	,;
								{"E2_PARCELA" ,PADR(P20->P20_ITEMCT,3) 			,Nil }	,;
								{"E2_TIPO"    ,"NF"                    			,Nil }	,;
								{"E2_XTPSAP"  ,P20->P20_TPDOC          			,Nil }	,;
								{"E2_NATUREZ" ,cNaturez                			,Nil }	,;
								{"E2_XNUMATR" ,P20->P20_NUMATR         			,Nil }	,;
								{"E2_XREFER"  ,P20->P20_NUMDOC         			,Nil }	,;
								{"E2_XFORMA"  ,P20->P20_TPDOC          			,Nil }	,;
								{"E2_FORNECE" ,SA2->A2_COD             			,Nil }	,;
								{"E2_LOJA"    ,SA2->A2_LOJA            			,Nil }	,;
								{"E2_XCONPAG" ,P20->P20_CODPG          			,Nil }	,;
								{"E2_EMISSAO" ,P20->P20_DTLANC         			,Nil }	,;
								{"E2_VENCTO"  ,dVencTit                			,Nil }	,;
								{"E2_XEMP"    ,P20->P20_EMP            			,Nil }	,;
								{"E2_XDIVIS"  ,P20->P20_DIVIS          			,Nil }	,;
								{"E2_XFIL"    ,P20->P20_FIL            			,Nil }	,;
								{"E2_CREDIT"  ,cCredit                 			,Nil }	,;
								{"E2_VENCREA" ,DataValida( dVencTit	,.T. )     	,Nil }	,;
								{"E2_VALOR"   ,Abs(P20->P20_VLRPAG)    			,Nil }	,;						
								{"E2_XBLOCKP"  ,"A"				    			,Nil }	,;
								{"E2_ORIGEM"   ,"DEALERNE"    					,Nil }	,;
								{"E2_XTNATUR"  ,cNaturez    					,Nil }	,;
								{"E2_XTPSAP"   ,P20->P20_TPDOC 					,Nil }	,;
								{"E2_XPLACA"   ,P20->P20_CHAV1 					,Nil }	,;
								{"E2_NUMBCO"   ,P20->P20_CHAV3  				,Nil }	 ;
							}

			IF cTipo == "PA" .and. Len(aBanco) >= 3

				aAdd( aVetor	,{ "CBCOAUTO"    ,aBanco[1]        		,NIL } )
				aAdd( aVetor	,{ "CAGEAUTO"    ,aBanco[2]        		,NIL } )
				aAdd( aVetor	,{ "CCTAAUTO"    ,aBanco[3]        		,NIL } )

			ENDIF
			
			aAdd( aVetor	,{ "E2_XIDP20"    	,P20->P20_ID       		,NIL } )

			//FINA050 - Inclusão de titulo tipos exemplos (NF, BOL, AB-)
			MSExecAuto( {|x, y| FINA050(x, y)}	,aVetor	,3 )

			IF lMsErroAuto 

				aLogAuto := GetAutoGRLog()
				cLogTxt  := ""
			
				For nAux := 1 To Len(aLogAuto)
					cLogTxt += aLogAuto[nAux] + CRLF
				Next

				RecLock("P20",.F.)
					cStaP19			:= "3"
					P20->P20_STATUS := '3'
					P20->P20_LOG := cLogTxt
				P20->( MsUnlock() )

				cMsgHlp	:= cLogTxt
				cMsgSol	:= "Contate o administrador Protheus"

				if lJob
					U_F01DealE( cMsgHlp	,cMsgSol	,"xCadP20"	,""	,.f. )
				else
					MsgAlert( cMsgHlp + CRLF + CRLF + cMsgSol	,"Atenção!" )
				Endif

				aAdd( aRet	,.f.		)
				aAdd( aRet	,cMsgHlp	)

			ELSE

				cMsgRet	:= "Titulo Gerado com sucesso"

				RecLock("P20",.F.)
					cStaP19			:= "1"
					P20->P20_STATUS := '1'
					P20->P20_LOG 	:= cMsgRet
				P20->( MsUnlock() )

				aAdd( aRet	,.t.		)
				aAdd( aRet	,cMsgRet	)

			ENDIF

		ELSE

			cMsgRet	:= "Não encontrado cadastro do Fornecedor para o CGC: " + cCGC

			RecLock("P20",.F.)
				cStaP19			:= "3"	
				P20->P20_STATUS := '3'
				P20->P20_LOG := cMsgRet
			P20->( MsUnlock() )

			aAdd( aRet	,.f.		)
			aAdd( aRet	,cMsgRet	)

		ENDIF
		
		RecLock("P19",.F.)		
			P19->P19_STATUS := cStaP19		
		P19->( MsUnlock() )
					
		//---

	ENDIF

Return( aRet )
/*/{Protheus.doc} MontaDados
			
@type 		staticfunction
@author 	TOTVS
@since 		14/05/2025
@version 	12.1.2410
/*/
Static Function MontaDados(aPergs)
	Local aRet := {}
	Local cQuery := ""
	Local nX := 0
	Local nY := 0
	Local nTotalRef := 0

	cQuery := "Select P20_CGC, P20_EMP, P20_DIVIS, P20_FIL, P20_DATA, P20_NUMDOC From "+RetSqlName("P20")+" P20 Where P20.D_E_L_E_T_ = '' "
	cQuery += "AND P20_CGC = '"+aPergs[1]+"' GROUP BY P20_CGC, P20_EMP, P20_DIVIS, P20_FIL, P20_DATA, P20_NUMDOC ORDER BY P20_CGC "

	IF SELECT("TMPP20")
		TMPP20->(DbCloseArea())
	ENDIF

	dbUseArea( .T., "TOPCONN", TcGenQry( ,, ChangeQuery(cQuery) ) , "TMPP20", .T., .F. )

	SA2->(DbSetOrder(3))

	While TMPP20->(!EOF())
		IF EMPTY(aClients) .OR. aTail(aClients)[1] != TMPP20->P20_CGC
			AADD(aClients,{TMPP20->P20_CGC,"","",""})
			AADD(aRet,{})
			IF SA2->(DbSeek(xFilial("SA2")+TMPP20->P20_CGC))
				aClients[Len(aClients)][2] := SA2->A2_COD
				aClients[Len(aClients)][3] := SA2->A2_LOJA
				aClients[Len(aClients)][4] := SA2->A2_NREDUZ
			ENDIF
		ENDIF
		AADD(aRet[Len(aRet)],{TMPP20->P20_EMP, TMPP20->P20_DIVIS, TMPP20->P20_FIL, STOD(TMPP20->P20_DATA), TMPP20->P20_NUMDOC,0,{}})
		TMPP20->(DbSkip())
	EndDo

	TMPP20->(DbCloseArea())

	For nY := 1 To Len(aRet)
		For nX := 1 To Len(aRet[nY])
			cQuery := "Select * From "+RetSqlName("P20")+" P20 Where P20.D_E_L_E_T_ = '' "
			cQuery += "AND P20_NUMDOC = '"+aRet[nY][nX][5]+"' "

			nTotalRef := 0
			IF SELECT("TMPP20")
				TMPP20->(DbCloseArea())
			ENDIF

			dbUseArea( .T., "TOPCONN", TcGenQry( ,, ChangeQuery(cQuery) ) , "TMPP20", .T., .F. )

			While TMPP20->(!EOF())
				AADD(aRet[nY][nX][7],{TMPP20->P20_EMP,TMPP20->P20_CTBRAZ,TMPP20->P20_NUMATR,TMPP20->P20_TPDOC,STOD(TMPP20->P20_DTLANC),;
								STOD(TMPP20->P20_DTBASE),TMPP20->P20_NUMDOC,TMPP20->P20_VLRPAG,TMPP20->P20_TPDOC,TMPP20->P20_DIVIS,TMPP20->R_E_C_N_O_,TMPP20->P20_STATUS})
				IF !EMPTY(TMPP20->P20_TPDOC)
					nTotalRef += TMPP20->P20_VLRPAG
				ENDIF
				TMPP20->(DbSkip())
			EndDo
			aRet[nY][nX][6] := nTotalRef
		Next
	Next

Return aRet

/*/{Protheus.doc} fMontaHead
@type 		staticfunction
@author 	TOTVS
@since 		14/05/2025
@version 	12.1.2410
/*/
Static Function fMontaHead(cOption)
	Local nAtual   := 0
	Local aHeadAux := {}
	Local nAdd     :=  IIF(cOption == "MASTER",0,0)

	//Adicionando colunas
	//[1] - Campo da Temporaria
	//[2] - Titulo
	//[3] - Tipo
	//[4] - Tamanho
	//[5] - Decimais
	//[6] - Máscara
	//[7] - Editável? .T. = sim, .F. = não

	IF cOption = "DETAIL"
		aAdd(aHeadAux, {"D_P20_EMP",GetSX3Cache("P20_EMP","X3_TITULO"),GetSX3Cache("P20_EMP","X3_TIPO"),TamSX3("P20_EMP")[1],TamSX3("P20_EMP")[2],PesqPict( "P20", "P20_EMP"),.F.})  
		aAdd(aHeadAux, {"D_P20_CTBRAZ",GetSX3Cache("P20_CTBRAZ","X3_TITULO"),GetSX3Cache("P20_CTBRAZ","X3_TIPO"),TamSX3("P20_CTBRAZ")[1],TamSX3("P20_CTBRAZ")[2],PesqPict( "P20", "P20_CTBRAZ"),.F.})  
		aAdd(aHeadAux, {"D_P20_NUMATR",GetSX3Cache("P20_NUMATR","X3_TITULO"),GetSX3Cache("P20_NUMATR","X3_TIPO"),TamSX3("P20_NUMATR")[1],TamSX3("P20_NUMATR")[2],PesqPict( "P20", "P20_NUMATR"),.F.})  
		aAdd(aHeadAux, {"D_P20_TPDOC",GetSX3Cache("P20_TPDOC","X3_TITULO"),GetSX3Cache("P20_TPDOC","X3_TIPO"),TamSX3("P20_TPDOC")[1],TamSX3("P20_TPDOC")[2],PesqPict( "P20", "P20_TPDOC"),.F.})
		aAdd(aHeadAux, {"D_P20_DTLANC",GetSX3Cache("P20_DTLANC","X3_TITULO"),GetSX3Cache("P20_DTLANC","X3_TIPO"),TamSX3("P20_DTLANC")[1],TamSX3("P20_DTLANC")[2],PesqPict( "P20", "P20_DTLANC"),.F.})
		aAdd(aHeadAux, {"D_P20_DTBASE",GetSX3Cache("P20_DTBASE","X3_TITULO"),GetSX3Cache("P20_DTBASE","X3_TIPO"),TamSX3("P20_DTBASE")[1],TamSX3("P20_DTBASE")[2],PesqPict( "P20", "P20_DTBASE"),.F.})
		aAdd(aHeadAux, {"D_P20_NUMDOC",GetSX3Cache("P20_NUMDOC","X3_TITULO"),GetSX3Cache("P20_NUMDOC","X3_TIPO"),TamSX3("P20_NUMDOC")[1],TamSX3("P20_NUMDOC")[2],PesqPict( "P20", "P20_NUMDOC"),.F.})
		aAdd(aHeadAux, {"D_P20_VLRPAG",GetSX3Cache("P20_VLRPAG","X3_TITULO"),GetSX3Cache("P20_VLRPAG","X3_TIPO"),TamSX3("P20_VLRPAG")[1],TamSX3("P20_VLRPAG")[2],PesqPict( "P20", "P20_VLRPAG"),.F.})
		aAdd(aHeadAux, {"D_P20_TPDOC",GetSX3Cache("P20_TPDOC","X3_TITULO"),GetSX3Cache("P20_TPDOC","X3_TIPO"),TamSX3("P20_TPDOC")[1],TamSX3("P20_TPDOC")[2],PesqPict( "P20", "P20_TPDOC"),.F.})
		aAdd(aHeadAux, {"D_P20_DIVIS",GetSX3Cache("P20_DIVIS","X3_TITULO"),GetSX3Cache("P20_DIVIS","X3_TIPO"),TamSX3("P20_DIVIS")[1],TamSX3("P20_DIVIS")[2],PesqPict( "P20", "P20_DIVIS"),.F.})
	ELSEIF cOption = "FORNEC"
		aAdd(aHeadAux, {"M_A2_CGC",GetSX3Cache("A2_CGC","X3_TITULO"),GetSX3Cache("A2_CGC","X3_TIPO"),TamSX3("A2_CGC")[1],TamSX3("A2_CGC")[2],"",.F.})  
		aAdd(aHeadAux, {"M_A2_COD",GetSX3Cache("A2_COD","X3_TITULO"),GetSX3Cache("A2_COD","X3_TIPO"),TamSX3("A2_COD")[1],TamSX3("A2_COD")[2],PesqPict( "SA2", "A2_COD"),.F.})
		aAdd(aHeadAux, {"M_A2_LOJA",GetSX3Cache("A2_LOJA","X3_TITULO"),GetSX3Cache("A2_LOJA","X3_TIPO"),TamSX3("A2_LOJA")[1],TamSX3("A2_LOJA")[2],PesqPict( "SA2", "A2_LOJA"),.F.})
		aAdd(aHeadAux, {"M_A2_NREDUZ",GetSX3Cache("A2_NREDUZ","X3_TITULO"),GetSX3Cache("A2_NREDUZ","X3_TIPO"),TamSX3("A2_NREDUZ")[1],TamSX3("A2_NREDUZ")[2],PesqPict( "SA2", "A2_NREDUZ"),.F.})
	ELSEIF cOption = "MASTER"
		aAdd(aHeadAux, {"M_P20_EMP",GetSX3Cache("P20_EMP","X3_TITULO"),GetSX3Cache("P20_EMP","X3_TIPO"),TamSX3("P20_EMP")[1],TamSX3("P20_EMP")[2],PesqPict( "P20", "P20_EMP"),.F.})  
		aAdd(aHeadAux, {"M_P20_DIVIS",GetSX3Cache("P20_DIVIS","X3_TITULO"),GetSX3Cache("P20_DIVIS","X3_TIPO"),TamSX3("P20_DIVIS")[1],TamSX3("P20_DIVIS")[2],PesqPict( "P20", "P20_DIVIS"),.F.})
		aAdd(aHeadAux, {"M_P20_FIL",GetSX3Cache("P20_FIL","X3_TITULO"),GetSX3Cache("P20_FIL","X3_TIPO"),TamSX3("P20_FIL")[1],TamSX3("P20_FIL")[2],PesqPict( "P20", "P20_FIL"),.F.})
		aAdd(aHeadAux, {"M_P20_DATA",GetSX3Cache("P20_DATA","X3_TITULO"),GetSX3Cache("P20_DATA","X3_TIPO"),TamSX3("P20_DATA")[1],TamSX3("P20_DATA")[2],PesqPict( "P20", "P20_DATA"),.F.})
		aAdd(aHeadAux, {"M_P20_NUMDOC",GetSX3Cache("P20_NUMDOC","X3_TITULO"),GetSX3Cache("P20_NUMDOC","X3_TIPO"),TamSX3("P20_NUMDOC")[1],TamSX3("P20_NUMDOC")[2],PesqPict( "P20", "P20_NUMDOC"),.F.})
		aAdd(aHeadAux, {"M_TOTAL","Total",GetSX3Cache("P20_VLRPAG","X3_TIPO"),TamSX3("P20_VLRPAG")[1],TamSX3("P20_VLRPAG")[2],PesqPict( "P20", "P20_VLRPAG"),.F.})
	ELSEIF cOption = "CR"
		aAdd(aHeadAux, {"CR_E1_PREFIXO",GetSX3Cache("E1_PREFIXO","X3_TITULO"),GetSX3Cache("E1_PREFIXO","X3_TIPO"),TamSX3("E1_PREFIXO")[1],TamSX3("E1_PREFIXO")[2],PesqPict( "SE1", "E1_PREFIXO"),.F.})  
		aAdd(aHeadAux, {"CR_E1_NUM",GetSX3Cache("E1_NUM","X3_TITULO"),GetSX3Cache("E1_NUM","X3_TIPO"),TamSX3("E1_NUM")[1],TamSX3("E1_NUM")[2],PesqPict( "SE1", "E1_NUM"),.F.})  
		aAdd(aHeadAux, {"CR_E1_PARCELA",GetSX3Cache("E1_PARCELA","X3_TITULO"),GetSX3Cache("E1_PARCELA","X3_TIPO"),TamSX3("E1_PARCELA")[1],TamSX3("E1_PARCELA")[2],PesqPict( "SE1", "E1_PARCELA"),.F.}) 
		aAdd(aHeadAux, {"CR_E1_TIPO",GetSX3Cache("E1_TIPO","X3_TITULO"),GetSX3Cache("E1_TIPO","X3_TIPO"),TamSX3("E1_TIPO")[1],TamSX3("E1_TIPO")[2],PesqPict( "SE1", "E1_TIPO"),.F.}) 
		aAdd(aHeadAux, {"CR_E1_CLIENTE",GetSX3Cache("E1_CLIENTE","X3_TITULO"),GetSX3Cache("E1_CLIENTE","X3_TIPO"),TamSX3("E1_CLIENTE")[1],TamSX3("E1_CLIENTE")[2],PesqPict( "SE1", "E1_CLIENTE"),.F.}) 
		aAdd(aHeadAux, {"CR_E1_LOJA",GetSX3Cache("E1_LOJA","X3_TITULO"),GetSX3Cache("E1_LOJA","X3_TIPO"),TamSX3("E1_LOJA")[1],TamSX3("E1_LOJA")[2],PesqPict( "SE1", "E1_LOJA"),.F.}) 
		aAdd(aHeadAux, {"CR_E1_EMISSAO",GetSX3Cache("E1_EMISSAO","X3_TITULO"),GetSX3Cache("E1_EMISSAO","X3_TIPO"),TamSX3("E1_EMISSAO")[1],TamSX3("E1_EMISSAO")[2],PesqPict( "SE1", "E1_EMISSAO"),.F.}) 
		aAdd(aHeadAux, {"CR_E1_VENCREA",GetSX3Cache("E1_VENCREA","X3_TITULO"),GetSX3Cache("E1_VENCREA","X3_TIPO"),TamSX3("E1_VENCREA")[1],TamSX3("E1_VENCREA")[2],PesqPict( "SE1", "E1_VENCREA"),.F.}) 
		aAdd(aHeadAux, {"CR_E1_VALOR",GetSX3Cache("E1_VALOR","X3_TITULO"),GetSX3Cache("E1_VALOR","X3_TIPO"),TamSX3("E1_VALOR")[1],TamSX3("E1_VALOR")[2],PesqPict( "SE1", "E1_VALOR"),.F.}) 
		aAdd(aHeadAux, {"CR_E1_SALDO",GetSX3Cache("E1_SALDO","X3_TITULO"),GetSX3Cache("E1_SALDO","X3_TIPO"),TamSX3("E1_SALDO")[1],TamSX3("E1_SALDO")[2],PesqPict( "SE1", "E1_SALDO"),.F.}) 
	ELSEIF cOption = "CP"
		aAdd(aHeadAux, {"CR_E2_PREFIXO",GetSX3Cache("E2_PREFIXO","X3_TITULO"),GetSX3Cache("E2_PREFIXO","X3_TIPO"),TamSX3("E2_PREFIXO")[1],TamSX3("E2_PREFIXO")[2],PesqPict( "SE2", "E2_PREFIXO"),.F.})  
		aAdd(aHeadAux, {"CR_E2_NUM",GetSX3Cache("E2_NUM","X3_TITULO"),GetSX3Cache("E2_NUM","X3_TIPO"),TamSX3("E2_NUM")[1],TamSX3("E2_NUM")[2],PesqPict( "SE2", "E2_NUM"),.F.})  
		aAdd(aHeadAux, {"CR_E2_PARCELA",GetSX3Cache("E2_PARCELA","X3_TITULO"),GetSX3Cache("E2_PARCELA","X3_TIPO"),TamSX3("E2_PARCELA")[1],TamSX3("E2_PARCELA")[2],PesqPict( "SE2", "E2_PARCELA"),.F.}) 
		aAdd(aHeadAux, {"CR_E2_TIPO",GetSX3Cache("E2_TIPO","X3_TITULO"),GetSX3Cache("E2_TIPO","X3_TIPO"),TamSX3("E2_TIPO")[1],TamSX3("E2_TIPO")[2],PesqPict( "SE2", "E2_TIPO"),.F.}) 
		aAdd(aHeadAux, {"CR_E2_FORNECE",GetSX3Cache("E2_FORNECE","X3_TITULO"),GetSX3Cache("E2_FORNECE","X3_TIPO"),TamSX3("E2_FORNECE")[1],TamSX3("E2_FORNECE")[2],PesqPict( "SE2", "E2_FORNECE"),.F.}) 
		aAdd(aHeadAux, {"CR_E2_LOJA",GetSX3Cache("E2_LOJA","X3_TITULO"),GetSX3Cache("E2_LOJA","X3_TIPO"),TamSX3("E2_LOJA")[1],TamSX3("E2_LOJA")[2],PesqPict( "SE2", "E2_LOJA"),.F.}) 
		aAdd(aHeadAux, {"CR_E2_EMISSAO",GetSX3Cache("E2_EMISSAO","X3_TITULO"),GetSX3Cache("E2_EMISSAO","X3_TIPO"),TamSX3("E2_EMISSAO")[1],TamSX3("E2_EMISSAO")[2],PesqPict( "SE2", "E2_EMISSAO"),.F.}) 
		aAdd(aHeadAux, {"CR_E2_VENCREA",GetSX3Cache("E2_VENCREA","X3_TITULO"),GetSX3Cache("E2_VENCREA","X3_TIPO"),TamSX3("E2_VENCREA")[1],TamSX3("E2_VENCREA")[2],PesqPict( "SE2", "E2_VENCREA"),.F.}) 
		aAdd(aHeadAux, {"CR_E2_VALOR",GetSX3Cache("E2_VALOR","X3_TITULO"),GetSX3Cache("E2_VALOR","X3_TIPO"),TamSX3("E2_VALOR")[1],TamSX3("E2_VALOR")[2],PesqPict( "SE2", "E2_VALOR"),.F.}) 
		aAdd(aHeadAux, {"CR_E2_SALDO",GetSX3Cache("E2_SALDO","X3_TITULO"),GetSX3Cache("E2_SALDO","X3_TIPO"),TamSX3("E2_SALDO")[1],TamSX3("E2_SALDO")[2],PesqPict( "SE2", "E2_SALDO"),.F.}) 
	ELSEIF cOption = "MOV"
		aAdd(aHeadAux, {"MV_E5_DATA",GetSX3Cache("E5_DATA","X3_TITULO"),GetSX3Cache("E5_DATA","X3_TIPO"),TamSX3("E5_DATA")[1],TamSX3("E5_DATA")[2],PesqPict( "SE5", "E5_DATA"),.F.})  
		aAdd(aHeadAux, {"MV_E5_VALOR",GetSX3Cache("E5_VALOR","X3_TITULO"),GetSX3Cache("E5_VALOR","X3_TIPO"),TamSX3("E5_VALOR")[1],TamSX3("E5_VALOR")[2],PesqPict( "SE5", "E5_VALOR"),.F.})  
		aAdd(aHeadAux, {"MV_E5_DOCUMEN",GetSX3Cache("E5_DOCUMEN","X3_TITULO"),GetSX3Cache("E5_DOCUMEN","X3_TIPO"),TamSX3("E5_DOCUMEN")[1],TamSX3("E5_DOCUMEN")[2],PesqPict( "SE5", "E5_DOCUMEN"),.F.})  
		aAdd(aHeadAux, {"MV_E5_HISTOR",GetSX3Cache("E5_HISTOR","X3_TITULO"),GetSX3Cache("E5_HISTOR","X3_TIPO"),TamSX3("E5_HISTOR")[1],TamSX3("E5_HISTOR")[2],PesqPict( "SE5", "E5_HISTOR"),.F.})  
	ENDIF

	For nAtual := (1 + nAdd) To (Len(aHeadAux) + nAdd)
		oColumn := FWBrwColumn():New()
		oColumn:SetTitle(aHeadAux[nAtual-nAdd][2])
		oColumn:SetType(aHeadAux[nAtual-nAdd][3])
		oColumn:SetSize(aHeadAux[nAtual-nAdd][4])
		oColumn:SetDecimal(aHeadAux[nAtual-nAdd][5])
		oColumn:SetPicture(aHeadAux[nAtual-nAdd][6])

		IF cOption = "FORNEC"
			oFwBrwClient:SetColumns({oColumn})
			oColumn:SetData( &("{|| aClients[oFwBrwClient:nAt]["+Str(nAtual)+"]}") )
		ELSEIF cOption = "MASTER"
			oFwBrwMaster:SetColumns({oColumn})
			oColumn:SetData( &("{|| aDados[nLineCli][oFwBrwMaster:nAt]["+Str(nAtual)+"]}") )
		ELSEIF cOption = "DETAIL"
			oFwBrwDetail:SetColumns({oColumn})
			oColumn:SetData( &("{|| aDados[nLineCli][nLinePos][7][oFwBrwDetail:nAt]["+Str(nAtual)+"]}") )
		ELSEIF cOption = "CR"
			oFwBrwCR:SetColumns({oColumn})
			oColumn:SetData( &("{|| aDados[nLineCli][oFwBrwCR:nAt]["+Str(nAtual)+"]}") )
		ELSEIF cOption = "CP"
			oFwBrwCP:SetColumns({oColumn})
			oColumn:SetData( &("{|| aDados[nLineCli][oFwBrwCP:nAt]["+Str(nAtual)+"]}") )
		ELSEIF cOption = "MOV"
			oFwBrwMov:SetColumns({oColumn})
			oColumn:SetData( &("{|| aDados[nLineCli][oFwBrwMov:nAt]["+Str(nAtual)+"]}") )
		ENDIF
	Next

Return aHeadAux
/*/{Protheus.doc} F01DealE
			Imprime mensagem no console
			
@type       Static Function 
@author     TOTVS
@since      19/10/2025
@version 	12.1.2410
@project	CAOA
/*/
User Function F01DealE( cMsgHlp		as character		,;
						cMsgSol		as character		,;
						cRotina		as character		,;
						cTipo		as character		,;
						lPrtConsole	as logical			 ;
					  )
	Local cStampFSW		as character
	Local xQuebra		

	Default cMsgHlp		:= ""
	Default cMsgSol		:= ""
	Default cRotina		:= ""
	Default cTipo 		:= ""
	Default lPrtConsole	:= .f.

	if cTipo	== "T"
		xQuebra	:= " "	
	Else
		xQuebra	:= CRLF
	Endif
	
	cStampFSW			:=  xQuebra + "[" + cRotina + "] - " + DtoC( date() ) + " | " + time() + xQuebra			

	if lPrtConsole
		Conout( cStampFSW + cMsgHlp + CRLF + CRLF + cMsgSol)
	Endif

Return( cStampFSW )					  
