#Include "TOTVS.CH"
#Include "FwMVCDef.ch"


/*/{Protheus.doc} 
Monitor Integração DealerNet - Contas a Pagar
@type 		static function
@version 	12.1.2410
@author 	Claudio Gudi 
@since 		14/05/2025
@history	26/03/2026,	Plinio Ribeiro,	Ajustes na Legenda
@return 	
/*/
User Function xCadP19()

	Local oBrowse	:= FWMBrowse():New()

	Private cTitulo	:= "Integração DealerNet Contas a Pagar"

	oBrowse:SetAlias("P19")
	oBrowse:SetDescription(cTitulo)
    oBrowse:SetMenuDef("xCadP19")
    oBrowse:SetMainProc("xCadP19")

    oBrowse:SetSeeAll(.T.)
    oBrowse:SetUseFilter(.T.)
    oBrowse:SetIgnoreARotina(.T.)
    oBrowse:SetLocate()
    oBrowse:DisableReport()
    oBrowse:DisableDetails()
    oBrowse:ForceQuitButton()

	oBrowse:AddLegend( "P19->P19_STAREC == '1'"		,"BR_VERDE"		,"Recebido com Sucesso" 	,"1")
	oBrowse:AddLegend( "P19->P19_STAREC == '9'"		,"BR_VERMELHO"	,"Falha no Recebimento"		,"1")

	oBrowse:AddLegend( "P19->P19_STATUS == '1'"		,"BR_BRANCO"	,"Aguardando Processamento"	,"2")
	oBrowse:AddLegend( "P19->P19_STATUS == '0'"		,"BR_LARANJA"	,"Em Processamento"			,"2")
	oBrowse:AddLegend( "P19->P19_STATUS $ '23'"		,"BR_VERDE"		,"Enviado com Sucesso" 		,"2")
//	oBrowse:AddLegend( "P19->P19_STATUS == '2'"		,"BR_AZUL"		,"Envio do Sincronismo"		,"2")
//	oBrowse:AddLegend( "P19->P19_STATUS == '3'"		,"BR_VERDE"		,"Envio da Liquidação"		,"2")
	oBrowse:AddLegend( "P19->P19_STATUS == '4'"		,"BR_VERMELHO"	,"Falha no Envio DealerNet"	,"2")
	oBrowse:AddLegend( "P19->P19_STATUS == '5'"		,"BR_AMARELO"	,"Falha no Processamento"	,"2")
	oBrowse:AddLegend( "P19->P19_STATUS == '9'"		,"BR_CANCEL"	,"Processamento Cancelado"	,"2")

	oBrowse:Activate()

Return Nil


/*/{Protheus.doc} MenuDef
			Monta o menu do browse da rotina.
@type 		staticfunction
@version 	12.1.2410
@author 	Claudio Gudi 
@since 		14/05/2025
@return 	array, botões da rotina
/*/
Static Function MenuDef()

	Local aRot := {}

	//Adicionando opções
	ADD OPTION aRot TITLE 'Visualizar'				ACTION 'VIEWDEF.XCADP19'	OPERATION MODEL_OPERATION_VIEW 		ACCESS 0 
	ADD OPTION aRot TITLE 'Vis. Por Processo'   	ACTION 'u_xVisP19'			OPERATION MODEL_OPERATION_UPDATE 	ACCESS 0	
	ADD OPTION aRot TITLE 'Cancelar Integração'    	ACTION 'u_xCanP19'			OPERATION MODEL_OPERATION_UPDATE 	ACCESS 0
	ADD OPTION aRot TITLE 'C.Custo x Cl. Valor'    	ACTION 'u_xCadP52'			OPERATION MODEL_OPERATION_UPDATE 	ACCESS 0
//	ADD OPTION aRot TITLE 'Excluir Integração'	ACTION 'VIEWDEF.XCADP19'	OPERATION MODEL_OPERATION_DELETE	ACCESS 0 

Return( aRot )


/*/{Protheus.doc} ModelDef
			Monta o Model da tela.
@type 		staticfunction
@version 	12.1.2410
@author 	Claudio Gudi 
@since 		14/05/2025
@return 	object, objeto da classe MPFormModel
/*/
Static Function ModelDef()

	Local oModel 	:= MPFormModel():New("MXCADP19",/*bPre*/, /*bPos*/,/*bCommit*/,/*bCancel*/)
	Local oStP19	:= FWFormStruct(1,"P19")
	Local oStP20	:= FWFormStruct(1,"P20")

	oModel:SetDescription(cTitulo)

	oModel:AddFields("FORMP19",/*cOwner*/,oStP19)
	oModel:AddGrid("GRIDP20","FORMP19",oStP20) 

	oModel:SetRelation("GRIDP20",{{"P20_FILIAL","xFilial('P20')"},{"P20_IDP19","P19_ID"}},P20->(IndexKey(2)))

	oModel:SetPrimaryKey({})

Return( oModel )


/*/{Protheus.doc} ViewDef
			Monta a View da rotina.
@type 		static function
@version 	12.1.2410
@author 	Claudio Guidi 
@since 		14/05/2025
@return 	object, objeto da classe FWFormView
/*/
Static Function ViewDef()

	Local aFields	:=	{	"P19_FILIAL",	;
							"P19_IDLOTE",	;
							"P19_EMP",		;
							"P19_DIVIS",	;
							"P19_FIL",		;
							"P19_NUMDOC",	;
							"P19_TPDOC",	;
							"P19_DATA",		;
							"P19_HORA",		;
							"P19_DTLANC",	;
							"P19_HIST",		;
							"P19_HIST1",	;
							"P19_HIST2",	;
							"P19_MOTOPR",	;
							"P19_CGC",		;
							"P19_ID",		;
							"P19_MSGULT",	;
							"P19_MSGPRC",	;
							"P19_MSGREC",	;
							"P19_DATREC",	;
							"P19_HORREC",	;
							"P19_STAREC",	;
							"P19_STATUS"	}

	Local aFldP20	:=	{	"P20_EMP",		;
							"P20_DIVIS",	;
							"P20_FIL",		;
							"P20_DATA",		;
							"P20_TPDOC",	;
							"P20_DTLANC",	;
							"P20_NUMDOC",	;
							"P20_HIST1",	;
							"P20_HIST2",	;
							"P20_CGC",		;
							"P20_TXTDOC",	;
							"P20_MOTOPE",	;
							"P20_CODTOT",	;
							"P20_LOG",		;
							"P20_DATREC",	;
							"P20_HORREC",	;
							"P20_MSGREC",	;
							"P20_DATPRC",	;
							"P20_HORPRC",	;
							"P20_MSGPRC"	}

	Local oModel	:= FWLoadModel("XCADP19")
	Local oStP19	:= FWFormStruct(2,"P19",{|cCampo|aScan(aFields,AllTrim(cCampo))>0})
	Local oStP20	:= FWFormStruct(2,"P20",{|cCampo|aScan(aFldP20,AllTrim(cCampo))=0},.F.,.F.,.T.)
	Local oView		:= FWFormView():New()

	oView:SetModel(oModel)

	oView:AddField("VIEW_P19", oStP19, "FORMP19")
	oView:AddGrid ("VIEW_P20", oStP20, "GRIDP20")

	oView:CreateHorizontalBox("TELA_P19",60)
	oView:CreateHorizontalBox("TELA_P20",40)

	oView:SetOwnerView("VIEW_P19","TELA_P19")
	oView:SetOwnerView("VIEW_P20","TELA_P20")

	oView:EnableTitleView('VIEW_P19', cTitulo )

	oView:SetCloseOnOk({||.T.})

Return( oView )


/*/{Protheus.doc} xBoxP19
Retorna as Opcoes do Campo P20_TPLIN - X3_CBOX = #U_xBoxP19()
@type 		user function
@author 	Plinio Ribeiro 
@since 		16/06/2026
@history	26/03/2026,	Plinio Ribeiro,	Ajustes na Legenda
@return 	cX3_Box	,Character
/*/
User Function xBoxP19()

	Local cX3_Box	:= "1=ACCOUNTGL;2=ACCOUNTPAYABLE"
	Local cOpcoes	:= "3"

	While cOpcoes <= "Y"
		cX3_Box += ";" + cOpcoes + "=ACCOUNTGL(WZ)"
		cOpcoes	:= Soma1(cOpcoes)
	End

Return cX3_Box


/*/{Protheus.doc} xVisP19			
@type 		staticfunction
@version 	12.1.2410
@author 	Claudio Guidi 
@since 		14/05/2025
@history	26/03/2026,	Plinio Ribeiro,	Ajustes na Legenda
@return 	
/*/
User Function xVisP19()

	Local aCoors    	:= FwGetDialogSize()
	Local nI			:= 0

	Local oDlgVP19    	As Object
	Local oFwLayer		As Object
	Local oButton1		As Object
	Local oButton2		As Object
	Local oButton3		As Object
	Local oButton4		As Object
	Local oHeader_C		As Object
	Local oHeader_D		As Object
	Local oHeader_E		As Object

	Private aDados   	:= {}
	Private nLinePos   	:= 1

	Private oFwBrwMaster	As Object
	Private oFwBrwDetail	As Object

	SA2->(dbSetOrder(3))
	If !SA2->(DbSeek(xFilial("SA2")+PadR(P19->P19_CGC,GetSX3Cache("A2_CGC","X3_TAMANHO"))))
		Alert("Fornecedor não encontrado - CNPJ/CGC: " + AllTrim(P19->P19_CGC))
		Return
	EndIf

	MsAguarde({|| aDados := MontaDados()}, "Filtrando Dados", "Aguarde...") 

	If Empty(aDados)
		Alert("Não existem dados para o CNPJ ou CPF informado")
		Return
	EndIf

	oDlgVP19 := TDialog():New(aCoors[1],aCoors[2],aCoors[3],aCoors[4],,,,,,,,,,.T.)

	oFwLayer := FwLayer():New()

	oFwLayer:init(oDlgVP19,.F.)

	oFWLayer:addLine("HEADER", 30, .F.)

	oFWLayer:addCollumn( "ESQUERDA"	,020	,.T.	,"HEADER" )
	oFWLayer:addCollumn( "CENTRO"	,060	,.T.	,"HEADER" )
	oFWLayer:addCollumn( "DIREITA"	,020	,.T.	,"HEADER" )

	oFWLayer:addWindow( "ESQUERDA"	,"WINH01"	,"Dados do Fornecedor"	,100,.F.,.T.,{||},"HEADER", )
	oFWLayer:addWindow( "CENTRO"	,"WINH02"	,"Processos"			,100,.F.,.T.,{||},"HEADER", )
	oFWLayer:addWindow( "DIREITA"	,"WINH03"	,"Ações"				,100,.F.,.T.,{||},"HEADER", )

	oHeader_E 	:= oFWLayer:getWinPanel( "ESQUERDA"	,"WINH01"	,"HEADER" ) 
	oHeader_C  	:= oFWLayer:getWinPanel( "CENTRO"	,"WINH02"	,"HEADER" ) 
	oHeader_D  	:= oFWLayer:getWinPanel( "DIREITA"	,"WINH03"	,"HEADER" ) 

	oSay:= TSay():New( 002,002,	{||'CNPJ/CPF: '	+ P19->P19_CGC	+ ' '						}	,oHeader_E,,,,,,.T.,,,100,10 )
	oSay:= TSay():New( 012,002,	{||'Código: '	+ SA2->A2_COD	+ ' - Loja: ' + SA2->A2_LOJA}	,oHeader_E,,,,,,.T.,,,100,10 )
	oSay:= TSay():New( 022,002,	{||'Nome: '		+ SA2->A2_NOME								}	,oHeader_E,,,,,,.T.,,,150,20 )

	//--------------------------------------------------------------------------------------

	oButton1 := TButton():New( 002,002,	"Processar Todos"	,oHeader_D	,{|| Processar()	}	,60,10,,,.F.,.T.,.F.,,.F.,,,.F. )
	oButton2 := TButton():New( 017,002, "Analisar Envios"	,oHeader_D	,{|| AnalisEnv()	}	,60,10,,,.F.,.T.,.F.,,.F.,,,.F. )
	oButton3 := TButton():New( 032,002, "Reenviar ID"	    ,oHeader_D	,{|| U_xEnvP19()	}	,60,10,,,.F.,.T.,.F.,,.F.,,,.F. )
	oButton4 := TButton():New( 047,002,	"Sair"				,oHeader_D	,{|| oDlgVP19:End()	}	,60,10,,,.F.,.T.,.F.,,.F.,,,.F. )

	oFWLayer:addLine( "CORPO"	,070	,.F.			 )
	oFWLayer:addCollumn( "ALL"	,100	,.T.	,"CORPO" )	

	oFWLayer:addWindow( "ALL"	,"WIND01"	,"Dados"	,100,.F.,.T.,{||},"CORPO", ) 	
	oBody_E := oFWLayer:getWinPanel("ALL"	,"WIND01"	,"CORPO" ) 

	//---------------------------------------------------------------------------------------

	oFwBrwMaster := FWBrowse():New(oHeader_C)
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

	oFwBrwDetail:SetArray(aDados[nLinePos][8])

	//P20_STAREC
	If (nI := Len(aDados[nLinePos][8][1]) - 1) > 0
		oFwBrwDetail:AddLegend( {||aDados[nLinePos][8][oFwBrwDetail:nAt][nI] == '1' }	,"BR_BRANCO"	,"Não Enviado" 				,"1")
		oFwBrwDetail:AddLegend( {||aDados[nLinePos][8][oFwBrwDetail:nAt][nI] $ '23' } 	,"BR_VERDE"		,"Enviado com Sucesso" 		,"1")
	//	oFwBrwDetail:AddLegend( {||aDados[nLinePos][8][oFwBrwDetail:nAt][nI] == '2' } 	,"BR_AZUL"		,"Envio do Sincronismo"		,"1")
	//	oFwBrwDetail:AddLegend( {||aDados[nLinePos][8][oFwBrwDetail:nAt][nI] == '3' } 	,"BR_VERDE"		,"Envio da Liquidação"		,"1")
		oFwBrwDetail:AddLegend( {||aDados[nLinePos][8][oFwBrwDetail:nAt][nI] == '4' } 	,"BR_VERMELHO"	,"Falha no Envio DealerNet"	,"1")
		oFwBrwDetail:AddLegend( {||aDados[nLinePos][8][oFwBrwDetail:nAt][nI] == '9' } 	,"BR_CANCEL"	,"Envio Cancelado"			,"1")
	EndIf

	//P20_STATUS
	oFwBrwDetail:AddLegend( {|| aTail(aDados[nLinePos][8][oFwBrwDetail:nAt]) == '1'	} 	,"BR_BRANCO"	,"Aguardando Processamento"	,"2")
	oFwBrwDetail:AddLegend( {|| aTail(aDados[nLinePos][8][oFwBrwDetail:nAt]) == '2' } 	,"BR_LARANJA"	,"Em Processamento" 		,"2")
	oFwBrwDetail:AddLegend( {|| aTail(aDados[nLinePos][8][oFwBrwDetail:nAt]) == '3' } 	,"BR_VERDE"		,"Processado com Sucesso"	,"2")
	oFwBrwDetail:AddLegend( {|| aTail(aDados[nLinePos][8][oFwBrwDetail:nAt]) == '4' } 	,"BR_VERMELHO"	,"Erro no Processamento" 	,"2")
	oFwBrwDetail:AddLegend( {|| aTail(aDados[nLinePos][8][oFwBrwDetail:nAt]) == '5' } 	,"BR_CANCEL"	,"Processamento Cancelado"	,"2")

	fMontaHead("DETAIL")

	oFwBrwMaster:SetChange( {|| nLinePos := oFwBrwMaster:nAt, oFwBrwDetail:SetArray(aDados[nLinePos][8]), oFwBrwDetail:Refresh() } ) 

	oFwBrwDetail:Activate()
	oFwBrwMaster:Activate()
	oDlgVP19:Activate(,,,.T.)

Return


/*/{Protheus.doc} MontaDados
Monta dados que vai exibir na tela
@type 		static function
@author 	Claudio Guidi 
@since 		14/05/2025
@history 	26/03/2025	,Plinio Ribeiro	,Melhorias de performance
@version 	12.1.2410
/*/
Static Function MontaDados()

	Local aRet		As Array
	Local cAlias	As Character
	Local cQuery	As Character

	aRet := {{P19->P19_EMP,P19->P19_DIVIS,P19->P19_FIL,P19->P19_DATA,P19->P19_NUMDOC,IIf(AllTrim(P19->P19_MOTOPR)=="1","Inclusão","Cancelamento"),0,{}}}

	cQuery 	:= "SELECT R_E_C_N_O_ AS P20_RECNO FROM " + RetSqlName("P20") + " "
	cQuery 	+= "WHERE D_E_L_E_T_ = ? AND P20_FILIAL = ? AND P20_IDP19 = ? "

	cAlias  := MPSysOpenQuery(ChangeQuery(cQuery),,,,{' ',xFilial('P20'),P19->P19_ID})

	While (cAlias)->(!Eof())

		P20->(DbGoTo((cAlias)->P20_RECNO))

		aAdd(aRet[1][8]	,	{	P19->P19_EMP,							;	//01
								P19->P19_DIVIS,							;	//02
								P20->P20_CTBRAZ,						;	//03
								P20->P20_NUMATR,						;	//04
								P19->P19_TPDOC,							;	//05
								P19->P19_DTLANC,						;	//06
								P20->P20_DTBASE+Val(P20->P20_DIADES),	;	//07
								P19->P19_NUMDOC,						;	//08
								P20->P20_ITEMCT,						;	//09
								P20->P20_VLRPAG,						;	//10
								P20->(Recno()),							;	//11
								P20->P20_STAREC /*TPLIN*/,				;	//12
								P20->P20_STATUS							;	//13
							}	)

		If P20->P20_TPLIN == "2"
			aRet[1][7] += Abs(P20->P20_VLRPAG)
		EndIf

		(cAlias)->(DbSkip())

	End

	(cAlias)->(DbCloseArea())

Return aRet


/*/{Protheus.doc} 
Cria as colunas Header do Browse - Array
@type 	static function
@author Plinio Ribeiro
@since 	28/03/2025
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
		aFields := {"P19_EMP","P19_DIVIS","P19_FIL","P19_DATA","P19_NUMDOC","P19_MOTOPR","P20_VLRPAG"}
		cChange := "aDados[oFwBrwMaster:nAt]"
		oBrowse := oFwBrwMaster
	ElseIf cOption = "DETAIL"
		aFields := {"P19_EMP","P19_DIVIS","P20_CTBRAZ","P20_NUMATR","P19_TPDOC","P19_DTLANC","P20_DTBASE","P19_NUMDOC","P20_ITEMCT","P20_VLRPAG"}
		cChange := "aDados[nLinePos][8][oFwBrwDetail:nAt]"
		oBrowse := oFwBrwDetail
	ElseIf cOption == "HIST"
		aFields := {"P19_EMP","P19_DIVIS","P20_CTBRAZ","P20_NUMATR","P19_TPDOC","P19_DTLANC","P20_DTBASE","P19_NUMDOC","P20_ITEMCT","P20_VLRPAG"}
		cChange := "aHistReg[oFwBrwHist:nAt]"
		oBrowse := oFwBrwHist
	Else
		Return
	EndIf

	If oBrowse <> Nil

		For nI := 1 To Len(aFields)

			If !Empty(aStruct := FWSX3Util():GetFieldStruct(aFields[nI]))

				If aFields[nI] == "P19_MOTOPR" .And. cOption == "MASTER"
					aStruct[3] := 15
				EndIf

				If aFields[nI] == "P20_VLRPAG" .And. cOption == "MASTER"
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
@author	Plinio Ribeiro
@since	28/03/2026
/*/
Static Function Processar()

	Local aRet		As Array
	Local cMsg		As Character
	Local nX 		As Numeric

	//1=Recebido com Sucesso / 1=Aguardando Processamento;5=Falha no Processamento
	If P19->P19_STAREC == "1" .And. P19->P19_STATUS $ "1|5"

		If MsgYesNo("Deseja processar a Integração?") 

			MsAguarde({||aRet:=u_xPrcP19()},"Aguarde...","Processando Registros...")

			//Atualiza Legenda do Browse
			For nX := 1 To Len(aDados[nLinePos][8])
				P20->(DbGoTo(aDados[nLinePos][8][nX][11]))
				aDados[nLinePos][8][nX][12] := P20->P20_STAREC
				aDados[nLinePos][8][nX][13] := P20->P20_STATUS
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
	
		If P19->P19_STAREC == "9"
			cMsg := "Falha no Recebimento"
		ElseIf P19->P19_STATUS $ "0"
			cMsg := "Em Processamento"
		ElseIf P19->P19_STATUS $ "23"
			cMsg := "Enviado com Sucesso"
		ElseIf P19->P19_STATUS $ "4"
			cMsg := "Falha no Envio DealerNet"
		ElseIf P19->P19_STATUS == "9"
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
Exibe todas as linhas enviadas 

Sem ação somente exibição e análise [Browser]

@type 		static function
@author 	TOTVS
@since 		23/10/2025
@history	27/03/2026,	Plinio Ribeiro,	Ajustes nas Legendas e melhorias de performance
@version 	12.1.2410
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
	cQuery 	:= "SELECT R_E_C_N_O_ AS P20_RECNO FROM " + RetSqlName("P20") + " "
	cQuery 	+= "WHERE D_E_L_E_T_ = ? AND P20_FILIAL = ? AND P20_IDP19 = ? "

	cAlias  := MPSysOpenQuery(ChangeQuery(cQuery),,,,{' ',xFilial('P20'),P19->P19_ID})

    While (cAlias)->(!Eof())

		P20->(DbGoTo((cAlias)->P20_RECNO))

        aAux :=	{	P19->P19_EMP,							;	//01
					P19->P19_DIVIS,							;	//02
					P20->P20_CTBRAZ,						;	//03
					P20->P20_NUMATR,						;	//04
					P19->P19_TPDOC,							;	//05
					P19->P19_DTLANC,						;	//06
					P20->P20_DTBASE+Val(P20->P20_DIADES),	;	//07
					P19->P19_NUMDOC,						;	//08
					P20->P20_ITEMCT,						;	//09
					P20->P20_VLRPAG,						;	//10
					P20->P20_STAREC,						;	//11
					P20->P20_STATUS							;	//12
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

		cMemoREC  := P19->P19_MSGREC
		cMemoPRC  := P19->P19_MSGPRC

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

		//[Recebimento] - LEGENDA (P20_STAREC)
		oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,11] == '1'"	,"BR_BRANCO"	,"Não enviado"				,"1")
		oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,11] $ '23'"	,"BR_VERDE"		,"Enviado com Sucesso" 		,"1")
	//	oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,11] == '2'"	,"BR_AZUL"		,"Envio do Sincronismo"		,"1")
	//	oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,11] == '3'"	,"BR_VERDE"		,"Envio da Liquidação"		,"1")
		oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,11] == '4'"	,"BR_VERMELHO"	,"Falha no Envio DealerNet"	,"1")
		oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,11] == '9'"	,"BR_CANCEL"	,"Envio Cancelado"			,"1")

		//[Processamento] - Regras (P20_STATUS)
		oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,12] == '1'"	,"BR_BRANCO"	,"Aguardando Processamento"	,"2")
		oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,12] == '2'"	,"BR_LARANJA"	,"Em Processamento"			,"2")
		oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,12] == '3'"	,"BR_VERDE"		,"Processado com Sucesso"	,"2")
		oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,12] == '4'"	,"BR_VERMELHO"	,"Erro no Processamento"	,"2")
		oFwBrwHist:AddLegend( "aHistReg[oFwBrwHist:nAt,12] == '5'"	,"BR_CANCEL"	,"Processamento Cancelado"	,"2")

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


/*/{Protheus.doc} xCanP19
Cancela a Integração DealerNet - Contas a Pagar
@author	Plinio Ribeiro
@since	28/03/2026
/*/
User Function xCanP19()

	If P19->P19_STATUS == "9"
		MsgStop("Integração já Cancelada","Atenção")

	ElseIf P19->P19_STATUS <> "1"
		MsgAlert("Integração <b>processada</b> não pode der Cancelada","Atenção")

	ElseIf MsgNoYes("Após o cancelamento esta integração não será executada!" + CRLF + CRLF + ;
					"Confirma o Cancelamento?", "Atenção")

		RecLock("P19",.F.)
		P19->P19_STATUS := "9"
		P19->P19_MSGPRC	:= P19->P19_MSGPRC+"[xCadP19 "+DTOC(Date())+" "+Time()+"] Integração CANCELADA - Usuário : "+AllTrim(cUserName) + CRLF
		P19->(MsUnLock())

	EndIf

Return


/*/{Protheus.doc} xPrcP19
Função Inclusão de Titulos a Pagar
@type 	function
@author Plinio Ribeiro
@since 	28/03/2026
@params	nRecP19		,Numeric	,Recno da Tabela P19
@return	aRet		,Array		,[1]=TRUE (bem sucedido);FALSE (falha no processmanto)
								,[2]=Mensagem do Processamento
/*/
User Function xPrcP19(nRecP19)

	Local aAreas		As Array
	Local aTabSM0		As Array
	Local aTitulo  		As Array
	Local aRegP20		As Array
	Local aCabCT2		As Array
	Local aLinCT2		As Array
	Local cAlias		As Character
	Local cQuery		As Character
	Local cFilBkp		As Character
	Local cNroCGC  		As Character
	Local cCodNat		As Character
	Local cNumero		As Character
	Local cPrefix		As Character
	Local cParcel		As Character
	Local cTipTit		As Character

	Local cStsP19		As Character
	Local cStsErr		As Character
	Local cStatus		As Character
	Local cTxtOri		As Character
    Local cHistor		As Character
	Local cCtaFor		As Character
	Local cConta		As Character
	Local cCusto		As Character
	Local cLucro		As Character
	Local cItemD 		As Character
	Local cItemC 		As Character
	Local cAtivo		As Character

	Local cNrLote		As Character
	Local cClVlr		As Character
	Local cItDeb		As Character
	Local cItCre		As Character

	Local dDatVen		As Date
	Local nP20			As Numeric
	Local nAux    		As Numeric

	Local aRet			As Array
	Local aRetEnv		As Array

	Local lInclui		As Logical
	Local lEnvFat		As Logical

	Default nRecP19		:= P19->(RecNo())

	If Type("cEmpAnt") <> "C" .Or. Empty(cEmpAnt)
		Return({.F.,"Grupo de Empresa inválido."})
	EndIf

	Private lMsHelpAuto 	:= .T.
	Private lAutoErrNoFile 	:= .T.
	Private lMsErroAuto 	:= .F.

	aRet 	:= 	{.T.,"Processado com Sucesso"}
	
	aAreas	:= 	{	P19->(FwGetArea()),	;
					P20->(FwGetArea()),	;
					SA2->(FWGetArea()),	;
					SE2->(FWGetArea()),	;
					CT1->(FWGetArea()),	;
					FwGetArea()			}
	
	aTabSM0 := FWLoadSM0()

	cFilBkp	:= cFilAnt

	P19->(DbGoto(nRecP19))

	cStsP19 := AllTrim(P19->P19_STATUS)
	cStsErr := "9" //Erro de Sincronizacao (Status DealerNet)
	cStatus := "0"
	
	//Em Processamento há mais de 1 hora retorna Status para Aguardando Processamento
	If cStsP19 == "0" 
		If P19->P19_DATPRC < Date() .Or. ElapTime(P19->P19_HORPRC,Time()) >= "01:00:00"
			cStsP19 := IIf(Empty(P19->P19_STAPRC),"1",P19->P19_STAPRC)
		Else
			aRet := {.F.,"Integração em Processamento - Nro. Referência: " + AllTrim(P19->P19_NUMDOC)}
		EndIf
	EndIf
	
	//Falha no envio DealerNet - Limite de reenvios via Schedule
	nP20 := 0
	If cStsP19 $ "4|9" .And. IsBlind() .And. FWIsInCallStack("U_J01DCPAG")
		cHistor := Upper(StrTran(AllTrim(P19->P19_MSGPRC),CRLF))
		nAux := 0
		While .T.
			If (nAux := At("FALHA NO ENVIO DEALERNET",cHistor,++nAux)) == 0
				Exit
			EndIf
			nP20 ++
		End
		If nP20 > 6
			aRet := {.F.,"Falha no envio DealerNet. Tentativas: " + cValToChar(nP20) + " - Nro. Referência: " + AllTrim(P19->P19_NUMDOC)}
		ElseIf P19->P19_DATPRC >= Date() .And. ElapTime(P19->P19_HORPRC,Time()) <= "00:10:00"
			aRet := {.F.,"Falha no envio DealerNet. Reenvio aguardando 10 minutos - Nro. Referência: " + AllTrim(P19->P19_NUMDOC)}
		EndIf 
	EndIf

	If !aRet[1]

		//Atualiza ultima mensagem de Processamento - Tabela P19 
		RecLock("P19",.F.)
		If nP20 > 6
			P19->P19_STATUS	:= "9"	//Processamento Cancelado
		EndIf
		P19->P19_MSGULT	:= "[xCadP19 "+DTOC(Date())+" "+Time()+"] " + StrTran(aRet[2],CRLF,"|")
		P19->(MsUnLock())

		aEval(aAreas, {|x| FwRestArea(x)})
		Return(aRet)
		
	EndIf

	//Em Processamento
	RecLock("P19",.F.)
	P19->P19_STATUS	:= "0"
	P19->P19_STAPRC	:= cStsP19
	P19->P19_DATPRC := Date()
	P19->P19_HORPRC	:= Time()
	P19->(MsUnLock())

	//Validação da Empresa, Filial e Divisão (CAOA)
	If (nAux := aScan(aTabSM0,{|x|x[1]==cEmpAnt .And. x[3]==AllTrim(P19->P19_EMP) .And. x[5]==AllTrim(P19->P19_FIL) .And. Right(x[18],4)==AllTrim(P19->P19_DIVIS)})) > 0
		cFilAnt := aTabSM0[nAux][02]
		cNumEmp := cEmpAnt + cFilAnt
	Else
		aRet := {.F.,"Empresa: "+AllTrim(P19->P19_EMP)+ " - Filial: "+AllTrim(P19->P19_FIL)+" - Divisão: "+AllTrim(P19->P19_DIVIS)+" inválidas."}
	EndIf

	//Validacao do Motivo da Operação
	If aRet[1] .And. ("|"+AllTrim(P19->P19_MOTOPR)+"|" $ "|1|2|")
		lInclui	:= AllTrim(P19->P19_MOTOPR) == "1"
	ElseIf aRet[1]
		aRet := {.F.,"Motivo da Operação inválido."}
	EndIf

	If aRet[1] .And. cStsP19 <> "4"
		//Validacao do CPF/CNPJ
		If Empty(cNroCGC := PadR(P19->P19_CGC,GetSX3Cache("A2_CGC","X3_TAMANHO")))
			aRet := {.F.,"CPF/CNPJ Não informado neste documento"}
		Else
			//Validacao do Fornecedor
			SA2->(DbSetOrder(3)) //A2_FILIAL+A2_CGC
			If SA2->(DbSeek(xFilial("SA2")+cNroCGC))
				If SA2->A2_MSBLQL <> "2"
					RecLock("SA2",.F.)
					SA2->A2_MSBLQL	:= "2"
					SA2->(MsUnLock())
				EndIf
			Else
				aRet := {.F.,"Fornecedor não Cadastrado - CPF/CNPJ: " + AllTrim(cNroCGC)}
			EndIf
		EndIf
	EndIf

	If aRet[1] .And. cStsP19 <> "4"
		//Validação do Lote Contábil
		cQuery  := "SELECT P18_LOTE NRLOTE FROM " +RetSqlName("P18") + " WHERE D_E_L_E_T_= ? "
		cQuery	+= "AND P18_FILIAL = ? AND P18_PROCES = ? AND P18_TPPROC = ? AND P18_USUARI = ?"
		cNumero := SuperGetMV("FS_DLRNETU",.F.,"000000")
		If Empty(cNrLote := MPSysExecScalar(ChangeQuery(cQuery),"NRLOTE",{' ',xFilial("P18"),'02',IIf(lInclui,'1','2'),cNumero}))
			aRet := {.F.,"Lote Contábil não encontrado na tabela P18 para o usuário DealerNet "+cNumero+". Verifique o parametro FS_DLRNETU."}
		EndIf
	EndIf

	If aRet[1] .And. cStsP19 <> "4"
		//Validacao do Periodo Contabil - CTG_STATUS (1=Aberto;2=Fechado;3=Transportado;4=Bloqueado)
		cQuery	:= "SELECT CTG_STATUS STATUS FROM " + RetsqlName("CTG") + " "
		cQuery	+= "WHERE D_E_L_E_T_ = ? AND CTG_FILIAL = ? AND CTG_DTINI <= ? AND CTG_DTFIM >= ?"
		cStatus := MpSysExecScalar(ChangeQuery(cQuery),"STATUS",{' ',xFilial("CTG"),DTOS(P19->P19_DATA),DTOS(P19->P19_DATA)})
		If cStatus <> "1"
			aRet := {.F.,"Não foi possível processar. O período contábil não está aberto em " + DTOC(P19->P19_DATA) + ". Por favor, verifique a data e tente novamente."}
			cStsErr := "5" //Período Contábil Fechado (Status DealerNet)
		EndIf
	EndIf

	If aRet[1] .And. cStsP19 <> "4"
		//Validacao da Natureza Tipo CAOA - ED_USO (0=Livre; 1=Contas a receber; 2=Contas a pagar; 3=Mov. Bancario)
		cQuery	:= "SELECT ISNULL(ED_CODIGO,'') AS CODSED FROM " +RetSqlName("SED") + " "
		cQuery 	+= "WHERE D_E_L_E_T_ = ? AND ED_FILIAL = ? AND ED_XTIPO = ? AND ED_MSBLQL <> ? AND ED_USO IN (?,?) "
		cQuery 	+= "ORDER BY ED_USO DESC"
		cTipTit := PadR(P19->P19_TPDOC,GetSX3Cache("ED_XTIPO","X3_TAMANHO"))
		If Empty(cCodNat := MPSysExecScalar(ChangeQuery(cQuery),"CODSED",{' ',xFilial("SED"),cTipTit,'1','0','2'}))
			aRet := {.F.,"A natureza contábil para o tipo de documento '"+AllTrim(cTipTit)+"' não foi encontrada. Favor cadastrar a natureza no módulo Contábil (Tabela SED) antes de prosseguir."}
		EndIf
	EndIf

	aRegP20	:= 	{}

	If aRet[1]
		//Seleciona os Registros Financeiros e Contábeis para o Processamento	
		cQuery 	:= "SELECT P20_TPLIN, P20_ITEMCT, R_E_C_N_O_ AS P20_RECNO "
		cQuery	+= "  FROM " + RetSqlName("P20") + " "
		cQuery  += " WHERE D_E_L_E_T_ = ? AND P20_FILIAL = ? AND P20_IDP19 = ? "
		cQuery 	+= " ORDER BY P20_TPLIN, P20_ITEMCT"
		cAlias  := MPSysOpenQuery(ChangeQuery(cQuery),,,,{' ',xFilial('P20'),P19->P19_ID})
		(cAlias)->(DbGoTop())
		While (cAlias)->(!Eof())
			aAdd(aRegP20,(cAlias)->P20_RECNO)
			(cAlias)->(DbSkip())
		End
		(cAlias)->(DbCloseArea())
	Else
		cStatus := "5"	//5=Falha no Processamento
	EndIf

	If aRet[1] .And. Empty(aRegP20)
		aRet := {.F.,"Dados não encontrados - Nro. Referência: " + AllTrim(P19->P19_NUMDOC)}
		cStatus := "#"
	EndIf

	If aRet[1] .And. cStsP19 <> "4"

		For nP20 := 1 To Len(aRegP20)

			P20->(DbGoTo(aRegP20[nP20]))

			If P20->P20_TPLIN == "2"	
				cConta	:= PadR(SA2->A2_CONTA,GetSX3Cache("CT1_CONTA","X3_TAMANHO"))
			Else
				cConta	:= PadR(P20->P20_CTBRAZ	,GetSX3Cache("CT1_CONTA","X3_TAMANHO"))
			EndIf

			CT1->(DbSetOrder(1)) //CT1_FILIAL+CT1_CONTA
			If CT1->(!DbSeek(xFilial("CT1")+cConta))
				aRet := {.F.,"Conta Contábil: " + AllTrim(cConta) + " não cadastrada! Nro. Atribuição: "+ AllTrim(P20->P20_NUMATR) + "."}
			ElseIf CT1->CT1_BLOQ <> "2"
				aRet := {.F.,"Conta Contábil: " + AllTrim(cConta) + " Bloqueada! Nro. Atribuição: "+ AllTrim(P20->P20_NUMATR) + "."}
			EndIf

			If !aRet[1]
				cStatus := "5"	//5=Falha no Processamento
				Exit
			EndIf

		Next

	EndIf

	If aRet[1] .And. cStsP19 <> "4"

		//Altera Status para Processamento - Tabela P20
		For nP20 := 1 To Len(aRegP20)
			P20->(DbGoTo(aRegP20[nP20]))
			If P20->(!Eof()) .And. P20->(!Deleted())
				RecLock("P20",.F.)
				P20->P20_STATUS := "2"	//2=Em Processamento
				P20->(MsUnLock())
			EndIf
		Next

		BEGIN TRANSACTION

			//1. DADOS FINANCEIROS
			For nP20 := 1 To Len(aRegP20)

				P20->(DbGoTo(aRegP20[nP20]))

				If P20->(Eof()) .Or. P20->(Deleted()) .Or. P20->P20_STATUS <> "2"
					aRet := {.F.,"Falha na integração [FINA050] - Nro. Documento: "+AllTrim(P19->P19_NUMDOC)+" - Registro "+cValToChar(aRegP20[nP20])+" inválido."}
					Exit
				EndIf

				//Somente dados do Financeiro
				If P20->P20_TPLIN <> "2"
					Loop
				EndIf

				//Numero / Prefixo do Titulo
				cNumero := AllTrim(P19->P19_NUMDOC)
				cPrefix := ""

				//Separacao do Numero / Prefixo
				For nAux := Len(cNumero) To 1 Step -1
					If SubStr(cNumero,nAux,1) $ "/-"
						Exit
					EndIf
				Next

				//Atribui o Numero / Prefixo
				If nAux > 1
					cPrefix := SubStr(cNumero,nAux+1)
					cNumero := Left(cNumero,nAux-1)
				EndIf

				//Separacao da Parcela
				If (nAux := RAt("-",P20->P20_NUMATR)) = 0
					nAux := RAt("/",P20->P20_NUMATR)
				EndIf

				cParcel := IIf(nAux>1,AllTrim(SubStr(P20->P20_NUMATR,nAux+1)),"")
				cTipTit := IIf(P20->P20_VLRPAG<0,"NF","NDF")
				dDatVen	:= P20->P20_DTBASE 	+ Val(P20->P20_DIADES)		

				cNumero := PadR(cNumero,GetSX3Cache("E2_NUM"	,"X3_TAMANHO"))
				cPrefix := PadR(cPrefix,GetSX3Cache("E2_PREFIXO","X3_TAMANHO"))
				cParcel := PadR(cParcel,GetSX3Cache("E2_PARCELA","X3_TAMANHO"))
				cTipTit := PadR(cTipTit,GetSX3Cache("E2_TIPO"	,"X3_TAMANHO"))

				If !lInclui
					SE2->(DbSetOrder(1)) //E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA
					If SE2->(DbSeek(xFilial("SE2")+cPrefix+cNumero+cParcel+cTipTit+SA2->(A2_COD+A2_LOJA)))
						If SE2->E2_SALDO == SE2->E2_VALOR
							RecLock("SE2",.F.)
							SE2->E2_LA := " "
							SE2->(MsUnLock())
						Else
							aRet := {.F.,"Falha na exclusão do Título, pois o mesmo já sofreu baixas."}
							cStsErr := "6"	//Documento Compensado (Status DealerNet)
							Exit
						EndIf
					EndIf
				EndIf

				aTitulo :=	{	{"E2_PREFIXO"	,cPrefix				,Nil},	;
								{"E2_NUM"		,cNumero				,Nil},	;
								{"E2_PARCELA"	,cParcel				,Nil},	;
								{"E2_TIPO"		,cTipTit                ,Nil},	;
								{"E2_FORNECE"	,SA2->A2_COD            ,Nil},	;
								{"E2_LOJA"		,SA2->A2_LOJA           ,Nil}	;
							}

				If lInclui

					aAdd(aTitulo,{"E2_EMISSAO"	,P19->P19_DTLANC        ,Nil})
					aAdd(aTitulo,{"E2_NATUREZ"	,cCodNat                ,Nil})
					aAdd(aTitulo,{"E2_VENCTO"	,dDatVen                ,Nil})
					aAdd(aTitulo,{"E2_VENCREA"	,DataValida(dDatVen,.T.),Nil})
					aAdd(aTitulo,{"E2_HIST"		,P20->P20_HIST			,Nil})
					aAdd(aTitulo,{"E2_VALOR"	,Abs(P20->P20_VLRPAG)   ,Nil})						
					aAdd(aTitulo,{"E2_ORIGEM"	,"CTPAGP20"    			,Nil})
					aAdd(aTitulo,{"E2_LA"		,"S"    				,Nil})
					aAdd(aTitulo,{"E2_XIDP20"	,P20->P20_ID       		,Nil})
					aAdd(aTitulo,{"E2_XEMP"		,P19->P19_EMP           ,Nil})
					aAdd(aTitulo,{"E2_XDIVIS"	,P19->P19_DIVIS         ,Nil})
					aAdd(aTitulo,{"E2_XFIL"		,P19->P19_FIL           ,Nil})
					aAdd(aTitulo,{"E2_XREFER"	,P19->P19_NUMDOC		,Nil})
					aAdd(aTitulo,{"E2_XTPSAP"	,P19->P19_TPDOC         ,Nil})
					aAdd(aTitulo,{"E2_XCHASSI"	,P19->P19_HIST1			,Nil})
					aAdd(aTitulo,{"E2_XCONPAG"	,P20->P20_CODPG         ,Nil})
					aAdd(aTitulo,{"E2_XNUMATR"	,P20->P20_NUMATR        ,Nil})
					aAdd(aTitulo,{"E2_XPLACA"	,P20->P20_CHAV1 		,Nil})
					aAdd(aTitulo,{"E2_XTPBLQ"	,P20->P20_CHVBLQ 		,Nil})
					aAdd(aTitulo,{"E2_XIDEXTE"	,P20->P20_IDEXTE	    ,Nil})
					aAdd(aTitulo,{"E2_XBLOCKP"	,"A"				    ,Nil})

				EndIf

				aTitulo := FWVetByDic(aTitulo,"SE2",.F.)

				//Atribui as Perguntas FIN050
				Pergunte("FIN050",.F.)
				//Armazena as Perguntas FIN050
				aTabSM0	:= {MV_PAR01,MV_PAR02,MV_PAR03,MV_PAR04}
				//Altera as Perguntas FIN050
				SetMVValue("FIN050","MV_PAR01",2)	//Mostra Lanc Contab ?	1=Sim;2=Nao
				SetMVValue("FIN050","MV_PAR02",2)	//Contab.Tit.Provisor ?	1=Sim;2=Nao
				SetMVValue("FIN050","MV_PAR03",2)	//Inf.Ctas no rateio ?	1=Sim;2=Nao
				SetMVValue("FIN050","MV_PAR04",2)	//Contabiliza on Line ?	1=Sim;2=Nao

				MSExecAuto({|x,y,z|Fina050(x,y,z)},aTitulo,,IIf(lInclui,3,5))

				//Restaura as Perguntas FIN050
				For nAux := 1 To Len(aTabSM0)
					SetMVValue("FIN050","MV_PAR"+StrZero(nAux,2),aTabSM0[nAux])
				Next

				If lMsErroAuto 
					aRet := {.F.,"Falha na " + IIf(lInclui,"inclusão","exclusão") + " do Título" + CRLF}
					aTitulo := GetAutoGRLog()
					For nAux := 1 To Len(aTitulo)
						aRet[2] += aTitulo[nAux] + CRLF
					Next			
					fErase(NomeAutoLog())
					Exit
				EndIf

			Next

			//2. DADOS CONTABEIS
			If aRet[1]

				cClVlr 	:= PadR(AllTrim(SuperGetMV("FS_DLRNETV",.F.,"1000")),GetSX3Cache("CT2_CLVLDB","X3_TAMANHO"))
				cItDeb 	:= PadR(AllTrim(SuperGetMV("FS_DLRNETS",.F.,"OU"))	,GetSX3Cache("CT2_ITEMD" ,"X3_TAMANHO"))
				cItCre 	:= PadR(AllTrim(SuperGetMV("FS_DLRNETT",.F.,"OU"))	,GetSX3Cache("CT2_ITEMC" ,"X3_TAMANHO"))
				cAtivo	:= PadR(AllTrim(P19->P19_HIST1)						,GetSX3Cache("CT2_AT02DB","X3_TAMANHO"))

				cTxtOri	:= "Dealernet P20 - " + AllTrim(FWTimeStamp(2))
				cCtaFor	:= PadR(SA2->A2_CONTA,GetSX3Cache("CT1_CONTA","X3_TAMANHO"))
				cHistor := PadR("NF-"+AllTrim(P19->P19_NUMDOC)+"|FORN-"+SA2->(A2_COD+"/"+A2_LOJA+"-"+AllTrim(A2_NOME)),GetSX3Cache("CT2_HIST","X3_TAMANHO"))

				aCabCT2	:=	{	{"DDATALANC"	,P19->P19_DATA	,Nil	},	;
								{"CLOTE"		,cNrLote		,Nil	},	;
								{"CPADRAO"		,""             ,Nil	}, 	;
								{"NTOTINF"		,0              ,Nil	}, 	;
								{"NTOTINFLOT"	,0              ,Nil	} 	}

				aLinCT2 := {}
				nAux	:= 0

				For nP20 := 1 To Len(aRegP20)

					P20->(DbGoTo(aRegP20[nP20]))

					If P20->(Eof()) .Or. P20->(Deleted()) .Or. P20->P20_STATUS <> "2"
						aRet := {.F.,"Falha na integração [CTBA102] - Nro. Documento: "+AllTrim(P19->P19_NUMDOC)+" - Registro "+cValToChar(aRegP20[nP20])+" inválido."}
						Exit
					EndIf

					aTitulo	:=	{	{"CT2_FILIAL"	,xFilial("CT2")		,Nil},	;
									{"CT2_LINHA"	,StrZero(++nAux,3)  ,Nil},	;
									{"CT2_MOEDLC"	,"01"          		,Nil},	;
									{"CT2_CONVER"	,"15555"            ,Nil},	;
									{"CT2_TPSALD"	,"1"				,Nil},	;
									{"CT2_HP"		,""           		,Nil},	;
									{"CT2_HIST"		,cHistor   	        ,Nil},	;
									{"CT2_ORIGEM"	,cTxtOri   			,Nil},	;
									{"CT2_EMPORI"	,cEmpAnt			,Nil},	;
									{"CT2_FILORI"	,cFilAnt			,Nil},	;
									{"CT2_XREDEA"	,P20->P20_ID		,Nil}	}

					If P20->P20_TPLIN == "2"	
						cConta	:= cCtaFor
						cCusto 	:= ""
						cLucro 	:= cClVlr
					Else
						cConta	:= PadR(P20->P20_CTBRAZ	,GetSX3Cache("CT1_CONTA","X3_TAMANHO"))
						cCusto	:= PadR(P20->P20_CUSTO	,GetSX3Cache("CTT_CUSTO","X3_TAMANHO"))
						cLucro	:= PadR(P20->P20_CLUCRO	,GetSX3Cache("CTH_CLVL" ,"X3_TAMANHO"))
					EndIf

					cItemD := cItDeb
					cItemC := cItCre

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

					If (lInclui .And. P20->P20_VLRPAG > 0) .Or. (!lInclui .And. P20->P20_VLRPAG < 0)
						aAdd(aTitulo,{"CT2_DC"		,"1"		,Nil})
						aAdd(aTitulo,{"CT2_DEBITO"	,cConta		,Nil})
						aAdd(aTitulo,{"CT2_CREDIT"	,""   		,Nil})
						aAdd(aTitulo,{"CT2_CCD"		,cCusto  	,Nil})
						aAdd(aTitulo,{"CT2_CCC"		,""		    ,Nil})
						aAdd(aTitulo,{"CT2_CLVLDB"	,cLucro 	,Nil})
						aAdd(aTitulo,{"CT2_CLVLCR"	,""         ,Nil})
						aAdd(aTitulo,{"CT2_ITEMD"	,cItemD   	,Nil})
						aAdd(aTitulo,{"CT2_ITEMC"	,""         ,Nil})
						aAdd(aTitulo,{"CT2_AT02DB"	,cAtivo		,Nil})
						aAdd(aTitulo,{"CT2_AT02CR"	,""			,Nil})
					Else 					
						aAdd(aTitulo,{"CT2_DC"		,"2"		,Nil})
						aAdd(aTitulo,{"CT2_DEBITO"	,""   		,Nil})
						aAdd(aTitulo,{"CT2_CREDIT"	,cConta		,Nil})
						aAdd(aTitulo,{"CT2_CCD"		,""   		,Nil})
						aAdd(aTitulo,{"CT2_CCC"		,cCusto     ,Nil})
						aAdd(aTitulo,{"CT2_CLVLDB"	,""   		,Nil})
						aAdd(aTitulo,{"CT2_CLVLCR"	,cLucro     ,Nil})
						aAdd(aTitulo,{"CT2_ITEMD"	,""   		,Nil})
						aAdd(aTitulo,{"CT2_ITEMC"	,cItemC		,Nil})
						aAdd(aTitulo,{"CT2_AT02DB"	,""			,Nil})
						aAdd(aTitulo,{"CT2_AT02CR"	,cAtivo		,Nil})
					EndIf

					aAdd(aTitulo,{"CT2_VALOR"	,Abs(P20->P20_VLRPAG)	,Nil})

					aTitulo := FWVetByDic(aTitulo,"CT2",.F.)

					aAdd(aLinCT2,aTitulo)

				Next

				If aRet[1] .And. Len(aLinCT2) > 0
				
					MSExecAuto({|x,y,z|Ctba102(x,y,z)},aCabCT2,aLinCT2,3)

					If lMsErroAuto 
						aRet := {.F.,"Falha na geração do Contábil" + CRLF}
						aTitulo := GetAutoGRLog()
						For nAux := 1 To Len(aTitulo)
							aRet[2] += aTitulo[nAux] + CRLF
						Next			
						fErase(NomeAutoLog())
					EndIf

				ElseIf aRet[1]

					aRet := {.F.,"Falha na Contabilização - Nro. Referência: "+ AllTrim(P19->P19_NUMDOC) + ". Nenhum registro contábil foi gerado."}

				EndIf

			EndIf

			If !aRet[1]
				DisarmTransaction()
			EndIf

		END TRANSACTION

	EndIf 
	
	lEnvFat := .T.

	If !(cStatus$"5#")	//5=Falha no Processamento
		
		cStatus := "4"	//4=Falha no Envio DealerNet

		//Atualiza Status de Processamento - Tabela P20
		If cStsP19 <> "4"
			For nP20 := 1 To Len(aRegP20)			
				P20->(DbGoTo(aRegP20[nP20]))
				If P20->(!Eof()) .And. P20->(!Deleted())
					RecLock("P20",.F.)
					P20->P20_STATUS := IIf(aRet[1],"3","4")	//3=Processado com Sucesso;4=Erro no Processamento
					P20->(MsUnLock())
				EndIf
			Next
		EndIf

		//Processamento para envio do RETORNOCONTASPAGAR ao DealerNet

		cNumero := ""

		For nP20 := 1 To Len(aRegP20)

			P20->(DbGoTo(aRegP20[nP20]))

			If P20->(Eof()) .Or. P20->(Deleted()) .Or. P20->P20_TPLIN <> "2"
				Loop
			EndIf

			If (lEnvFat	:= Empty(P20->P20_DTFAT) .Or. Empty(P20->P20_IDFAT))

				cNumero := P20->P20_IDFAT

				If aRet[1] .And. Empty(cNumero)

					nAux	:= GetSX3Cache("P20_IDFAT","X3_TAMANHO") - 1

					//Encontra o ultimo ID enviado para o DealerNet
					cQuery 	:= "SELECT MAX(P20_IDFAT) ULTCOD FROM "+RetsqlName("P20")+" "
					cQuery 	+= "WHERE P20_FILIAL = ? AND SUBSTRING(P20_IDFAT,1,1) = ?"
					cTipTit := IIf(lInclui,"I","C")
					cNumero := MpSysExecScalar(ChangeQuery(cQuery),"ULTCOD",{xFilial("P20"),cTipTit})
					cTxtOri := IIf(Empty(cNumero),cTipTit+Replicate("0",nAux),AllTrim(cNumero))

					//Incrementa o ID e valida se pode ser utilizado
					cQuery  := "SELECT P20_IDFAT NUMORD FROM "+RetsqlName("P20")+" "
					cQuery	+= "WHERE P20_FILIAL = ? AND P20_IDFAT = ?"
					While !Empty(cTxtOri)
						cNumero := Left(cTxtOri,1) + StrZero(Val(Right(cTxtOri,nAux))+1,nAux)
						cTxtOri := MpSysExecScalar(ChangeQuery(cQuery),"NUMORD",{xFilial("P20"),cNumero})
					End

					//Grava o ID na Tabela P20
					P20->(DbGoTo(aRegP20[nP20]))
					RecLock("P20",.F.)
					P20->P20_IDFAT	:= cNumero
					P20->(MsUnLock())

				EndIf

				//Envio de retorno DealerNet
				If aRet[1] .And. Empty(cNumero)
					aRetEnv := {"0","Falha na geração do Codigo ERP."}
				Else
					aRetEnv := EnvRetDN("RETORNOCONTASPAGAR", IIf(aRet[1],"1",cStsErr), StrTran(aRet[2],CRLF,"|"), cNumero)
				EndIf

				If aRetEnv[1] == "0"	//Falha no Envio DealerNet
					If aRet[1]	//ExecAuto Processado com Sucesso
						If cStsP19 <> "4"
							RecLock("P19",.F.)
							P19->P19_MSGPRC := P19->P19_MSGPRC 	+ "[xCadP19 "+DTOC(Date())+" "+Time()+"] " + aRet[2] + CRLF
							P19->(MsUnLock())
						EndIf
						aRet[2]	:= "Falha no envio DealerNet"	//Mensagem de Erro
					EndIf
					aRet[1] := .F.
				Else	
					cStatus := "2"	//Envio do Sincronismo
				EndIf

				aRet[2] += CRLF + "RETORNOCONTASPAGAR: " + aRetEnv[2] + " - ID Externo: " + AllTrim(P20->P20_IDEXTE)
				If !Empty(cNumero)
					aRet[2] += " - Codigo ERP: " + cNumero 
				EndIf

			EndIf

			//Somente pode existir 1 registro Financeiro
			Exit

		Next

		If lEnvFat

			//Registros Contabeis
			For nP20 := 1 To Len(aRegP20)

				P20->(DbGoTo(aRegP20[nP20]))

				If P20->(Eof()) .Or. P20->(Deleted())
					Loop
				EndIf

				//Atualiza Status de Envio - Tabela P20
				RecLock("P20",.F.)
				P20->P20_STAREC := cStatus	//2=Envio do Sincronismo;4=Falha no Envio DealerNet
				If P20->P20_TPLIN == "2"
					P20->P20_DTFAT	:= IIf(cStatus=="2",dDataBase,CTOD(""))
				EndIf
				P20->(MsUnLock())

				If cStatus == "2" .And. P20->P20_TPLIN == "2"
					//Grava o ID na Tabela SE2
					cTxtOri := PadR(P20->P20_ID,GetSX3Cache("E2_XIDP20","X3_TAMANHO"))
					cQuery 	:= "SELECT R_E_C_N_O_ AS E2_RECNO FROM " + RetSqlName("SE2") + " WHERE D_E_L_E_T_ = ? "
					cQuery  += "AND E2_FILIAL = ? AND E2_ORIGEM = ? AND E2_XIDP20 = ? "
					If (nAux := MpSysExecScalar(ChangeQuery(cQuery),"E2_RECNO",{' ',xFilial('SE2'),'CTPAGP20',cTxtOri})) > 0
						SE2->(DbGoTo(nAux))
						RecLock("SE2",.F.)
						SE2->E2_XINTEG := cNumero
						SE2->(MsUnLock())
					EndIf
				EndIf

				If cStatus == "2" 
					//Grava o ID na Tabela CT2
					cTxtOri := PadR(P20->P20_ID,GetSX3Cache("CT2_XREDEA","X3_TAMANHO"))
					cQuery 	:= "SELECT R_E_C_N_O_ AS CT2_RECNO FROM " + RetSqlName("CT2") + " WHERE D_E_L_E_T_ = ? "
					cQuery  += "AND CT2_FILIAL = ? AND CT2_ORIGEM LIKE ? AND CT2_XREDEA = ? "
					If (nAux := MpSysExecScalar(ChangeQuery(cQuery),"CT2_RECNO",{' ',xFilial('CT2'),'Dealernet P20%',cTxtOri})) > 0
						CT2->(DbGoTo(nAux))
						RecLock("CT2",.F.)
						CT2->CT2_XIDRTD	:= cNumero
						CT2->(MsUnLock())
					EndIf
				EndIf

			Next

		EndIf

		cStsP19 := cStatus	//2=Envio do Sincronismo;4=Falha no Envio DealerNet

	ElseIf cStatus == "5"

		cStsP19 := "5"	//5=Falha no Processamento

	EndIf 
	
	If !lEnvFat //.Or. cStsP19 == "2"

		For nP20 := 1 To Len(aRegP20)

			P20->(DbGoTo(aRegP20[nP20]))

			If P20->(Eof()) .Or. P20->(Deleted()) .Or. P20->P20_TPLIN <> "2"
				Loop
			EndIf

			If !Empty(P20->P20_DTFAT) .And. P20->P20_STAREC $ "2|4"
				//Armazena o campo P20_ID
				cTxtOri := PadR(P20->P20_ID,GetSX3Cache("CT2_XREDEA","X3_TAMANHO"))
				cQuery 	:= "SELECT R_E_C_N_O_ AS E2_RECNO FROM " + RetSqlName("SE2") + " WHERE D_E_L_E_T_ = ? "
				cQuery  += "AND E2_FILIAL = ? AND E2_ORIGEM = ? AND E2_XIDP20 = ? "
				If (nAux := MpSysExecScalar(ChangeQuery(cQuery),"E2_RECNO",{' ',xFilial('SE2'),'CTPAGP20',cTxtOri})) > 0
					SE2->(DbGoTo(nAux))
					U_F01DCPBX(SE2->E2_SALDO==0)
				EndIf
			EndIf

			//Somente pode existir 1 registro Financeiro
			Exit

		Next

	EndIf

	//If lEnvFat

		//Atualiza Status de Processamento - Tabela P19 
		RecLock("P19",.F.)
		P19->P19_STATUS := cStsP19	//2=Envio do Sincronismo;4=Falha no envio DealerNet;5=Falha no Processamento
		P19->P19_STAPRC	:= " "
		If cStatus <> "#"
			P19->P19_DATPRC := Date()
			P19->P19_HORPRC	:= Time()
			P19->P19_MSGPRC := P19->P19_MSGPRC 	+ "[xCadP19 "+DTOC(P19->P19_DATPRC)+" "+P19->P19_HORPRC+"] " + aRet[2] + CRLF
			P19->P19_MSGULT	:= "[xCadP19 "+DTOC(P19->P19_DATPRC)+" "+P19->P19_HORPRC+"] " + StrTran(aRet[2],CRLF,"|")
		EndIf
		P19->(MsUnLock())

	//EndIf

	cFilAnt := cFilBkp
	cNumEmp := cEmpAnt + cFilAnt

	aEval(aAreas, {|x| FwRestArea(x)})

Return(aRet)


/*/{Protheus.doc} EnvRetDN
Envia WebService de Retorno para DealerNet
@type	Static function
@author	Plinio Ribeiro
@since	02/04/2026
@param  cOper	,Character  ,Operacao do WebService
		cStat	,Character	,Status do Retorno
		cMens	,Character	,Mensagem do Retorno
		cERP	,Character	,Codigo do ERP
		dDtBx	,Date		,Data da Baixa
		nVlBx	,Numeric	,Valor da Baixa
@return	aRet	,Array		,Retorno WebService da DealerNet
		[1]		,Character	,Status
		[2]		,Character	,Mensagem
/*/
Static Function EnvRetDN(cOper, cStat, cMens, cERP, dDtBx, nVlBx)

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
	cXML += CRLF +				putTag('Usuario',cUser)
	cXML += CRLF +				putTag('Senha',cPass)
	cXML += CRLF +				'<Sdt_protheusretorno>'
	cXML += CRLF +					'<Sdt_protheusretorno.SDT_ProtheusRetornoItem>'
	cXML += CRLF +						putTag('Empresa',AllTrim(P19->P19_EMP))
	cXML += CRLF +						putTag('Filial',AllTrim(P19->P19_FIL))
	cXML += CRLF +						putTag('Divisao',AllTrim(P19->P19_DIVIS))
	cXML += CRLF +						putTag('DocumentoIdentificador',AllTrim(P19->P19_CGC))
	cXML += CRLF +						putTag('CodigoParceiro',AllTrim(P20->P20_IDEXTE))
	If !Empty(cERP)
		cXML += CRLF +					putTag('CodigoERP',cERP)
	EndIf
	cXML += CRLF +						putTag('Status',cStat)
	cXML += CRLF +						putTag('Mensagem',FwNoAccent(cMens))

	If "BAIXACONTAS" $ cOper //BAIXACONTASPAGAR
		cXML += CRLF +					'<Movimento>'
		cXML += CRLF +						'<MovimentoItem>'
		cXML += CRLF +							putTag('IDExterno',AllTrim(P20->P20_IDEXTE))	//IDEXTERNO --> P20_IDEXTE
		cXML += CRLF +							putTag('Tipo','T')								//T=Baixa Total;P=Baixa Parcial
		cXML += CRLF +							putTag('Data',dDtBx)							//Data da Baixa
		cXML += CRLF +							putTag('Valor',nVlBx)							//Valor da Baixa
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
		EndIf
	EndIf

	//Retorno enviado com Sucesso
	If Empty(aRet[2])
		aRet[1] := IIf(cOper=="RETORNOCONTASPAGAR", "2", "3")
		aRet[2] := "Envio DealerNet bem sucedido."
	EndIf

	FreeObj(oWsdl)

Return aRet


/*/{Protheus.doc} putTag
@type	Static function
@author	Alexandre Caetano/Plinio Ribeiro
@since	02/04/2026
@param 	cTag	,Character  ,Nome da TAG
		xVal	,Undefined	,Conteudo da Tag
		nDec	,Numeric	,Decimais para valores numericos
@return	cRet	,Character	,Retorno da Tag no formato XML
/*/
Static Function putTag(cTag, xVal, nDec)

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


/*/{Protheus.doc} F01DCPBX
Envia Outbound Dealernet na Baixa Total do titulo (Liquidacao)
Estorna o Status das Tabelas P19/P20 no Cancelamento da Baixa
@type  	User Function
@author	Plinio Ribeiro
@since 	13/05/2026
@params	lBaixa	,Array	,TRUE=Liquidacao;FALSE=Cancelamento
@return Nil 
/*/
User Function F01DCPBX(lBaixa)

	Local aAreas 	As Array
	Local aRetEnv	As Array
	Local cMsgPrc	As Character
	Local cNumero	As Character
	Local cNumAux	As Character
	Local nTam		As Numeric

	Default lBaixa	:= .T.

	aAreas := {P19->(FWGetArea()),P20->(FWGetArea()),SE2->(FWGetArea()),FwGetArea()}

	P20->(DbSetOrder(1)) //P20_FILIAL+P20_ID
	If P20->(DbSeek(xFilial("P20")+PadR(SE2->E2_XIDP20,GetSX3Cache("P20_ID","X3_TAMANHO")))) .And. !Empty(P20->P20_DTFAT)

		P19->(DbSetOrder(2)) //P19_FILIAL+P19_ID
		If P19->(DbSeek(xFilial("P19")+PadR(P20->P20_IDP19,GetSX3Cache("P19_ID","X3_TAMANHO")))) .And. P19->P19_STATUS <> "0"

			If Empty(cNumero := P20->P20_IDLIQ) .Or. !lBaixa

				nTam	:= GetSX3Cache("P20_IDLIQ","X3_TAMANHO") - 1

				//Encontra o ultimo ID enviado para o DealerNet
				cQuery 	:= "SELECT MAX(P20_IDLIQ) ULTCOD FROM "+RetsqlName("P20")+" "
				cQuery 	+= "WHERE P20_FILIAL = ? AND SUBSTRING(P20_IDLIQ,1,1) = ?"
				cNumero := MpSysExecScalar(ChangeQuery(cQuery),"ULTCOD",{xFilial("P20"),'B'})
				cNumAux := IIf(Empty(cNumero),"B"+Replicate("0",nTam),AllTrim(cNumero))

				//Incrementa o ID e valida se pode ser utilizado
				cQuery  := "SELECT P20_IDLIQ NUMORD FROM "+RetsqlName("P20")+" "
				cQuery	+= "WHERE P20_FILIAL = ? AND P20_IDLIQ = ?"
				While !Empty(cNumAux)
					cNumero := Left(cNumAux,1) + StrZero(Val(Right(cNumAux,nTam))+1,nTam)
					cNumAux := MpSysExecScalar(ChangeQuery(cQuery),"NUMORD",{xFilial("P20"),cNumero})
				End

				//Grava o ID da Baixa na Tabela P20
				RecLock("P20",.F.)
				P20->P20_IDLIQ := cNumero
				P20->(MsUnLock())

			EndIf

			//Grava o ID da Baixa na Tabela SE2
			RecLock("SE2",.F.)
			SE2->E2_XINTEG := IIf(lBaixa,cNumero,P20->P20_IDFAT)
			SE2->(MsUnLock())

			If lBaixa	//Liquidacao do Titulo

				//Envia WebService BAIXACONTASPAGAR para DealerNet
				aRetEnv := EnvRetDN("BAIXACONTASPAGAR", "1", "Processado com Sucesso", cNumero, SE2->E2_BAIXA, SE2->E2_VALOR)
				If aRetEnv[1] == "0"
					cMsgPrc	:= "Falha no envio DealerNet"
				Else
					cMsgPrc := "Processado com Sucesso"
				EndIf

				cMsgPrc += CRLF + "BAIXACONTASPAGAR: " + aRetEnv[2] + " - ID Externo: " + AllTrim(P20->P20_IDEXTE) + " - Codigo ERP: " + cNumero 

				//Atualiza dados da Baixa na P20
				RecLock("P20",.F.)
				If aRetEnv[1] <> "0"
					P20->P20_STAREC := "3"	//3=Envio da Liquidacao
					P20->P20_DTLIQ	:= dDataBase
				Else
					P20->P20_STAREC := "4"	//4=Falha no Envio DealerNet
					P20->P20_DTLIQ	:= CTOD("")
				EndIf
				P20->(MsUnLock())

			Else	//Cancelamento da Baixa

				cMsgPrc := "Cancelamento manual da Baixa - " + IIf(FWIsInCallStack("U_J01DCPAG"), "Schedule", "Usuário: " + AllTrim(cUserName))

				//Atualiza dados da Baixa na P20
				RecLock("P20",.F.)
				P20->P20_STAREC := "2"	//2=Envio do Sincronismo
				P20->P20_DTLIQ	:= CTOD("")
				P20->(MsUnLock())

			EndIf

			//Atualiza dados na Tabela P19
			RecLock("P19",.F.)
			P19->P19_STATUS := P20->P20_STAREC	//2=Envio do Sincronismo;3=Envio da Liquidacao;4=Falha no envio DealerNet
			P19->P19_DATPRC := Date()
			P19->P19_HORPRC	:= Time()
			P19->P19_MSGPRC := P19->P19_MSGPRC 	+ "[xCadP19 "+DTOC(P19->P19_DATPRC)+" "+P19->P19_HORPRC+"] " + cMsgPrc + CRLF
			P19->P19_MSGULT	:= "[xCadP19 "+DTOC(P19->P19_DATPRC)+" "+P19->P19_HORPRC+"] " + StrTran(cMsgPrc,CRLF,"|")
			P19->(MsUnLock())

		EndIf

	EndIf

	aEval(aAreas, {|x| FwRestArea(x)})

Return


/*/{Protheus.doc} J01DCPAG
Executa o Processamento das Integracoes Dealernet - via Job (Schedule)
@type  	User Function
@author	Plinio Ribeiro
@since 	13/05/2026
@params	lBaixa	,Array	,TRUE=Liquidacao;FALSE=Cancelamento
@return Nil 
/*/
User Function J01DCPAG(aParams,oSelf)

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
            fLogMessage("Parametros 'Empresa' e 'Filial' nao informados!","ERROR")
            Return
        EndIf
        If (lOpenEnv := Type("cEmpAnt") == "U" .or. Type("cFilAnt") == "U")
            //RpcSetType(3)
            If !RpcSetEnv(aParams[1],aParams[2],GetSrvProfString("FS_RPCUSER",""),GetSrvProfString("FS_RPCPASSWORD",""),"FIN") //,"U_J01DCPAG")
	            fLogMessage("Empresa/Filial: "+AllTrim(aParams[1])+"/"+AllTrim(aParams[2])+" falha na abertura ambiente!","ERROR")
    	        Return
			EndIf
        EndIf
		SET CENTURY ON
	Else
		lOpenEnv := .F.
    EndIf

    //Cria Semaforo - Bloqueio até finalizar a rotina
    If LockByName("J01DCPAG" + cEmpAnt, .T., .F.)

	    fLogMessage("Empresa/Filial: " + cEmpAnt + "/" + cFilAnt + " - Inicio da execucao: "+Time())

		cHrIni	:= Time()
		nTotal	:= 0
		nErros	:= 0

		cQuery 	:= "SELECT R_E_C_N_O_ AS P19_RECNO FROM " + RetSqlName("P19") + " "
		cQuery 	+= "WHERE D_E_L_E_T_ = ? AND P19_FILIAL = ? AND P19_STAREC = ? AND P19_STATUS IN (?,?,?) "
		cQuery 	+= "ORDER BY P19_DATA, P19_HORA"

		cAlias  := MPSysOpenQuery(ChangeQuery(cQuery),,,,{' ',xFilial('P19'),'1','0','1','4'})

		While (cAlias)->(!Eof())
			If U_xPrcP19((cAlias)->P19_RECNO)[1]
				nTotal ++
			Else
				nErros ++
			EndIf
			(cAlias)->(DbSkip())
		End

		(cAlias)->(DbCloseArea())

		If nTotal + nErros <> 0
			fLogMessage("Registros processados  com  sucesso: " + cValToChar(nTotal))
			fLogMessage("Registros com erro no processamento: " + cValToChar(nErros))
		EndIf

	    fLogMessage("Empresa/Filial: " + cEmpAnt + "/" + cFilAnt + " - Final da execucao: "+Time())

		//Libera Semaforo - Desbloqueio da rotina
		UnLockByName("J01DCPAG" + cEmpAnt, .T., .F.)

	Else

        fLogMessage("Empresa: " + cEmpAnt + " - Bloqueio de Semaforo.")

    EndIf

    If lOpenEnv
        RpcClearEnv()
    EndIf

Return


/*/{Protheus.doc} fLogMessage
Grava mensagens no Monitor / Console
@type 		Static Function
@author 	Plinio Ribeiro
@since 		20/05/2026
@params     cMessage    ,Character  ,Mensagem
            cSeverity   ,Character  ,Severidade
/*/
Static Function fLogMessage(cMessage,cSeverity)

    Default cSeverity := "INFO"

    FWMonitorMsg("J01DCPAG - " + cMessage)
    FwLogMsg(cSeverity,,"J01DCPAG","J01DCPAG","","",cMessage,0,0,{})
    ConOut("J01DCPAG - " + cMessage)

Return


/*/{Protheus.doc} xEnvP19
Reenvia ID para DealerNet sem reprocessar dados. Apenas reenvia ID caso nao tenha chego ao DealerNet.
@type function
@version 1.0
@author Odair Junior
@since 7/2/2026
@history 22/10/2026	,Plinio Ribeiro	,Funcao xPrcP19 somente para Status 0, 4 e 5
@param nRecP19, numeric, Recno da Tabela P19
@param lMsg, logical, .T. exibe alerta em tela; .F. retorna array silencioso
@return array, {lOk, cMsg} quando lMsg=.F.; Nil quando lMsg=.T.
/*/
User Function xEnvP19(nRecP19,lMsg)

	Local aRet		As Array
	Local lEnv		As Logical
	Local nX		As Numeric

	Default nRecP19 := P19->(RecNo())
	Default lMsg	:= .T.

	P19->(DbGoTo(nRecP19))
	If P19->P19_STAREC == "1" .And. P19->P19_STATUS $ "0|4|9"
		If (lEnv := !lMsg) == .F.
			lEnv := MsgYesNo("Deseja reenviar a Integração?") 
		EndIf
		aRet := IIf(lEnv, U_xPrcP19(nRecP19), {.F.,"Reenvio não confirmado pelo usuário."})
	Else
		aRet := {.F.,"Status inválido para reenvio."}
	EndIf
	
	If FWIsInCallStack("U_xVisP19")
		//Atualiza Legenda do Browse
		For nX := 1 To Len(aDados[nLinePos][8])
			P20->(DbGoTo(aDados[nLinePos][8][nX][11]))
			aDados[nLinePos][8][nX][12] := P20->P20_STAREC
			aDados[nLinePos][8][nX][13] := P20->P20_STATUS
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
