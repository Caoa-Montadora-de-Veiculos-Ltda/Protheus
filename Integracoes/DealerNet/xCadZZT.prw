#Include "TOTVS.ch"
#INCLUDE "FWMVCDEF.CH"
#INCLUDE "TOPCONN.CH"
/*/{Protheus.doc} CriaDocumentoP
			EndPoint - CriaDocumentoP

			Contas a Pagar

@type       EndPoint
@author     TOTVS
@since      03/09/2025
@version 	12.1.2410
@project	CAOA
/*/
User Function xCadZZT()
	Local oBrowse
	Local lOk			:= .t.
	Local cLeg01		:= ""
	Local cLeg02		:= ""
	Local cLeg03		:= ""
	Local cLeg04		:= ""
	Local cLeg05		:= ""
	Local cLeg06		:= ""
	Local cLeg07		:= ""

	Private nPosRecP45	:= 11
	Private nPosStatus	:= 12	
	Private nPosStaRec 	:= 13
	Private nPosStaPrc 	:= 14
	Private nPosTpLin	:= 15	
	Private nPosMotOpe	:= 16	
	Private nPosStaRet	:= 17
	Private nPosIdRet	:= 18

	Private cTitulo		:= "Integração Dealernet-Contas a Receber [Processamentos]"
	Private nErros		:= 0 	// Contador de Erros

	Do While lOk

		If MostraFiltro()

			
    		cLeg01	:= "ZZT->ZZT_STATUS == '0'	"									//Erro Recebimento
    		cLeg02	:= "ZZT->ZZT_STATUS == 'A'	"									//Aguardando processamento
    		cLeg03	:= "ZZT->ZZT_STATUS == 'P'	"									//Em Processamento
    		cLeg04	:= "ZZT->ZZT_STATUS == 'E' .and. " 	+;							//Aguardando Envio					  		
					   "ZZT->ZZT_STAREC	<> '9' .and. " 	+;					
					   "ZZT->ZZT_STAPRC <> '9'  	 "

    		cLeg05	:= "ZZT->ZZT_STATUS == '9' .or. " 	+;							//Erro
					   "ZZT->ZZT_STAREC == '9' .or. " 	+;					
					   "ZZT->ZZT_STAPRC == '9'  	" 		

    		cLeg06	:= "ZZT->ZZT_STATUS == 'S'	"									//Sucesso			
			cLeg07	:= "ZZT->ZZT_STATUS == 'I'	.and. ZZT->ZZT_STAPRC == 'I'"
		
			oBrowse := FWMBrowse():New()
			oBrowse:SetAlias("ZZT")
			oBrowse:SetDescription(cTitulo)

			oBrowse:AddLegend( cLeg07	,"BR_CANCEL"		,"Integração Inativada					                     "	)
			oBrowse:AddLegend( cLeg01	,"BR_VERMELHO"		,"Falha no Recebimento					                     "	)
			oBrowse:AddLegend( cLeg02	,"BR_AZUL"			,"Aguardando Processamento 				                     "	)
			oBrowse:AddLegend( cLeg03	,"BR_LARANJA"		,"Em Processamento  					                     "	)			
			oBrowse:AddLegend( cLeg04	,"BR_AMARELO"		,"Falha no Processamento ou Retorno Dealernet (consulte log) "	)		
			oBrowse:AddLegend( cLeg05	,"BR_VERMELHO"		,"Falha									                     "	)		
			oBrowse:AddLegend( cLeg06	,"BR_VERDE"			,"Sucesso no Processamento e Retorno Dealernet               "	)
			
			//---------------			
			

			oBrowse:Activate()		
			oBrowse:DeActivate()
			oBrowse:Destroy()

			ZZT->( dbCloseArea() )
		Else
			lOk	:= .f.
		Endif
		
	Enddo

Return(Nil)
/*/{Protheus.doc} MenuDef
			MenuDef

@type       Static Function
@author     TOTVS
@since      03/09/2025
@version 	12.1.2410
@project	CAOA
/*/
Static Function MenuDef()
	Local aRot := {}

	//Adicionando opções
	ADD OPTION aRot TITLE 'Visualizar'				ACTION 'VIEWDEF.XCADZZT'	OPERATION MODEL_OPERATION_VIEW 		ACCESS 0 
	ADD OPTION aRot TITLE 'Vis. Por Processo'   	ACTION 'u_xVisZZT'			OPERATION MODEL_OPERATION_UPDATE 	ACCESS 0		
	ADD OPTION aRot TITLE 'Atualizar Status'    	ACTION 'u_F01DealF'			OPERATION MODEL_OPERATION_UPDATE 	ACCESS 0
	ADD OPTION aRot TITLE 'Inativar Integração'    	ACTION 'u_F01DealI'			OPERATION MODEL_OPERATION_UPDATE 	ACCESS 0

Return aRot
/*/{Protheus.doc} ModelDef
			
@type       Static Function
@author     TOTVS
@since      03/09/2025
@version 	12.1.2410
@project	CAOA
/*/
Static Function ModelDef()

	Local oModel 	:= Nil
	Local oStZZT 	:= FWFormStruct(1, "ZZT")

	oModel 			:= MPFormModel():New("MXCADZZT",/*bPre*/, /*bPos*/,/*bCommit*/,/*bCancel*/)

	oModel:AddFields( "FORMZZT"	,/*cOwner*/	,oStZZT )
	oModel:SetDescription( cTitulo )
	oModel:GetModel("FORMZZT"):SetDescription( cTitulo )

	//Chave Primaria
	oModel:SetPrimaryKey( {"ZZT_FILIAL"	,"ZZT_EMP"	,"ZZT_DIVIS"	,"ZZT_DATA"	,"ZZT_NUMDOC"} )

Return oModel
/*/{Protheus.doc} ViewDef

@type       Static Function
@author     TOTVS
@since      03/09/2025
@version 	12.1.2410
@project	CAOA
/*/
Static Function ViewDef()

	Local oModel	:= FWLoadModel("XCADZZT")
	Local oStZZT	:= FWFormStruct(2, "ZZT")  
	Local oView		:= Nil

	oView 			:= FWFormView():New()

	oView:SetModel( oModel )
	oView:AddField( "VIEW_ZZT"	,oStZZT	,"FORMZZT"	)
	oView:CreateHorizontalBox( "TELA"	,100		)
	oView:EnableTitleView( 'VIEW_ZZT'	,cTitulo 	)
	oView:SetOwnerView( "VIEW_ZZT"		,"TELA"		)

Return oView
/*/{Protheus.doc} xVisZZT

@type       User Function
@author     TOTVS
@since      03/09/2025
@version 	12.1.2410
@project	CAOA
/*/
User Function xVisZZT()
	Local aColunas  	:= {}
	Local aColDetail	:= {}
	Local oDlgVZZT    
	Local aCoors    	:= FwGetDialogSize()
	Local aCliente  	:= {'','',''}
	Local cCGC      	:= ""
	Local aAreaAtu		:= FWGetArea()
	Local aAreaSA1		:= SA1->( FWGetArea() )

	
	Private aDados   	:= {}
	Private aTotal   	:= {{"","","","",0,0,0}}
	Private aCR      	:= {}
	Private aCP      	:= {}
	Private aMov     	:= {}
	Private lInvert  	:= .F.
	Private nLinePos   	:= 1

	MsAguarde( { || aDados := MontaDados( @cCGC ) }	,"Filtrando Dados"	,"Aguarde..." ) 

	IF Empty( aDados )
		Alert( "Não existem dados para o CNPJ ou CPF informado" )
		Return( Nil )
	ENDIF

	aCliente[1] := SA1->A1_COD
	aCliente[2] := SA1->A1_LOJA
	aCliente[3] := SA1->A1_NOME	

	oDlgVZZT 	:= TDialog():New( aCoors[1]	,aCoors[2]	,aCoors[3]	,aCoors[4]	,	,	,	,	,	,	,	,	,	,.T.	)

	oFwLayer 	:= FwLayer():New()
	oFwLayer:init(oDlgVZZT,.F.)

	oFWLayer:addLine("P45HEADER"	,030	,.F.				)
	oFWLayer:addCollumn("ESQUERDA"	,020	,.T.	,"P45HEADER")
	oFWLayer:addCollumn("CENTRO"	,060	,.T.	,"P45HEADER")
	oFWLayer:addCollumn("DIREITA"	,020	,.T.	,"P45HEADER")

	oFWLayer:addWindow("ESQUERDA"	,"P45WINH01"	,"Dados do Cliente"	,100	,.F.	,.T.	,{||}	,"P45HEADER"	,	)
	oFWLayer:addWindow("CENTRO"		,"P45WINH02"	,"Processos"		,100	,.F.	,.T.	,{||}	,"P45HEADER"	,	)
	oFWLayer:addWindow("DIREITA"	,"P45WINH03"	,"Ações"			,100	,.F.	,.T.	,{||}	,"P45HEADER"	,	)

	oHeader_E 	:= oFWLayer:getWinPanel("ESQUERDA"	,"P45WINH01"	,"P45HEADER"	) 
	oHeader_C  	:= oFWLayer:getWinPanel("CENTRO"	,"P45WINH02"	,"P45HEADER"	) 
	oHeader_D  	:= oFWLayer:getWinPanel("DIREITA"	,"P45WINH03"	,"P45HEADER"	) 

	oSay:= TSay():New(02,02,{||'CNPJ/CPF: '+cCGC+' '}							,oHeader_E	,,,,,	,.T.,,	,100	,10	)
	oSay:= TSay():New(12,02,{||'Código: '+aCliente[1]+' - Loja: '+aCliente[2]}	,oHeader_E	,,,,,	,.T.,,	,100	,10	)
	oSay:= TSay():New(22,02,{||'Nome: '+aCliente[3]}							,oHeader_E	,,,,,	,.T.,,	,150	,20	)
	If !FwIsInCallStack("U_F0110910")
		oButton1 := TButton():New( 002, 002, "Processar Todos"		,oHeader_D,{|| IncAllCR(),	oFwBrwDetail:Refresh(),oDlgVZZT:Refresh()	}	,60,10,,,.F.,.T.,.F.,,.F.,,,.F. )   
    EndIf
	oButton2 := TButton():New( 022, 002, "Analisar Envios"		,oHeader_D,{|| AnalizEnv()                    ,;
                                                                                oFwBrwMaster:Refresh(.T.)       ;
                                                                            } 						,60,10,,,.F.,.T.,.F.,,.F.,,,.F. ) 
																			
	oButton3 := TButton():New( 042, 002, "Sair"					,oHeader_D,{|| oDlgVZZT:End()	}	,60,10,,,.F.,.T.,.F.,,.F.,,,.F. ) 
	//--------------------------------------------------------------------------------------
	
	oFWLayer:addLine("CORPO",  100, .F.)
	oFWLayer:addCollumn("ALL",100, .T., "CORPO")
	
	oFWLayer:addWindow("ALL", "WIND01", "Dados", 070, .F., .T., {||},"CORPO",) 
	oBody_E := oFWLayer:getWinPanel("ALL", "WIND01", "CORPO") 

	oFwBrwMaster := FWBrowse():New(oHeader_C)
	oFwBrwMaster:DisableFilter()
	oFwBrwMaster:DisableConfig()
	oFwBrwMaster:DisableReport()
	oFwBrwMaster:DisableSeek()
	oFwBrwMaster:DisableSaveConfig()

	oFwBrwMaster:SetDataArrayoBrowse()  //Define utilização de array

	oFwBrwMaster:SetArray(aDados)

	aColunas := fMontaHead("MASTER")

	oFwBrwDetail := FWBrowse():New(oBody_E)
	oFwBrwDetail:DisableFilter()
	oFwBrwDetail:DisableConfig()
	oFwBrwDetail:DisableReport()
	oFwBrwDetail:DisableSeek()
	oFwBrwDetail:DisableSaveConfig()

	oFwBrwDetail:SetDataArrayoBrowse()  //Define utilização de array

	oFwBrwDetail:SetArray(aDados[nLinePos][7])

	//INATIVO
	oFwBrwDetail:AddLegend(	;
								{|| aDados[nLinePos][7][oFwBrwDetail:nAt,nPosStatus] == 'I'	}	,;
								"BR_CANCEL"														,;
								"Integração Inativada"				 						 	 ;
						  )							  

	//INCLUSÃO
	//Falha no Recebimento
	oFwBrwDetail:AddLegend(	;
								{|| aDados[nLinePos][7][oFwBrwDetail:nAt,nPosStatus] == '0'					.and.  	;
									aDados[nLinePos][7][oFwBrwDetail:nAt,nPosStaRec] == '9' 				.and.  	;
									aDados[nLinePos][7][oFwBrwDetail:nAt,nPosStaPrc] == '0' 				.and.  	;
									( 																	   			;
										aDados[nLinePos][7][oFwBrwDetail:nAt,nPosTpLin] == '1' 	.or. 	;
										aDados[nLinePos][7][oFwBrwDetail:nAt,nPosTpLin] == '2' 		 	;
									)																		.and. 	;									
									aDados[nLinePos][7][oFwBrwDetail:nAt,nPosStaRet] == '0'							;
								}																,;
								"BR_VERMELHO"													,;
								"Falha no Recebimento"				 							 ;
						  )	

	//Aguardando Processamento [FINANCEIRO]
	oFwBrwDetail:AddLegend(	;
								{||	aDados[nLinePos][7][oFwBrwDetail:nAt,nPosStatus] == 'A'					.and. 	;
									aDados[nLinePos][7][oFwBrwDetail:nAt,nPosStaRec] == '1' 				.and. 	;
									aDados[nLinePos][7][oFwBrwDetail:nAt,nPosStaPrc] == '0' 				.and. 	;
									aDados[nLinePos][7][oFwBrwDetail:nAt,nPosTpLin]  == '2' 				.and. 	;																				
									aDados[nLinePos][7][oFwBrwDetail:nAt,nPosStaRet] == '0'							;
								}																,;
								"BR_AZUL"														,;
								"Aguardando Processamento [Registro FINANCEIRO]"				 ;
						  )

	//Aguardando Processamento [CONTÁBIL]
	oFwBrwDetail:AddLegend(	;
								{||	aDados[nLinePos][7][oFwBrwDetail:nAt,nPosStatus] == 'A'					.and. 	;
									aDados[nLinePos][7][oFwBrwDetail:nAt,nPosStaRec] == '1' 				.and. 	;
									aDados[nLinePos][7][oFwBrwDetail:nAt,nPosStaPrc] == '0' 				.and. 	;
									aDados[nLinePos][7][oFwBrwDetail:nAt,nPosTpLin]  == '1' 				.and. 	;																				
									aDados[nLinePos][7][oFwBrwDetail:nAt,nPosStaRet] == '0'							;
								}																,;
								"BR_PINK"														,;
								"Aguardando Processamento [Registro CONTÁBIL]"					 ;
						  )


	//Em Processamento / Geração de Títulos
	oFwBrwDetail:AddLegend(	;
								{|| aDados[nLinePos][7][oFwBrwDetail:nAt,nPosStatus] == 'P'	}	,;		
								"BR_LARANJA"													,;
								"Em Processamento"							 					 ;
						  )
	
	oFwBrwDetail:AddLegend(	;
								{|| aDados[nLinePos][7][oFwBrwDetail:nAt,nPosStatus] == 'Z'		}																,;		
								"f10_marr"													    ,;
								"Aguardando Liberação para cancelamento/prorrogação"	 		 ;
						  )

	oFwBrwDetail:AddLegend(	;
								{|| aDados[nLinePos][7][oFwBrwDetail:nAt,nPosStatus] == 'E'					.and.	;									
									aDados[nLinePos][7][oFwBrwDetail:nAt,nPosStaRec] <> '9' 				.and. 	;
									aDados[nLinePos][7][oFwBrwDetail:nAt,nPosStaPrc] <> '9' 				.and. 	;								
									aDados[nLinePos][7][oFwBrwDetail:nAt,nPosStaRet] <> '9'							;
								}																,;		
								"BR_AMARELO"													,;
								"Aguardando Retorno para o Dealernet"					 		 ;
						  )

	oFwBrwDetail:AddLegend(	;
								{|| aDados[nLinePos][7][oFwBrwDetail:nAt,nPosStatus] == 'E'					.and.	;									
									aDados[nLinePos][7][oFwBrwDetail:nAt,nPosStaRec] <> '9' 				.and. 	;
									aDados[nLinePos][7][oFwBrwDetail:nAt,nPosStaPrc] <> '9' 				.and. 	;								
									aDados[nLinePos][7][oFwBrwDetail:nAt,nPosStaRet] == '9'							;
								}																,;		
								"BR_BRANCO"													    ,;
								"Falha no Retorno para o Dealernet"   					 		 ;
						  )

	//Falha 
	oFwBrwDetail:AddLegend(	;
								{||	aDados[nLinePos][7][oFwBrwDetail:nAt,nPosStatus] == '9'					.or. 	;
									aDados[nLinePos][7][oFwBrwDetail:nAt,nPosStaRec] == '9' 				.or. 	;
									aDados[nLinePos][7][oFwBrwDetail:nAt,nPosStaPrc] == '9' 				.or. 	;									
									aDados[nLinePos][7][oFwBrwDetail:nAt,nPosStaRet] == '9'							;
								}																,;
								"BR_VERMELHO"													,;
								"Falha"						 									 ;
						  )	

	//Sucesso
	oFwBrwDetail:AddLegend(	;
								{|| aDados[nLinePos][7][oFwBrwDetail:nAt,nPosStatus] == 'S'	}	,;		
								"BR_VERDE"														,;
								"Processado com Sucesso"							 ;
						  )
	
	//---------------------------------------------------------------------------------------------------------------		

	aColDetail := fMontaHead("DETAIL")
	
	oFwBrwMaster:SetChange( {|| nLinePos := oFwBrwMaster:nAt	,oFwBrwDetail:SetArray(aDados[nLinePos][7])	,oFwBrwDetail:Refresh()	,oFwBrwMaster:Refresh() } ) 

	oFwBrwDetail:Activate()	
	oFwBrwMaster:Activate()
	oDlgVZZT:Activate(,,,.T.)

	FWRestArea( aAreaSA1 )
	FWRestArea( aAreaAtu )

Return
/*/{Protheus.doc} MontaDados
			
@type       Static Function
@author     TOTVS
@since      03/09/2025
@version 	12.1.2410
@project	CAOA
/*/
Static Function MontaDados(cCGC)
	Local aRet 			:= {}
	Local cQuery 		:= ""
	Local nX 			:= 0
	Local nTotalRef 	:= 0
	Local cAliasZZT		:= ""
	Local cAliasP45		:= ""
	Local oQryZZT		
	Local oQryP45

	//---
	cQuery	:= " SELECT ZZT_EMP	,ZZT_DIVIS	,ZZT_FIL	,ZZT_DATA	,ZZT_NUMDOC	,ZZT_MOTOPE, ZZT_ID	 	"

	cQuery	+= " FROM "	+ RetSqlName("ZZT") + " ZZT 											        "  
			
	cQuery	+= " WHERE 	ZZT_FILIAL 		= ? 													        "
	cQuery	+= " 	AND	ZZT_ID 			= ? 													        "
	cQuery	+= "	AND	ZZT.D_E_L_E_T_ 	= ' ' 													        "
			
	cQuery	+= "GROUP BY ZZT_EMP, ZZT_DIVIS, ZZT_FIL, ZZT_DATA, ZZT_NUMDOC	,ZZT_MOTOPE, ZZT_ID         "

	cQuery 	:= ChangeQuery( cQuery )
	//---

	oQryZZT 	:= FWPreparedStatement():New( cQuery )

	oQryZZT:SetString( 1	,FWxFilial("ZZT")	)
	oQryZZT:SetString( 2	,ZZT->ZZT_ID		)

	cAliasZZT := MPSYSOpenQuery( oQryZZT:GetFixQuery() )

	While (cAliasZZT)->(!EOF())

		aAdd( aRet	,{	(cAliasZZT)->ZZT_EMP			,;		//1 
						(cAliasZZT)->ZZT_DIVIS			,; 		//2
						(cAliasZZT)->ZZT_FIL			,;		//3
						StoD( (cAliasZZT)->ZZT_DATA )	,; 		//4
						(cAliasZZT)->ZZT_NUMDOC			,;		//5
						0								,;		//6
						{}								,;		//7						
						(cAliasZZT)->ZZT_MOTOPE			,;		//8
						(cAliasZZT)->ZZT_ID			     ;		//9
			  		  }									 ;
			)

		(cAliasZZT)->(DbSkip())
	EndDo

	(cAliasZZT)->( DbCloseArea() )
	FreeObj( oQryZZT )

	For nX := 1 To Len(aRet)

		cQuery	:= " SELECT P45.P45_EMP		,P45.P45_CTBRAZ	,P45.P45_NUMATR	,P45.P45_TPDOC	,P45.P45_DTLANC	,P45.P45_VENC				,	" 
		cQuery 	+= "        P45.P45_NUMDOC	,P45.P45_VLRPAG	,P45.P45_TIPO	,P45.P45_DIVIS	,P45.R_E_C_N_O_ as RECP45				,	"
		cQuery	+= "		P45.P45_CGC		,P45.P45_STATUS	,P45.P45_STAREC	,P45.P45_STAPRC	,P45.P45_TPLIN							,	"
		cQuery	+= "		P45.P45_STARET  ,P45.P45_IDRET																	"
		
		cQuery += " FROM "	+ RetSqlName("P45") + " P45 
		
		cQuery += " INNER JOIN "	+ RetSqlName("ZZT") + " ZZT ON ZZT.ZZT_ID = P45.P45_IDZZT "															"

		cQuery += " WHERE	P45.P45_FILIAL 	 = ? 																	"
		cQuery += "		AND P45.P45_IDZZT 	 = ? 																	"
		cQuery += "		AND ZZT.ZZT_MOTOPE   = ?                                                                     "
		cQuery += "		AND P45.D_E_L_E_T_ 	 = ' '                                                                   "
		
		cQuery += " ORDER BY P45.P45_TPLIN " 			  														        "

		cQuery 	:= ChangeQuery( cQuery )

		oQryP45 	:= FWPreparedStatement():New( cQuery )

		oQryP45:SetString( 1	,FWxFilial("P45")	)
		oQryP45:SetString( 2	,ZZT->ZZT_ID		)
		oQryP45:SetString( 3	,ZZT->ZZT_MOTOPE	)

		cAliasP45 := MPSYSOpenQuery( oQryP45:GetFixQuery() )

		nTotalRef := 0

		While (cAliasP45)->( !EoF() )

			aAdd( aRet[nX][7]	,{	(cAliasP45)->P45_EMP			,;	//01
									(cAliasP45)->P45_CTBRAZ			,;	//02
									(cAliasP45)->P45_NUMATR			,;	//03
									(cAliasP45)->P45_TPDOC			,;	//04
									StoD( (cAliasP45)->P45_DTLANC )	,;	//05
									StoD( (cAliasP45)->P45_VENC )	,;	//06
									(cAliasP45)->P45_NUMDOC			,;	//07
									(cAliasP45)->P45_VLRPAG			,;	//08
									(cAliasP45)->P45_TIPO			,;	//09
									(cAliasP45)->P45_DIVIS			,;	//10
									(cAliasP45)->RECP45				,;	//11
									(cAliasP45)->P45_STATUS			,;	//12
									(cAliasP45)->P45_STAREC			,;	//13
									(cAliasP45)->P45_STAPRC			,;	//14
									(cAliasP45)->P45_TPLIN			,;	//15
									aRet[nX,8]						,;	//16
									(cAliasP45)->P45_STARET			,;	//17
									(cAliasP45)->P45_IDRET          ,;  //16
								 }								 	 ;	
				)


			If !Empty( (cAliasP45)->P45_TIPO )
				nTotalRef += (cAliasP45)->P45_VLRPAG
			Endif

			IF !Empty(Alltrim((cAliasP45)->P45_CGC))
				cCGC := fGetCli( (cAliasP45)->P45_CGC ) //Posiciona SA1
			Endif
			
			(cAliasP45)->( DbSkip() )

		EndDo

		(cAliasP45)->( dbCloseArea() )
		FreeObj( oQryP45 )

		aRet[nX][6] := nTotalRef
	Next

Return aRet
/*/{Protheus.doc} fMontaHead
		
@type     	Static Function
@author     TOTVS
@since      03/09/2025
@history 	26/03/2025	,Plinio Ribeiro	,Ajustes na adição das colunas do Browse
@version 	12.1.2410
@project	CAOA
/*/
Static Function fMontaHead(cOption)

	Local aHeadAux 		:= {}
	Local cCodeBlock	:= ""
	Local nAtual		:= 0
	Local nAlign		:= 0
	Local nAdd 			:=  IIF(cOption == "MASTER",0,0)

	Local oBrowse		As Object

	//Adicionando colunas
	//[1] - Campo da Temporaria
	//[2] - Titulo
	//[3] - Tipo
	//[4] - Tamanho
	//[5] - Decimais
	//[6] - Máscara
	//[7] - Editável? .T. = sim, .F. = não

	If cOption = "DETAIL"

		oBrowse := oFwBrwDetail

		aAdd(aHeadAux, {"D_P45_EMP",GetSX3Cache("P45_EMP","X3_TITULO"),GetSX3Cache("P45_EMP","X3_TIPO"),TamSX3("P45_EMP")[1],TamSX3("P45_EMP")[2],PesqPict( "P45", "P45_EMP"),.F.})  
		aAdd(aHeadAux, {"D_P45_CTBRAZ",GetSX3Cache("P45_CTBRAZ","X3_TITULO"),GetSX3Cache("P45_CTBRAZ","X3_TIPO"),TamSX3("P45_CTBRAZ")[1],TamSX3("P45_CTBRAZ")[2],PesqPict( "P45", "P45_CTBRAZ"),.F.})  
		aAdd(aHeadAux, {"D_P45_NUMATR",GetSX3Cache("P45_NUMATR","X3_TITULO"),GetSX3Cache("P45_NUMATR","X3_TIPO"),TamSX3("P45_NUMATR")[1],TamSX3("P45_NUMATR")[2],PesqPict( "P45", "P45_NUMATR"),.F.})  
		aAdd(aHeadAux, {"D_P45_TPDOC",GetSX3Cache("P45_TPDOC","X3_TITULO"),GetSX3Cache("P45_TPDOC","X3_TIPO"),TamSX3("P45_TPDOC")[1],TamSX3("P45_TPDOC")[2],PesqPict( "P45", "P45_TPDOC"),.F.})
		aAdd(aHeadAux, {"D_P45_DTLANC",GetSX3Cache("P45_DTLANC","X3_TITULO"),GetSX3Cache("P45_DTLANC","X3_TIPO"),TamSX3("P45_DTLANC")[1],TamSX3("P45_DTLANC")[2],PesqPict( "P45", "P45_DTLANC"),.F.})
		aAdd(aHeadAux, {"D_P45_VENC",GetSX3Cache("P45_VENC","X3_TITULO"),GetSX3Cache("P45_VENC","X3_TIPO"),TamSX3("P45_VENC")[1],TamSX3("P45_VENC")[2],PesqPict( "P45", "P45_VENC"),.F.})
		aAdd(aHeadAux, {"D_P45_NUMDOC",GetSX3Cache("P45_NUMDOC","X3_TITULO"),GetSX3Cache("P45_NUMDOC","X3_TIPO"),TamSX3("P45_NUMDOC")[1],TamSX3("P45_NUMDOC")[2],PesqPict( "P45", "P45_NUMDOC"),.F.})
		aAdd(aHeadAux, {"D_P45_VLRPAG",GetSX3Cache("P45_VLRPAG","X3_TITULO"),GetSX3Cache("P45_VLRPAG","X3_TIPO"),TamSX3("P45_VLRPAG")[1],TamSX3("P45_VLRPAG")[2],PesqPict( "P45", "P45_VLRPAG"),.F.})
		aAdd(aHeadAux, {"D_P45_TIPO",GetSX3Cache("P45_TIPO","X3_TITULO"),GetSX3Cache("P45_TIPO","X3_TIPO"),TamSX3("P45_TIPO")[1],TamSX3("P45_TIPO")[2],PesqPict( "P45", "P45_TIPO"),.F.})
		aAdd(aHeadAux, {"D_P45_DIVIS",GetSX3Cache("P45_DIVIS","X3_TITULO"),GetSX3Cache("P45_DIVIS","X3_TIPO"),TamSX3("P45_DIVIS")[1],TamSX3("P45_DIVIS")[2],PesqPict( "P45", "P45_DIVIS"),.F.})
		aAdd(aHeadAux, {"D_P45_IDRET",GetSX3Cache("P45_IDRET","X3_TITULO"),GetSX3Cache("P45_IDRET","X3_TIPO"),TamSX3("P45_IDRET")[1],TamSX3("P45_IDRET")[2],PesqPict( "P45", "P45_IDRET"),.F.})

	ElseIf cOption = "MASTER"

		oBrowse := oFwBrwMaster

		aAdd(aHeadAux, {"M_P45_EMP",GetSX3Cache("P45_EMP","X3_TITULO"),GetSX3Cache("P45_EMP","X3_TIPO"),TamSX3("P45_EMP")[1],TamSX3("P45_EMP")[2],PesqPict( "P45", "P45_EMP"),.F.})  
		aAdd(aHeadAux, {"M_P45_DIVIS",GetSX3Cache("P45_DIVIS","X3_TITULO"),GetSX3Cache("P45_DIVIS","X3_TIPO"),TamSX3("P45_DIVIS")[1],TamSX3("P45_DIVIS")[2],PesqPict( "P45", "P45_DIVIS"),.F.})
		aAdd(aHeadAux, {"M_P45_FIL",GetSX3Cache("P45_FIL","X3_TITULO"),GetSX3Cache("P45_FIL","X3_TIPO"),TamSX3("P45_FIL")[1],TamSX3("P45_FIL")[2],PesqPict( "P45", "P45_FIL"),.F.})
		aAdd(aHeadAux, {"M_P45_DATA",GetSX3Cache("P45_DATA","X3_TITULO"),GetSX3Cache("P45_DATA","X3_TIPO"),TamSX3("P45_DATA")[1],TamSX3("P45_DATA")[2],PesqPict( "P45", "P45_DATA"),.F.})
		aAdd(aHeadAux, {"M_P45_NUMDOC",GetSX3Cache("P45_NUMDOC","X3_TITULO"),GetSX3Cache("P45_NUMDOC","X3_TIPO"),TamSX3("P45_NUMDOC")[1],TamSX3("P45_NUMDOC")[2],PesqPict( "P45", "P45_NUMDOC"),.F.})
		aAdd(aHeadAux, {"M_TOTAL","Total",GetSX3Cache("P45_VLRPAG","X3_TIPO"),TamSX3("P45_VLRPAG")[1],TamSX3("P45_VLRPAG")[2],PesqPict( "P45", "P45_VLRPAG"),.F.})

	ElseIf cOption = "CR"

		oBrowse := oFwBrwCR
		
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

	ElseIf cOption = "CP"

		oBrowse := oFwBrwCP

		aAdd(aHeadAux, {"CP_E2_PREFIXO",GetSX3Cache("E2_PREFIXO","X3_TITULO"),GetSX3Cache("E2_PREFIXO","X3_TIPO"),TamSX3("E2_PREFIXO")[1],TamSX3("E2_PREFIXO")[2],PesqPict( "SE2", "E2_PREFIXO"),.F.})  
		aAdd(aHeadAux, {"CP_E2_NUM",GetSX3Cache("E2_NUM","X3_TITULO"),GetSX3Cache("E2_NUM","X3_TIPO"),TamSX3("E2_NUM")[1],TamSX3("E2_NUM")[2],PesqPict( "SE2", "E2_NUM"),.F.})  
		aAdd(aHeadAux, {"CP_E2_PARCELA",GetSX3Cache("E2_PARCELA","X3_TITULO"),GetSX3Cache("E2_PARCELA","X3_TIPO"),TamSX3("E2_PARCELA")[1],TamSX3("E2_PARCELA")[2],PesqPict( "SE2", "E2_PARCELA"),.F.}) 
		aAdd(aHeadAux, {"CP_E2_TIPO",GetSX3Cache("E2_TIPO","X3_TITULO"),GetSX3Cache("E2_TIPO","X3_TIPO"),TamSX3("E2_TIPO")[1],TamSX3("E2_TIPO")[2],PesqPict( "SE2", "E2_TIPO"),.F.}) 
		aAdd(aHeadAux, {"CP_E2_FORNECE",GetSX3Cache("E2_FORNECE","X3_TITULO"),GetSX3Cache("E2_FORNECE","X3_TIPO"),TamSX3("E2_FORNECE")[1],TamSX3("E2_FORNECE")[2],PesqPict( "SE2", "E2_FORNECE"),.F.}) 
		aAdd(aHeadAux, {"CP_E2_LOJA",GetSX3Cache("E2_LOJA","X3_TITULO"),GetSX3Cache("E2_LOJA","X3_TIPO"),TamSX3("E2_LOJA")[1],TamSX3("E2_LOJA")[2],PesqPict( "SE2", "E2_LOJA"),.F.}) 
		aAdd(aHeadAux, {"CP_E2_EMISSAO",GetSX3Cache("E2_EMISSAO","X3_TITULO"),GetSX3Cache("E2_EMISSAO","X3_TIPO"),TamSX3("E2_EMISSAO")[1],TamSX3("E2_EMISSAO")[2],PesqPict( "SE2", "E2_EMISSAO"),.F.}) 
		aAdd(aHeadAux, {"CP_E2_VENCREA",GetSX3Cache("E2_VENCREA","X3_TITULO"),GetSX3Cache("E2_VENCREA","X3_TIPO"),TamSX3("E2_VENCREA")[1],TamSX3("E2_VENCREA")[2],PesqPict( "SE2", "E2_VENCREA"),.F.}) 
		aAdd(aHeadAux, {"CP_E2_VALOR",GetSX3Cache("E2_VALOR","X3_TITULO"),GetSX3Cache("E2_VALOR","X3_TIPO"),TamSX3("E2_VALOR")[1],TamSX3("E2_VALOR")[2],PesqPict( "SE2", "E2_VALOR"),.F.}) 
		aAdd(aHeadAux, {"CP_E2_SALDO",GetSX3Cache("E2_SALDO","X3_TITULO"),GetSX3Cache("E2_SALDO","X3_TIPO"),TamSX3("E2_SALDO")[1],TamSX3("E2_SALDO")[2],PesqPict( "SE2", "E2_SALDO"),.F.}) 

	ElseIf cOption = "MOV"

		oBrowse := oFwBrwMov
		
		aAdd(aHeadAux, {"MV_E5_DATA",GetSX3Cache("E5_DATA","X3_TITULO"),GetSX3Cache("E5_DATA","X3_TIPO"),TamSX3("E5_DATA")[1],TamSX3("E5_DATA")[2],PesqPict( "SE5", "E5_DATA"),.F.})  
		aAdd(aHeadAux, {"MV_E5_VALOR",GetSX3Cache("E5_VALOR","X3_TITULO"),GetSX3Cache("E5_VALOR","X3_TIPO"),TamSX3("E5_VALOR")[1],TamSX3("E5_VALOR")[2],PesqPict( "SE5", "E5_VALOR"),.F.})  
		aAdd(aHeadAux, {"MV_E5_DOCUMEN",GetSX3Cache("E5_DOCUMEN","X3_TITULO"),GetSX3Cache("E5_DOCUMEN","X3_TIPO"),TamSX3("E5_DOCUMEN")[1],TamSX3("E5_DOCUMEN")[2],PesqPict( "SE5", "E5_DOCUMEN"),.F.})  
		aAdd(aHeadAux, {"MV_E5_HISTOR",GetSX3Cache("E5_HISTOR","X3_TITULO"),GetSX3Cache("E5_HISTOR","X3_TIPO"),TamSX3("E5_HISTOR")[1],TamSX3("E5_HISTOR")[2],PesqPict( "SE5", "E5_HISTOR"),.F.})  

	ElseIf cOption == "HIST"

		oBrowse := oFwBrwHist

		aAdd(aHeadAux, {"D_P45_EMP",GetSX3Cache("P45_EMP","X3_TITULO"),GetSX3Cache("P45_EMP","X3_TIPO"),TamSX3("P45_EMP")[1],TamSX3("P45_EMP")[2],PesqPict( "P45", "P45_EMP"),.F.})  
		aAdd(aHeadAux, {"D_P45_CTBRAZ",GetSX3Cache("P45_CTBRAZ","X3_TITULO"),GetSX3Cache("P45_CTBRAZ","X3_TIPO"),TamSX3("P45_CTBRAZ")[1],TamSX3("P45_CTBRAZ")[2],PesqPict( "P45", "P45_CTBRAZ"),.F.})  
		aAdd(aHeadAux, {"D_P45_NUMATR",GetSX3Cache("P45_NUMATR","X3_TITULO"),GetSX3Cache("P45_NUMATR","X3_TIPO"),TamSX3("P45_NUMATR")[1],TamSX3("P45_NUMATR")[2],PesqPict( "P45", "P45_NUMATR"),.F.})  
		aAdd(aHeadAux, {"D_P45_TPDOC",GetSX3Cache("P45_TPDOC","X3_TITULO"),GetSX3Cache("P45_TPDOC","X3_TIPO"),TamSX3("P45_TPDOC")[1],TamSX3("P45_TPDOC")[2],PesqPict( "P45", "P45_TPDOC"),.F.})
		aAdd(aHeadAux, {"D_P45_DTLANC",GetSX3Cache("P45_DTLANC","X3_TITULO"),GetSX3Cache("P45_DTLANC","X3_TIPO"),TamSX3("P45_DTLANC")[1],TamSX3("P45_DTLANC")[2],PesqPict( "P45", "P45_DTLANC"),.F.})
		aAdd(aHeadAux, {"D_P45_VENC",GetSX3Cache("P45_VENC","X3_TITULO"),GetSX3Cache("P45_VENC","X3_TIPO"),TamSX3("P45_VENC")[1],TamSX3("P45_VENC")[2],PesqPict( "P45", "P45_VENC"),.F.})
		aAdd(aHeadAux, {"D_P45_NUMDOC",GetSX3Cache("P45_NUMDOC","X3_TITULO"),GetSX3Cache("P45_NUMDOC","X3_TIPO"),TamSX3("P45_NUMDOC")[1],TamSX3("P45_NUMDOC")[2],PesqPict( "P45", "P45_NUMDOC"),.F.})
		aAdd(aHeadAux, {"D_P45_VLRPAG",GetSX3Cache("P45_VLRPAG","X3_TITULO"),GetSX3Cache("P45_VLRPAG","X3_TIPO"),TamSX3("P45_VLRPAG")[1],TamSX3("P45_VLRPAG")[2],PesqPict( "P45", "P45_VLRPAG"),.F.})
		aAdd(aHeadAux, {"D_P45_TIPO",GetSX3Cache("P45_TIPO","X3_TITULO"),GetSX3Cache("P45_TIPO","X3_TIPO"),TamSX3("P45_TIPO")[1],TamSX3("P45_TIPO")[2],PesqPict( "P45", "P45_TIPO"),.F.})
		aAdd(aHeadAux, {"D_P45_DIVIS",GetSX3Cache("P45_DIVIS","X3_TITULO"),GetSX3Cache("P45_DIVIS","X3_TIPO"),TamSX3("P45_DIVIS")[1],TamSX3("P45_DIVIS")[2],PesqPict( "P45", "P45_DIVIS"),.F.})
	
	EndIf

	If oBrowse <> Nil

		For nAtual := (1 + nAdd) To (Len(aHeadAux) + nAdd)

			/*
			oColumn := FWBrwColumn():New()
			oColumn:SetTitle(aHeadAux[nAtual-nAdd][2])
			oColumn:SetType(aHeadAux[nAtual-nAdd][3])
			oColumn:SetSize(aHeadAux[nAtual-nAdd][4])
			oColumn:SetDecimal(aHeadAux[nAtual-nAdd][5])
			oColumn:SetPicture(aHeadAux[nAtual-nAdd][6])
			*/

			If cOption = "MASTER"
			//	oFwBrwMaster:SetColumns({oColumn})
			//	oColumn:SetData( &("{|| aDados[oFwBrwMaster:nAt]["+Str(nAtual)+"]}") )
				cCodeBlock := "{|| aDados[oFwBrwMaster:nAt]["+cValToChar(nAtual)+"]}"
			ElseIf cOption = "DETAIL"
			//	oFwBrwDetail:SetColumns({oColumn})
			//	oColumn:SetData( &("{|| aDados[nLinePos][7][oFwBrwDetail:nAt]["+Str(nAtual)+"]}") )
				cCodeBlock := "{|| aDados[nLinePos][7][oFwBrwDetail:nAt]["+cValToChar(nAtual)+"]}"

				If nAtual+1 > Len(aHeadAux)//adiciono o campo 18 no grid
					cCodeBlock := "{|| aDados[nLinePos][7][oFwBrwDetail:nAt]["+cValToChar(18)+"]}"
				Endif
			ElseIf cOption = "CR" 
			//	oFwBrwCR:SetColumns({oColumn})
			//	oColumn:SetData( &("{|| aDados[oFwBrwCR:nAt]["+Str(nAtual)+"]}") )
				cCodeBlock := "{|| aDados[oFwBrwCR:nAt]["+cValToChar(nAtual)+"]}"
			ElseIf cOption = "CP"
			//	oFwBrwCP:SetColumns({oColumn})
			//	oColumn:SetData( &("{|| aDados[oFwBrwCP:nAt]["+Str(nAtual)+"]}") )
				cCodeBlock := "{|| aDados[oFwBrwCP:nAt]["+cValToChar(nAtual)+"]}"
			ElseIf cOption = "MOV"
			//	oFwBrwMov:SetColumns({oColumn})
			//	oColumn:SetData( &("{|| aDados[oFwBrwMov:nAt]["+Str(nAtual)+"]}") )
				cCodeBlock := "{|| aDados[oFwBrwMov:nAt]["+cValToChar(nAtual)+"]}"
			ElseIf cOption = "HIST"
			//	oFwBrwHist:SetColumns({oColumn})
			//  oColumn:SetData( &("{|| aHistReg[oFwBrwHist:nAt]["+Str(nAtual)+"]}") )
				cCodeBlock := "{|| aHistReg[oFwBrwHist:nAt]["+cValToChar(nAtual)+"]}"
			EndIf

			If !Empty(cCodeBlock)

				//oBrowse:SetColumns({oColumn})
				//oColumn:SetData(&(cCodeBlock))

				If aHeadAux[nAtual-nAdd][3] == "D"
					nAlign	:= 0
				ElseIf aHeadAux[nAtual-nAdd][3] == "N"
					nAlign	:= 2
				Else
					nAlign	:= 1
				EndIf

				oBrowse:AddColumn( 	{	;
										aHeadAux[nAtual-nAdd][2],;	// [n][01] Título da coluna
										&(cCodeBlock),; 			// [n][02] Code-Block de carga dos dados
										aHeadAux[nAtual-nAdd][3],;	// [n][03] Tipo de dados
										aHeadAux[nAtual-nAdd][6],;	// [n][04] Máscara
										nAlign,;                    // [n][05] Alinhamento (0=Centralizado, 1=Esquerda ou 2=Direita)
										aHeadAux[nAtual-nAdd][4],;	// [n][06] Tamanho
										aHeadAux[nAtual-nAdd][5],;	// [n][07] Decimal
										.T.,;                       // [n][08] Indica se permite a edição
										{|| },;                     // [n][09] Code-Block de validação da coluna após a edição
										.F.,;                       // [n][10] Indica se exibe imagem
										Nil,;                       // [n][11] Code-Block de execução do duplo clique
										"__ReadVar",;               // [n][12] Variável a ser utilizada na edição (ReadVar)
										{|| AlwaysTrue()},;      	// [n][13] Code-Block de execução do clique no header
										.F.,;                       // [n][14] Indica se a coluna está deletada
										.F.,;                       // [n][15] Indica se a coluna será exibida nos detalhes do Browse
										{},;                        // [n][16] Opções de carga dos dados (Ex: 1=Sim, 2=Não)
										"ID"+cValToChar(nAtual),;   // [n][17] Id da coluna
										.F.;						// [n][18] Indica se a coluna é virtual	
									}	)
			
			EndIf

		Next

	EndIf

Return aHeadAux
/*/{Protheus.doc} IncAllCR
			
@type       Static Function
@author     TOTVS
@since      03/09/2025
@version 	12.1.2410
@project	CAOA
/*/
Static Function IncAllCR()
	Local nP45_RECNO 	:= 0
	Local nRECNO_P45    := 0
	Local nX 			:= 0
	Local nY            := 0
	Local aArea 		:= FwGetArea()
	Local aAreaZZU		:= ZZU->( FWGetArea() )
	Local aAreaSE1		:= SE1->( FWGetArea() )
	Local aRet			:= {}
	Local aBanco   		:= Separa( SuperGetMV( "ES_BCOADT"	,.F.	,"" )	,";" )
	Local cFSOcorAlt	:= SuperGetMV( "FS_DLRNETM"	,.f.	,"06")
	Local cFSOcorExc	:= SuperGetMV( "FS_DLRNETN"	,.f.	,"02")
	Local cRetCodUsr    := SuperGetMV( "FS_DLRNETU" ,.F.    ,"000000")
	Local aItensCTB		:= {}
	Local dDtLanc		:= dDatabase
	Local cMsgAux		:= ""
	Local cLoteCTB		:= ""
	Local cProcess  	:= ""
	Local cTipo     	:= ""
	Local cChaveP18 	:= ""
	Local cIDRetDeal	:= ""
	Local cTpCtb		:= ""
	Local aTabSM0		:= {}
	Local cFilBkp		:= ""
	Local nAux			:= 0
	Local lprocessa     := .F.
	Local nAttempt      := 0
	Local lExecuta       
	Local aParam        := {}
	Local lRetDeal      := .F. 

	aTabSM0 := FWLoadSM0()
	cFilBkp	:= cFilAnt

	//Validação da Empresa, Filial e Divisão (CAOA)
	If (nAux      := aScan(aTabSM0,{|x|x[1]==cEmpAnt .And. x[3]==AllTrim(ZZT->ZZT_EMP) .And. x[5]==AllTrim(ZZT->ZZT_FIL) .And. Right(x[18],4)==AllTrim(ZZT->ZZT_DIVIS)})) > 0
		cFilAnt   := aTabSM0[nAux][02]
		cNumEmp   := cEmpAnt + cFilAnt
		lprocessa := .T.
	EndIf

	//Habilita Semaforo - Bloqueio até finalizar a rotina
    If LockByName("xCadZZT" + cEmpAnt, .T., .F.)

		If lprocessa

			If MsgYesNo( "Deseja processar todas as linhas do Grid?" )

				lRetDeal := .T. //Habilita retorno para o Dealernet ao fim do processo.

				Begin Sequence
					cTpCtb      	:= iif( ZZT->ZZT_MOTOPE == "1"  ,"I"    ,iif(ZZT->ZZT_MOTOPE == "2" ,"C"    ,""     )  ) 
					cProcess        := "01" //CONTAS A RECEBER
					cTipo           := iif( ZZT->ZZT_MOTOPE == "2"   ,"2"   ,"1" )
					cChaveP18       := FWxFilial("P18") + cRetCodUsr + cProcess + cTipo

					P18->( dbSetOrder(2))   //P18_FILIAL+P18_USUARIO+P18_TIPO
					if P18->( msSeek( cChaveP18 ) ) 

						cLoteCTB    := P18->P18_LOTE

						SE1->( dbSetOrder(1) )	//E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO

						Begin Transaction

							For nX := 1 to Len( aDados[nLinePos][7] )				
							
								nP45_RECNO 	:= aDados[nLinePos][7][nX,nPosRecP45]
								P45->(DbGoTo(nP45_RECNO))	

								dDtLanc		:= P45->P45_DTLANC				
										
								MsAguarde({|| aRet := U_xPrcZ07( .F.	,aBanco	,cFSOcorAlt	,cFSOcorExc	,aItensCTB ) }	,"Aguarde..."	,"Processando Registros...")		

								if !aRet[1]
									Disarmtransaction()
									Exit				
								Endif

							Next

							if aRet[1]

								cMsgAux	:= aRet[2]
								if P45->P45_CODESP == "F" .OR. Alltrim(ZZT->ZZT_MOTOPE) == "4" //Se memo ou prorrogacao nao gera contabil

									if AllTrim(ZZT->ZZT_MOTOPE)     == "1"  //inclusao
										cMotope := "I" 
									elseif Alltrim(ZZT->ZZT_MOTOPE) == "2"  //cancelamento
										cMotope := "C"    
									elseif Alltrim(ZZT->ZZT_MOTOPE) == "4"  //prorrogacao
										cMotope := "P"  
									else
										cMotope := ""
									Endif

									cIDRetDeal  := U_F0162922( 1    ,cMotope ) //Gera Código de Retorno TOTVS x Dealernet

									aAdd( aRet	,"" 			)	//Chave Contábil  = ""				//Posição 3
									aAdd( aRet	,cIDRetDeal	 	)	//ID TOTVS de Retorno Dealernet		//Posição 4


								Elseif Len(aItensCTB)	> 0 
									aRet	:= U_F0162921( 1	,aItensCTB	,cLoteCTB, P45->P45_DATA )		//Executa msExecAuto CTBA102
								Else

									aRet[1]	:= 	.F.
									aRet[2] := 	aRet[2] 									+ CRLF + ;
												"|Msg CTB" 									+ CRLF + ;
												"Itens Contábeis não localizados" 	+ CRLF 	+ CRLF + ;
												"PROCESSO ABORTADO!"
									
									aAdd( aRet	,"" )	//Inclui Chave Contábil = ""
									aAdd( aRet	,"" )	//Inclui ID Contábil 	= ""

									Disarmtransaction()
									Break

								Endif

								aRet[2] := cMsgAux + CRLF + "|Msg CTB" + CRLF + aRet[2]
								
								if !aRet[1]														
									Disarmtransaction()	
									Break				
								Endif

							Else

								aAdd( aRet	,"" )	//Inclui Chave Contábil = ""
								aAdd( aRet	,"" )	//Inclui ID Contábil 	= ""

							Endif

						End Transaction

					Else

						cMsgRet     := "Falha na execução dos lançamentos contábeis"    	+ CRLF +;
										"Lote Contábil não localizado"                   	+ CRLF +;
										"Usuário - " + RetCodUsr()                       	+ CRLF +;
										"Tipo - Contas a Receber " + iif( ZZT->ZZT_MOTOPE == "1" ,"INCLUSÃO"   ,"CANCELAMENTO" )

						aAdd( aRet	,.F.		)	//Sucesso = .T. / Falha .F.
						aAdd( aRet	,cMsgRet	)	//Mensagem	
						aAdd( aRet	,""			) 	//Inclui Chave Contábil = ""  
						aAdd( aRet	,""			) 	//Inclui ID Contábil 	= ""        

					Endif

				End Sequence
			
			Endif

			//Atualiza Status dos itens (Grid-P45) após o processamentos
			U_F01DealB( aRet )	

			//INICIO - Tratativas retorno imediato para o Dealernet - ID 000802
			If lRetDeal
			
				nAttempt := 0
				lExecuta := .F.
				aRecSel  := {}
				
				While !lExecuta .and. nAttempt <= 10

					nAttempt++
					lExecuta	:= U_fGetSemaforo("U_J0170020")

					If lExecuta

						aParam  := {cEmpAnt,cFilAnt}
						aRecSel := {ZZT->(RecNo())}					

						Processa({||  StartJob("U_J0170020",getenvserver(),.T.,aParam, aRecSel ) }, "Aguarde, Processando Retorno para o Dealernet...")

						For nY := 1 to Len( aDados[nLinePos][7] )				
											
							nRECNO_P45 	:= aDados[nLinePos][7][nY,nPosRecP45]
							P45->(DbGoTo(nRECNO_P45))	
							
							aDados[nLinePos][7][nY, nPosStatus] := P45->P45_STATUS
							aDados[nLinePos][7][nY, nPosStaRec] := P45->P45_STAREC
							aDados[nLinePos][7][nY, nPosStaPrc] := P45->P45_STAPRC
							aDados[nLinePos][7][nY, nPosStaRet]	:= P45->P45_STARET
							aDados[nLinePos][7][nY, nPosIdRet ] := P45->P45_IDRET 
						
						Next
					Else
						Sleep(3000) //Aguarda 3 Segundos para proxima tentativa
					Endif
				Enddo
			Endif
			//FIM - Tratativas retorno imediato para o Dealernet - ID 000802

			//Atualiza Status ZZT 
			//U_F01DealB( aRet )
				
			oFwBrwDetail:Refresh()
		Else
			MsgInfo("Empresa: "+AllTrim(ZZT->ZZT_EMP)+ " -Filial: "+AllTrim(ZZT->ZZT_FIL)+"-Divisão:"+AllTrim(ZZT->ZZT_DIVIS)+" inválidas.")
		Endif

		//Libera Semaforo - Desbloqueio da rotina
    	UnLockByName("xCadZZT" + cEmpAnt, .T., .F.)

	Else
        MsgInfo("Bloqueio de Semaforo - Rotina em execussão via Job, agurde finalização ! ")
    EndIf

	cFilAnt := cFilBkp
	cNumEmp := cEmpAnt + cFilAnt

	FwRestArea( aArea		)
	FWRestArea( aAreaZZU	)
	FWRestArea( aAreaSE1	)
Return
/*/{Protheus.doc} F01DealB
			Atualiza Status ZZT com base nos status da P45
			
@type       Static Function 
@author     TOTVS
@since      03/09/2025
@version 	12.1.2410
@project	CAOA
/*/
User Function F01DealB( aRet as array )

	Local aArea  					as character
	Local cQuery 					as character
	Local cStPrc					as character
	Local cMsgLog					as character
	Local cAliasP45					as character
	Local cStatus                   as character
	Local n_Reg						as numeric
	Local lWaitRem                  as logical
	
	Default aRet					:= {}
				
	aArea  							:= FwGetArea()
	cQuery 							:= ""	
	cStPrc							:= ""
	cStatus                         := ""
	cMsgLog							:= ""
	n_Reg							:= 0
	lWaitRem                        := .F.
	
	if Len( aRet ) > 0

		cMsgLog	:= aRet[2]
		cStPrc	:= iif( aRet[1]	    ,"1"	,"9" )
		cStatus	:= iif( aRet[1]	    ,"S"	,"E" )
		
		cAliasP45	:= GetNextAlias()

		BeginSQL Alias cAliasP45

			SELECT 	P45.R_E_C_N_O_ AS RECP45	,SE1.R_E_C_N_O_ AS RECSE1

			FROM 	%table:P45% P45

			LEFT JOIN	%table:SE1%	SE1 ON 	( E1_FILIAL	= %xFilial:SE1%
									    AND	  E1_XIDP45	= P45_ID
										AND   SE1.%notdel% )			

			WHERE	P45_FILIAL 	= %xFilial:P45%
				AND P45_IDZZT   = %exp:ZZT->ZZT_ID%
				AND P45.%notdel%
		EndSQL
		
		Do While (cAliasP45)->( !EoF() )

			P45->( dbGoTo( (cAliasP45)->RECP45 ) )

			if !aRet[1]

				RecLock("P45",.F.)
					
					P45->P45_LOG 	:= cMsgLog					
					P45->P45_DATPRC	:= date()
					P45->P45_HORPRC := time()
				P45->( MsUnlock() )

			Else

				RecLock("P45",.F.)					
					P45->P45_REDEA	:= aRet[3]
					P45->P45_IDRET	:= aRet[4]
				P45->( MsUnlock() )

				//Se não for integracao de cancelamento gravo E1_XREDEA/E1_XINTEG
				//Para o caso de cancelamento a SE1 vai estar excluida não sendo necessario a gravacao
				if Alltrim(ZZT->ZZT_MOTOPE) <> "2" .AND. (cAliasP45)->RECSE1 > 0 

					SE1->( dbGoTo( (cAliasP45)->RECSE1	) )
					RecLock( "SE1"	,.f.	)
						SE1->E1_XREDEA	:= aRet[3]
						SE1->E1_XINTEG	:= aRet[4]
					SE1->( msUnLock() )

				EndIF

			Endif								

			(cAliasP45)->( dbSkip() )
		Enddo

		(cAliasP45)->( dbCloseArea() )	


		//ATUALIZA CT2
		if aRet[1] .and. !Empty( aRet[3] )

			aAreaCT2	:= CT2->( FWGetArea() )

			CT2->( dbSetOrder(18) )
			CT2->( msSeek( aRet[3] ) )
			Do While 	CT2->( !EoF() ) .and.;
						CT2->( CT2_FILIAL + DtoS( CT2_DATA ) + CT2_LOTE + CT2_SBLOTE + CT2_DOC + CT2_EMPORI + CT2_FILORI ) == aRet[3]

				RecLock( "CT2"	,.f.)										  
					CT2->CT2_XIDRTD	:= aRet[4]
				CT2->( msUnlock() )

				CT2->( dbSkip() )
			Enddo

			FWRestArea(aAreaCT2)

		Endif

		//Reavalia se tem algum item aguardando remessa de cnab e atualiza a cabecalho ZZT
		if aRet[1]
			lWaitRem := fWaitRem(ZZT->ZZT_ID)

			If lWaitRem
				cStPrc  := "Z"  //ITEM  - Aguardando remessa
				cStatus := "P"  //CABEC -Em processamento
			EndiF
		Endif				

	Endif

	RecLock( "ZZT"	,.f. )		
		ZZT->ZZT_STATUS := cStatus
		ZZT->ZZT_STAPRC	:= cStPrc
		ZZT->ZZT_DATPRC := date()
		ZZT->ZZT_HORPRC	:= time()		
		ZZT->ZZT_LOG 	:= ZZT->ZZT_LOG 	+ U_F01DealE( ""	,""	,"xCadZZT"	,""	,.f.) + cMsgLog	
		
		If Len( aRet ) > 0
			IF aRet[1]
				ZZT->ZZT_REDEA	:= aRet[3]
				ZZT->ZZT_IDRET	:= aRet[4]
			Endif
		Endif
		
	ZZT->( msUnLock() )

	FwRestArea(aArea)
Return
/*/{Protheus.doc} AnalizEnv
             Mostra dados enviados para o documento posicionado
             Exibe todas as linhas enviadas 

             Sem ação somente exibição e análise [Browser]

@type 		static function
@author 	TOTVS
@since 		23/10/2025
@version 	12.1.2410
/*/                         
Static Function AnalizEnv()   
    Local aCoors        as array 
    Local aColunas      as array
    Local aAux          as array 
    Local cQuery        as character     
    Local cAliasRCS     as character        
    Local oQryRCS       as object 
    Local oFWLayer      as object 
    Local oHeader_R     as object 
    Local oButton1      as object       
    Local oRodaPe_C     as object 
    Local oRodaPe_D     as object 
    Local oBody         as object 

    Private oFwBrwHist
    Private aHistReg
    Private cMemoREC      as character
    Private cMemoPRC      as character    
    Private oDlgHst       as object 
    Private oMemo_REC     as object      
    Private oMemo_PRC     as object     

    aCoors        := FwGetDialogSize()

    //Dados Enviados
    cQuery      := " SELECT     P45_EMP		,P45_CTBRAZ	,P45_NUMATR	,P45_TPDOC	,P45_DTLANC	,P45_VENC	,P45_NUMDOC	,		"
	cQuery		+= "			P45_VLRPAG	,P45_TIPO	,P45_DIVIS	,P45.R_E_C_N_O_ AS RECP45                            	"

    cQuery      += " FROM " +   RetSqlName("P45") + " P45                                                                   "

    cQuery      += " WHERE      P45_FILIAL      =   ?                                                                       "
    cQuery      += "        AND P45_EMP         =   ?                                                                       "
    cQuery      += "        AND P45_DIVIS       =   ?                                                                       "
    cQuery      += "        AND P45_FIL         =   ?                                                                       "
    cQuery      += "        AND P45_DATA      	=   ?                                                                       "
	cQuery		+= "		AND P45_NUMDOC		=	?	
	cQuery      += "        AND P45_IDZZT       =   ?                                                                       "
    cQuery      += "        AND P45.D_E_L_E_T_  =   ' '                                                                     "

    cQuery      += " ORDER BY   P45_EMP ,P45_DIVIS  ,P45_FIL    ,P45_DATA  													"

    cQuery 	    := ChangeQuery( cQuery )

    oQryRCS 	:= FWPreparedStatement():New( cQuery )

    oQryRCS:SetString( 1	,FWxFilial("P45")					)
    oQryRCS:SetString( 2	,aDados[oFwBrwMaster:nAt][1]	    )
    oQryRCS:SetString( 3	,aDados[oFwBrwMaster:nAt][2]	    )
    oQryRCS:SetString( 4	,aDados[oFwBrwMaster:nAt][3]	    )
    oQryRCS:SetString( 5	,DtoS(aDados[oFwBrwMaster:nAt][4])	)  
	oQryRCS:SetString( 6	,aDados[oFwBrwMaster:nAt][5]		) 
	oQryRCS:SetString( 7	,aDados[oFwBrwMaster:nAt][9]		) 

    cAliasRCS   := MPSYSOpenQuery( oQryRCS:GetFixQuery()        )

    aHistReg    := {}
    
    While (cAliasRCS)->(!EOF())

        P45->( dbGoTo(  (cAliasRCS)->RECP45 ) )
		aAux	:= {}
       
        aAdd( aAux  ,(cAliasRCS)->P45_EMP      	)  //01
		aAdd( aAux  ,(cAliasRCS)->P45_CTBRAZ	)  //02
		aAdd( aAux  ,(cAliasRCS)->P45_NUMATR    )  //03
		aAdd( aAux  ,(cAliasRCS)->P45_TPDOC    	)  //04
		aAdd( aAux  ,(cAliasRCS)->P45_DTLANC    )  //05
		aAdd( aAux  ,(cAliasRCS)->P45_VENC      )  //06
		aAdd( aAux  ,(cAliasRCS)->P45_NUMDOC    )  //07
		aAdd( aAux  ,(cAliasRCS)->P45_VLRPAG    )  //08
		aAdd( aAux  ,(cAliasRCS)->P45_TIPO    	)  //09
		aAdd( aAux  ,(cAliasRCS)->P45_DIVIS    	)  //10
  		aAdd( aAux  ,P45->P45_MSGREC    		)  //11
  		aAdd( aAux  ,P45->P45_MSGPRC    		)  //12
		aAdd( aAux  ,P45->P45_STAREC    		)  //13
		aAdd( aAux  ,P45->P45_STATUS    		)  //14

        aAdd( aHistReg  ,aAux )

        (cAliasRCS)->(DbSkip())
    EndDo

    (cAliasRCS)->(DbCloseArea())
    FreeObj( oQryRCS )
    //---

    oDlgHst := TDialog():New(aCoors[1],aCoors[2],aCoors[3]/1.3,aCoors[4]/1.3,"Análise de Dados - Integração Dealernet",,,,,,,,,.T.)

    oFwLayer := FwLayer():New()
    oFwLayer:init(oDlgHst,.F.)

    //----HEADER----------------------------------------------------------------
    oFWLayer:addLine("P45HEADER", 17, .F.)
    oFWLayer:addCollumn("RIGHT", 100, .T., "P45HEADER")

    oFWLayer:addWindow("RIGHT", "WINH_R", "Ações", 100, .F., .T., {||},"P45HEADER",)

    oHeader_R   := oFWLayer:getWinPanel("RIGHT", "WINH_R", "P45HEADER")

    //---    
    oButton1    := TButton():New( 002, 002, "Sair"                  ,oHeader_R,{|| oDlgHst:end()}	,65,10,,,.F.,.T.,.F.,,.F.,,,.F.  )   
    //--------------------------------------------------------------------------

    //----BODY------------------------------------------------------------------
    oFWLayer:addLine("BODY", 50, .F.)
    oFWLayer:addCollumn("FULL", 100, .T., "BODY")

    oFWLayer:addWindow("FULL", "WINB", "Grid", 100, .F., .T., {||},"BODY",)
    oBody := oFWLayer:getWinPanel("FULL", "WINB", "BODY")
    //--------------------------------------------------------------------------

    //----RODAPE------------------------------------------------------------------
    oFWLayer:addLine("RODAPE", 33, .F.)
    oFWLayer:addCollumn("REC", 50, .T., "RODAPE")
    oFWLayer:addCollumn("PRC", 50, .T., "RODAPE")

    oFWLayer:addWindow("REC", "WINC", "Log - Recebimento"   , 100, .F., .T., {||},"RODAPE",)
    oFWLayer:addWindow("PRC", "WIND", "Log - Processamento" , 100, .F., .T., {||},"RODAPE",)
    oRodaPe_C := oFWLayer:getWinPanel("REC", "WINC", "RODAPE")
    oRodaPe_D := oFWLayer:getWinPanel("PRC", "WIND", "RODAPE")

    cMemoREC    := ""
    cMemoPRC    := ""

    @ 02,02 GET oMemo_REC VAR cMemoREC MEMO SIZE 230,040 OF oRodaPe_C PIXEL  READONLY 
    @ 02,02 GET oMemo_PRC VAR cMemoPRC MEMO SIZE 230,040 OF oRodaPe_D PIXEL  READONLY
    //--------------------------------------------------------------------------
 
    oFwBrwHist := FWBrowse():New(oBody)
    oFwBrwHist:DisableFilter()
    oFwBrwHist:DisableConfig()
    oFwBrwHist:DisableReport()
    oFwBrwHist:DisableSeek()
    oFwBrwHist:DisableSaveConfig()

    oFwBrwHist:SetDataArrayoBrowse()  //Define utilização de array

    oFwBrwHist:SetArray(aHistReg)

    //LEGENDA
    /*[Recebimento] - Regras
    //  [P46_STAREC = "1"] -- OK                - VERDE
    //  [P46_STAREC = "9"] -- FALHA RECEBIMENTO - VERMELHO
    */
    oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,13] == '1'"  ,"GREEN"    ,"Recebido Sucesso  "           ,"001" )
    oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,13] == '9'"  ,"RED"      ,"Falha Recebimento "           ,"001" )
    //Coluna
    oFwBrwHist:aColumns[1]:cTitle := "Recebimento"

    //[Processamento] - Regras
	oFwBrwHist:AddLegend( 	"aHistReg[oFwBrwHist:nAt,14] = '0'" 			 							,"BLUE" 	,"Não Processado" 	        ,"002"	)

	oFwBrwHist:AddLegend( 	"aHistReg[oFwBrwHist:nAt,14] = '3' .or. aHistReg[oFwBrwHist:nAt,14] = '9'"	,"RED"  	,"Erro no Processamento"   	,"002"	)

	oFwBrwHist:AddLegend( 	"aHistReg[oFwBrwHist:nAt,14] = '1'" 			 							,"GREEN"	,"Titulo a Receber Gerado"  ,"002"	)
	oFwBrwHist:AddLegend( 	"aHistReg[oFwBrwHist:nAt,14] = '2'" 			 							,"BLACK"	,"Titulo a Receber Baixado" ,"002"	)
	oFwBrwHist:AddLegend( 	"aHistReg[oFwBrwHist:nAt,14] = 'C'" 			 							,"PINK"		,"Registros Contábeis" 		,"002"	)

    //Coluna
   	oFwBrwHist:aColumns[2]:cTitle := "Processamento"
    //------

    oFwBrwHist:SetChange( {|| nLineHst := oFwBrwHist:nAt,AtuErrMstr() } )

    aColunas := fMontaHead("HIST")

    oFwBrwHist:Activate()
    oDlgHst:Activate(,,,.T.)

Return(.t.)
/*/{Protheus.doc} AtuErrMstr
            Atualiza mensagens

@type 		static function
@author 	TOTVS
@since 		23/10/2025
@version 	12.1.2410
/*/
Static Function AtuErrMstr()   

	cMemoREC    := aHistReg[nLineHst][11]
	cMemoPRC    := aHistReg[nLineHst][12]

	oMemo_REC:Refresh()
	oMemo_PRC:Refresh()

	oDlgHst:Refresh()

Return(.t.)
/*/{Protheus.doc} F01DealF
            Retorna Status do Processo

@type 		static function
@author 	TOTVS
@since 		23/10/2025
@version 	12.1.2410
/*/
User Function F01DealF()
	Local aAreas	as array
	Local cAliasP45	as character
	Local cAliasZZT	as character				
	Local cMsgRet	as character					
	Local lDisarm	as logical	
	Local nLinP45	as numeric	

	cMsgRet			:= "Atenção! Cenário atual não permite esta ação " + CRLF + CRLF
	lDisarm			:= .f.
	nLinP45			:= 0 

	aAreas			:= 	{ 	FWGetArea()			 ,;
							ZZT->( FWGetArea() ) ,;
							P45->( FWGetArea() )  ; 
						}

	If MsgYesNo("Confirma retorno dos Status para 'Não Processado?" ) 

		//Fase 1 - Validar se este integração teve
			//		A-Interação ja processada
			//		B-Interação aguardando processamento

		cAliasZZT	:= GetNextAlias()

		BeginSQL Alias cAliasZZT

			SELECT 	ZZT.R_E_C_N_O_ AS RECZZT
			FROM 	%table:ZZT% ZZT
			WHERE	ZZT_FILIAL 		=  %exp:ZZT->ZZT_FILIAL%
				AND ZZT_EMP			=  %exp:ZZT->ZZT_EMP%
				AND ZZT_DIVIS		=  %exp:ZZT->ZZT_DIVIS%				
				AND ZZT_DATA		=  %exp:ZZT->ZZT_DATA%
				AND ZZT_NUMDOC		=  %exp:ZZT->ZZT_NUMDOC%
				AND	(
							ZZT_STAPRC 	= '1' 
						OR	ZZT_STATUS	= 'A' 
					)
				AND ZZT.D_E_L_E_T_ 	=  ' '

		EndSQL

		if (cAliasZZT)->( !Eof() )

			cMsgRet	+= 	"Existem registros com status impeditivos na fila de processamento"															+ CRLF 	+ CRLF 	+;
						"Filial logada  " 	+ cFilAnt 			+ " / Empresa " 		+ ZZT->ZZT_EMP 				+ " / Divisão "		+ ZZT->ZZT_DIVIS 	+ CRLF 	+;
						"Documento "		+ ZZT->ZZT_NUMDOC																								+ CRLF 	

			Do While 	(cAliasZZT)->( !Eof() )

				ZZT->( dbGoTo( (cAliasZZT)->RECZZT ) )

				cMsgRet	+=  "Data " 		+ DtoC( ZZT->ZZT_DATA)		+ " / ID Único "	+ ZZT->ZZT_ID													+ CRLF 	+;
							"Status Protheus "	+ iif( ZZT->ZZT_STATUS == "A" ,"-Não Processado"	,"-Processado" )										+ CRLF	+;
							"//---"																													+ CRLF 	+ CRLF

				(cAliasZZT)->( dbSkip() )						
			Enddo

			lDisarm	:= .t.

		Endif

		(cAliasZZT)->( dbCloseArea() )			

		//Fasa 2 - Status de Recebimento deve ser Sucesso
		if  ZZT->ZZT_STAREC == "9"

			cMsgRet	+= 	"A Integração selecionada não pode ser restaurada " 						+ CRLF +;
						"Recebimento de dados com falha, não pode ser processado"					+ CRLF +;
						"Solicite um novo envio desta integração para o Administrador Dealernet"	+ CRLF
								
			lDisarm	:= .t.

		Elseif ZZT->ZZT_STAPRC == "I"

			cMsgRet	+= 	"A Integração selecionada não pode ser restaurada " 						+ CRLF +;
						"Integração INATIVADA"														+ CRLF 						
								
			lDisarm	:= .t.

		Endif		
		
		//Executa alteração de Status
		if !lDisarm

			cAliasP45	:= GetNextAlias()

			BeginSQL Alias cAliasP45
				SELECT 	P45.R_E_C_N_O_ AS RECP45
				FROM 	%table:P45% P45
				WHERE 	P45_IDZZT = %exp:ZZT->ZZT_ID%				
					AND	P45.%notdel%
			EndSQL

			Do While (cAliasP45)->( !EoF() )

				P45->( dbGoTo( (cAliasP45)->RECP45 ) )
				nLinP45	++

				RecLock( "P45"	,.f.)
					P45->P45_STATUS	:= "A"
					P45->P45_STAPRC	:= "0"
					P45->P45_DATPRC	:= date()
					P45->P45_HORPRC	:= time()
					P45->P45_MSGPRC := P45->P45_MSGPRC + U_F01DealE( ""	,""	,"xCadZZT"	,""	,.f.) + " - Atualização de Status [" + Alltrim(cUserName) + "]"
				P45->( msUnLock() )
				
				cMsgRet	+= "Linha[" + cValtoChar(nLinP45) + "] - Status atual - AGUARDANDO PROCESSAMENTO" +  CRLF				

				(cAliasP45)->( dbSkip() )
			Enddo

			(cAliasP45)->( dbCloseArea() )

			RecLock( "ZZT"	,.f. )
				ZZT->ZZT_STATUS := "A"
				ZZT->ZZT_STAPRC := "0"
				ZZT->ZZT_MSGPRC	:= ZZT->ZZT_MSGPRC 	+ U_F01DealE( ""	,""	,"xCadZZT"	,""	,.f.) + cMsgRet + " [" + Alltrim(cUserName) + "]"
				ZZT->ZZT_LOG	:= ZZT->ZZT_LOG		+ U_F01DealE( ""	,""	,"xCadZZT"	,""	,.f.) + cMsgRet + " [" + Alltrim(cUserName) + "]"
			ZZT->( msUnLock() )

			cMsgRet	+= "Sucesso! Status Documento - " + ZZT->ZZT_NUMDOC + " Atualizado"

		Endif
		
		MsgInfo( cMsgRet	,"Atualização de Status" )

	Endif	

	AEval(aAreas, {|area| FWRestArea(area)})  

Return(.t.) 
/*/{Protheus.doc} MostraFiltro
			Monta Parambox com filtros para seleção de dados da tabela ZZT

@type       EndPoint
@author     TOTVS
@since      06/12/2025
@version 	12.1.2410
@project	CAOA
/*/
Static Function MostraFiltro()
	Local aParParamBox 	:= {}
	Local aRetParamBox 	:= {}
	Local lRet			:= .f.

	AADD( aParParamBox 	,{	1														,;// 	[1]-Tipo 1 -> MsGet()
							"Data Recebimento de" 									,;//	[2]-Descricao
							CtoD( Space(8) )										,;//	[3]-String contendo o inicializador do campo
							"@D"													,;//	[4]-String contendo a Picture do campo
							"" 														,;//	[5]-String contendo a validacao
							"" 														,;//	[6]-Consulta F3
							"" 														,;//	[7]-String contendo a validacao When
							60 														,;//	[8]-Tamanho do MsGet
							.F. 													 ;//	[9]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															 ;
		)

	AADD( aParParamBox 	,{	1														,;// 	[1]-Tipo 1 -> MsGet()
							"Data Recebimento até" 									,;//	[2]-Descricao
							CtoD( Space(8) )										,;//	[3]-String contendo o inicializador do campo
							"@D"													,;//	[4]-String contendo a Picture do campo
							"" 														,;//	[5]-String contendo a validacao
							"" 														,;//	[6]-Consulta F3
							"" 														,;//	[7]-String contendo a validacao When
							60 														,;//	[8]-Tamanho do MsGet
							.F. 													 ;//	[9]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															 ;
		)


	AADD( aParParamBox 	,{	1														,;// 	[1]-Tipo 1 -> MsGet()
							"Data Processamento de" 								,;//	[2]-Descricao
							CtoD( Space(8) )										,;//	[3]-String contendo o inicializador do campo
							"@D"													,;//	[4]-String contendo a Picture do campo
							"" 														,;//	[5]-String contendo a validacao
							"" 														,;//	[6]-Consulta F3
							"" 														,;//	[7]-String contendo a validacao When
							60 														,;//	[8]-Tamanho do MsGet
							.F. 													 ;//	[9]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															 ;
		)

	AADD( aParParamBox 	,{	1														,;// 	[1]-Tipo 1 -> MsGet()
							"Data Processamento até" 								,;//	[2]-Descricao
							CtoD( Space(8) )										,;//	[3]-String contendo o inicializador do campo
							"@D"													,;//	[4]-String contendo a Picture do campo
							"" 														,;//	[5]-String contendo a validacao
							"" 														,;//	[6]-Consulta F3
							"" 														,;//	[7]-String contendo a validacao When
							60 														,;//	[8]-Tamanho do MsGet
							.F. 													 ;//	[9]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															 ;
		)

	//Status Recebimento
	AADD( aParParamBox 	,{	9														,;// 	[1]-Tipo 9 -> Somente uma mensagem, formato de um título
							"Status Recebimento"									,;//	[2]-Texto descritivo
							100														,;//	[3]-Largura do texto
							8														,;//	[4]-Altura do texto
							.T.														,;//	[5]-Valor lógico sendo: .T. => fonte tipo VERDANA e .F. => fonte tipo ARIAL			
						 } 															 ;
		)

	AADD( aParParamBox 	,{	5														,;// 	[1]-Tipo 5 -> Somente CheckBox
							"Sucesso" 												,;//	[2]-Descricao
							.t.														,;//	[3]-Indicador Logico contendo o inicial do Check
							40														,;//	[4]-Tamanho do Radio
							"" 														,;//	[5]-Validacao							
							.F. 													 ;//	[6]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															 ;
		)

	AADD( aParParamBox 	,{	5														,;// 	[1]-Tipo 5 -> Somente CheckBox
							"Falha" 												,;//	[2]-Descricao
							.t.														,;//	[3]-Indicador Logico contendo o inicial do Check
							40														,;//	[4]-Tamanho do Radio
							"" 														,;//	[5]-Validacao							
							.F. 													 ;//	[6]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															 ;
		)
	//-------------------------

	//Status Processamento
	AADD( aParParamBox 	,{	9														,;// 	[1]-Tipo 9 -> Somente uma mensagem, formato de um título
							"Status Processamento"									,;//	[2]-Texto descritivo
							100														,;//	[3]-Largura do texto
							8														,;//	[4]-Altura do texto
							.T.														,;//	[5]-Valor lógico sendo: .T. => fonte tipo VERDANA e .F. => fonte tipo ARIAL			
						 } 															 ;
		)

	AADD( aParParamBox 	,{	5														,;// 	[1]-Tipo 5 -> Somente CheckBox
							"Pendente de Processamento"								,;//	[2]-Descricao
							.t.														,;//	[3]-Indicador Logico contendo o inicial do Check
							100														,;//	[4]-Tamanho do Radio
							"" 														,;//	[5]-Validacao							
							.F. 													 ;//	[6]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															 ;
		)

	AADD( aParParamBox 	,{	5														,;// 	[1]-Tipo 5 -> Somente CheckBox
							"Sucesso" 												,;//	[2]-Descricao
							.t.														,;//	[3]-Indicador Logico contendo o inicial do Check
							100														,;//	[4]-Tamanho do Radio
							"" 														,;//	[5]-Validacao							
							.F. 													 ;//	[6]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															 ;
		)

	AADD( aParParamBox 	,{	5														,;// 	[1]-Tipo 5 -> Somente CheckBox
							"Falha Processamento"									,;//	[2]-Descricao
							.t.														,;//	[3]-Indicador Logico contendo o inicial do Check
							100														,;//	[4]-Tamanho do Radio
							"" 														,;//	[5]-Validacao							
							.F. 													 ;//	[6]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															 ;
		)

	AADD( aParParamBox 	,{	5														,;// 	[1]-Tipo 5 -> Somente CheckBox
							"Falha Recebimento"										,;//	[2]-Descricao
							.t.														,;//	[3]-Indicador Logico contendo o inicial do Check
							100														,;//	[4]-Tamanho do Radio
							"" 														,;//	[5]-Validacao							
							.F. 													 ;//	[6]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															 ;
		)

	AADD( aParParamBox 	,{	5														,;// 	[1]-Tipo 5 -> Somente CheckBox
							"Inativo"												,;//	[2]-Descricao
							.t.														,;//	[3]-Indicador Logico contendo o inicial do Check
							100														,;//	[4]-Tamanho do Radio
							"" 														,;//	[5]-Validacao							
							.F. 													 ;//	[6]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															 ;
		)

	//-------------------------		
	//motivo da operaçao
	AADD( aParParamBox 	,{	9														,;// 	[1]-Tipo 9 -> Somente uma mensagem, formato de um título
							"Motivo da Operação"									,;//	[2]-Texto descritivo
							100														,;//	[3]-Largura do texto
							8														,;//	[4]-Altura do texto
							.T.														,;//	[5]-Valor lógico sendo: .T. => fonte tipo VERDANA e .F. => fonte tipo ARIAL			
						 } 															 ;
		)

	AADD( aParParamBox 	,{	5														,;// 	[1]-Tipo 5 -> Somente CheckBox
							"1-Inclusão"											,;//	[2]-Descricao
							.t.														,;//	[3]-Indicador Logico contendo o inicial do Check
							70														,;//	[4]-Tamanho do Radio
							"" 														,;//	[5]-Validacao							
							.F. 													 ;//	[6]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															 ;
		)

	AADD( aParParamBox 	,{	5														,;// 	[1]-Tipo 5 -> Somente CheckBox
							"2-Cancelamento"										,;//	[2]-Descricao
							.t.														,;//	[3]-Indicador Logico contendo o inicial do Check
							70														,;//	[4]-Tamanho do Radio
							"" 														,;//	[5]-Validacao							
							.F. 													 ;//	[6]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															 ;
		)

	AADD( aParParamBox 	,{	5														,;// 	[1]-Tipo 5 -> Somente CheckBox
							"4-Prorrogação"											,;//	[2]-Descricao
							.t.														,;//	[3]-Indicador Logico contendo o inicial do Check
							70														,;//	[4]-Tamanho do Radio
							"" 														,;//	[5]-Validacao							
							.F. 													 ;//	[6]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															 ;
		)
	//-------------------------		
	AADD( aParParamBox 	,{	1														,;// 	[1]-Tipo 1 -> MsGet()
							"Empresa" 												,;//	[2]-Descricao
							Space( GetSX3Cache( "ZZT_EMP"	,"X3_TAMANHO" ) )		,;//	[3]-String contendo o inicializador do campo
							GetSX3Cache( "ZZT_EMP"			,"X3_PICTURE" )			,;//	[4]-String contendo a Picture do campo
							"" 														,;//	[5]-String contendo a validacao
							"" 														,;//	[6]-Consulta F3
							"" 														,;//	[7]-String contendo a validacao When
							30 														,;//	[8]-Tamanho do MsGet
							.F. 													 ;//	[9]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															 ;
		)

	AADD( aParParamBox 	,{	1														,;// 	[1]-Tipo 1 -> MsGet()
							"Filial" 												,;//	[2]-Descricao
							Space( GetSX3Cache( "ZZT_FIL"	,"X3_TAMANHO" ) )		,;//	[3]-String contendo o inicializador do campo
							GetSX3Cache( "ZZT_FIL"			,"X3_PICTURE" )			,;//	[4]-String contendo a Picture do campo
							"" 														,;//	[5]-String contendo a validacao
							"" 														,;//	[6]-Consulta F3
							"" 														,;//	[7]-String contendo a validacao When
							30 														,;//	[8]-Tamanho do MsGet
							.F. 													 ;//	[9]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															 ;
		)

	AADD( aParParamBox 	,{	1														,;// 	[1]-Tipo 1 -> MsGet()
							"Divisão" 												,;//	[2]-Descricao
							Space( GetSX3Cache( "ZZT_DIVIS"	,"X3_TAMANHO" ) )		,;//	[3]-String contendo o inicializador do campo
							GetSX3Cache( "ZZT_DIVIS"		,"X3_PICTURE" )			,;//	[4]-String contendo a Picture do campo
							"" 														,;//	[5]-String contendo a validacao
							"" 														,;//	[6]-Consulta F3
							"" 														,;//	[7]-String contendo a validacao When
							30 														,;//	[8]-Tamanho do MsGet
							.F. 													 ;//	[9]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															 ;
		)

	AADD( aParParamBox 	,{	1														,;// 	[1]-Tipo 1 -> MsGet()
							"Documento Referência de"								,;//	[2]-Descricao
							Space( GetSX3Cache( "ZZT_NUMDOC","X3_TAMANHO" ) )		,;//	[3]-String contendo o inicializador do campo
							GetSX3Cache( "ZZT_NUMDOC"		,"X3_PICTURE" )			,;//	[4]-String contendo a Picture do campo
							"" 														,;//	[5]-String contendo a validacao
							"" 														,;//	[6]-Consulta F3
							"" 														,;//	[7]-String contendo a validacao When
							80 														,;//	[8]-Tamanho do MsGet
							.F. 													 ;//	[9]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															 ;
		)
	
	AADD( aParParamBox 	,{	1														,;// 	[1]-Tipo 1 -> MsGet()
							"Documento Referência até"								,;//	[2]-Descricao
							Space( GetSX3Cache( "ZZT_NUMDOC","X3_TAMANHO" ) )		,;//	[3]-String contendo o inicializador do campo
							GetSX3Cache( "ZZT_NUMDOC"		,"X3_PICTURE" )			,;//	[4]-String contendo a Picture do campo
							"" 														,;//	[5]-String contendo a validacao
							"" 														,;//	[6]-Consulta F3
							"" 														,;//	[7]-String contendo a validacao When
							80 														,;//	[8]-Tamanho do MsGet
							.F. 													 ;//	[9]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															 ;
		)

	AADD( aParParamBox 	,{	1														,;// 	[1]-Tipo 1 -> MsGet()
							"Tipo Documento"										,;//	[2]-Descricao
							Space( GetSX3Cache( "ZZT_TPDOC"	,"X3_TAMANHO" ) )		,;//	[3]-String contendo o inicializador do campo
							GetSX3Cache( "ZZT_TPDOC"		,"X3_PICTURE" )			,;//	[4]-String contendo a Picture do campo
							"" 														,;//	[5]-String contendo a validacao
							"" 														,;//	[6]-Consulta F3
							"" 														,;//	[7]-String contendo a validacao When
							30 														,;//	[8]-Tamanho do MsGet
							.F. 													 ;//	[9]-Flag .T./.F. Parametro Obrigatorio ?
						 } 															 ;
		)

	If ParamBox(	aParParamBox													,;//01 - < aParametros > - Vetor com as configurações																								
					cTitulo + " - Filtros"											,;//02 - < cTitle >      - Título da janela																								
					@aRetParamBox													,;//03 - < aRet >        - Vetor passador por referencia que contém o retorno dos parâmetros																								
																					,;//04 - < bOk >         - Code block para validar o botão Ok																								
																					,;//05 - < aButtons >    - Vetor com mais botões além dos botões de Ok e Cancel																								
					.t.																,;//06 - < lCentered >   - Centralizar a janela																								
																					,;//07 - < nPosX >       - Se não centralizar janela coordenada X para início																								
																					,;//08 - < nPosY >       - Se não centralizar janela coordenada Y para início																								
																					,;//09 - < oDlgWizard >  - Utiliza o objeto da janela ativa																								
																					,;//10 - < cLoad >       - Nome do perfil se caso for carregar																								
					.f.																,;//11 - < lCanSave >    - Salvar os dados informados nos parâmetros por perfil																								
					.f.	 															 ;//12 - < lUserSave >   - Configuração por usuário																								
				)

		FWMsgRun(	NIL																,; 
					{|oSay| GeraFiltro(aRetParamBox) }								,;
					"Aguarde!"														,; 
					"Filtrando dados selecionados"						 			 ;
				) 		
		
		lRet	:= .t.
	Endif

Return(lRet)
/*/{Protheus.doc} GeraFiltro
			Cria String com os filtros selecionados e Aplica na tabela ZZT

@type       EndPoint
@author     TOTVS
@since      06/12/2025
@version 	12.1.2410
@project	CAOA
/*/
Static Function GeraFiltro(	aFiltros	as array)
	Local cFiltro		as character
	
	cFiltro	:= ""

	//Data Recebimento [Posição 1 e 2]
	if !Empty( aFiltros[01] )
		cFiltro += "ZZT_DATREC >= CtoD('" + DtoC( aFiltros[1] ) + "') .and. "
	Endif

	if !Empty( aFiltros[02] )
		cFiltro += "ZZT_DATREC <=  CtoD('" + DtoC( aFiltros[2] ) + "') .and. "
	Endif
	//--------

	//Data Processamento [Posição 3 e 4]
	if !Empty( aFiltros[03] )
		cFiltro += "ZZT_DATPRC >=  CtoD('" + DtoC( aFiltros[3] ) + "') .and. "
	Endif

	if !Empty( aFiltros[04] )
		cFiltro += "ZZT_DATREC <=  CtoD('" + DtoC( aFiltros[4] ) + "') .and. "
	Endif
	//--------

	//Status Recebimento [Posição 6 e 7]	
	cFiltro += "("	
	
	if aFiltros[06] 		
		cFiltro += "ZZT_STAREC == '1' .or. "		
	Endif
	if aFiltros[07] 
		cFiltro += "ZZT_STAREC == '9' .or. "  
	Endif

	cFiltro	:= Alltrim( cFiltro ) 

	if !aFiltros[06] .and. !aFiltros[07]  
		cFiltro	:= Padr( cFiltro	,Len(cFiltro)-1) 			
	Else

		//retira o ultimo .or.
		cFiltro	:= Padr( cFiltro	,Len(cFiltro)-5) 
		cFiltro += ") .and. "	
		
	Endif

	//Status Processamento [Posição 9, 10, 11, 12, 13]
	cFiltro += "("	
	//PENDENTE
	if aFiltros[09] 		
		cFiltro += "ZZT_STATUS == 'A' .or. ZZT_STATUS == 'E' .or. ZZT_STATUS == 'P' .or."
	Endif
	//SUCESSO
	if aFiltros[10] 
		cFiltro += "ZZT_STAPRC == '1' .or. "  
	Endif
	//FALHA PROCESSAMENTO
	if aFiltros[11] 
		cFiltro += "ZZT_STAPRC == '9' .or. "  
	Endif
	//FALHA RECEBIMENTO
	if aFiltros[12] 
		cFiltro += "ZZT_STAREC == '9' .or. "  
	Endif
	//INATIVO
	if aFiltros[13] 
		cFiltro += "ZZT_STATUS == 'I' .or. "  
	Endif

	cFiltro	:= Alltrim( cFiltro ) 

	if !aFiltros[09] .and. !aFiltros[10] .and. !aFiltros[11] .and. !aFiltros[12] .and. !aFiltros[13]
		cFiltro	:= Padr( cFiltro	,Len(cFiltro)-1) 			
	Else

		//retira o ultimo .or.
		cFiltro	:= Padr( cFiltro	,Len(cFiltro)-5) 
		cFiltro += ") .and. "	
		
	Endif
	//--------

	//Motivo da operação [Posição 15, 16, 17]
	cFiltro += "("	
	if aFiltros[15] 		
		cFiltro += "ZZT_MOTOPE == '1' .or. "		
	Endif
	if aFiltros[16] 
		cFiltro += "ZZT_MOTOPE == '2' .or. "  
	Endif
	if aFiltros[17] 
		cFiltro += "ZZT_MOTOPE == '4' .or. "  
	Endif

	cFiltro	:= Alltrim( cFiltro ) 
	
	if !aFiltros[15] .and. !aFiltros[16] .and. !aFiltros[17]
		cFiltro	:= Padr( cFiltro	,Len(cFiltro)-1) 			
	Else

		//retira o ultimo .or.
		cFiltro	:= Padr( cFiltro	,Len(cFiltro)-5) 
		cFiltro += ") .and. "	
		
	Endif
	//--------
	
	//Empresa [Posição 18]
	if !Empty( aFiltros[18] )
		cFiltro += "ZZT_EMP == '" + aFiltros[18] + "' .and. "
	Endif
	//--------

	//Filial [Posição 19]
	if !Empty( aFiltros[19] )
		cFiltro += "ZZT_FIL == '" + aFiltros[19] + "' .and. "
	Endif
	//--------

	//Divisão [Posição 20]
	if !Empty( aFiltros[20] )
		cFiltro += "ZZT_FIL == '" + aFiltros[20] + "' .and. "
	Endif
	//--------
	
	//Documento Referência [Posição 21 e 22]
	if !Empty( aFiltros[21] )
		cFiltro += "ZZT_NUMDOC >= '" + aFiltros[21] + "' .and. "
	Endif

	if !Empty( aFiltros[22] )
		cFiltro += "ZZT_NUMDOC <= '" + aFiltros[22] + "' .and. "
	Endif
	//--------

	//Tipo Documento [Posição 23]
	if !Empty( aFiltros[23] )
		cFiltro += "ZZT_TPDOC == '" + aFiltros[23] + "' .and. "
	Endif
	//--------

	cFiltro := Alltrim( cFiltro )
	if Substr(cFiltro,Len(cFiltro)-4	) == ".and."
		cFiltro	:= Padr( cFiltro	,Len(cFiltro)-5) 	
	Endif

	If !Empty( cFiltro )
		
		If Select( "ZZT" ) > 0
			ZZT->( dbCloseArea() )		
		Endif

		dbSelectArea("ZZT")	
		ZZT->( dbSetFilter( {|| &(cFiltro)}	,cFiltro ) )

	Endif

	ZZT->( dbGoTop()  	)

Return(.t.)
/*/{Protheus.doc} xCadZZTSch
			Execução via Schedule

@type       User Function [Execução via Schedule]
@author     TOTVS
@since      18/02/2026
@version 	12.1.2410
@project	CAOA
/*/
User Function xCadZZTSch( aParam	as array)
	Local aBanco		as array
	Local aFil			as array
	Local aSM0			as array
	Local aTabSM0		as array
	Local aItensCTB		as array
	Local cAliasZZT     as character
	Local cAliasP45		as character
	Local cArqLog		as character
	Local cDirLog		as character
	Local cFilAtu		as character
	Local cFSOcorAlt	as character
	Local cFSOcorExc	as character
	Local cMsgAux		as character
	Local cMsgErr		as character	
	Local cMsgSoL		as character
	Local cUpdZZT		as character
	Local cUserLoc		as character
	Local cSenhLoc		as character
	Local cProcess  	as character
	Local cTipo     	as character
	Local cChaveP18 	as character
	Local cRetCodUsr    as character
	Local cFilBkp		as character
	Local cEmpProc      as character
	Local cFilProc      as character
	Local cDivProc      as character
	Local nPosFil		as numeric
	Local nHdlError 	as numeric
	Local n_Fil			as numeric
	Local nAttempt      as numeric
	Local nAux			as numeric
	Local dDateLc       as date
	Local lExecuta      as logical
	Local lprocessa     as logical
	
	Default aParam		:= {"01"	,"2010022001"}

	//Garante abertura da filial
	if Select("SX2") == 0

		cUserLoc	:= GetSrvProfString("FS_RPCUSER","")
    	cSenhLoc	:= GetSrvProfString("FS_RPCPASSWORD","")
  
    	RpcSetEnv(aParam[1]	,aParam[2]	,cUserLoc	,cSenhLoc	,"FIN")

	Endif

	//Habilita Semaforo - Bloqueio até finalizar a rotina
    If LockByName("xCadZZT" + cEmpAnt, .T., .F.)

		aSM0 	:= FWLoadSM0( .t. , .f. ) 

		//Para job executar em todas as filiais		
		aFil 				:= LoadFils() 

		For n_Fil := 1 to Len(aFil)

			//Verifica compartilhamento da tabela ZZT [Evitar processamento desnecessário]
			nPosFil 		:= Ascan( aSM0	,{|x| Alltrim(x[2]) == aFil[n_Fil] }	)

			if nPosFil == 0

				cMsgAux := 	FWTimeStamp(2) + " | Filial - " + aFil[n_Fil] + " | [JOB xCadZZTSCH]  "	+ CRLF	+;
							"Filial não localizada "    											+ CRLF  +;
							Replicate( "-"	,50 ) 													+ CRLF						

				cMsgErr	+= 	cMsgAux				

				//Log no console
				fMsgCnsle( cMsgAux  )				

				Loop

			Endif

			cFilAnt 		:= aFil[n_Fil]
			cNumEmp 		:= cEmpAnt + cFilAnt
			aTabSM0		    := {}
			cFilBkp		    := cFilAnt

			//Parametros para query
			cEmpProc := aSM0[nPosFil	,3 ]            //Código da Empresa
			cFilProc := aSM0[nPosFil	,5 ]            //Código da Filial
			cDivProc := Substr(aSM0[nPosFil	,18],11,4)  //Código da Divisao

			aBanco   		:= Separa( SuperGetMV( "ES_BCOADT"	,.F.	,"" )	,";" 	)
			cFSOcorAlt		:= SuperGetMV( "FS_DLRNETM"	,.f.	,"06"					)
			cFSOcorExc		:= SuperGetMV( "FS_DLRNETN"	,.f.	,"02"					)
			cDirLog  		:= SuperGetMv( "MV_LOGDEA"	,.f.	,"DEALERNET/LOG/" 		)
			
			//Filtra tí­tulos pendentes de processamento
			cAliasZZT     	:= GetNextAlias()
			BeginSQL Alias cAliasZZT
				
				SELECT	ZZT_NUMDOC, ZZT_IDLOTE, ZZT_DATA, ZZT_HORA, ZZT_MOTOPE, ZZT.R_E_C_N_O_ AS RECZZT

				FROM %table:ZZT% ZZT

				WHERE	ZZT_FILIAL	= %Exp:cEmpProc% 
					AND ZZT_FIL     = %Exp:cFilProc%
					AND ZZT_DIVIS   = %Exp:cDivProc%
					AND	ZZT_STATUS  = 'A'
					AND	ZZT_STAREC  = '1'
					AND ZZT_STAPRC	= '0'				
					AND	ZZT.%notdel%
									
				UNION ALL
				
				SELECT	ZZT_NUMDOC, ZZT_IDLOTE, ZZT_DATA, ZZT_HORA, ZZT_MOTOPE, ZZT.R_E_C_N_O_ AS RECZZT

				FROM %table:ZZT% ZZT
				
				WHERE	ZZT_FILIAL	= %Exp:cEmpProc% 
					AND ZZT_FIL     = %Exp:cFilProc%
					AND ZZT_DIVIS   = %Exp:cDivProc%
					AND	ZZT_STATUS  = 'P'
					AND	ZZT_STAREC  = '1'
					AND ZZT_STAPRC	= 'Z'           //Aguardando remessa cnab
					AND ZZT_MOTOPE IN ('1','2','4') //prorrogacao e cancelamento em processo                			
					AND	ZZT.%notdel%
				
				ORDER BY ZZT_NUMDOC, ZZT_IDLOTE, ZZT_DATA, ZZT_HORA, ZZT_MOTOPE DESC
								
			EndSQL
				
			While (cAliasZZT)->( !EoF() )

				aTabSM0   := FWLoadSM0()
				nAux	  := 0
				lprocessa := .F.  

				ZZT->( dbGoto( (cAliasZZT)->RECZZT ) ) 

				//Validação da Empresa, Filial e Divisão (CAOA)
				If (nAux      := aScan(aTabSM0,{|x|x[1]==cEmpAnt .And. x[3]==AllTrim(ZZT->ZZT_EMP) .And. x[5]==AllTrim(ZZT->ZZT_FIL) .And. Right(x[18],4)==AllTrim(ZZT->ZZT_DIVIS)})) > 0
					cFilAnt   := aTabSM0[nAux][02]
					cNumEmp   := cEmpAnt + cFilAnt
					lprocessa := .T.
				EndIf

				If lprocessa

					IF Alltrim(ZZT->ZZT_MOTOPE) == "2" 
						lcontinua := fVldOrig(ZZT->ZZT_FILIAL,ZZT->ZZT_IDLOTE,ZZT->ZZT_EMP,ZZT->ZZT_FIL,ZZT->ZZT_DIVIS,ZZT->ZZT_NUMDOC)
					Else
						lcontinua := .T.
					EndiF
					
					IF lcontinua

						cUpdZZT := " UPDATE " + RetSqlName("ZZT") 
						cUpdZZT += " SET ZZT_STATUS = 'P' "
						cUpdZZT += " WHERE R_E_C_N_O_ IN (" + cValToChar(ZZT->(RecNo())) + ")"

						If TCSQLExec(cUpdZZT) >= 0  //SUCESSO Update    

							aItensCTB	:= {}				
							cAliasP45	:= GetNextAlias()
							BeginSQL Alias cAliasP45

								SELECT	P45.R_E_C_N_O_ AS RECP45,
										P45.P45_CGC    AS CGC

								FROM	%table:P45% P45

								WHERE	P45_FILIAL	= %xfilial:P45%
									AND	P45_IDZZT   = %exp:ZZT->ZZT_ID%	
									AND P45_STATUS  NOT IN ('S','E')     //Nao seleciona registros ja processados ou aguardando retorno						
									AND	P45.%notdel%

								ORDER BY P45_TPLIN DESC //inclui primeiro o financeiro depois o contabil
								//ORDER BY P45_DATA, P45_HORA							  

							EndSQL

							Begin Transaction 
								
								IF !Empty(Alltrim((cAliasP45)->CGC))
									cCGC := fGetCli( (cAliasP45)->CGC ) //Posiciona SA1
								Endif

								cRetCodUsr      := SuperGetMV( "FS_DLRNETU" ,.F.    ,"000000")
								cProcess        := "01" //CONTAS A RECEBER
								cTipo           := iif( ZZT->ZZT_MOTOPE == "1"   ,"1"   ,"2" )
								cChaveP18       := FWxFilial("P18") + cRetCodUsr + cProcess + cTipo

								P18->( dbSetOrder(2))   //P18_FILIAL+P18_USUARIO+P18_PROCES+P18_TIPO
								if P18->( msSeek( cChaveP18 ) ) 

									cLoteCTB    := P18->P18_LOTE

									Do While (cAliasP45)->( !EoF() )
															
										//GERAÇÃO DE TÍTULOS SE1												
										P45->(DbGoTo(  (cAliasP45)->RECP45 ) )	

										aRet 	:= U_xPrcZ07( .T.	,aBanco	,cFSOcorAlt	,cFSOcorExc	,aItensCTB )
										
										dDateLc := P45->P45_DATA 

										if !aRet[1]	//Falha no processamento

											//LOG
											fMsgCnsle( aRet[2] )
											cMsgErr	+= 	FWTimeStamp(2) + "- " + aRet[2] + CRLF + Replicate( "-"	,50 ) 												+ CRLF								
											//----

											Disarmtransaction()						
											Exit
										Endif

										(cAliasP45)->( dbSkip() )
									Enddo
								Else

									cMsgRet     := 	"Falha na execução dos lançamentos contábeis"    + CRLF +;
													"Lote Contábil não localizado"                   + CRLF +;
													"Usuário - " + RetCodUsr()                       + CRLF +;
													"Tipo - Contas a Receber " + iif( ZZT->ZZT_MOTOPE == "1" ,"INCLUSÃO"   ,"CANCELAMENTO" )

									aAdd( aRet	,.F.		)
									aAdd( aRet	,cMsgRet	)	
									aAdd( aRet	,""			)

								Endif

							End Transaction

								(cAliasP45)->( dbCloseArea() )

								if aRet[1] 

									cMsgAux	:= aRet[2]
									if Len(aItensCTB)	> 0 
										aRet	:= U_F0162921( 1	,aItensCTB	,cLoteCTB, dDateLc ) //Se gera contabil executa msExecAuto CTBA102
									Else
										
										aAdd(aRet	,"")

										if AllTrim(ZZT->ZZT_MOTOPE)     == "1"  //inclusao
											cMotope := "I" 
										elseif Alltrim(ZZT->ZZT_MOTOPE) == "2"  //cancelamento
											cMotope := "C"    
										elseif Alltrim(ZZT->ZZT_MOTOPE) == "4"  //prorrogacao
											cMotope := "P"  
										else
											cMotope := ""
										Endif

										cRetID := IIF(!Empty(ZZT->ZZT_IDRET), ZZT->ZZT_IDRET, U_F0162922( 1 , cMotope ) )
									Endif

									aRet[2] := cMsgAux + CRLF + "|Msg CTB" + CRLF + aRet[2]
										
									if aRet[1]	

										If Len(aRet[3]) > 0	
											aAdd(aRet	,aRet[3])
										Else
											aAdd(aRet	,cRetID)
										Endif
									Else			
										Disarmtransaction()					
									Endif

								Endif

								//Atualiza Status ZZT 
								U_F01DealB( aRet )	//Atualiza Status

								//INICIO - Retorno imediato para o Dealernet - ID 000802
								
								If Alltrim(ZZT->ZZT_STATUS) <> "P" //Nao retorna se tiver itens pendentes de processamento

									nAttempt := 0
									lExecuta := .F.

									While !lExecuta .and. nAttempt <= 10

										nAttempt++
										lExecuta	:= U_fGetSemaforo("U_J0170020")

										If lExecuta
											
											aParam  := {cEmpAnt,cFilAnt}
											aRecSel := {ZZT->(RecNo())}	

											StartJob("U_J0170020",getenvserver(),.T.,aParam,aRecSel) 				

										Else
											Sleep(3000) //Aguarda 3 Segundos para proxima tentativa
										Endif
									EndDo
								Endif
								//FIM - Retorno imediato para o Dealernet - ID 000802
														
							Else	//FALHA Update

								cMsgAux := 	FWTimeStamp(2) + " | Filial - " + cFilAtu + " | [JOB xCadZZTSCH]  "	+ CRLF	+;
											"Falha na execução do Update da tabela P45 "    					+ CRLF  +;
											"Retorno SQL "                                  					+ CRLF  +;
											TCSQLError() 														+ CRLF	+;
											"//---"	 															+ CRLF

								cMsgErr	+= 	cMsgAux				

								//Log no console
								fMsgCnsle( cMsgAux + CRLF + cMsgSol )				

							EndIf
						Else
							//Grava log de documento de origem nao encontrado						
							RecLock( "ZZT"	,.f. )
								ZZT->ZZT_STATUS := "9"
								ZZT->ZZT_STAPRC := "9"
								ZZT->ZZT_MSGPRC	:= FWTimeStamp(2) + " | Filial - " + cFilAtu + " | [JOB xCadZZTSCH]  "	                        + CRLF	+;
												"Falha no processamento: Não foi encontrado na tabela muro o documento de inclusão/origem "     +        ;
												"referente ao este cancelamento, documento: "+ AllTrim(ZZT->ZZT_NUMDOC)                         + CRLF

							ZZT->( msUnLock() )

							cMsgAux := 	FWTimeStamp(2) + " | Filial - " + cFilAtu + " | [JOB xCadZZTSCH]  "	                         + CRLF	+;
										"Falha no processamento: Não foi encontrado na tabela muro o documento de inclusão/origem "  + CRLF +;  
										"referente ao este cancelamento, documento: "+ AllTrim(ZZT->ZZT_NUMDOC)                      + CRLF +;								
										"//---"	 															                         + CRLF 

							cMsgErr	+= 	cMsgAux				

							//Log no console
							fMsgCnsle( cMsgAux + CRLF + cMsgSol )	

						Endif
					Else

						RecLock( "ZZT"	,.f. )
							ZZT->ZZT_MSGPRC	:= FWTimeStamp(2) + " | Filial - " + cFilAtu + " | [JOB xCadZZTSCH]  "	                        + CRLF	+;
												"Documento não processado - Inconsistencia de filial: "				+ CRLF 	+;
												"A Filial do documento não foi encontrado no cadastro de empresa"   + CRLF 	+;
												Replicate( "-"	,50 ) 												+ CRLF

						ZZT->( msUnLock() )
			
						cMsgErr +=  FWTimeStamp(2) + " | Filial - " + cFilAtu + " | [JOB xCadZZTSCH]  "	+ CRLF	+;
									"Documento não processado - Inconsistencia de filial: "				+ CRLF 	+;
									"A Filial do documento não foi encontrado no cadastro de empresa"   + CRLF 	+;
									Replicate( "-"	,50 ) 												+ CRLF

									//Log no console
									fMsgCnsle( cMsgErr )
					Endif

				(cAliasZZT)->( dbSkip() )
			EndDo		

			cFilAnt := cFilBkp
			cNumEmp := cEmpAnt + cFilAnt
		Next
			
		(cAliasZZT)->( dbCloseArea() )				

		if !Empty( cMsgErr )

			cArqLog		:= 	GetSrvProfString( "StartPath"	,"" ) + cDirLog + ;
							DtoS( date() ) + StrTran( time()	,":"	,"" ) + "LOG_XCADZZTSCH.TXT"	

			nHdlError 	:= FCreate( cArqLog, 0 )

			if nHdlError > 0
				FWrite( nHdlError	,cMsgErr	)
				FClose( nHdlError 				)
			Endif

		Endif
	Else
        fMsgCnsle("Bloqueio de Semaforo.")
    EndIf

   	//Libera Semaforo - Desbloqueio da rotina
    UnLockByName("xCadZZT" + cEmpAnt, .T., .F.)

Return(Nil)
/*/{Protheus.doc} fMsgCnsle            
            Imprime mensagem no console
            
@author     Alexandre Caetano 
@since      18/12/2025
@paran      ctxt    ,character  ,Texto que será impresso em console
@version    12.1.2410
/*/
Static function fMsgCnsle( ctxt as character )
    Default ctxt := ""

   Conout( FWTimeStamp(2) + ctxt )

Return(Nil)
/*/{Protheus.doc} F01DealI            
            Inativar Integração
            
@author     Alexandre Caetano 
@since      11/03/2026
@paran      
@version    12.1.2410
/*/
User Function F01DealI()
	Local cAliasP45	as character		
	Local cMsgRet	as character					
	Local lDisarm	as logical	
	Local nLinP45	as numeric	

	cMsgRet			:= "Atenção! Cenário atual não permite esta ação " + CRLF + CRLF
	lDisarm			:= .f.
	nLinP45			:= 0 

	If MsgYesNo(	"Confirma INATIVAÇÃO desta integração?"						+ CRLF 	+;
				 	"Esta ação encerrará a integração!"					+ CRLF	+ CRLF 	+;
					"Atenção!!! " 												+ CRLF 	+;
					"Após a INATIVAÇÃO não será possível relizar nenhuma ação" 			 ;
			   )
			
		cAliasP45	:= GetNextAlias()

		BeginSQL Alias cAliasP45
			SELECT 	P45.R_E_C_N_O_ AS RECP45
			FROM 	%table:P45% P45
			WHERE 	P45_IDZZT = %exp:ZZT->ZZT_ID%				
				AND	P45.%notdel%
		EndSQL

		Do While (cAliasP45)->( !EoF() )

			P45->( dbGoTo( (cAliasP45)->RECP45 ) )
			nLinP45	++

			RecLock( "P45"	,.f.)
				P45->P45_STATUS	:= "I"
				P45->P45_STAPRC	:= "I"
				P45->P45_DATPRC	:= date()
				P45->P45_HORPRC	:= time()
				P45->P45_MSGPRC := P45->P45_MSGPRC + U_F01DealE( ""	,""	,"xCadZZT"	,""	,.f.) + " - Atualização de Status [" + Alltrim(cUserName) + "]"
			P45->( msUnLock() )
			
			cMsgRet	+= "Linha[" + cValtoChar(nLinP45) + "] - Status atual - AGUARDANDO PROCESSAMENTO" +  CRLF				

			(cAliasP45)->( dbSkip() )
		Enddo

		(cAliasP45)->( dbCloseArea() )

		RecLock( "ZZT"	,.f. )
			ZZT->ZZT_STATUS := "I"
			ZZT->ZZT_STAPRC := "I"
			ZZT->ZZT_MSGPRC	:= ZZT->ZZT_MSGPRC 	+ U_F01DealE( ""	,""	,"xCadZZT"	,""	,.f.) + cMsgRet + " [" + Alltrim(cUserName) + "]"
			ZZT->ZZT_LOG	:= ZZT->ZZT_LOG		+ U_F01DealE( ""	,""	,"xCadZZT"	,""	,.f.) + cMsgRet + " [" + Alltrim(cUserName) + "]"
		ZZT->( msUnLock() )

		cMsgRet	+= "Sucesso! Integraçao INATIVADA - Documento - " + ZZT->ZZT_NUMDOC
	Endif

Return(.T.)
/*/{Protheus.doc} fGetCli            
            Localiza Cliente e posiciona SA1
            
@author     Alexandre Caetano 
@since      26/03/2026
@paran      
@version    12.1.2410
/*/
Static Function fGetCli(	cCGC	as character )
	Local cAliasSA1	as character

	cAliasSA1		:= GetNextAlias()
	BeginSQL Alias cAliasSA1

		SELECT 	SA1.R_E_C_N_O_ AS RECSA1

		FROM 	%table:SA1% SA1

		WHERE 	A1_FILIAL = %xfilial:SA1%
			AND	(		(A1_CGC 		= %exp:cCGC% AND A1_EST <> 'EX' )
					OR	(A1_PFISICA 	= %exp:cCGC% AND A1_EST = 'EX' )
				)
			AND	SA1.%notdel%

	EndSQL
	
	SA1->( dbGoTo((cAliasSA1)->RECSA1 ) )
	cCGC	:= SA1->A1_CGC

	(cAliasSA1)->( dbCloseArea() )

Return( cCGC )


/*/{Protheus.doc} fGetSemaforo            
    
	Função para verificar se existe concorrencia na execucao de rotinas
            
@author     Gilvan Reis 
@since      11/08/2026
@paran      
@version    12.1.2410
/*/
User Function fGetSemaforo(cRotina)

	Local nID	:= ThreadID()
	Local aInfo := GetUserInfoArray()
	Local lRet	:= .F.

	If aScan(aInfo,{|x|  (cRotina $ AllTrim(x[11]) .or. cRotina == AllTrim(x[5])) .and. x[3] <> nID}) == 0
		lRet := .T.
	EndIf

Return(lRet)

/*/{Protheus.doc} fVldOrig            
    
	Para documento de cancelamento valida se existe a nota de origem.
            
@author     Gilvan Reis 
@since      02/09/2026
@paran      
@version    12.1.2410
/*/
Static Function fVldOrig(_FILIAL,_IDLOTE,_EMP,_FIL,_DIVIS,_NUMDOC)

	Local cAliasORG	:= GetNextAlias()
	Local lRet      := .F.

	BeginSQL Alias cAliasORG

		SELECT COUNT(*) AS ORIG
		FROM %table:ZZT% ZZT

		WHERE ZZT.ZZT_FILIAL = %Exp:_FILIAL%
		  AND ZZT.ZZT_IDLOTE = %Exp:_IDLOTE%
		  AND ZZT.ZZT_EMP    = %Exp:_EMP%
		  AND ZZT.ZZT_FIL    = %Exp:_FIL%
		  AND ZZT.ZZT_DIVIS  = %Exp:_DIVIS%
		  AND ZZT.ZZT_NUMDOC = %Exp:_NUMDOC%
		  AND ZZT.ZZT_MOTOPE = '1'
	EndSQL

	If (cAliasORG)->(!EoF())
		IF (cAliasORG)->ORIG > 0
			lRet := .T.
		Endif
	Endif

	(cAliasORG)->(DbCloseArea())

Return lRet

/*/{Protheus.doc} fWaitRem            
    
  Reavalia se tem algum item aguardando remessa de cnab e atualiza a cabecalho ZZT
            
@author     Gilvan Reis 
@since      21/09/2026
@paran      
@version    12.1.2410
/*/
Static Function fWaitRem(IDZZT)

	Local lRet      := .F.
	Local cAliasRem	:= GetNextAlias()

	BeginSQL Alias cAliasRem

		SELECT 	P45.R_E_C_N_O_ AS RECP45	,SE1.R_E_C_N_O_ AS RECSE1

		FROM 	%table:P45% P45

		LEFT JOIN	%table:SE1%	SE1 ON 	( E1_FILIAL	= %xFilial:SE1%
								    AND	  E1_XIDP45	= P45_ID
									AND   SE1.%notdel% )			

		WHERE	P45_FILIAL 	= %xFilial:P45%
			AND P45_IDZZT   = %exp:IDZZT%
			AND P45.%notdel%
	EndSQL
		
	Do While (cAliasRem)->( !EoF() )
			
		P45->( dbGoTo( (cAliasRem)->RECP45 ) )

		IF AllTrim(P45->P45_STATUS) == "Z"
			lRet := .T.
			Exit
		Endif

		(cAliasRem)->( dbSkip() )

	EndDo

	(cAliasRem)->( dbCloseArea() )	

Return lRet
