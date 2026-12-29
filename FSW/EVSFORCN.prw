#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"
#INCLUDE "FWEditPanel.CH"
#INCLUDE "TBICONN.CH"
#Include "Totvs.ch"
#Include "Shell.ch"

#DEFINE CRLF CHR(13)+CHR(10)

Static __aLegPedido := Nil

/*/{Protheus.doc} u_EVSFORCN() 

Consulta SLA

@author Victor Ramon - DV2
@since 06/09/2024
@version 5.0 - 20250206
@history 03/11/2026, Odair Junior, Chamado 000937 - MIT010 93.02 Monitor SLA: Fim do SLA pela data do vinculo do item da SC no PC (P17) e nao pela C7_EMISSAO
/*/

User function EVSFORCN()

	Local aButtons := {{.F.,Nil},{.F.,Nil},{.F.,Nil},{.F.,Nil},{.F.,Nil},{.F.,Nil},{.F.,Nil},{.T.,"Fechar"},{.F.,Nil},{.F.,Nil},{.F.,Nil},{.F.,Nil},{.F.,Nil},{.F.,Nil}}
	Private cPerg 	 := PadR ("EVSFORCN3", Len (SX1->X1_GRUPO))
	Private nTipoPed := 1
	Private cCadastro := "Pedido de Compra"

	Private lIsFwLdByA := Nil

	While Pergunte(cPerg,.T.)
		FwExecView("Monitor SLA",'EVSFORCN', MODEL_OPERATION_VIEW, , { || .T. },{|| .F.},,aButtons )
	EndDo

Return

Static Function ModelDef()

	Local oStrMaster
	Local oModel
	Local oStrField	as object
	Local cFilTxt	:= FWFilialName()
	// Estrutura Fake de Field
	oStrField := FWFormModelStruct():New()

	oStrField:addTable("", {"C_STRING1"}, Alltrim(cFilTxt), {|| ""})
	oStrField:addField("String 01", "Campo de texto", "C_STRING1", "C", 15)

	//Instancia do Objeto de Modelo de Dados Ponto de entrada
	//>> Ponto de Entrada
	oModel	:=	MpFormModel():New("PEEVSFORCN",/*Pre-Validacao*/,/*bPosVal1/*Pos-Validacao*/,/*Commit*/,/*Cancel*/)
	//<<

	oModel:AddFields("EVSFORCN_01", /*cOwner*/, oStrField,/*bPreValidacao*/,/*bPosValidacao*/,{|oMdl| EVSFLD()}/*bCarga*/)

	oStrMaster := GetStrTi(1)
	oModel:AddGrid( 'GRIDCOM', 'EVSFORCN_01', oStrMaster , /*bLinePre*/, /*bLinePos*/, /*bPreVal*/, /*bPosVal*/, {|oMdl| u_EVSGTIPRO(oMdl)}/*BLoad*/ )
	oModel:AddCalc('CALC', 'EVSFORCN_01', 'GRIDCOM', 'XC1_FILIAL', 'CALC01', 'COUNT',{ | oFW | oModel:GetValue( 'GRIDCOM', 'XC1_FILIAL' ) <> '' },,'Total de Itens' )

Return oModel

Static Function ViewDef()

	Local oStrMaster 	//:= FWFormStruct(2, ALIASM, {|x| Alltrim(x)+"|" $ "E2_PREFIXO|E2_NUM|E2_TIPO|E2_PARCELA|E2_FORNECE|E2_LOJA|E2_NOMFOR|E2_USUASUS|E2_DATASUS|E2_USUACAN|E2_DATACAN|E2_LIMCAN|"})
	Local oModel   	 	:= FWLoadModel("EVSFORCN")//Nome do Fonte
	Local oView		 	:= FWFormView():New()

	oStrMaster := GetStrTi(2)
	oView:SetModel(oModel)
	oView:AddUserButton( 'Legenda'    , '', {|oView| EVSLEG(oModel, oView) },,,,.t. )
	oView:AddUserButton( 'Leg.Pedido' , '', {|oView| A120Legend() },,,,.t. )
	oView:AddUserButton( 'Imp.Browse',	'',	{|| ImpmBrowse(oModel) },,,, .T.)
	oView:AddUserButton( 'Histórico'  , '', {|oView| U_ZHIST032(	oModel:GetValue('GRIDCOM','XC1_NUM'),;
																	oModel:GetValue('GRIDCOM','XC1_ITEM'),;
																	oModel:GetValue('GRIDCOM','XC1_FILIAL'))},,,, .T.)
	oView:AddUserButton( 'Refresh'    , '', {|oView| processa( {|| U_fAtuTela( oModel, oView ) }, "Titulo", "Processando aguarde...", .f.) },,,,.t. )
	oView:AddUserButton( 'Transf.Cmp.', '', {|oView| processa( {|| U_fAtuComp( oModel, oView ) }, "Titulo", "Processando aguarde...", .f.) },,,,.t. )
	oView:AddGrid( "VIEW_COM"	, oStrMaster  	,"GRIDCOM" )
	oView:CreateHorizontalBox( "BOX", 90, /*cIDOwner*/, /*lFixPixel*/, /*"IDFOLDER"*/, /*"IDSHEET"*/ )
	oView:SetOwnerView("VIEW_COM", "BOX")
	oView:SetViewProperty('VIEW_COM' , 'ENABLENEWGRID' )
	oView:SetViewProperty('VIEW_COM', "GRIDNOORDER")
	oView:SetViewProperty('VIEW_COM', "GRIDFILTER", {.T.})
	oView:SetViewProperty('VIEW_COM', "GRIDSEEK", {.T.})

	oView:SetViewProperty("GRIDCOM", "GRIDDOUBLECLICK", {{|formulario, campo, linhaGrid, linhaModel| DuplClique(formulario, campo, linhaGrid, linhaModel)}})

	oView:SetCloseOnOk({|| .T.})

	oCalc := FWCalcStruct( oModel:GetModel( 'CALC') )
	oView:AddField( 'VIEW_CAL', oCalc, 'CALC' )
	oView:CreateHorizontalBox( 'BOX_CAL', 10, /*owner*/, /*lPixel*/, /*'IDFOLDER'*/, /*'IDSHEET'*/)
	oView:CreateVerticalBox( 'BOX_CAL_V', 100, 'BOX_CAL', /*lUsePixel*/, /*'IDFOLDER'*/, /*'IDSHEET'*/)
	oView:SetOwnerView('VIEW_CAL','BOX_CAL_V')

Return oView

Static Function GetStrTi(nTipo)

	Local aCampos	:= {}
	Local aQuantSX3	As array
	Local nI 		:= 0
	Local oStruct	As Object

	aQuantSX3 := TamSX3("C1_QUANT")
	//Sempre que uma nova coluna for adiciona aqui ou diretamente no modelo/view a impressão do browse deve ser testada
	Aadd(aCampos,{"Filial"			 ,"Filial"				,'XC1_FILIAL'	,"C",TamSX3("C1_FILIAL")[1]	,0				,TRIM(X3PICTURE("C1_FILIAL"))	,NIL})	//01
	Aadd(aCampos,{"Nome da Filial"	 ,"Nome da Filial"		,'XM0_FILIAL'	,"C",40						,0				,"@!"							,NIL})	//02
	Aadd(aCampos,{"Observação?"		 ,"Observação"			,"XC1_TEMOBS"	,"C",3						,0				,""								,NIL})	//03
	Aadd(aCampos,{"Numero SC"		 ,"Numero SC"			,'XC1_NUM'		,"C",TamSX3("C1_NUM")[1]	,0				,TRIM(X3PICTURE("C1_NUM"))		,NIL})	//04
	Aadd(aCampos,{"Item SC"		     ,"Item SC"			    ,'XC1_ITEM'	    ,"C",TamSX3("C1_ITEM")[1]	,0				,TRIM(X3PICTURE("C1_ITEM"))		,NIL})	//05
	Aadd(aCampos,{"Produto"			 ,"Produto"				,'XC1_DESCRI'	,"C",TamSX3("C1_DESCRI")[1] ,0				,TRIM(X3PICTURE("C1_COTACAO"))	,NIL})	//06
	Aadd(aCampos,{"Desc.Longa"       ,"Desc.Longa"			,"XB1_XDESCL"	,"C",TamSX3("B1_XDESCL1")[1],0  			,Trim(X3Picture("B1_XDESCL1"))	,NIL})	//07
	Aadd(aCampos,{"Uni. Med."		 ,"Uni. Med."			,"XB1_UM"		,"C",TamSX3("B1_UM")[1]		,0				,Trim(X3Picture("B1_UM"))		,NIL})	//08
	Aadd(aCampos,{"Quantidade"		 ,"Quantidade"			,"XC1_QUANT"	,"N",aQuantSX3[1]			,aQuantSX3[2]	,Trim(X3Picture("C1_QUANT"))	,NIL})	//09
	Aadd(aCampos,{"Comprador"	 	 ,"Comprador"			,'XC1_XCODCOM'	,"C",40						,0				,"@!"							,NIL})	//10
	Aadd(aCampos,{"Tipo"	 		 ,"Tipo de Requisição"	,'XC1_XCODREQ'	,"C",TamSX3("C1_XCODREQ")[1],0				,"@!"							,NIL})	//11
	Aadd(aCampos,{"Dias"		     ,"Dias do SLA"			,'XC1_XDIASLA'	,"N",4						,0				,								,NIL})	//12
	Aadd(aCampos,{"Inicio"			 ,"Inicio do SLA"		,'XC1_XDTLIBE'	,"D",TamSX3("C1_XDTLIBE")[1],0				,TRIM(X3PICTURE("C1_XDTLIBE"))	,NIL})	//13
	Aadd(aCampos,{"Vencimento"		 ,"Vencimento do SLA"	,'XC1_XVENSLA'	,"D",TamSX3("C1_XSLADUT")[1],0				,TRIM(X3PICTURE("C1_XSLADUT"))	,NIL})	//14
	Aadd(aCampos,{"Fim do SLA"		 ,"Fim do SLA"			,'XC1_XSLFIM'	,"D",TamSX3("C1_XSLADCO")[1],0				,TRIM(X3PICTURE("C1_XSLADCO"))	,NIL})	//15
	Aadd(aCampos,{" "                ,"Status do SLA"	   	,'XC1_LEGSLA'	,"C",15	                    ,0				,'@BMP'	                        ,NIL})	//16
	Aadd(aCampos,{"Status" 			 ,"Status do SLA"		,'XC1_STATUS'	,"C",32						,0				,"@!"							,NIL})	//17
	Aadd(aCampos,{" "                ,"Status do Pedido"	,'XC1_LEGPED'	,"C",15	                    ,0				,'@BMP'	                        ,NIL})	//18
	Aadd(aCampos,{"Pedido de Compra" ,"Pedido de Compra"	,'XC1_PEDIDO'	,"C",TamSX3("C1_PEDIDO")[1]	,0				,TRIM(X3PICTURE("C1_PEDIDO"))	,NIL})	//19
	Aadd(aCampos,{"Cotação"			 ,"Cotação"				,'XC1_COTACAO'	,"C",TamSX3("C1_COTACAO")[1],0				,TRIM(X3PICTURE("C1_COTACAO"))	,NIL})	//20
	Aadd(aCampos,{"Contrato"		 ,"Contrato"			,'XCNB_CONTR'	,"C",TamSX3("CNB_CONTRA")[1],0				,TRIM(X3PICTURE("CNB_CONTRA"))	,NIL})	//21
	Aadd(aCampos,{"Revisão"			 ,"Revisão"				,'XCNB_REVIS'	,"C",TamSX3("CNB_REVISA")[1],0				,TRIM(X3PICTURE("CNB_NUMERO"))	,NIL})	//22

	If nTipo == 1 // Model

		oStruct := FWFormModelStruct():New()

		// Tabela - [01] Alias da tabela, [02] Array com os campos que correspondem a primary key, [03] Descrição da tabela //"Solicitacaos não Liberados"
		oStruct:AddTable('XC1',{'XC1_FILIAL'},"Consulta SLA") 

		// Indices
		oStruct:AddIndex(01	, ;         // [01] Ordem do indice
						'1'	, ;         // [02] ID
						'XC1_FILIAL+XC1_XDTLIBE+XC1_NUM+XC1_ITEM' , ;    // [03] Chave do indice
						"DataLib+Sol.Compras+Item"           , ;         // [04] Descrição do indice //"Simulação Frete"
						''	, ;         // [05] Expressão de lookUp dos campos de indice
						''	, ;         // [06] Nickname do indice
						.T. )           // [07] Indica se o indice pode ser utilizado pela interface
		// Campos

		//Primeiro campo
		oStruct:AddField(	AllTrim('SLA') 			, ;			// [01] C Titulo do campo
						AllTrim('SLA') 				, ;			// [02] C ToolTip do campo
						'XC1_LEGEND'				, ;			// [03] C identificador (ID) do Field
						'C' 						, ;			// [04] C Tipo do campo
						15 							, ;			// [05] N Tamanho do campo
						0 							, ;			// [06] N Decimal do campo
						NIL 						, ;			// [07] B Code-block de validação do campo
						NIL 						, ;			// [08] B Code-block de validação When do campo
						NIL 						, ;			// [09] A Lista de valores permitido do campo
						NIL 						, ;			// [10] L Indica se o campo tem preenchimento obrigatório
						{ || LoadInitPd(1)}  		, ;			// [11] B Code-block de inicializacao do campo //1=APROVADO;2=REJEITADO
						NIL 						, ;			// [12] L Indica se trata de um campo chave
						NIL 						, ;			// [13] L Indica se o campo pode receber valor em uma operação de update.
						.T. )

		For nI := 1 to len(aCampos)

			If aCampos[nI,3] == 'XC1_XDIASLA'
				oStruct:AddField(	aCampos[nI,1]	    	 , ;              // [01] Titulo do campo
									aCampos[nI,2]	         , ;              // [02] ToolTip do campo
									aCampos[nI,3]            , ;              // [03] Id do Field
									aCampos[nI,4]            , ;              // [04] Tipo do campo
									aCampos[nI,5]	         , ;              // [05] Tamanho do campo
									aCampos[nI,6]	         , ;              // [06] Decimal do campo
									NIL						 , ;       		  // [07] Code-block de validação do campo
									NIL		                 , ;              // [08] Code-block de validação When do campo
									NIL                      , ;              // [09] Lista de valores permitido do campo
									NIL						 , ;              // [10] Indica se o campo tem preenchimento obrigatório
									{|| LoadInitPd(2)}		 , ;  // [11] Code-block de inicializacao do campo
									NIL                      , ;              // [12] Indica se trata-se de um campo chave
									.T.                      , ;              // [13] Indica se o campo pode receber valor em uma operação de update.
									.T.						  )               // [14] Indica se o campo é virtual

			ElseIf aCampos[nI,3] == 'XC1_LEGSLA'
				oStruct:AddField(	aCampos[nI,1]	    	 , ;              // [01] Titulo do campo
									aCampos[nI,2]	         , ;              // [02] ToolTip do campo
									aCampos[nI,3]            , ;              // [03] Id do Field
									aCampos[nI,4]            , ;              // [04] Tipo do campo
									aCampos[nI,5]	         , ;              // [05] Tamanho do campo
									aCampos[nI,6]	         , ;              // [06] Decimal do campo
									NIL						 , ;       		  // [07] Code-block de validação do campo
									NIL		                 , ;              // [08] Code-block de validação When do campo
									NIL                      , ;              // [09] Lista de valores permitido do campo
									NIL						 , ;              // [10] Indica se o campo tem preenchimento obrigatório
									{ || LoadInitPd(3)}		 , ;              // [11] Code-block de inicializacao do campo
									NIL                      , ;              // [12] Indica se trata-se de um campo chave
									.T.                      , ;              // [13] Indica se o campo pode receber valor em uma operação de update.
									.T.						  )               // [14] Indica se o campo é virtual
			ElseIf aCampos[nI][3] == "XC1_TEMOBS"
				oStruct:AddField(	aCampos[nI,1]	    	 , ;              // [01] Titulo do campo
									aCampos[nI,2]	         , ;              // [02] ToolTip do campo
									aCampos[nI,3]            , ;              // [03] Id do Field
									aCampos[nI,4]            , ;              // [04] Tipo do campo
									aCampos[nI,5]	         , ;              // [05] Tamanho do campo
									aCampos[nI,6]	         , ;              // [06] Decimal do campo
									NIL						 , ;       		  // [07] Code-block de validação do campo
									NIL		                 , ;              // [08] Code-block de validação When do campo
									NIL                      , ;              // [09] Lista de valores permitido do campo
									NIL						 , ;              // [10] Indica se o campo tem preenchimento obrigatório
									{ || LoadInitPd(4) }	 , ;              // [11] Code-block de inicializacao do campo
									NIL                      , ;              // [12] Indica se trata-se de um campo chave
									.T.                      , ;              // [13] Indica se o campo pode receber valor em uma operação de update.
									.T.						  )               // [14] Indica se o campo é virtual
			Else
				oStruct:AddField(	aCampos[nI,1]	    	 , ;              // [01] Titulo do campo
									aCampos[nI,2]	         , ;              // [02] ToolTip do campo
									aCampos[nI,3]            , ;              // [03] Id do Field
									aCampos[nI,4]            , ;              // [04] Tipo do campo
									aCampos[nI,5]	         , ;              // [05] Tamanho do campo
									aCampos[nI,6]	         , ;              // [06] Decimal do campo
									NIL						 , ;       		  // [07] Code-block de validação do campo
									NIL		                 , ;              // [08] Code-block de validação When do campo
									NIL                      , ;              // [09] Lista de valores permitido do campo
									NIL						 , ;              // [10] Indica se o campo tem preenchimento obrigatório
									NIL			 , ;              // [11] Code-block de inicializacao do campo
									NIL                      , ;              // [12] Indica se trata-se de um campo chave
									.T.                      , ;              // [13] Indica se o campo pode receber valor em uma operação de update.
									.T.						  )               // [14] Indica se o campo é virtual
			EndIf
		Next nI
	Else
		oStruct := FWFormViewStruct():New()

		oStruct:AddField(	'XC1_LEGEND'                        , ;        // [01] C   Nome do Campo
								"00"                             , ;     // [02] C   Ordem
								AllTrim( 'SLA'    )        , ;     // [03] C   Titulo do campo
								AllTrim( '' )       , ;     // [04] C   Descricao do campo
								{ 'Legenda' }           , ;     // [05] A   Array com Help
								'C'                             , ;     // [06] C   Tipo do campo
								'@BMP'               , ;     // [07] C   Picture
								NIL                             , ;     // [08] B   Bloco de Picture Var
								''                             , ;     // [09] C   Consulta F3
								.F.                             , ;     // [10] L   Indica se o campo é alteravel
								NIL                             , ;     // [11] C   Pasta do campo
								NIL                             , ;     // [12] C   Agrupamento do campo
								NIL                                        , ;     // [13] A   Lista de valores permitido do campo (Combo)
								NIL                             , ;     // [14] N   Tamanho maximo da maior opção do combo
								NIL                             , ;     // [15] C   Inicializador de Browse
								.T.                             , ;     // [16] L   Indica se o campo é virtual
								NIL                             , ;     // [17] C   Picture Variavel
								NIL                             )       // [18] L   Indica pulo de linha após o campo

		For nI := 1 to len(aCampos)

			oStruct:AddField(	aCampos[nI,3]   			 , ;                // [01] Campo
								STRZERO(nI,2)    			 , ;                // [02] Ordem
								aCampos[nI,1]			 	 , ;                // [03] Titulo
								aCampos[nI,2]		         , ;                // [04] Descricao
								NIL                          , ;                // [05] Help
								'GET'                        , ;                // [06] Tipo do campo   COMBO, Get ou CHECK
								aCampos[nI,7]                , ;                // [07] Picture
								NIL                          , ;                // [08] PictVar
								NIL           	             , ;                // [09] F3
								.F.           	             , ;                // [10] Editavel
								NIL               			 , ;                // [11] Folder
								NIL               			 , ;                // [12] Group
								NIL                          , ;                // [13] Lista Combo
								NIL                    		 , ;                // [14] Tam Max Combo
								NIL                			 , ;                // [15] Inic. Browse
								.T.                		    	)               // [16] Virtual
		Next nI
	EndIf

Return oStruct

User Function EVSGTIPRO(oModel)

	Local aData := {}

	processa( {|| aData:= EVSGTILOAD(oModel) }, "Solicitações", "Processando aguarde...", .f.)

Return aData

Static Function EVSGTILOAD(oModel)

	Local cQuery 	:= ""
	Local _cAlias 	:= GetNextAlias()
	Local aCorLg    := U_EVSCORES()
	Local ni        := 0
	Local cSB1Fil	:= FwXFilial("SB1")
	Local cSY1Fil	:= FwXFilial("SY1")

	cQuery	+= " SELECT DISTINCT C1_NUM XC1_NUM,C1_ITEM XC1_ITEM,C1_PRODUTO XC1_PRODUTO,C1_XCODREQ XC1_XCODREQ, " + CRLF
	cQuery	+=        " C1_DESCRI XC1_DESCRI, " + CRLF
	cQuery  +=        " B1_XDESCL1 XB1_XDESCL, B1_UM XB1_UM, C1_QUANT XC1_QUANT, "
	cQuery	+=        " C1_FILIAL XC1_FILIAL, " + CRLF
	cQuery	+=        " FIL.M0_FILIAL XM0_FILIAL, " + CRLF
	cQuery	+=        " C1_XCODCOM ||' - '|| Y1_NOME XC1_XCODCOM,  " + CRLF
	cQuery	+=        " CASE WHEN C1_XDTLIBE = ' ' THEN TO_DATE(null) " + CRLF
	cQuery	+=             " WHEN C1_XDTLIBE <> ' ' THEN   TO_DATE(C1_XDTLIBE, 'YYYYMMDD')  " + CRLF
	cQuery	+=        " END AS XC1_XDTLIBE,  " + CRLF
	//Chamado 000937 - MIT010 93.02 Monitor SLA - Odair Junior - 03/11/2026
	//O Fim do SLA passa a considerar a data em que o item da SC foi vinculado ao PC (log P17 gravado
	//pelo ZCOMF028/MTA120G2 - "Pedido XXXXXX Gerado/Alterado") e nao mais a emissao do PC (C7_EMISSAO).
	//Sem registro na P17 (ex.: pedidos anteriores ao log / EIC), mantem a C7_EMISSAO.
	//04/11/2026 - Item excluido do PC e incluido de novo no mesmo PC: vale o ultimo vinculo.
	//Usa o log de vinculo mais recente ("Pedido XXXXXX Gerado" na inclusao ou "Pedido XXXXXX Vinculado"
	//quando o item entra num PC ja existente - ZCOMF028). Sem log de vinculo (itens vinculados antes desta
	//versao), usa o primeiro log do item com o pedido (MIN), pois toda alteracao do PC regrava "Alterado".
	cQuery	+=        " CASE WHEN CNB.CNB_DTCAD <> ' ' THEN TO_DATE(CNB.CNB_DTCAD, 'YYYYMMDD') " + CRLF //se houver vínculo contrato
	cQuery	+=             " WHEN SC7.C7_EMISSAO IS NULL OR SC7.C7_EMISSAO = ' ' THEN TO_DATE(null)  " + CRLF
	cQuery	+=             " ELSE TO_DATE( NVL( ( SELECT NVL( MAX( CASE WHEN P17.P17_STATUS LIKE 'Pedido ' || TRIM(SC1.C1_PEDIDO) || ' Gerado%' " + CRLF
	cQuery	+=                                                          " OR P17.P17_STATUS LIKE 'Pedido ' || TRIM(SC1.C1_PEDIDO) || ' Vinculado%' " + CRLF
	cQuery	+=                                                        " THEN P17.P17_DATA END ) " + CRLF
	cQuery	+=                                            " , MIN(P17.P17_DATA) ) " + CRLF
	cQuery	+=                                   " FROM " + RetSQLName("P17") + " P17 " + CRLF
	cQuery	+=                                  " WHERE P17.P17_FILIAL = SC1.C1_FILIAL " + CRLF
	cQuery	+=                                    " AND P17.P17_NUM    = SC1.C1_NUM " + CRLF
	cQuery	+=                                    " AND P17.P17_ITEM   = SC1.C1_ITEM " + CRLF
	cQuery	+=                                    " AND P17.P17_DATA  <> ' ' " + CRLF
	cQuery	+=                                    " AND P17.P17_STATUS LIKE 'Pedido ' || TRIM(SC1.C1_PEDIDO) || ' %' " + CRLF
	cQuery	+=                                    " AND P17.P17_STATUS NOT LIKE '%Eliminado%' " + CRLF
	cQuery	+=                                    " AND P17.D_E_L_E_T_ = ' ' ) " + CRLF
	cQuery	+=                               " , SC7.C7_EMISSAO ), 'YYYYMMDD') " + CRLF
	cQuery	+=        " END AS XC1_XSLFIM,  " + CRLF
	cQuery	+=        " CASE WHEN C1_XSLADUT = ' ' THEN TO_DATE(null)  " + CRLF
	cQuery	+=             " WHEN C1_XSLADUT <> ' ' THEN   TO_DATE(C1_XSLADUT, 'YYYYMMDD')  " + CRLF
	cQuery	+=         " END AS XC1_XVENSLA,  " + CRLF
	cQuery	+=        " C1_PEDIDO  XC1_PEDIDO, " + CRLF
	cQuery	+=        " C1_ITEMPED XC1_ITEMPED, " + CRLF
	cQuery	+=        " C1_COTACAO XC1_COTACAO, " + CRLF
	cQuery	+=        " SC1.R_E_C_N_O_ RECNO, " + CRLF
	cQuery	+=        " CASE WHEN C1_APROV = 'R'           THEN 'SLA Pausado por Recusa'  " + CRLF
	cQuery	+=             " WHEN C1_APROV = 'B'           THEN 'Solicitacao Bloqueada' " + CRLF
	cQuery	+=             " WHEN C1_PEDIDO <> ' '         THEN 'Solicitação com Pedido de Compra' " + CRLF
	cQuery	+=             " WHEN C1_FLAGGCT = '1'         THEN 'Solicitaçao com Contrato' " + CRLF
	cQuery	+=             " WHEN DEL.C7_NUM Is Not Null   THEN 'Solicitação com Pedido Eliminado' " + CRLF
	cQuery	+=             " WHEN C1_COTACAO <> ' '        THEN 'Cotação em Andamento' " + CRLF	
	cQuery	+=             " WHEN C1_XDTLIBE <> '        ' THEN 'Aguardando Compras'  " + CRLF
	cQuery	+=             " WHEN C1_XDTLIBE =  '        ' THEN 'Item SC em Aprovação'  " + CRLF
	cQuery	+=        " END AS XC1_STATUS, " + CRLF
	cQuery	+=        " CASE WHEN DEL.C7_NUM Is Not Null THEN 'X'   " + CRLF
	cQuery	+=             " WHEN DEL.C7_NUM Is Null THEN ' ' END AS XC1_ELIMINADO,  " + CRLF
	cQuery	+=        " C1_APROV XC1_APROV, " + CRLF
	cQuery	+=        " CASE WHEN SC7.C7_NUM Is Null THEN '          ' " + CRLF
	For ni := 1 To Len(aCorLg)
		cQuery	+= " WHEN " + U_ChangeLeg(aCorLg[ni,1]) + " THEN '" + aCorLg[ni,2] + "' " + CRLF
	Next
	cQuery	+=        " END AS XC1_LEGPED, " + CRLF
	cQuery	+=        " CNB.CNB_CONTRA XCNB_CONTR, " + CRLF
    cQuery	+=        " CNB.CNB_REVISA XCNB_REVIS " + CRLF
	cQuery	+= " FROM " + RetSQLName("SC1") + " SC1 " + CRLF

	//SYS_COMPANY - Tabela de Empresas/Filiais
	cQuery	+= " LEFT JOIN SYS_COMPANY FIL " + CRLF
	cQuery	+=  " ON FIL.M0_CODFIL = SC1.C1_FILIAL " + CRLF
	cQuery	+= " AND FIL.D_E_L_E_T_ = ' ' " + CRLF

	//SB1 - Produtos
    cQuery  += " LEFT JOIN " + RetSQLName("SB1") + " B1 ON "
    If !(Empty(cSB1Fil))
        cQuery  += " SubStr(B1.B1_FILIAL, 1, " + Str(Len(AllTrim(cSB1Fil))) + ") = " +;
            "SubStr(SC1.C1_FILIAL, 1, " + Str(Len(AllTrim(cSB1Fil))) + ") AND "
    EndIf
	cQuery  +=     " B1.B1_COD = SC1.C1_PRODUTO "
    cQuery  += " AND B1.D_E_L_E_T_ = ' ' "

	//SC7 - Pedido de Compras (Não Deletados)
	cQuery	+= " LEFT JOIN " + RetSQLName("SC7") + " SC7 " + CRLF
	cQuery	+=  " ON SC7.C7_FILIAL = SC1.C1_FILIAL " + CRLF
	cQuery	+= " AND SC7.C7_NUM = SC1.C1_PEDIDO " + CRLF
	cQuery	+= " AND SC7.C7_PRODUTO = SC1.C1_PRODUTO " + CRLF
	cQuery	+= " AND SC7.C7_ITEM = SC1.C1_ITEMPED " + CRLF
	cQuery	+= " AND SC7.D_E_L_E_T_ = ' ' " + CRLF

	// SY1 - Compradores
	cQuery	+= " LEFT JOIN " + RetSQLName("SY1") + " Y1 ON " + CRLF
	If !(Empty(cSY1Fil))
		cQuery	+= " SubStr(Y1.Y1_FILIAL, 1, " + Str(Len(AllTrim(cSY1Fil))) + ") = " +;
			"SubStr(SC1.C1_FILIAL, 1, " + Str(Len(AllTrim(cSY1Fil))) + ") AND " + CRLF
	EndIf
	cQuery	+=     " Y1.Y1_COD = SC1.C1_XCODCOM " + CRLF
	cQuery	+= " AND Y1.D_E_L_E_T_ = ' ' " + CRLF

	//SC7 - Pedido de Compras (Deletados)
	cQuery	+= " LEFT JOIN " + RetSQLName("SC7") + " DEL " + CRLF
	cQuery	+= "  ON DEL.C7_FILIAL = SC1.C1_FILIAL " + CRLF
	cQuery	+= " AND DEL.C7_NUMSC = SC1.C1_NUM " + CRLF
	cQuery	+= " AND DEL.C7_PRODUTO = SC1.C1_PRODUTO " + CRLF
	cQuery	+= " AND DEL.C7_ITEMSC = SC1.C1_ITEM " + CRLF
	cQuery	+= " AND DEL.D_E_L_E_T_ = '*' " + CRLF

	//CNB - Itens das Planilhas Contratos
	cQuery	+= " LEFT JOIN " + RetSQLName("CNB") + " CNB " + CRLF
	cQuery	+= "  ON CNB.CNB_FILIAL = SC1.C1_FILIAL " + CRLF
	cQuery  += " AND CNB.CNB_NUMSC = SC1.C1_NUM " + CRLF
	cQuery  += " AND CNB.CNB_ITEMSC = SC1.C1_ITEM " + CRLF
	cQuery	+= " AND CNB.D_E_L_E_T_ = ' ' " + CRLF

	cQuery	+= " WHERE "
	
	If Empty(AllTrim(MV_PAR03)) .And. Empty(AllTrim(MV_PAR04)) //"De" e "Até" em branco
		cQuery += " 1 = 1 " + CRLF
	ElseIf Empty(AllTrim(MV_PAR04))	//"Até" em branco - Tudo o que for igual/a partir da filial informada
		cQuery += "SC1.C1_FILIAL >= '"				+ AllTrim(MV_PAR03) + "' "		+ CRLF
	ElseIf Empty(AllTrim(MV_PAR03)) //"De" em branco - Tudo o que for igual/menor do que a filial informada
		cQuery += "SC1.C1_FILIAL <= '"				+ AllTrim(MV_PAR04)	+ "' "		+ CRLF
	Else //Ambos preenchidos - Tudo o que estiver igual/entre ambos
		cQuery += " SC1.C1_FILIAL BETWEEN '"		+ AllTrim(MV_PAR03)	+ "' AND '" + AllTrim(MV_PAR04)	+ "' " + CRLF
	EndIf

	cQuery	+=   " AND SC1.C1_NUM BETWEEN '"		+ MV_PAR05			+ "' AND '" + MV_PAR06			+ "' " + CRLF
	cQuery	+=   " AND SC1.C1_EMISSAO BETWEEN '"	+ DToS(MV_PAR07)	+ "' AND '" + DToS(MV_PAR08)	+ "' " + CRLF

 	If MV_PAR09 == 1 //Item de Requisição pendente com compras
		cQuery	+= " AND (SC1.C1_FLAGGCT <> '1' AND SC1.C1_PEDIDO = ' ' AND SC1.C1_APROV <> 'B' AND SC1.C1_APROV <> 'R') " + CRLF
	ElseIf MV_PAR09 == 2 //Item de Requisição sem pendencias com compras
		cQuery	+= " AND (SC1.C1_FLAGGCT = '1' OR SC1.C1_PEDIDO <> ' ' OR SC1.C1_APROV = 'B' OR SC1.C1_APROV = 'R') " + CRLF
	EndIf

	//Id 238 e 504 - Lista de Compradores, Tipo de Requisição e Grupo de Compras
	If !(Empty(MV_PAR01))
		cQuery	+=   " AND SC1.C1_XCODREQ IN "		+ FormatIn(AllTrim(MV_PAR01), ";")
	EndIf

	If !(Empty(MV_PAR02))
		cQuery	+=   " AND SC1.C1_XCODCOM IN "		+ FormatIn(AllTrim(MV_PAR02), ";")
	EndIf

	If !(Empty(MV_PAR10))
		cQuery	+=   " AND SC1.C1_XGRUPCO IN "		+ FormatIn(AllTrim(MV_PAR10), ";")
	EndIf

	cQuery	+= " 	AND SC1.D_E_L_E_T_ = ' ' "

	cQuery	+= " ORDER BY XC1_FILIAL,XC1_XDTLIBE, XC1_NUM,XC1_ITEM " + CRLF

	DbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),_cAlias,.T.,.F.)

	TCSetField(_cAlias,"XC1_XDIASLA","N",10,0)

	aData := FwLoadByAlias(oModel, _cAlias)

	If !Empty(Select(_cAlias))
		DbSelectArea(_cAlias)
		(_cAlias)->(dbCloseArea())
	Endif

Return aData

static function EVSFLD(oModel)
return {""}


Static Function EVSLEG(oModel, oView)
	Local lRet := .T.
	Local aLegenda := {}

	//Begin Sequence

	Aadd(aLegenda,{"BR_VERDE"   ,"Aguardando Compras"})
	Aadd(aLegenda,{"BR_AZUL"    ,"Cotação em Andamento"})
	Aadd(aLegenda,{"BR_VERMELHO","Com Vínculo de Pedido"})
	Aadd(aLegenda,{"BR_MARROM"	,"Com Vínculo de Contrato"})
	Aadd(aLegenda,{"BR_LARANJA" ,"Com Pedido Eliminado"})
	Aadd(aLegenda,{"BR_CINZA"   ,"Solicitação Bloqueada"})
	Aadd(aLegenda,{"BR_AMARELO" ,"SLA Pausado por Recusa"})

	BrwLegenda("Legenda Monitor SLA","Legenda", aLegenda)

	//End Sequence

Return lRet


Static Function EVSREG(XC1_PEDIDO,XC1_COTACAO,XC1_APROV,XC1_ELIMINADO,XCNB_CONTR)

	Local cRet := ""

	If  XC1_APROV == 'R' //Solicitacao PAusada por Recusa
		cRet := "BR_AMARELO"
	ElseIf XC1_APROV == 'B' //Solicitacao Bloqueada
		cRet := "BR_CINZA"
	ElseIf Alltrim(XC1_PEDIDO)  <> '' //Solicitação com pedido de compra
		cRet := "BR_VERMELHO"
	ElseIf !(Empty(XCNB_CONTR))		//Solicitaçao com vínculo de contrato
		cRet := "BR_MARROM"
	ElseIf XC1_ELIMINADO == "X" //Solicitação com Pedido Eliminado
		cRet := "BR_LARANJA"
	ElseIf Alltrim(XC1_COTACAO) <> '' //Cotação em andamento
		cRet := "BR_AZUL"
	Else
		cRet := "BR_VERDE"
	EndIf

Return cRet

User Function fAtuTela( oModel, oView )

	lIsFwLdByA := Nil
	oModel:DeActivate()
	oModel:SetOperation(4)
	oModel:Activate() //atualizando os campos....

Return .T.

User Function fAtuComp( oModel, oView )

Local aListBx1 := {}
Local oDlgLbx
Local oListBx1
Local oCheck    := LoadBitMap(GetResources(),"LBOK")
Local oNoCheck  := LoadBitMap(GetResources(),"LBNO")
Local nOpc      := 0
Local nx        := 0
local nLinAtu   := 0
local lMarca    := .F.

Local MV_ANT1  := MV_PAR01
Local aArea    := SC1->(GetArea())
Local cPedCmp  := oModel:GetValue( 'GRIDCOM', 'XC1_PEDIDO' )
Local cCotCmp  := oModel:GetValue( 'GRIDCOM', 'XC1_COTACAO' )
Local cNumCmp  := oModel:GetValue( 'GRIDCOM', 'XC1_NUM' )
Local cItPd    := oModel:GetValue( 'GRIDCOM', 'XC1_ITEM' )
Local oModelGrid := oModel:GetModel("GRIDCOM")
Local cNewCod  := ""
Local cNewUsr  := ""
Local cNewGrp  := ""
Local cNewNm   := ""
Local aParamBox:= {}
Local cComprad := RetCodUsr()
Local cCodCmp  := Left(oModel:GetValue( 'GRIDCOM', 'XC1_XCODCOM' ),TamSX3("C1_XCODCOM")[1])
Local cUsrCm   := Posicione("SY1",1,xFilial("SY1")+cCodCmp,"Y1_USER")

If !Empty(cPedCmp) .Or. !Empty(cCotCmp)
	MsgStop("Comprador não pode ser transferido nesta fase do SLA.")	
Else
	If !GrpIgual(cComprad, cUsrCm)
		MsgStop("Usuario nao pertence ao grupo de compras.")
	Else
		aAdd(aParamBox,{1,"Novo Comprador",Space(TamSX3("C1_XCODCOM")[1]),"!@", "", "SY1","",TamSX3("C1_XCODCOM")[1],.F.})   //Codigo do usuario
		If ParamBox(aParamBox, "Compradores")
		
			If !Empty(MV_PAR01)

				cNewCod := MV_PAR01
				cNewUsr := Posicione("SY1",1,xFilial("SY1")+cNewCod,"Y1_USER")
				cNewGrp := Posicione("SAJ",2,xFilial("SAJ")+cNewUsr,"AJ_GRCOM")
				cNewNm  := UsrRetName(cNewUsr)

				If !GrpIgual(cComprad, cNewUsr) 
					MsgStop("Novo comprador nao pertence ao grupo de compras.")
				Else

					For nX:= 1 to oModelGrid:Length()
						oModelGrid:GoLine(nX) 
						If oModelGrid:GetValue('XC1_NUM') == cNumCmp .And. Empty(oModelGrid:GetValue('XC1_PEDIDO')) .And. Empty(oModelGrid:GetValue('XC1_COTACAO'))
							If oModelGrid:GetValue('XC1_ITEM'   ) == cItPd
								nLinAtu := nX
							EndIf
							aAdd(aListBx1,{	oModelGrid:GetValue('XC1_ITEM'   ) == cItPd ,;
											oModelGrid:GetValue('XC1_NUM'    ),;
											oModelGrid:GetValue('XC1_ITEM'   ),;
											oModelGrid:GetValue('XC1_XCODCOM'),;
											oModelGrid:GetValue('XC1_DESCRI' ),;
											oModelGrid:GetValue('XC1_FILIAL' )})							
						EndIf
					Next
					oModelGrid:GoLine(nLinAtu) 

					If Len(aListBx1)>1
						//ÚÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ¿
						//³Monta 1o listbox na tela ³
						//ÀÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÙ
						DEFINE MSDIALOG oDlgLbx FROM 0,0 TO 460,865 TITLE "Itens da Solicitação" OF oMainWnd PIXEL

						@ 005, 005 Say "Novo Comprador "+cNewCod+" - "+UsrRetName(cNewUsr) Size 400,010 Pixel Of oDlgLbx 
												// 15,005,425,190
						oListBx1 := TwBrowse():New(30,005,425,190,,{"Marca/Desmarca Todos","Numero","Item","Comprador","Produto"},,oDlgLbx,,,,,,,,,,,,.T.,,.T.,,.F.,,,)
						oListBx1:SetArray(aListBx1)
						oListBx1:bLine:={||{Iif(aListBx1[oListBx1:nAt,01],oCheck,oNoCheck),;
												aListBx1[oListBx1:nAt,02],;
												aListBx1[oListBx1:nAt,03],;
												AllTrim(aListBx1[oListBx1:nAt,04]),;
												AllTrim(aListBx1[oListBx1:nAt,05])}}

						oListBx1:bHeaderClick := {|| lMarca := !lMarca, aEval(aListBx1,{|x| x[1] := lMarca}),oListBx1:Refresh() } 
						oListBx1:bLDblClick   := {|| IIf(!Empty(aListBx1[oListBx1:nAt,02]),(aListBx1[oListBx1:nAt,01] := !aListBx1[oListBx1:nAt,01]),(aListBx1[oListBx1:nAt,01] := .F. )), oListBx1:Refresh() }

						@ 010, 300 BUTTON '&Cancela'  Size 55, 15 Action( oDlgLbx:End()) of oDlgLbx Pixel    //210, 300   
						@ 010, 360 BUTTON '&Confirma' Size 55, 15 Action( nOpc:=1,oDlgLbx:End()) of oDlgLbx Pixel   //210, 360       

						Activate MsDialog oDlgLbx
					Else
						If Len(aListBx1)>0
							nOpc := 1
						EndIf
					EndIf
					If nOpc == 1
						SC1->(dbSetOrder(1))

						For nx := 1 To Len(aListBx1)
							If aListBx1[nx,1]
								If SC1->(dbSeek(aListBx1[nx,6]+aListBx1[nx,2]+aListBx1[nx,3]))
									SC1->(RecLock("SC1",.F.))
									SC1->C1_XCODCOM := cNewCod
									SC1->C1_XGRUPCO := cNewGrp
									SC1->(MsUnLock())
								EndIf
							EndIf
						Next
							 
						U_fAtuTela( oModel, oView )

					EndIf
				EndIf
			EndIf		
		EndIf
	EndIf
EndIf

MV_PAR01 := MV_ANT1
RestArea(aArea)

Return .T.


/*/{Protheus.doc} u_EVSCORES() 

Consulta SLA

@author Victor Ramon - DV2
@since 06/09/2024
@version 5.0 - 20250206
/*/
User Function ChangeLeg(_cTxt)

_cTxt := UPPER(_cTxt)
_cTxt := StrTran(_cTxt,'"',"'")
_cTxt := StrTran(_cTxt,".AND.","AND")
_cTxt := StrTran(_cTxt,".OR.","OR")
_cTxt := StrTran(_cTxt,"==","=")
_cTxt := StrTran(_cTxt,"!=","<>")
_cTxt := StrTran(_cTxt,"!EMPTY","' ' <> ")
_cTxt := StrTran(_cTxt,"EMPTY","' ' = ")
_cTxt := StrTran(_cTxt,"NTIPOPED",Str(nTipoPed))
_cTxt := StrTran(_cTxt,"SC7->","")
_cTxt := StrTran(_cTxt,"C7_","SC7.C7_")

Return(_cTxt)


/*/{Protheus.doc} u_EVSCORES() 

Consulta SLA

@author Victor Ramon - DV2
@since 06/09/2024
@version 5.0 - 20250206
/*/
User Function EVSCORES()

Local aCores    := {}
Local aCoresUsr := {}
Local nx        := 0
Local lFuSer	:= .F.

If SuperGetMv("MV_MKPLACE",.F.,.F.)
	aAdd(aCores,{ 'C7_ACCPROC=="1" '											    , 'PMSEDT2'})  		//-- Integracao com o portal marketplace
EndIf
aAdd(aCores,{ 'C7_TIPO <> nTipoPed .And. Empty(C7_RESIDUO)'   						, 'BR_PRETO'})	 	//-- Autorizacao de Entrega ou Pedido
aAdd(aCores,{ 'C7_TIPO == 2 .And. !Empty(C7_RESIDUO)'   							, 'BR_VIOLETA'})	//-- AE Eliminida por Resíduo
aAdd(aCores,{ 'C7_TIPO == 1 .And. !Empty(C7_RESIDUO)'								, 'BR_CINZA'})		//-- PC Eliminado por Residuo
aAdd(aCores,{ 'C7_ACCPROC <> "1" .And. C7_CONAPRO == "B" .And. C7_QUJE < C7_QUANT' 	, 'BR_AZUL' })		//-- Bloqueado
aAdd(aCores,{ 'C7_ACCPROC <> "1" .And. C7_CONAPRO == "R" .And. C7_QUJE < C7_QUANT' 	, 'BR_CANCEL' })	//-- Bloqueado
aAdd(aCores,{ 'C7_QUJE == 0 .And. C7_QTDACLA == 0 .And. Empty(C7_CONTRA)'  		    , 'ENABLE'})	  	//-- Pendente
aAdd(aCores,{ 'C7_QUJE <> 0 .And. C7_QUJE < C7_QUANT'								, 'BR_AMARELO'}) 	//-- Pedido Parcialmente Atendido
aAdd(aCores,{ 'C7_QUJE >= C7_QUANT'   												, 'DISABLE'})	  	//-- Pedido Atendido
aAdd(aCores,{ 'C7_QTDACLA > 0' 														, 'BR_LARANJA'}) 	//-- Pedido Usado em Pre-Nota
aAdd(aCores,{ '!Empty(C7_CONTRA)'												    , 'BR_BRANCO'}) 	//-- Integracao com o Modulo de Gestao de Contratos

//ÚÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ¿
//³Ponto de entrada para inclusão de nova COR da legenda       ³
//ÀÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÙ
If ( ExistBlock("MT120COR") )			
	aCoresUsr := ExecBlock("MT120COR",.F.,.F.,{aCores})
	If ( ValType(aCoresUsr) == "A" )
	    For nX := 1 To Len(aCoresUsr)
		    If "U_" $ Upper(aCoresUsr[nx][1])
		    	If aScan(aCores, {|x| AllTrim(x[2]) == AllTrim(aCoresUsr[nX,2])}) == 0  // busca cores
		    		If aScan(aCores, {|x| AllTrim(x[1]) == AllTrim(aCoresUsr[nX,1])}) == 0 // verifica se a regra já existe com alguma cor diferente
		    			Aadd(aCores,aCoresUsr[nX])   
		    			lFuSer := .T.	
		    		Endif	
		        EndIf		
		    EndIf	
	    Next nX	
	    If !lFuSer
	    	aCores := aclone(aCoresUsr)
	    EndIf		
    EndIf
EndIf

Return(aCores)

/*/{Protheus.doc} SomDiaUt
Desconsidera sábados/domingos e feriados conforme cadastro da tabela 63 no SX5
@author Victor Ramon - DV2
@since 02/08/2024
@version 1.0
    @return Nil, Função não tem retorno
    @example
    @obs 
/*/

Static function C_CalcDU(dDataIn,dDataFn,cComprad)

Local nCont := 0

If dDataIn <> CtoD("  /  /  ")
	If dDataFn == CtoD("  /  /  ")
		dDataFn := dDataBase
	EndIf

	While dDataIn < dDataFn
		nCont +=   Iif( dDataIn==U_DtVldCal(dDataIn,Left(cComprad,3)),1,0) //Iif( dDataIn==DataValida(dDataIn,.t.),1,0)
		dDataIn += 1
	EndDo
EndIf

Return nCont


Static Function LegYesNo(XC1_XDTLIBE,XC1_XVENSLA,XC1_XSLFIM)

//QMT_OK - Carinha verde
//QMT_CONDc - Carinha amarela
//QMT_NO - Carinha vermelha
Local cRet := "QMT_OK"//"BR_VERDE"
Local dFim := Iif(XC1_XSLFIM <> CtoD("  /  /  "), XC1_XSLFIM, dDataBase)

If Empty(XC1_XDTLIBE)
	cRet := "QMT_OK"//"BR_VERDE"
ElseIf dFim > XC1_XVENSLA
	cRet := "QMT_NO"//"BR_VERMELHO"
EndIf

Return(cRet)

User Function DtVldCal(dDataCalend,cComprad)

Local cCalend  := Posicione("SY1",1,xFilial("SY1")+cComprad,"Y1_CDCL")
Local dDataRet := dDataCalend
Local lCYZ     := .F.

CYZ->(dbSeek(xFilial("CYZ")+cCalend+DTOS(dDataCalend)))
While CYZ->(!Eof()) .And. CYZ->(CYZ_FILIAL+CYZ_CDCL+DTOS(CYZ_DTCL)) == xFilial("CYZ")+cCalend+DTOS(dDataCalend)
	lCYZ := .T.
	If CYZ->CYZ_TPDY == "1"
		dDataRet := dDataCalend
	ElseIf CYZ->CYZ_TPDY == "2" .Or. CYZ->CYZ_TPDY == "3"
		dDataRet := dDataCalend+1
	EndIf
	CYZ->(dbSkip())
EndDo

If !lCYZ
	dDataRet := DataValida(dDataCalend,.t.)
EndIf

Return(dDataRet)


#Include "Protheus.ch"
#Include "FWMVCDef.ch"

//-----------------------------------------------------------------------------
/*/{Protheus.doc} GrpIgual
Verifica se dois usuários informados compartilham pelo menos um grupo de
aprovação na tabela de aprovadores (SAJ), usando uma query SQL otimizada.
@type User Function
@author Wanderley M Silva
@since 18/08/2025
@version 2.0
@history 18/08/2025; Wanderley M Silva; Criação.
@history 18/08/2025; Wanderley M Silva; Refatorada para usar TCSqlToArr para melhor performance.
@param cCodUser1, Character, Código do primeiro usuário a ser verificado.
@param cCodUser2, Character, Código do segundo usuário a ser verificado.
@return lRetorno, Logical, Retorna .T. se houver pelo menos um grupo em comum, .F. caso contrário.
/*/
//-----------------------------------------------------------------------------
Static Function GrpIgual(cCodUser1, cCodUser2)
	//--- Declaração de Variáveis ---
	Local lRetorno   As Logical
	Local cQuery     As Character
	Local aResultado As Array
	Local cFilialSAJ As Character
	//--- Inicialização de Variáveis ---
	lRetorno   := .F.
	cQuery     := ""
	aResultado := {}
	cFilialSAJ := FWxFilial("SAJ")


	// Monta a query para encontrar grupos em comum
	cQuery := " SELECT T1.AJ_GRCOM "
	cQuery += "  FROM " + RetSqlName("SAJ") + " T1 "
	cQuery += " INNER JOIN " + RetSqlName("SAJ") + " T2 ON (T2.AJ_FILIAL = T1.AJ_FILIAL AND T2.AJ_GRCOM = T1.AJ_GRCOM AND T2.D_E_L_E_T_ = ' ') "
	cQuery += " WHERE T1.AJ_FILIAL = '" + cFilialSAJ + "' "
	cQuery += "   AND T1.AJ_USER = '" + cCodUser1 + "' "
	cQuery += "   AND T2.AJ_USER = '" + cCodUser2 + "' "
	cQuery += "   AND T1.D_E_L_E_T_ = ' ' "

	// Executa a query
	TCSqlToArr(ChangeQuery(cQuery), @aResultado)
	
	// Se o array de resultado não estiver vazio, significa que encontrou pelo menos um grupo em comum
	If !Empty(aResultado)
		lRetorno := .T.
	EndIf
	
Return lRetorno

/*/{Protheus.doc} DuplClique
Função que realiza ação de duplo clique.

@project	ID 238
@type		Static Function
@author		Rafael Riego
@since		22/12/2025
@param		oFormulario, object, FwModelActive (modelo contendo todos submodelos)
@param		cCampo, character, campo atual (que foi clicado)
@param		nLinhaGrid, numeric, linha do grid (pode ser diferente do nlinhaModel se estiver filtrado)
@param		nLinhaModel, numeric, linha do modelo de dados
/*/
Static Function DuplClique(oFormulario As Object, cCampo As Character, nLinhaGrid As Numeric, nlinhaModel As Numeric)

	If cCampo == "XC1_NUM" .Or. cCampo == "XC1_ITEM"
		VisualizSC(oFormulario, nLinhaGrid, nlinhaModel)
	ElseIf cCampo == "XC1_PEDIDO"
		VisualizPC(oFormulario, nLinhaGrid, nLinhaModel)
	ElseIf cCampo == "XCNB_CONTR" .Or. cCampo == "XCNB_CONTR"
		VisualizCt(oFormulario, nLinhaGrid, nlinhaModel)
	ElseIf cCampo == "XC1_TEMOBS"
		Observacao(oFormulario)
	EndIf

Return Nil

/*/{Protheus.doc} VisualizSC
Visualiza solicitação de compra.

@project	ID 238
@type		Static Function
@author		Rafael Riego
@since		22/12/2025
@param		oFormulario, object, FwModelActive (modelo contendo todos submodelos)
@param		nLinhaGrid, numeric, linha do grid (pode ser diferente do nlinhaModel se estiver filtrado)
@param		nLinhaModel, numeric, linha do modelo de dados
/*/
Static Function VisualizSC(oFormulario As Object, nLinhaGrid As Numeric, nlinhaModel As Numeric)

	Local aArea			As Array
	Local aSaveLine		As Array
	Local cFilBkp		As Characters
	Local oModelGrid	As Object

	Private Inclui		As Logical
	Private Altera		As Logical

	aArea		:= {SC1->(GetArea()), GetArea()}
	aSaveLine	:= FwSaveRows()

	oModelGrid := oFormulario:GetModel("GRIDCOM")
	oModelGrid:GoLine(nlinhaModel) 

	cFilBkp := cFilAnt
	cFilAnt := oModelGrid:GetValue("XC1_FILIAL")

	DbSelectArea("SC1")
	SC1->(dbSetOrder(1))
	If SC1->(DbSeek(FwXFilial("SC1") + oModelGrid:GetValue("XC1_NUM")))
		Inclui := .F.
		Altera := .F.
		Mata110(Nil, Nil, 2)
	EndIf

	AEval(aArea, {|area| FwRestArea(area)})
	FwRestRows(aSaveLine)
	cFilAnt := cFilBkp

Return Nil

/*/{Protheus.doc} VisualizPC
Visualiza pedido de compra.

@project	ID 564
@type       Static Function
@author     Rafael Riego
@since      04/02/2026
@param		oFormulario, object, FwModelActive (modelo contendo todos submodelos)
@param		nLinhaGrid, numeric, linha do grid (pode ser diferente do nlinhaModel se estiver filtrado)
@param		nLinhaModel, numeric, linha do modelo de dados
/*/
Static Function VisualizPC(oFormulario As Object, nLinhaGrid As Numeric, nlinhaModel As Numeric)

	Local aArea			As Array
	Local aSaveLine		As Array
	Local cFilBkp		As Characters
	Local oModelGrid	As Object

	Private cCadastro 	As Character

	aArea		:= {SC7->(GetArea()), GetArea()}
	aSaveLine	:= FwSaveRows()

	oModelGrid := oFormulario:GetModel("GRIDCOM")
	oModelGrid:GoLine(nlinhaModel) 

	cFilBkp := cFilAnt
	cFilAnt := oModelGrid:GetValue("XC1_FILIAL")

	DbSelectArea("SC7")
	SC7->(dbSetOrder(1))
	If SC7->(DbSeek(FwXFilial("SC7") + oModelGrid:GetValue("XC1_PEDIDO")))
		cCadastro := "Visualizar - Pedido de Compras"
		MATA121("Consulta Pedido de Compras", "MATA120", 2,,,,)
	EndIf

	AEval(aArea, {|area| FwRestArea(area)})
	FwRestRows(aSaveLine)
	cFilAnt := cFilBkp

Return Nil

/*/{Protheus.doc} VisualizCt
Visualiza contrato clicando na coluna NUM CONTRATO.

@type       Static Function
@author     Rafael Riego
@since      20/01/2026
@param		oFormulario, object, FwModelActive (modelo contendo todos submodelos)
@param		nLinhaGrid, numeric, linha do grid (pode ser diferente do nlinhaModel se estiver filtrado)
@param		nLinhaModel, numeric, linha do modelo de dados
/*/
Static Function VisualizCt(oFormulario As Object, nLinhaGrid As Numeric, nlinhaModel As Numeric)

	Local aArea			As Array
	Local aSaveLine		As Array
	Local cFilBkp		As Characters
	Local oModelGrid	As Object

	aArea   	:= {CN9->(GetArea()), GetArea()}
	aSaveLine	:= FwSaveRows()

	oModelGrid := oFormulario:GetModel("GRIDCOM")
	oModelGrid:GoLine(nlinhaModel)

	If !(Empty(oModelGrid:GetValue("XCNB_CONTR")))
		DbSelectArea("CN9")
		CN9->(DbSetOrder(1))
		If CN9->(DbSeek(FwXFilial("CN9", oModelGrid:GetValue("XC1_FILIAL")) + oModelGrid:GetValue("XCNB_CONTR") + oModelGrid:GetValue("XCNB_REVIS"))) //Filial + Contrato + Revisão
			FwExecView("Visualizar", "CNTA300", 1,, {|| .T.})
		EndIf
	EndIf

	AEval(aArea, {|area| FwRestArea(area)})
	FwRestRows(aSaveLine)
	cFilAnt := cFilBkp

Return Nil

/*/{Protheus.doc} Observacao
Exibe observação da solicitação.

@type   Static Function
@author Rafael Riego
@since  19/01/2026
@param	oModel, object, modelo de dados
@param	lExcel, logical, se é impressão excel
@return character, conteúdo do campo observação
/*/
Static Function Observacao(oModel As Object, lExcel As Logical) As Character

	Local aArea     	As Array
	Local cTexto    	As Character
	Local oDlgMemo  	As Object
	Local oFont     	As Object
	Local oMemo     	As Object
	Local oModelGrid	As Object

	Default lExcel := .F.

	aArea := {SC1->(GetArea()), GetArea()}

	cTexto		:= ""
	oModelGrid	:= oModel:GetModel("GRIDCOM")

	SC1->(DbSetOrder(1))
	SC1->(DbSeek(oModelGrid:GetValue("XC1_FILIAL") + oModelGrid:GetValue("XC1_NUM") + oModelGrid:GetValue("XC1_ITEM")))

	If !(Empty(cTexto := AllTrim(SC1->C1_XOBSITE)))
		If !lExcel
			DEFINE FONT oFont NAME "Courier" SIZE 5, 15

			DEFINE MSDIALOG oDlgMemo TITLE	"Observação SC: " + AllTrim(oModelGrid:GetValue("XC1_NUM")) +;
											" - Item: " + AllTrim(oModelGrid:GetValue("XC1_ITEM"));
											FROM 3, 0 to 340, 417 PIXEL

			@ 5, 5 GET oMemo VAR cTexto MEMO SIZE 200, 145 OF oDlgMemo PIXEL READONLY
			oMemo:bRClicked := {|| AllwaysTrue()}
			oMemo:oFont     := oFont

			DEFINE SButton FROM 153, 175 TYPE 1 ACTION oDlgMemo:End() ENABLE Of oDlgMemo PIXEL

			ACTIVATE MSDIALOG oDlgMemo CENTER
		EndIf
	EndIf

	AEval(aArea, {|area| FwRestArea(area), FwFreeArray(area)})

Return cTexto

/*/{Protheus.doc} ImpmBrowse
Função que realiza a impressão do browse. Foi criada para encapsular qualquer eventual tipo de impressão.

@type   Static Function
@author Rafael Riego
@since  21/01/2026
@param	oModel, object, modelo de dados
/*/
Static Function ImpmBrowse(oModel As Object)

	GeraExcel(oModel)

Return Nil

/*/{Protheus.doc} GeraExcel
Gera arquivo excel com os dados do browse.

@type   Static Function
@author Rafael Riego
@since  21/01/2026
@param	oModel, object, modelo de dados
/*/
Static Function GeraExcel(oModel As Object)

	Local aArea			As Array
	Local aCampos		As Array
	Local aCamposNovo	As Array
	Local aLinha		As Array
	Local aSaveLine		As Array
	Local cCaminho		As Character
	Local cCampo		As Character
	Local cCamposExc	As Character
	Local cNomeArqui	As Character
	Local cPasta		As Character
	Local cTabela		As Character
	Local cTipo			As Character
	Local lTotalizar	As Logical
	Local nAlinhamen	As Numeric
	Local nCampo		As Numeric
	Local nCampos		As Numeric
	Local nFormataca	As Numeric
	Local nLinha		As Numeric
	Local oModelGrid	As Object
	Local oMsExcel		As Object

	aArea		:= {SC1->(GetArea()), GetArea()}
	aSaveLine	:= FwSaveRows()
	cNomeArqui	:= "monitorsla.xml"

	cCamposExc	:= "XC1_LEGSLA/XC1_TEMOBS"
	cPasta		:= "Monitor SLA"
	cTabela		:= "Monitor SLA"

	oModelGrid := oModel:GetModel("GRIDCOM")

	If oModelGrid:IsEmpty()
		FwAlertError("Não existe nenhum registro a ser impresso.", "Impressão")
		Return .T.
	EndIf

	oMsExcel := FwMsExcelEx():New()
	oMsExcel:AddWorkSheet(cPasta)
	oMsExcel:AddTable(cPasta, cTabela, .F.)

	aCampos 	:= AClone(oModelGrid:GetStruct():GetFields())
	aCamposNovo	:= {}

	For nCampo := 1 to Len(aCampos)
		//retira colunas
		If AllTrim(aCampos[nCampo][3]) $ cCamposExc
			Loop
		EndIf
		AAdd(aCamposNovo, AClone(aCampos[nCampo]))
	Next nCampo

	//campo de observação
	AAdd(aCamposNovo, {	;
		"Observação",	;
		"Observação",	;
		"XC1_OBSERV",	;
		"C",			;
		250				;
	})

	FwFreeArray(aCampos)
	nCampos := Len(aCampos := aCamposNovo)

	For nCampo := 1 To nCampos
		cCampo	:= AllTrim(aCampos[nCampo][3])

		cTipo	:= aCampos[nCampo][4]

		//Caso exista algum campo a ser totalizado deve ser adicionado dentro da string separado por ou / ou |
		lTotalizar	:= (cCampo $ "")

		//Codigo de formatação: 1-General; 2-Number; 3-Monetário; 4-DateTime
		//Alinhamento da coluna: 1-Esquerda, 2-Centro, 3-Direita
		If cTipo == "N"
			nFormataca := 2
			nAlinhamen := 3
		ElseIf cTipo == "D"
			nFormataca := 4
			nAlinhamen := 2
		Else
			nFormataca := 1
			nAlinhamen := 1
		EndIf

		oMsExcel:AddColumn( ;
							cPasta,				;
							cTabela,			;
							aCampos[nCampo][2],	;
							nAlinhamen,			;
							nFormataca,			;
							lTotalizar			;
						)
	Next nCampo

	oModelGrid:GoLine(1)

	For nLinha := 1 To oModelGrid:Length()
		oModelGrid:GoLine(nLinha)

		//Não deve existir linhas deletadas, mas apenas para evitar
		If oModelGrid:IsDeleted()
			Loop
		EndIf

		aLinha := Array(nCampos)

		For nCampo := 1 To nCampos
			cCampo := AllTrim(aCampos[nCampo][3])

			//Condição para caso haja valores númericos
			If cCampo $ "XC1_XDIASLA/XC1_QUANT"
				aLinha[nCampo] := Val(StrTran(StrTran(AllTrim(Str(oModelGrid:GetValue(cCampo), 14, 4)), ".", ","), ",", "."))
			ElseIf cCampo == "XC1_LEGEND" //Legenda SLA
				aLinha[nCampo] := IIf(AllTrim(oModelGrid:GetValue(cCampo)) == "QMT_OK", "OK", "NOK")
			ElseIf cCampo == "XC1_LEGPED" //Status do Pedido
				aLinha[nCampo] := IIf(Empty(oModelGrid:GetValue("XC1_PEDIDO")), "", RetLegenda(oModelGrid:GetValue(cCampo)))
			ElseIf cCampo == "XC1_OBSERV" //Observação
				aLinha[nCampo] := IIf(oModelGrid:GetValue("XC1_TEMOBS") == "Sim", Observacao(oModel, .T.), "")
			ElseIf aCampos[nCampo][4] == "D"
				aLinha[nCampo] := IIf(Empty(oModelGrid:GetValue(cCampo)), "", DToC(oModelGrid:GetValue(cCampo)))
			Else
				aLinha[nCampo] := AllTrim(oModelGrid:GetValue(cCampo))
			EndIf
		Next nCampo

		oMsExcel:AddRow(cPasta, cTabela, AClone(aLinha))
		FwFreeArray(aLinha)
	Next nLinha

	oMsExcel:Activate()

	//Seleciona a Pasta
	cCaminho := CGetFile("C:\", "Pasta para gravação da planilha",,,,;
		GETF_RETDIRECTORY + GETF_LOCALHARD + GETF_LOCALFLOPPY + GETF_NETWORKDRIVE)

	If !(Empty(cCaminho))
		//Cria um arquivo no formato XML do MSExcel 2003 em diante
		oMsExcel:GetXMLFile(cNomeArqui)
		// Copia a planilha para maquina local e executa.
		If CpyS2T(cNomeArqui, cCaminho, .T.)
			If FwAlertYesNo("Deseja abrir a planilha: " + cNomeArqui + " gerada na pasta: " + cCaminho + " ?", "Relatório Monitor SLA")
				//Executa o Excel
				ShellExecute("OPEN", "EXCEL", cCaminho + "\" + cNomeArqui, "", SW_SHOWMAXIMIZED)
			EndIf
		Else
			FwAlertError("Não foi possível gerar a planilha. Verifique se o diretório selecionado existe e se uma planilha com " +;
				"o mesmo nome de arquivo já se encontra em uso.", "Atenção")
		EndIf
	Else
		FwAlertInfo("Gravação da Planilha cancelada.", "Relatório Monitor SLA")
	EndIf

	//Apaga o arquivo do servidor.
	If (File(cNomeArqui))
		FErase(cNomeArqui)
	EndIf

	oMsExcel:DeActivate()
	FreeObj(oMsExcel)
	oMsExcel := Nil

	AEval(aArea, {|area| FwRestArea(area)})
	FwRestRows(aSaveLine)

Return Nil

/*/{Protheus.doc} RetLegenda
Retorna a descrição da legenda com base na cor informada por parâmetro.

@type   Static Function
@author Rafael Riego
@since  21/01/2026
@param	cCorLegenda, character, cor da legenda presente no browse
@return	character, texto da legenda
/*/
Static Function RetLegenda(cCorLegenda As Character) As Character

	Local cLegenda	As Character

	cLegenda := "Sem Legenda"

	__aLegPedido := IIf(__aLegPedido == Nil, LegendaPed(), __aLegPedido)

	If (nPos := ASCan(__aLegPedido, {|legenda| legenda[1] == AllTrim(cCorLegenda)}))
		cLegenda := AllTrim(__aLegPedido[nPos][2])
	EndIf

Return cLegenda

/*/{Protheus.doc} LegendaPed
Gera arquivo excel com os dados do browse.
Função copiada do fonte MATA120 e deve ser atualizado sempre que uma nova legenda for adicionada no produto padrão.

@type   Static Function
@author Rafael Riego
@since  21/01/2026
@return	array, array das legendas
/*/
Static Function LegendaPed() As Array

	Local aLegenda	As Array
	Local aLegeUsr	As Array

	aLegenda	:= {}
	aLegeUsr	:= {}

	AAdd(aLegenda,	{"BR_AZUL",		"Em aprovação"})
	AAdd(aLegenda,	{"BR_CANCEL",	"Rejeitado pelo aprovador"}) 
	AAdd(aLegenda,	{"ENABLE",		"Pendente"})
	If nTipoPed == 1
		AAdd(aLegenda,	{"PMSEDT2",	"Aguardando aceite do fornecedor (Marketplace)"})
	EndIf
	AAdd(aLegenda,	{"BR_LARANJA",	"Em recebimento (Pré-nota)"})
	AAdd(aLegenda,	{"BR_AMARELO",	"Recebido parcialmente"})
	AAdd(aLegenda,	{"DISABLE",		"Recebido"})
	AAdd(aLegenda,	{"BR_CINZA",	"PC Eliminado por Resíduo"})
	AAdd(aLegenda,	{"BR_VIOLETA",	"AE Eliminida por Resíduo"})
	AAdd(aLegenda,	{"BR_PRETO",	If(nTipoPed == 1, "Pedido de Compra", "Autorização de Entrega")})

	If nTipoPed == 1
		AAdd(aLegenda,	{"BR_BRANCO",	"Pedido de Contrato (GCT)"})
	EndIf

	//Ponto de entrada para inclusão de novo STATUS da legenda
	If (ExistTemplate("MT120LEG"))
		aLegeUsr := ExecTemplate("MT120LEG", .F., .F., {aLegenda})
		If (ValType(aLegeUsr) == "A")
			aLegenda := AClone(aLegeUsr)
		EndIf
	EndIf

	If (ExistBlock("MT120LEG"))
		aLegeUsr := ExecBlock("MT120LEG", .F., .F., {aLegenda})
		If (ValType(aLegeUsr) == "A")
			aLegenda := AClone(aLegeUsr)
		EndIf
	EndIf

Return aLegenda

/*/{Protheus.doc} TemObserva
Carrega informação no campo XC1_TEMOBS para informar se o item da solicitação possuí observação.

@project	ID 564
@type       Static Function
@author     Rafael Riego
@since      05/02/2026
@param		nSC1Recno, numeric, recno SC1 da linha atual.
/*/
Static Function TemObserva(nSC1Recno As Numeric) As Character

	Local aArea		As Array
	Local cRetorno	As Character

	aArea := {SC1->(GetArea()), GetArea()}

	SC1->(DbGoTo(nSC1Recno))

	cRetorno := IIf(Empty(AllTrim(SC1->C1_XOBSITE)), "Não", "Sim")

	AEval(aArea, {|area| FwRestArea(area)})

Return cRetorno

/*/{Protheus.doc} LoadInitPd
Retorna a descrição da legenda com base na cor informada por parâmetro.

@type   Static Function
@author Rafael Riego
@since  21/01/2026
@param	nOperacao, character, cor da legenda presente no browse
@return	character, texto da legenda
/*/
Static Function LoadInitPd(nOperacao As Numeric)

	Local xRetorno		:= Nil

	//Só executa caso seja execucao por FwLoadByAlias (ou seja, com dados)
	lIsFwLdByA := IIf(lIsFwLdByA == Nil, FwIsInCallStack("FwLoadByAlias"), lIsFwLdByA)

	If nOperacao == 1
		xRetorno := ""
		If lIsFwLdByA
			xRetorno := LegYesNo(XC1_XDTLIBE, XC1_XVENSLA, XC1_XSLFIM)
		EndIf
	ElseIf nOperacao == 2
		xRetorno := 0
		If lIsFwLdByA
			xRetorno := C_CalcDU(XC1_XDTLIBE, XC1_XSLFIM, XC1_XCODCOM)
		EndIf
	ElseIf nOperacao == 3
		xRetorno := ""
		If lIsFwLdByA
			xRetorno := EVSREG(XC1_PEDIDO, XC1_COTACAO, XC1_APROV, XC1_ELIMINADO, XCNB_CONTR)
		EndIf
	ElseIf nOperacao == 4
		xRetorno := ""
		If lIsFwLdByA
			xRetorno := TemObserva(RECNO)
		EndIf
	EndIf

Return xRetorno
