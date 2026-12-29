#Include "TOTVS.CH"
#Include "FwMVCDef.ch"


/*/{Protheus.doc} 
Monitor Integração DealerNet - Contabil Out
@type 	static function
@author Plinio Ribeiro 
@since 	05/06/2026
@return Nil
/*/
User Function xCadP10()

	Local oBrowse	:= FWMBrowse():New()

	Private cTitulo	:= "Integração DealerNet Movimentos Contábeis"

	oBrowse:SetAlias("P10")
	oBrowse:SetDescription(cTitulo)
    oBrowse:SetMenuDef("xCadP10")
    oBrowse:SetMainProc("xCadP10")

    oBrowse:SetSeeAll(.T.)
    oBrowse:SetUseFilter(.T.)
    oBrowse:SetIgnoreARotina(.T.)
    oBrowse:SetLocate()
    oBrowse:DisableReport()
    oBrowse:DisableDetails()
    oBrowse:ForceQuitButton()

	oBrowse:AddLegend( "P10->P10_STAREC == '1'"		,"BR_VERDE"		,"Recebido com Sucesso" 	,"1")
	oBrowse:AddLegend( "P10->P10_STAREC == '9'"		,"BR_VERMELHO"	,"Falha no Recebimento"		,"1")

	oBrowse:AddLegend( "P10->P10_STATUS == '1'"		,"BR_BRANCO"	,"Aguardando Processamento"	,"2")
	oBrowse:AddLegend( "P10->P10_STATUS == '0'"		,"BR_LARANJA"	,"Em Processamento"			,"2")
	oBrowse:AddLegend( "P10->P10_STATUS $ '23'"		,"BR_VERDE"		,"Enviado com Sucesso" 		,"2")
//	oBrowse:AddLegend( "P10->P10_STATUS == '2'"		,"BR_AZUL"		,"Envio do Sincronismo"		,"2")
//	oBrowse:AddLegend( "P10->P10_STATUS == '3'"		,"BR_VERDE"		,"Envio da Liquidação"		,"2")
	oBrowse:AddLegend( "P10->P10_STATUS == '4'"		,"BR_VERMELHO"	,"Falha no Envio DealerNet"	,"2")
	oBrowse:AddLegend( "P10->P10_STATUS == '5'"		,"BR_AMARELO"	,"Falha no Processamento"	,"2")
	oBrowse:AddLegend( "P10->P10_STATUS == '9'"		,"BR_CANCEL"	,"Processamento Cancelado"	,"2")

	oBrowse:Activate()

Return Nil


/*/{Protheus.doc} MenuDef
Monta o menu do browse da rotina.
@type 	staticfunction
@author Plinio Ribeiro 
@since 	05/06/2026
@return array, botões da rotina
/*/
Static Function MenuDef()

	Local aRot := {}

	//Adicionando opções
	ADD OPTION aRot TITLE 'Visualizar'				ACTION 'VIEWDEF.XCADP10'	OPERATION MODEL_OPERATION_VIEW 		ACCESS 0 
	ADD OPTION aRot TITLE 'Vis. Por Processo'   	ACTION 'u_xVisP10'			OPERATION MODEL_OPERATION_UPDATE 	ACCESS 0	
	ADD OPTION aRot TITLE 'Cancelar Integração'    	ACTION 'u_xCanP10'			OPERATION MODEL_OPERATION_UPDATE 	ACCESS 0
//	ADD OPTION aRot TITLE 'Excluir Integração'	ACTION 'VIEWDEF.XCADP10'	OPERATION MODEL_OPERATION_DELETE	ACCESS 0 

Return( aRot )


/*/{Protheus.doc} ModelDef
Monta o Model da tela.
@type 	static function
@author Plinio Ribeiro 
@since 	05/06/2026
@return object, objeto da classe MPFormModel
/*/
Static Function ModelDef()

	Local oModel 	:= MPFormModel():New("MXCADP10",/*bPre*/, /*bPos*/,/*bCommit*/,/*bCancel*/)
	Local oStP10	:= FWFormStruct(1,"P10")
	Local oStP11	:= FWFormStruct(1,"P11")

	oModel:SetDescription(cTitulo)

	oModel:AddFields("FORMP10",/*cOwner*/,oStP10)
	oModel:AddGrid("GRIDP11","FORMP10",oStP11) 

	oModel:SetRelation("GRIDP11",{{"P11_FILIAL","xFilial('P11')"},{"P11_IDP10","P10_ID"}},P11->(IndexKey(2)))

	oModel:SetPrimaryKey({})

Return( oModel )


/*/{Protheus.doc} ViewDef
Monta a View da rotina.
@type 	static function
@author Plinio Ribeiro 
@since 	05/06/2026
@return object, objeto da classe FWFormView
/*/
Static Function ViewDef()

	Local aFields	:=	{	"P10_FILIAL",	;
							"P10_IDLOTE",	;
							"P10_EMP",		;
							"P10_DIVIS",	;
							"P10_FIL",		;
							"P10_NUMDOC",	;
							"P10_TPDOC",	;
							"P10_DATA",		;
							"P10_HORA",		;
							"P10_DTLANC",	;
							"P10_HIST",		;
							"P10_HIST1",	;
							"P10_HIST2",	;
							"P10_MOTOPR",	;
							"P10_CGC",		;
							"P10_ID",		;
							"P10_MSGULT",	;
							"P10_MSGPRC",	;
							"P10_MSGREC",	;
							"P10_DATREC",	;
							"P10_HORREC",	;
							"P10_STAREC",	;
							"P10_STATUS"	}

	Local aFldP11	:=	{	"P11_EMP",		;
							"P11_DIVIS",	;
							"P11_FIL",		;
							"P11_DATA",		;
							"P11_TPDOC",	;
							"P11_DTLANC",	;
							"P11_NUMDOC",	;
							"P11_HIST1",	;
							"P11_HIST2",	;
							"P11_CGC",		;
							"P11_TXTDOC",	;
							"P11_MOTOPE",	;
							"P11_CODTOT",	;
							"P11_LOG",		;
							"P11_DATREC",	;
							"P11_HORREC",	;
							"P11_MSGREC",	;
							"P11_DATPRC",	;
							"P11_HORPRC",	;
							"P11_MSGPRC"	}

	Local oModel	:= FWLoadModel("XCADP10")
	Local oStP10	:= FWFormStruct(2,"P10",{|cCampo|aScan(aFields,AllTrim(cCampo))>0})
	Local oStP11	:= FWFormStruct(2,"P11",{|cCampo|aScan(aFldP11,AllTrim(cCampo))=0},.F.,.F.,.T.)
	Local oView		:= FWFormView():New()

	oView:SetModel(oModel)

	oView:AddField("VIEW_P10", oStP10, "FORMP10")
	oView:AddGrid ("VIEW_P11", oStP11, "GRIDP11")

	oView:CreateHorizontalBox("TELA_P10",60)
	oView:CreateHorizontalBox("TELA_P11",40)

	oView:SetOwnerView("VIEW_P10","TELA_P10")
	oView:SetOwnerView("VIEW_P11","TELA_P11")

	oView:EnableTitleView('VIEW_P10', cTitulo )

	oView:SetCloseOnOk({||.T.})

Return( oView )


/*/{Protheus.doc} xVisP10			
@type 	static function
@author Plinio Ribeiro 
@since 	05/06/2026
@return Nil
/*/
User Function xVisP10()

	Local aCoors    	:= FwGetDialogSize()
	Local nI			:= 0

	Local oDlgVP10    	As Object
	Local oFwLayer		As Object
	Local oButton1		As Object
	Local oButton2		As Object
	Local oButton3		As Object
	Local oButton4		As Object
	Local oHeader_E		As Object
	Local oHeader_D		As Object

	Private aDados   	:= {}
	Private nLinePos   	:= 1

	Private oFwBrwMaster	As Object
	Private oFwBrwDetail	As Object

	MsAguarde({|| aDados := MontaDados()}, "Filtrando Dados", "Aguarde...") 

	If Empty(aDados)
		Alert("Não existem dados para o CNPJ ou CPF informado")
		Return
	EndIf

	oDlgVP10 := TDialog():New(aCoors[1],aCoors[2],aCoors[3],aCoors[4],,,,,,,,,,.T.)

	oFwLayer := FwLayer():New()

	oFwLayer:init(oDlgVP10,.F.)

	oFWLayer:addLine("HEADER", 30, .F.)

	oFWLayer:addCollumn( "ESQUERDA"	,080	,.T.	,"HEADER" )
	oFWLayer:addCollumn( "DIREITA"	,020	,.T.	,"HEADER" )

	oFWLayer:addWindow( "ESQUERDA"	,"WINH01"	,"Processos"			,100,.F.,.T.,{||},"HEADER", )
	oFWLayer:addWindow( "DIREITA"	,"WINH02"	,"Ações"				,100,.F.,.T.,{||},"HEADER", )

	oHeader_E  	:= oFWLayer:getWinPanel( "ESQUERDA"	,"WINH01"	,"HEADER" ) 
	oHeader_D  	:= oFWLayer:getWinPanel( "DIREITA"	,"WINH02"	,"HEADER" ) 

	//--------------------------------------------------------------------------------------
	
	If !FwIsInCallStack("U_F0110910")
	oButton1 := TButton():New( 002,002,	"Processar Todos"	,oHeader_D	,{|| Processar()	}	,60,10,,,.F.,.T.,.F.,,.F.,,,.F. )
	EndIf
	oButton2 := TButton():New( 017,002, "Analisar Envios"	,oHeader_D	,{|| AnalisEnv()	}	,60,10,,,.F.,.T.,.F.,,.F.,,,.F. )
	oButton3 := TButton():New( 032,002, "Reenviar ID"	    ,oHeader_D	,{|| U_xEnvP10()	}	,60,10,,,.F.,.T.,.F.,,.F.,,,.F. )
	oButton4 := TButton():New( 047,002,	"Sair"				,oHeader_D	,{|| oDlgVP10:End()	}	,60,10,,,.F.,.T.,.F.,,.F.,,,.F. )

	oFWLayer:addLine( "CORPO"	,070	,.F.			 )
	oFWLayer:addCollumn( "ALL"	,100	,.T.	,"CORPO" )	

	oFWLayer:addWindow( "ALL"	,"WIND01"	,"Dados"	,100,.F.,.T.,{||},"CORPO", ) 	
	oBody_E := oFWLayer:getWinPanel("ALL"	,"WIND01"	,"CORPO" ) 

	//--------------------------------------------------------------------------------------

	oFwBrwMaster := FWBrowse():New(oHeader_E)
	oFwBrwMaster:DisableFilter()
	oFwBrwMaster:DisableConfig()
	oFwBrwMaster:DisableReport()
	oFwBrwMaster:DisableSeek()
	oFwBrwMaster:DisableSaveConfig()

	oFwBrwMaster:SetDataArrayoBrowse()  //Define utilização de array

	oFwBrwMaster:SetArray(aDados)

	fMontaHead("MASTER")

	oFwBrwDetail := FWBrowse():New(oBody_E)
	oFwBrwDetail:DisableFilter()
	oFwBrwDetail:DisableConfig()
	oFwBrwDetail:DisableReport()
	oFwBrwDetail:DisableSeek()
	oFwBrwDetail:DisableSaveConfig()

	oFwBrwDetail:SetDataArrayoBrowse()  //Define utilização de array

	oFwBrwDetail:SetArray(aDados[nLinePos][9])

	//P11_STAREC
	If (nI := Len(aDados[nLinePos][9][1]) - 1) > 0
		oFwBrwDetail:AddLegend( {||aDados[nLinePos][9][oFwBrwDetail:nAt][nI] == '1' }	,"BR_BRANCO"	,"Não Enviado" 				,"1")
		oFwBrwDetail:AddLegend( {||aDados[nLinePos][9][oFwBrwDetail:nAt][nI] $ '23' } 	,"BR_VERDE"		,"Enviado com Sucesso" 		,"1")
	//	oFwBrwDetail:AddLegend( {||aDados[nLinePos][9][oFwBrwDetail:nAt][nI] == '2' } 	,"BR_AZUL"		,"Envio do Sincronismo"		,"1")
	//	oFwBrwDetail:AddLegend( {||aDados[nLinePos][9][oFwBrwDetail:nAt][nI] == '3' } 	,"BR_VERDE"		,"Envio da Liquidação"		,"1")
		oFwBrwDetail:AddLegend( {||aDados[nLinePos][9][oFwBrwDetail:nAt][nI] == '4' } 	,"BR_VERMELHO"	,"Falha no Envio DealerNet"	,"1")
		oFwBrwDetail:AddLegend( {||aDados[nLinePos][9][oFwBrwDetail:nAt][nI] == '9' } 	,"BR_CANCEL"	,"Envio Cancelado"			,"1")
	EndIf

	//P11_STATUS
	oFwBrwDetail:AddLegend( {|| aTail(aDados[nLinePos][9][oFwBrwDetail:nAt]) == '1'	} 	,"BR_BRANCO"	,"Aguardando Processamento"	,"2")
	oFwBrwDetail:AddLegend( {|| aTail(aDados[nLinePos][9][oFwBrwDetail:nAt]) == '2' } 	,"BR_LARANJA"	,"Em Processamento" 		,"2")
	oFwBrwDetail:AddLegend( {|| aTail(aDados[nLinePos][9][oFwBrwDetail:nAt]) == '3' } 	,"BR_VERDE"		,"Processado com Sucesso"	,"2")
	oFwBrwDetail:AddLegend( {|| aTail(aDados[nLinePos][9][oFwBrwDetail:nAt]) == '4' } 	,"BR_VERMELHO"	,"Erro no Processamento" 	,"2")
	oFwBrwDetail:AddLegend( {|| aTail(aDados[nLinePos][9][oFwBrwDetail:nAt]) == '5' } 	,"BR_CANCEL"	,"Processamento Cancelado"	,"2")

	fMontaHead("DETAIL")

	oFwBrwMaster:SetChange( {|| nLinePos := oFwBrwMaster:nAt, oFwBrwDetail:SetArray(aDados[nLinePos][9]), oFwBrwDetail:Refresh() } ) 

	oFwBrwDetail:Activate()
	oFwBrwMaster:Activate()
	oDlgVP10:Activate(,,,.T.)

Return


/*/{Protheus.doc} MontaDados
Monta dados que vai exibir na tela
@type 	static function
@author Plinio Ribeiro 
@since 	05/06/2026
/*/
Static Function MontaDados()

	Local aRet		As Array
	Local cAlias	As Character
	Local cQuery	As Character

	aRet := {{P10->P10_EMP,P10->P10_DIVIS,P10->P10_FIL,P10->P10_DATA,P10->P10_NUMDOC,P10->P10_TPDOC,IIf(AllTrim(P10->P10_MOTOPR)=="1","Inclusão","Cancelamento"),0,{}}}

	cQuery 	:= "SELECT R_E_C_N_O_ AS P11_RECNO FROM " + RetSqlName("P11") + " "
	cQuery 	+= "WHERE D_E_L_E_T_ = ? AND P11_FILIAL = ? AND P11_IDP10 = ? "

	cAlias  := MPSysOpenQuery(ChangeQuery(cQuery),,,,{' ',xFilial('P11'),P10->P10_ID})

	While (cAlias)->(!Eof())

		P11->(DbGoTo((cAlias)->P11_RECNO))

		aAdd(aRet[1][9]	,	{	P10->P10_EMP,							;	//01
								P10->P10_DIVIS,							;	//02
								P11->P11_CTBRAZ,						;	//03
								P11->P11_CUSTO, 						;	//04
								P11->P11_CUSTOL,						;	//05
								P11->P11_NUMATR,						;	//06
								P10->P10_TPDOC,							;	//07
								P10->P10_DTLANC,						;	//08
								P10->P10_NUMDOC,						;	//09
								P11->P11_ITECTB,						;	//10
								P11->P11_VLRPAG,						;	//11
								P11->(Recno()),							;	//12
								P11->P11_STAREC,        				;	//13
								P11->P11_STATUS							;	//14
							}	)

		If P11->P11_VLRPAG > 0
			aRet[1][8] += P11->P11_VLRPAG
		EndIf

		(cAlias)->(DbSkip())

	End

	(cAlias)->(DbCloseArea())

Return aRet


/*/{Protheus.doc} 
Cria as colunas Header do Browse - Array
@type 	static function
@author Plinio Ribeiro 
@since 	05/06/2026
/*/
Static Function fMontaHead(cOption)

	Local aFields		As Array
	Local aStruct		As Array
	Local cTitulo		As Character
	Local cCdblok		As Character
	Local cChange		As Character
	Local nAlinha		As Numeric
	Local nI			As Numeric

	Local oBrowse		As Object

	If cOption = "MASTER"	
		aFields := {"P10_EMP","P10_DIVIS","P10_FIL","P10_DATA","P10_NUMDOC","P10_TPDOC","P10_MOTOPR","P11_VLRPAG"}
		cChange := "aDados[oFwBrwMaster:nAt]"
		oBrowse := oFwBrwMaster
	ElseIf cOption = "DETAIL"
		aFields := {"P10_EMP","P10_DIVIS","P11_CTBRAZ","P11_CUSTO","P11_CUSTOL","P11_NUMATR","P10_TPDOC","P10_DTLANC","P10_NUMDOC","P11_ITECTB","P11_VLRPAG"}
		cChange := "aDados[nLinePos][9][oFwBrwDetail:nAt]"
		oBrowse := oFwBrwDetail
	ElseIf cOption == "HIST"
		aFields := {"P10_EMP","P10_DIVIS","P11_CTBRAZ","P11_CUSTO","P11_CUSTOL","P11_NUMATR","P10_TPDOC","P10_DTLANC","P10_NUMDOC","P11_ITECTB","P11_VLRPAG"}
		cChange := "aHistReg[oFwBrwHist:nAt]"
		oBrowse := oFwBrwHist
	Else
		Return
	EndIf

	If oBrowse <> Nil

		For nI := 1 To Len(aFields)

			If !Empty(aStruct := FWSX3Util():GetFieldStruct(aFields[nI]))

				If aFields[nI] == "P10_MOTOPR" .And. cOption == "MASTER"
					aStruct[3] := 15
				EndIf

				If aFields[nI] == "P11_VLRPAG" .And. cOption == "MASTER"
					cTitulo := "Total"
				Else
					cTitulo := AllTrim(GetSX3Cache(aFields[nI],"X3_TITULO"))
				EndIf

				cCdblok := "{||" + cChange + "[" + cValToChar(nI) + "]}"
				
				nAlinha := IIf(aStruct[2]=="D",0,IIf(aStruct[2]=="N",2,1))

				oBrowse:AddColumn( 	{	;
										cTitulo,;					// [n][01] Título da coluna
										&(cCdblok),; 				// [n][02] Code-Block de carga dos dados
										aStruct[2],;				// [n][03] Tipo de dados
										AllTrim(aStruct[5]),;		// [n][04] Máscara
										nAlinha,;                   // [n][05] Alinhamento (0=Centralizado, 1=Esquerda ou 2=Direita)
										aStruct[3],;				// [n][06] Tamanho
										aStruct[4],;				// [n][07] Decimal
										.T.,;                       // [n][08] Indica se permite a edição
										{|| },;                     // [n][09] Code-Block de validação da coluna após a edição
										.F.,;                       // [n][10] Indica se exibe imagem
										Nil,;                       // [n][11] Code-Block de execução do duplo clique
										"__ReadVar",;               // [n][12] Variável a ser utilizada na edição (ReadVar)
										{|| AlwaysTrue()},;      	// [n][13] Code-Block de execução do clique no header
										.F.,;                       // [n][14] Indica se a coluna está deletada
										.F.,;                       // [n][15] Indica se a coluna será exibida nos detalhes do Browse
										{},;                        // [n][16] Opções de carga dos dados (Ex: 1=Sim, 2=Não)
										"ID"+cValToChar(nI),;   	// [n][17] Id da coluna
										.F.;						// [n][18] Indica se a coluna é virtual	
									}	)
			
			EndIf

		Next

	EndIf

Return


/*/{Protheus.doc} Processar
Processamento manual da Integração DealerNet - Contas a Pagar
@author Plinio Ribeiro 
@since 	05/06/2026
/*/
Static Function Processar()

	Local aRet		As Array
	Local cMsg		As Character
	Local nX 		As Numeric

	//1=Recebido com Sucesso / 1=Aguardando Processamento;5=Falha no Processamento
	If P10->P10_STAREC == "1" .And. P10->P10_STATUS $ "1|5"

		If MsgYesNo("Deseja processar a Integração?") 

			MsAguarde({||aRet:=u_xPrcP10()},"Aguarde...","Processando Registros...")

			//Atualiza Legenda do Browse
			For nX := 1 To Len(aDados[nLinePos][9])
				P11->(DbGoTo(aDados[nLinePos][9][nX][12]))
				aDados[nLinePos][9][nX][13] := P11->P11_STAREC
				aDados[nLinePos][9][nX][14] := P11->P11_STATUS
			Next
			oFwBrwDetail:Refresh()

			//Mensagem do Processamento
			If aRet[1]
				FWAlertSuccess(aRet[2])
			Else
				Aviso("Atenção", aRet[2] + CRLF + CRLF + "Contate o administrador Protheus", {"Fechar"}, 3)
			EndIf

		EndIf

	Else
	
		If P10->P10_STAREC == "9"
			cMsg := "Falha no Recebimento"
		ElseIf P10->P10_STATUS $ "0"
			cMsg := "Em Processamento"
		ElseIf P10->P10_STATUS $ "23"
			cMsg := "Enviado com Sucesso"
		ElseIf P10->P10_STATUS $ "4"
			cMsg := "Falha no Envio DealerNet"
		ElseIf P10->P10_STATUS == "9"
			cMsg := "Processamento Cancelado"
		Else
			cMsg := ""
		EndIf

		If !Empty(cMsg)
			cMsg := CRLF + CRLF + "Status: <b>" + cMSg + "</b>"
		EndIf

		MsgStop("Integração não pode ser Processada!" + cMsg,"Atenção")

	EndIf

Return

/*/{Protheus.doc} AnalisEnv
Mostra dados enviados para o documento posicionado
@type 	static function
@author Plinio Ribeiro 
@since 	05/06/2026
/*/                         
Static Function AnalisEnv()

    Local aCoors        as array 
    Local aAux          as array 
    Local cQuery        as character     
    Local cAlias     	as character        
    Local oFWLayer      as object 
    Local oHeader_R     as object 
    Local oButton1      as object       
    Local oRodaPe_C     as object 
    Local oRodaPe_D     as object 
    Local oBody         as object 

    Private aHistReg	as array
    Private cMemoREC	as character
    Private cMemoPRC	as character    
    Private oDlgHst 	as object 
    Private oFwBrwHist	as object
    Private oMemo_REC 	as object      
    Private oMemo_PRC 	as object

	aHistReg	:= {}

    //Dados Enviados
	cQuery 	:= "SELECT R_E_C_N_O_ AS P11_RECNO FROM " + RetSqlName("P11") + " "
	cQuery 	+= "WHERE D_E_L_E_T_ = ? AND P11_FILIAL = ? AND P11_IDP10 = ? "

	cAlias  := MPSysOpenQuery(ChangeQuery(cQuery),,,,{' ',xFilial('P11'),P10->P10_ID})

    While (cAlias)->(!Eof())

		P11->(DbGoTo((cAlias)->P11_RECNO))

        aAux :=	{	P10->P10_EMP,							;	//01
					P10->P10_DIVIS,							;	//02
					P11->P11_CTBRAZ,						;	//03
					P11->P11_CUSTO, 						;	//04
					P11->P11_CUSTOL,						;	//05
					P11->P11_NUMATR,						;	//06
					P10->P10_TPDOC,							;	//07
					P10->P10_DTLANC,						;	//08
					P10->P10_NUMDOC,						;	//09
					P11->P11_ITECTB,						;	//10
					P11->P11_VLRPAG,						;	//11
					P11->P11_STAREC,						;	//12
					P11->P11_STATUS							;	//13
				}

        aAdd(aHistReg,aAux)

        (cAlias)->(DbSkip())

    End

    (cAlias)->(DbCloseArea())

	If Len( aHistReg ) > 0 

    	aCoors	:= FwGetDialogSize()

		oDlgHst := TDialog():New(aCoors[1],aCoors[2],aCoors[3]/1.3,aCoors[4]/1.3,"Análise de Dados - Integração Dealernet",,,,,,,,,.T.)

		oFwLayer := FwLayer():New()
		oFwLayer:init(oDlgHst,.F.)

		//----HEADER----------------------------------------------------------------
		oFWLayer:addLine("HEADER", 17, .F.)

		oFWLayer:addCollumn("RIGHT", 100, .T., "HEADER")

		oFWLayer:addWindow("RIGHT", "WINH_R", "Ações", 100, .F., .T., {||},"HEADER",)

		oHeader_R   := oFWLayer:getWinPanel("RIGHT", "WINH_R", "HEADER")

		//--------------------------------------------------------------------------
		oButton1    := TButton():New( 002, 002, "Sair"	,oHeader_R,{|| oDlgHst:end()}	,65,10,,,.F.,.T.,.F.,,.F.,,,.F.	)

		//----BODY------------------------------------------------------------------
		oFWLayer:addLine("BODY", 50, .F.)

		oFWLayer:addCollumn("FULL", 100, .T., "BODY")

		oFWLayer:addWindow("FULL", "WINB", "Grid", 100, .F., .T., {||},"BODY",)

		//--------------------------------------------------------------------------
		oBody := oFWLayer:getWinPanel("FULL", "WINB", "BODY")

		//----RODAPE------------------------------------------------------------------
		oFWLayer:addLine("RODAPE", 33, .F.)

		oFWLayer:addCollumn("REC", 50, .T., "RODAPE")
		oFWLayer:addCollumn("PRC", 50, .T., "RODAPE")

		oFWLayer:addWindow("REC", "WINC", "Log - Recebimento"   , 100, .F., .T., {||},"RODAPE",)
		oFWLayer:addWindow("PRC", "WIND", "Log - Processamento" , 100, .F., .T., {||},"RODAPE",)

		oRodaPe_C := oFWLayer:getWinPanel("REC", "WINC", "RODAPE")
		oRodaPe_D := oFWLayer:getWinPanel("PRC", "WIND", "RODAPE")

		cMemoREC  := P10->P10_MSGREC
		cMemoPRC  := P10->P10_MSGPRC

    	@ 02,02 GET oMemo_REC VAR cMemoREC MEMO SIZE 275,050 OF oRodaPe_C PIXEL  READONLY 
    	@ 02,02 GET oMemo_PRC VAR cMemoPRC MEMO SIZE 275,050 OF oRodaPe_D PIXEL  READONLY
		//--------------------------------------------------------------------------

		oFwBrwHist := FWBrowse():New(oBody)
		oFwBrwHist:DisableFilter()
		oFwBrwHist:DisableConfig()
		oFwBrwHist:DisableReport()
		oFwBrwHist:DisableSeek()
		oFwBrwHist:DisableSaveConfig()

		oFwBrwHist:SetDataArrayoBrowse()  //Define utilização de array

		oFwBrwHist:SetArray(aHistReg)

		//[Recebimento] - LEGENDA (P11_STAREC)
		oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,12] == '1'"	,"BR_BRANCO"	,"Não enviado"				,"1")
		oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,12] $ '23'"	,"BR_VERDE"		,"Enviado com Sucesso" 		,"1")
	//	oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,12] == '2'"	,"BR_AZUL"		,"Envio do Sincronismo"		,"1")
	//	oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,12] == '3'"	,"BR_VERDE"		,"Envio da Liquidação"		,"1")
		oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,12] == '4'"	,"BR_VERMELHO"	,"Falha no Envio DealerNet"	,"1")
		oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,12] == '9'"	,"BR_CANCEL"	,"Envio Cancelado"			,"1")

		//[Processamento] - Regras (P11_STATUS)
		oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,13] == '1'"	,"BR_BRANCO"	,"Aguardando Processamento"	,"2")
		oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,13] == '2'"	,"BR_LARANJA"	,"Em Processamento"			,"2")
		oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,13] == '3'"	,"BR_VERDE"		,"Processado com Sucesso"	,"2")
		oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,13] == '4'"	,"BR_VERMELHO"	,"Erro no Processamento"	,"2")
		oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,13] == '5'"	,"BR_CANCEL"	,"Processamento Cancelado"	,"2")

		fMontaHead("HIST")

		oFwBrwHist:Activate()
		oDlgHst:Activate(,,,.T.)

	Else

		MsgInfo("Não foram localizados dados para visualização.","Atenção!")

	EndIf

	If oFwBrwMaster <> Nil
		oFwBrwMaster:Refresh(.T.)
	EndIf

Return


/*/{Protheus.doc} xCanP10
Cancela a Integração DealerNet - Contas a Pagar
@author Plinio Ribeiro 
@since 	05/06/2026
/*/
User Function xCanP10()

	If P10->P10_STATUS == "9"
		MsgStop("Integração já Cancelada","Atenção")

	ElseIf P10->P10_STATUS <> "1"
		MsgAlert("Integração <b>processada</b> não pode der Cancelada","Atenção")

	ElseIf MsgNoYes("Após o cancelamento esta integração não será executada!" + CRLF + CRLF + ;
					"Confirma o Cancelamento?", "Atenção")

		RecLock("P10",.F.)
		P10->P10_STATUS := "9"
		P10->P10_MSGPRC	:= P10->P10_MSGPRC+"[xCadP10 "+DTOC(Date())+" "+Time()+"] Integração CANCELADA - Usuário : "+AllTrim(cUserName) + CRLF
		P10->(MsUnLock())

	EndIf

Return


/*/{Protheus.doc} xPrcP10
Função Inclusão de Titulos a Pagar
@type 	function
@author Plinio Ribeiro 
@since 	05/06/2026
@params	nRecP10		,Numeric	,Recno da Tabela P10
@return	aRet		,Array		,[1]=TRUE (bem sucedido);FALSE (falha no processmanto)
								,[2]=Mensagem do Processamento
/*/
User Function xPrcP10(nRecP10)

	Local aAreas		As Array
	Local aTabSM0		As Array
	Local aRegP11		As Array
	Local aCabCT2		As Array
	Local aLinCT2		As Array
	Local aLancto		As Array

	Local cAlias		As Character
	Local cQuery		As Character
	Local cFilBkp		As Character
	Local cNumero		As Character
	Local cTipTit		As Character

	Local cStsP10		As Character
	Local cStsErr		As Character
	Local cStatus		As Character
	Local cTxtOri		As Character
    Local cHistor		As Character
	Local cConta		As Character
	Local cCusto		As Character
	Local cLucro		As Character
	Local cItemD 		As Character
	Local cItemC 		As Character

	Local cAT01DB		As Character
	Local cAT02DB		As Character
//	Local cAT02CR		As Character
	Local cAT03CR		As Character

	Local cNrLote		As Character
	Local cItDeb		As Character
	Local cItCre		As Character

	Local nP11			As Numeric
	Local nAux    		As Numeric

	Local aRet			As Array
	Local aRetEnv		As Array

	Local lInclui		As Logical

	Default nRecP10		:= P10->(RecNo())

	If Type("cEmpAnt") <> "C" .Or. Empty(cEmpAnt)
		Return({.F.,"Grupo de Empresa inválido."})
	EndIf

	Private lMsHelpAuto 	:= .T.							
	Private lAutoErrNoFile 	:= .T.
	Private lMsErroAuto 	:= .F.

	aRet 	:= 	{.T.,"Processado com Sucesso"}

	aAreas	:= 	{	P10->(FwGetArea()),	;
					P11->(FwGetArea()),	;
					CT1->(FWGetArea()),	;
					FwGetArea()			}

	aTabSM0 := FWLoadSM0()

	cFilBkp	:= cFilAnt

	P10->(DbGoto(nRecP10))

	cStsP10    := AllTrim(P10->P10_STATUS)
	cStsErr    := "9" //Erro de Sincronizacao (Status DealerNet)
	cStatus    := "0"

	//Em Processamento há mais de 1 hora retorna Status para Aguardando Processamento
	If cStsP10 == "0" 
		If P10->P10_DATPRC < Date() .Or. ElapTime(P10->P10_HORPRC,Time()) >= "01:00:00"
			cStsP10 := IIf(Empty(P10->P10_STAPRC),"1",P10->P10_STAPRC)
		Else
			aRet := {.F.,"Integração em Processamento - Nro. Referência: " + AllTrim(P10->P10_NUMDOC)}
		EndIf
	EndIf
	
	//Falha no envio DealerNet - Limite de reenvios via Schedule
	nP11 := 0
	If cStsP10 == "4" .And. IsBlind() .And. FWIsInCallStack("U_J01DCOUT")
		cHistor := Upper(StrTran(AllTrim(P10->P10_MSGPRC),CRLF))
		nAux := 0
		While .T.
			If (nAux := At("FALHA NO ENVIO DEALERNET",cHistor,++nAux)) == 0
				Exit
			EndIf
			nP11 ++
		End
		If nP11 > 6
			aRet := {.F.,"Falha no envio DealerNet. Tentativas: " + cValToChar(nP11) + " - Nro. Referência: " + AllTrim(P10->P10_NUMDOC)}
		ElseIf P10->P10_DATPRC >= Date() .And. ElapTime(P10->P10_HORPRC,Time()) <= "00:10:00"
			aRet := {.F.,"Falha no envio DealerNet. Reenvio aguardando 10 minutos - Nro. Referência: " + AllTrim(P10->P10_NUMDOC)}
		EndIf 
	EndIf

	If !aRet[1]

		//Atualiza ultima mensagem de Processamento - Tabela P19 
		RecLock("P10",.F.)
		If nP11 > 6
			P10->P10_STATUS	:= "9"	//Processamento Cancelado
		EndIf
		P10->P10_MSGULT	:= "[xCadP10 "+DTOC(Date())+" "+Time()+"] " + StrTran(aRet[2],CRLF,"|")
		P10->(MsUnLock())

		aEval(aAreas, {|x| FwRestArea(x)})
		Return(aRet)

	EndIf

	//Em Processamento
	RecLock("P10",.F.)
	P10->P10_STATUS	:= "0"
	P10->P10_STAPRC	:= cStsP10
	P10->P10_DATPRC := Date()
	P10->P10_HORPRC	:= Time()
	P10->(MsUnLock())

	//Validação da Empresa, Filial e Divisão (CAOA)
	If (nAux := aScan(aTabSM0,{|x|x[1]==cEmpAnt .And. x[3]==AllTrim(P10->P10_EMP) .And. x[5]==AllTrim(P10->P10_FIL) .And. Right(x[18],4)==AllTrim(P10->P10_DIVIS)})) > 0
		cFilAnt := aTabSM0[nAux][02]
		cNumEmp := cEmpAnt + cFilAnt
	Else
		aRet := {.F.,"Empresa: "+AllTrim(P10->P10_EMP)+ "-Filial: "+AllTrim(P10->P10_FIL)+"-Divisão:"+AllTrim(P10->P10_DIVIS)+" inválidas."}
	EndIf

	//Validacao do Motivo da Operação
	If aRet[1] .And. ("|"+AllTrim(P10->P10_MOTOPR)+"|" $ "|1|2|")
		lInclui	:= AllTrim(P10->P10_MOTOPR) == "1"
	ElseIf aRet[1]
		aRet := {.F.,"Motivo da Operação inválido."}
	EndIf

	If aRet[1] .And. cStsP10 <> "4"
		//Validação do Lote Contábil
		cQuery  := "SELECT P18_LOTE NRLOTE FROM " +RetSqlName("P18") + " WHERE D_E_L_E_T_= ? "
		cQuery	+= "AND P18_FILIAL = ? AND P18_PROCES = ? AND P18_TPPROC = ? AND P18_USUARI = ?"
		cNumero := SuperGetMV("FS_DLRNETU",.F.,"000000")
		If Empty(cNrLote := MPSysExecScalar(ChangeQuery(cQuery),"NRLOTE",{' ',xFilial("P18"),'05',IIf(lInclui,'1','2'),cNumero}))
			aRet := {.F.,"Número do Lote Contábil inválido."}
		EndIf
	EndIf

	If aRet[1] .And. cStsP10 <> "4"
		//Validacao do Periodo Contabil - CTG_STATUS (1=Aberto;2=Fechado;3=Transportado;4=Bloqueado)
		cQuery	:= "SELECT CTG_STATUS STATUS FROM " + RetsqlName("CTG") + " "
		cQuery	+= "WHERE D_E_L_E_T_ = ? AND CTG_FILIAL = ? AND CTG_DTINI <= ? AND CTG_DTFIM >= ?"
		cStatus := MpSysExecScalar(ChangeQuery(cQuery),"STATUS",{' ',xFilial("CTG"),DTOS(P10->P10_DATA),DTOS(P10->P10_DATA)})
		If cStatus <> "1"
			aRet := {.F.,"Período Contábil não está aberto em: "+DTOC(P10->P10_DATA)+"."}
			cStsErr := "5" //Período Contábil Fechado (Status DealerNet)
		EndIf
	EndIf

	aRegP11	:= {}

	If aRet[1]
		//Seleciona os Registros Contábeis para o Processamento
		cQuery 	:= "SELECT P11_ITECTB, R_E_C_N_O_ AS P11_RECNO "
		cQuery	+= "  FROM " + RetSqlName("P11") + " "
		cQuery  += " WHERE D_E_L_E_T_ = ? AND P11_FILIAL = ? AND P11_IDP10 = ? "
		cQuery 	+= " ORDER BY P11_ITECTB"
		cAlias  := MPSysOpenQuery(ChangeQuery(cQuery),,,,{' ',xFilial('P11'),P10->P10_ID})
		(cAlias)->(DbGoTop())
		While (cAlias)->(!Eof())
			aAdd(aRegP11,(cAlias)->P11_RECNO)
			(cAlias)->(DbSkip())
		End
		(cAlias)->(DbCloseArea())
	Else
		cStatus := "5"	//5=Falha no Processamento
	EndIf

	If aRet[1] .And. Empty(aRegP11)
		aRet := {.F.,"Dados não encontrados - Nro. Referência: " + AllTrim(P10->P10_NUMDOC)}
		cStatus := "#"
	EndIf

	If aRet[1] .And. cStsP10 <> "4"

		For nP11 := 1 To Len(aRegP11)

			P11->(DbGoTo(aRegP11[nP11]))

			If P11->P11_TPLIN == "2"	
				cConta	:= PadR(SA2->A2_CONTA,GetSX3Cache("CT1_CONTA","X3_TAMANHO"))
			Else
				cConta	:= PadR(P11->P11_CTBRAZ	,GetSX3Cache("CT1_CONTA","X3_TAMANHO"))
			EndIf

			CT1->(DbSetOrder(1)) //CT1_FILIAL+CT1_CONTA
			If CT1->(!DbSeek(xFilial("CT1")+cConta))
				aRet := {.F.,"Conta Contábil: " + AllTrim(cConta) + " não cadastrada! Nro. Atribuição: "+ AllTrim(P11->P11_NUMATR) + "."}
			ElseIf CT1->CT1_BLOQ <> "2"
				aRet := {.F.,"Conta Contábil: " + AllTrim(cConta) + " Bloqueada! Nro. Atribuição: "+ AllTrim(P11->P11_NUMATR) + "."}
			EndIf

			If !aRet[1]
				cStatus := "5"	//5=Falha no Processamento
				Exit
			EndIf

		Next

	EndIf

	If aRet[1] .And. cStsP10 <> "4"

		//Altera Status para Processamento - Tabela P11
		For nP11 := 1 To Len(aRegP11)
			P11->(DbGoTo(aRegP11[nP11]))
			If P11->(!Eof()) .And. P11->(!Deleted())
				RecLock("P11",.F.)
				P11->P11_STATUS := "2"	//2=Em Processamento
				P11->(MsUnLock())
			EndIf
		Next

		BEGIN TRANSACTION

			// DADOS CONTABEIS
			aLinCT2 := {}

			cItDeb 	:= PadR(AllTrim(SuperGetMV("FS_DLRNETS",.F.,"OU"))	,GetSX3Cache("CT2_ITEMD" ,"X3_TAMANHO"))
			cItCre 	:= PadR(AllTrim(SuperGetMV("FS_DLRNETT",.F.,"OU"))	,GetSX3Cache("CT2_ITEMC" ,"X3_TAMANHO"))
			cTxtOri	:= "Dealernet P11 - " + AllTrim(FWTimeStamp(2)) // + "[P10_ID:" + AllTrim(P10_ID) + "]"

			cAT01DB := PadR(P10->P10_NUMDOC	,GetSX3Cache("CT2_AT01DB","X3_TAMANHO"))
			cAT02DB := PadR(P10->P10_HIST1	,GetSX3Cache("CT2_AT02DB","X3_TAMANHO"))
		//	cAT02CR := PadR(P10->P10_HIST2	,GetSX3Cache("CT2_AT02CR","X3_TAMANHO"))

			nAux	:= 0

			For nP11 := 1 To Len(aRegP11)

				P11->(DbGoTo(aRegP11[nP11]))

				If P11->(Eof()) .Or. P11->(Deleted()) .Or. P11->P11_STATUS <> "2"
					aRet := {.F.,"Falha na integração [CTBA102] - Nro. Documento: "+AllTrim(P10->P10_NUMDOC)+" - Registro "+cValToChar(aRegP11[nP11])+" inválido."}
					Exit
				EndIf

				cHistor := IIf(lInclui,"INCL:","CANC:") + AllTrim(P10->P10_NUMDOC) + IIf(Empty(P11->P11_HIST),"","/"+P11->P11_HIST)

				aLancto	:=	{	{"CT2_FILIAL"	,xFilial("CT2")		,Nil},	;
								{"CT2_LINHA"	,StrZero(++nAux,3)  ,Nil},	;
								{"CT2_MOEDLC"	,"01"          		,Nil},	;
								{"CT2_CONVER"	,"15555"            ,Nil},	;
								{"CT2_TPSALD"	,"1"				,Nil},	;
								{"CT2_HP"		,""           		,Nil},	;
								{"CT2_HIST"		,cHistor   	        ,Nil},	;
								{"CT2_ORIGEM"	,cTxtOri   			,Nil},	;
								{"CT2_EMPORI"	,cEmpAnt			,Nil},	;
								{"CT2_FILORI"	,cFilAnt			,Nil},	;
								{"CT2_XREDEA"	,P11->P11_ID		,Nil}	}

				cConta	:= PadR(P11->P11_CTBRAZ	,GetSX3Cache("CT1_CONTA","X3_TAMANHO"))
				cCusto	:= PadR(P11->P11_CUSTO	,GetSX3Cache("CTT_CUSTO","X3_TAMANHO"))
				cLucro	:= PadR(P11->P11_CUSTOL	,GetSX3Cache("CTH_CLVL" ,"X3_TAMANHO"))

				cItemD 	:= cItDeb
				cItemC 	:= cItCre

				cAT03CR := PadR(P11->P11_NUMATR	,GetSX3Cache("CT2_AT03CR","X3_TAMANHO"))

				CT1->(DbSetOrder(1)) //CT1_FILIAL+CT1_CONTA
				If CT1->(DbSeek(xFilial("CT1")+cConta))
					If CT1->CT1_CCOBRG <> "1"
						cCusto	:= ""
					EndIf
					If CT1->CT1_CLOBRG <> "1"
						cLucro	:= ""
					EndIf
					If CT1->CT1_ITOBRG <> "1"
						cItemD	:= ""
						cItemC	:= ""
					EndIf
				EndIf

				If (lInclui .And. P11->P11_VLRPAG > 0) .Or. (!lInclui .And. P11->P11_VLRPAG < 0)
					aAdd(aLancto,{"CT2_DC"		,"1"		,Nil})
					aAdd(aLancto,{"CT2_DEBITO"	,cConta		,Nil})
					aAdd(aLancto,{"CT2_CREDIT"	,""   		,Nil})
					aAdd(aLancto,{"CT2_CCD"		,cCusto  	,Nil})
					aAdd(aLancto,{"CT2_CCC"		,""		    ,Nil})
					aAdd(aLancto,{"CT2_CLVLDB"	,cLucro 	,Nil})
					aAdd(aLancto,{"CT2_CLVLCR"	,""         ,Nil})
					aAdd(aLancto,{"CT2_ITEMD"	,cItemD   	,Nil})
					aAdd(aLancto,{"CT2_ITEMC"	,""         ,Nil})
					aAdd(aLancto,{"CT2_AT01DB"	,cAT01DB	,Nil})
					aAdd(aLancto,{"CT2_AT02DB"	,cAT02DB	,Nil})
				//	aAdd(aLancto,{"CT2_AT02CR"	,""			,Nil})
					aAdd(aLancto,{"CT2_AT03CR"	,""			,Nil})
				Else 					
					aAdd(aLancto,{"CT2_DC"		,"2"		,Nil})
					aAdd(aLancto,{"CT2_DEBITO"	,""   		,Nil})
					aAdd(aLancto,{"CT2_CREDIT"	,cConta		,Nil})
					aAdd(aLancto,{"CT2_CCD"		,""   		,Nil})
					aAdd(aLancto,{"CT2_CCC"		,cCusto     ,Nil})
					aAdd(aLancto,{"CT2_CLVLDB"	,""   		,Nil})
					aAdd(aLancto,{"CT2_CLVLCR"	,cLucro     ,Nil})
					aAdd(aLancto,{"CT2_ITEMD"	,""   		,Nil})
					aAdd(aLancto,{"CT2_ITEMC"	,cItemC		,Nil})
					aAdd(aLancto,{"CT2_AT01DB"	,""			,Nil})
					aAdd(aLancto,{"CT2_AT02DB"	,""			,Nil})
				//	aAdd(aLancto,{"CT2_AT02CR"	,cAT02CR	,Nil})
					aAdd(aLancto,{"CT2_AT03CR"	,cAT03CR	,Nil})
				EndIf

				aAdd(aLancto,{"CT2_VALOR"	,Abs(P11->P11_VLRPAG)	,Nil})

				aLancto := FWVetByDic(aLancto,"CT2",.F.)

				aAdd(aLinCT2,aLancto)

			Next

			If aRet[1] .And. Len(aLinCT2) > 0

				aCabCT2	:=	{	{"DDATALANC"	,P10->P10_DATA	,Nil	},	;
								{"CLOTE"		,cNrLote		,Nil	},	;
								{"CPADRAO"		,""             ,Nil	}, 	;
								{"NTOTINF"		,0              ,Nil	}, 	;
								{"NTOTINFLOT"	,0              ,Nil	} 	}

				MSExecAuto({|x,y,z|Ctba102(x,y,z)},aCabCT2,aLinCT2,3)

				If lMsErroAuto 
					aRet := {.F.,"Falha na geração do Contábil" + CRLF}
					aLancto := GetAutoGRLog()
					For nAux := 1 To Len(aLancto)
						aRet[2] += aLancto[nAux] + CRLF
					Next			
					fErase(NomeAutoLog())
				EndIf

			ElseIf aRet[1]

				aRet := {.F.,"Falha na Contabilização - Nro. Referência: "+ AllTrim(P10->P10_NUMDOC)}

			EndIf

			If !aRet[1]
				DisarmTransaction()
			EndIf

		END TRANSACTION

	EndIf 

	If !(cStatus$"5#")	//5=Falha no Processamento

		cHistor := "2"	//2=Envio do Sincronismo

		//Atualiza Status de Processamento - Tabela P11
		If cStsP10 <> "4"
			For nP11 := 1 To Len(aRegP11)			
				P11->(DbGoTo(aRegP11[nP11]))
				If P11->(!Eof()) .And. P11->(!Deleted())
					RecLock("P11",.F.)
					P11->P11_STATUS := IIf(aRet[1],"3","4")	//3=Processado com Sucesso;4=Falha no Processamento
					P11->(MsUnLock())
				EndIf
			Next
		EndIf

		//Processamento para envio do RETORNOCONTASRECEBER ao DealerNet

		cNumero := P11->P11_IDRET

		If aRet[1] .And. Empty(cNumero)

			nAux	:= GetSX3Cache("P11_IDRET","X3_TAMANHO") - 1

			//Encontra o ultimo ID enviado para o DealerNet
			cQuery 	:= "SELECT MAX(P11_IDRET) ULTCOD FROM "+RetsqlName("P11")+" "
			cQuery 	+= "WHERE P11_FILIAL = ? AND SUBSTRING(P11_IDRET,1,1) = ? "
			cTipTit := IIf(lInclui,"I","C")
			cNumero := MpSysExecScalar(ChangeQuery(cQuery),"ULTCOD",{xFilial("P11"),cTipTit})
			cTxtOri := IIf(Empty(cNumero),cTipTit+Replicate("0",nAux),AllTrim(cNumero))

			//Incrementa o ID e valida se pode ser utilizado
			cQuery  := "SELECT P11_IDRET NUMORD FROM "+RetsqlName("P11")+" "
			cQuery	+= "WHERE P11_FILIAL = ? AND P11_IDRET = ? "
			While !Empty(cTxtOri)
				cNumero := Left(cTxtOri,1) + StrZero(Val(Right(cTxtOri,nAux))+1,nAux)
				cTxtOri := MpSysExecScalar(ChangeQuery(cQuery),"NUMORD",{xFilial("P11"),cNumero})
			End

			//Grava o ID na Tabela P11
			For nP11 := 1 To Len(aRegP11)			
				P11->(DbGoTo(aRegP11[nP11]))
				If P11->(!Eof()) .And. P11->(!Deleted())
					RecLock("P11",.F.)
					P11->P11_IDRET := cNumero
					P11->(MsUnLock())
				EndIf
			Next

		EndIf

		//Envio de retorno DealerNet
		If aRet[1] .And. Empty(cNumero)
			aRetEnv := {"0","Falha na geração do Codigo ERP."}
		Else
			aRetEnv	:=	{	P10->P10_EMP,		;
							P10->P10_FIL,		;
							P10->P10_DIVIS,		;
							"",					; //DocumentoIdentificador -->ATENCAO: QUAL O CONTEUDO?
							P10->P10_NUMDOC,	;
							cNumero				}
			aRetEnv := U_FDealRet("RETORNOCONTASRECEBER", IIf(aRet[1],"1",cStsErr), StrTran(aRet[2],CRLF,"|"), aRetEnv)
		EndIf

		If aRetEnv[1] == "0"
			If aRet[1]
				//ExecAuto Processado com Sucesso
				If cStsP10 <> "4"
					RecLock("P10",.F.)
					P10->P10_MSGPRC := P10->P10_MSGPRC + "[xCadP10 "+DTOC(Date())+" "+Time()+"] " + aRet[2] + CRLF
					P10->(MsUnLock())
				EndIf
				//Mensagem de Erro
				aRet[2]	:= "Falha no envio DealerNet"
			EndIf
			cStatus := "4"	//4=Falha no Envio
			cHistor := "4"
		Else
			cStatus := "2"	//2=Envio do Sincronismo
		EndIf

		aRet[2] += CRLF + "RETORNOCONTASRECEBER: " + aRetEnv[2] + " - ID Externo: " + AllTrim(P10->P10_NUMDOC)
		If !Empty(cNumero)
			aRet[2] += " - Codigo ERP: " + cNumero
		EndIf

		For nP11 := 1 To Len(aRegP11)
			P11->(DbGoTo(aRegP11[nP11]))
			If P11->(!Eof()) .And. P11->(!Deleted())
				//Atualiza Status e a Data de Envio - Tabela P11
				RecLock("P11",.F.)
				P11->P11_STAREC := cStatus	//2=Envio do Sincronismo;4=Falha no Envio DealerNet
				P11->P11_DTRET	:= IIf(cStatus=="2",dDataBase,CTOD(""))
				P11->(MsUnLock())
				//Grava o ID na Tabela CT2
				cTxtOri := PadR(P11->P11_ID,GetSX3Cache("CT2_XREDEA","X3_TAMANHO"))
				cQuery 	:= "SELECT R_E_C_N_O_ AS CT2_RECNO FROM " + RetSqlName("CT2") + " WHERE D_E_L_E_T_ = ? "
				cQuery  += "AND CT2_FILIAL = ? AND CT2_ORIGEM LIKE ? AND CT2_XREDEA = ? "
				If (nAux := MpSysExecScalar(ChangeQuery(cQuery),"CT2_RECNO",{' ',xFilial('CT2'),'Dealernet P11%',cTxtOri})) > 0
					CT2->(DbGoTo(nAux))
					RecLock("CT2",.F.)
					CT2->CT2_XIDRTD	:= IIf(cStatus=="2",cNumero,"")
					CT2->(MsUnLock())
				EndIf
			EndIf
		Next

		cStsP10 := cHistor	//2=Envio do Sincronismo;4=Falha no Envio DealerNet;5=Falha no Processamento

	ElseIf cStatus == "5"

		cStsP10 := "5"	//5=Falha no Processamento

	EndIf

	//Atualiza Status de Processamento - Tabela P10 
	RecLock("P10",.F.)
	P10->P10_STATUS := cStsP10	//2=Envio do Sincronismo;4=Falha no envio DealerNet;5=Falha no Processamento
	If cStatus <> "#"
		P10->P10_DATPRC := Date()
		P10->P10_HORPRC	:= Time()
		P10->P10_MSGPRC := P10->P10_MSGPRC 	+ "[xCadP10 "+DTOC(P10->P10_DATPRC)+" "+P10->P10_HORPRC+"] " + aRet[2] + CRLF
		P10->P10_MSGULT	:= "[xCadP10 "+DTOC(P10->P10_DATPRC)+" "+P10->P10_HORPRC+"] " + StrTran(aRet[2],CRLF,"|")
	EndIf
	P10->(MsUnLock())

	cFilAnt := cFilBkp
	cNumEmp := cEmpAnt + cFilAnt

	aEval(aAreas, {|x| FwRestArea(x)})

Return(aRet)


/*/{Protheus.doc} J01DCOUT
Executa o Processamento das Integracoes Dealernet - via Job (Schedule)
@type  	User Function
@author	Plinio Ribeiro
@since 	13/05/2026
@params	lBaixa	,Array	,TRUE=Liquidacao;FALSE=Cancelamento
@return Nil 
/*/
User Function J01DCOUT(aParams,oSelf)

	Local cAlias	As Character
	Local cQuery	As Character
	Local cHrIni	As Character
	Local nTotal	As Numeric
	Local nErros	As Numeric

    Local lOpenEnv  As Logical

    Default aParams := {}
    Default oSelf   := Nil

    If Select("SX2") = 0
        If Empty(aParams)
            U_fLogMess("Parametros 'Empresa' e 'Filial' nao informados!","ERROR")
            Return
        EndIf
        If (lOpenEnv := Type("cEmpAnt") == "U" .or. Type("cFilAnt") == "U")
            //RpcSetType(3)
            If !RpcSetEnv(aParams[1],aParams[2],GetSrvProfString("FS_RPCUSER",""),GetSrvProfString("FS_RPCPASSWORD",""),"FIN") //,"U_J01DCOUT")
	            U_fLogMess("Empresa/Filial: "+AllTrim(aParams[1])+"/"+AllTrim(aParams[2])+" falha na abertura ambiente!","ERROR")
    	        Return
			EndIf
        EndIf
		SET CENTURY ON
	Else
		lOpenEnv := .F.
    EndIf

    //Cria Semaforo - Bloqueio até finalizar a rotina
    If LockByName("J01DCOUT" + cEmpAnt, .T., .F.)

	    U_fLogMess("Empresa/Filial: " + cEmpAnt + "/" + cFilAnt + " - Inicio da execucao: "+Time())

		cHrIni	:= Time()
		nTotal	:= 0
		nErros	:= 0

		cQuery 	:= "SELECT R_E_C_N_O_ AS P10_RECNO FROM " + RetSqlName("P10") + " "
		cQuery 	+= "WHERE D_E_L_E_T_ = ? AND P10_FILIAL = ? AND P10_STAREC = ? AND P10_STATUS IN (?,?,?) "
		cQuery 	+= "ORDER BY P10_DATA, P10_HORA"

		cAlias  := MPSysOpenQuery(ChangeQuery(cQuery),,,,{' ',xFilial('P10'),'1','0','1','4'})

		While (cAlias)->(!Eof())
			If u_xPrcP10((cAlias)->P10_RECNO)[1]
				nTotal ++
			Else
				nErros ++
			EndIf
			(cAlias)->(DbSkip())
		End

		(cAlias)->(DbCloseArea())

		If nTotal + nErros <> 0
			U_fLogMess("Registros processados  com  sucesso: " + cValToChar(nTotal))
			U_fLogMess("Registros com erro no processamento: " + cValToChar(nErros))
		EndIf

	    U_fLogMess("Empresa/Filial: " + cEmpAnt + "/" + cFilAnt + " - Final da execucao: "+Time())

		//Libera Semaforo - Desbloqueio da rotina
		UnLockByName("J01DCOUT" + cEmpAnt, .T., .F.)

	Else

        U_fLogMess("Empresa: " + cEmpAnt + " - Bloqueio de Semaforo.")

    EndIf

    If lOpenEnv
        RpcClearEnv()
    EndIf

Return


/*/{Protheus.doc} FDealRet
Envia WebService de Retorno para DealerNet
@type	User function
@author	Plinio Ribeiro
@since	08/06/2026
@param  cOper	,Character  ,Operacao do WebService
		cStat	,Character	,Status do Retorno
		cMens	,Character	,Mensagem do Retorno
		aTags	,Array		,[1] Empresa 		,Character
							,[2] Filial			,Character
							,[3] Divisao		,Character
							,[4] Documento ID	,Character
							,[5] Cod. Parceiro	,Character
							,[6] Codigo ERP		,Character
							,[7] Data da Baixa	,Date
							,[8] Valor da Baixa	,Numeric
@return	aRet	,Array		,Retorno WebService da DealerNet
		[1]		,Character	,Status
		[2]		,Character	,Mensagem
/*/
User Function FDealRet(cOper, cStat, cMens, aTags)

	Local cUser		:= AllTrim(SuperGetMV("FS_DLRNETO",.F.,"INTEGRACAO_TOTVS"))
    Local cPass		:= AllTrim(SuperGetMV("FS_DLRNETP",.F.,"Caoa2025**"))
	Local cURL      := AllTrim(SuperGetMV("FS_DLRNETQ",.F.,"")) 

	Local oWsdl 	As Object
	Local cXML		As String
	Local aRet		As Array

	Default dDtBx	:= dDataBase
	Default nVlBx	:= 0

	cXML :=	'<soapenv:Envelope xmlns:soapenv="http://schemas.xmlsoap.org/soap/envelope/" xmlns="DealerNet">'
	cXML += CRLF +	'<soapenv:Header/>'
	cXML += CRLF +		'<soapenv:Body>'
	cXML += CRLF +			'<WS_CAOAProtheus.'+cOper+'>'
	cXML += CRLF +				U_fTagHtml('Usuario',cUser)
	cXML += CRLF +				U_fTagHtml('Senha',cPass)
	cXML += CRLF +				'<Sdt_protheusretorno>'
	cXML += CRLF +					'<Sdt_protheusretorno.SDT_ProtheusRetornoItem>'
	cXML += CRLF +						U_fTagHtml('Empresa',aTags[1])
	cXML += CRLF +						U_fTagHtml('Filial',aTags[2])
	cXML += CRLF +						U_fTagHtml('Divisao',aTags[3])
	If !Empty(aTags[4])
		cXML += CRLF +					U_fTagHtml('DocumentoIdentificador',aTags[4])
	EndIf
	If !Empty(aTags[5])
		cXML += CRLF +					U_fTagHtml('CodigoParceiro',aTags[5])
	EndIf
	If !Empty(aTags[6])
		cXML += CRLF +					U_fTagHtml('CodigoERP',aTags[6])
	EndIf
	cXML += CRLF +						U_fTagHtml('Status',cStat)
	cXML += CRLF +						U_fTagHtml('Mensagem',FwNoAccent(cMens))

	If "BAIXACONTAS" $ cOper .And. Len(aTags) == 8
		cXML += CRLF +					'<Movimento>'
		cXML += CRLF +						'<MovimentoItem>'
		If !Empty(aTags[5])
			cXML += CRLF +						U_fTagHtml('IDExterno',aTags[5])
		EndIf
		cXML += CRLF +							U_fTagHtml('Tipo','T')								//T=Baixa Total;P=Baixa Parcial
		cXML += CRLF +							U_fTagHtml('Data',aTags[7])							//Data da Baixa
		cXML += CRLF +							U_fTagHtml('Valor',aTags[8])						//Valor da Baixa
		cXML += CRLF +						'</MovimentoItem>'
		cXML += CRLF +					'</Movimento>'
	EndIf

	cXML += CRLF +					'</Sdt_protheusretorno.SDT_ProtheusRetornoItem>'
	cXML += CRLF +				'</Sdt_protheusretorno>'
	cXML += CRLF +			'</WS_CAOAProtheus.'+cOper+'>'
	cXML += CRLF +		'</soapenv:Body>'
	cXML += CRLF +	'</soapenv:Envelope>'

	aRet := {"0",""}

	oWsdl := TWsdlManager():New()

	//Estabelece a conexão com WebService
	If !(oWsdl:ParseURL(cURL))
		aRet[2] := "Falha na conexão: " + cURL
	EndIf

	//Define a operação
	If Empty(aRet[2]) .And. !(oWsdl:SetOperation(cOper))
		aRet[2] := "Falha na operação: " + cOper
	EndIf

	//Valida se a requisição foi montada e enviada com sucesso ao server
	If Empty(aRet[2]) .And. !(oWsdl:SendSoapMsg(FWNoAccent(cXML)))
		aRet[2] := "Falha na requisição - Erro: " + oWsdl:cError
	EndIf

	//Verifica o conteúdo da resposta
	If Empty(aRet[2])
		cXML := oWsdl:GetSoapResponse()
		If (aRet[1] := GetSimples(cXML,"<Status>","</Status>")) <> "1"
			If Empty(aRet[2] := DecodeUTF8(GetSimples(cXML,"<Mensagem>","</Mensagem>")))
				aRet[2] := "Resposta DealerNet inválida."
			EndIf
		Else
			aRet[2] := "Envio DealerNet bem sucedido."
		EndIf
	EndIf

	//Retorno enviado com Sucesso
	//If Empty(aRet[2])
	//	aRet[1] := IIf(cOper=="RETORNOCONTASPAGAR", "2", "3")
	//	aRet[2] := "Envio DealerNet bem sucedido."
	//EndIf

	FreeObj(oWsdl)

Return aRet


/*/{Protheus.doc} fTagHtml
@type	User Function
@author	Alexandre Caetano/Plinio Ribeiro
@since	02/04/2026
@param 	cTag	,Character  ,Nome da TAG
		xVal	,Undefined	,Conteudo da Tag
		nDec	,Numeric	,Decimais para valores numericos
@return	cRet	,Character	,Retorno da Tag no formato XML
/*/
User Function fTagHtml(cTag, xVal, nDec)

	Local 	cRet	As Character
	Default nDec	:= 2

	If ValType(xVal) == "D"
		cRet := StrTran(DTOC(xVal),"/")
	ElseIf ValType(xVal) <> "C"
		cRet := StrTran(Transform(xVal, "@E 999999999"+IIf(nDec > 0,"."+Replicate("9",nDec),"")),",",".")
	Else
		cRet := xVal
	EndIf

Return("<"+cTag+">"+AllTrim(cRet)+"</"+cTag+">")


/*/{Protheus.doc} fLogMess
Grava mensagens no Monitor / Console
@type 		User Function
@author 	Plinio Ribeiro
@since 		20/05/2026
@params     cMessage    ,Character  ,Mensagem
            cSeverity   ,Character  ,Severidade
/*/
User Function fLogMess(cMessage,cSeverity)

    Default cSeverity := "INFO"

    FWMonitorMsg("J01DCOUT - " + cMessage)
    FwLogMsg(cSeverity,,"J01DCOUT","J01DCOUT","","",cMessage,0,0,{})
    ConOut("J01DCOUT - " + cMessage)

Return


/*/{Protheus.doc} xEnvP10
Reenvia ID para DealerNet sem reprocessar dados. Apenas reenvia ID caso não tenha chego ao DealerNet.
@type function
@version 1.0 
@author Odair Junior
@since 7/2/2026
@history 30/10/2026	,Plinio Ribeiro	,Funcao xPrcP19 somente para Status 0, 4 e 5
@param nRecP10, numeric, Recno da Tabela P10
@param lMsg, logical, .T. exibe alerta em tela; .F. retorna array silencioso
@return array, {lOk, cMsg} quando lMsg=.F.; Nil quando lMsg=.T.
/*/
User Function xEnvP10(nRecP10, lMsg)

	Local aRet		As Array
	Local lEnv		As Logical
	Local nX		As Numeric

	Default nRecP10 := P10->(RecNo())
	Default lMsg	:= .T.

	P10->(DbGoTo(nRecP10))
	If P10->P10_STAREC == "1" .And. P10->P10_STATUS $ "0|4|9"
		If (lEnv := !lMsg) == .F.
			lEnv := MsgYesNo("Deseja reenviar a Integração?") 
		EndIf
		aRet := IIf(lEnv, U_xPrcP10(nRecP10), {.F.,"Reenvio não confirmado pelo usuário."})
	Else
		aRet := {.F.,"Status inválido para reenvio."}
	EndIf
	
	If FWIsInCallStack("U_xVisP10")
		//Atualiza Legenda do Browse
		For nX := 1 To Len(aDados[nLinePos][9])
			P11->(DbGoTo(aDados[nLinePos][9][nX][12]))
			aDados[nLinePos][9][nX][13] := P11->P11_STAREC
			aDados[nLinePos][9][nX][14] := P11->P11_STATUS
		Next
		oFwBrwDetail:Refresh()
		//Mensagem do Processamento
		If aRet[1]
			FWAlertSuccess(aRet[2])
		Else
			Aviso("Atenção", aRet[2] + CRLF + CRLF + "Contate o administrador Protheus", {"Fechar"}, 3)
		EndIf
	EndIf

	If lMsg
		Return Nil
	EndIf

Return aRet
