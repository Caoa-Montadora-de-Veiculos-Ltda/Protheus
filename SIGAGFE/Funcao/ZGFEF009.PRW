//Bibliotecas
#Include "TOTVS.ch"
#Include "PROTHEUS.ch"
#Include "FWMVCDEF.ch"

//Variáveis estatisticas
Static cTitulo      := "Ajuste de Peso - Notas Fiscas"
Static cTabPai      := "SF2"   //Cabeçalho de NF.
Static cTabFilho    := "GW8"   //Itens do documento de carga.
//Static cTabNeto     := "GW1" //Tipo Frete
//Static cTabBis      := "GWU" //Modal
/*
=====================================================================================
Programa.:              ZGFEF009.PRW
Autor....:              CAOA - Nicolas C Lima Santos 
Data.....:              05/01/24
Descricao / Objetivo:   Tela para alterar peso cubado e peso bruto de NF emitida.
Doc. Origem:            GAP678
Solicitante:            Micaellen Leal
Uso......:              Caoa            
Obs......:              
=====================================================================================
*/
User function ZGFEF009()

	Local aArea     := GetArea()
	Local cFunBkp   := FunName()

	Private aRotina := {}

	SetFunName("ZGFEF009")

 	_oBrowse := FWMBrowse():New()
	SetFunName("ZGFEF009")

	/*
	_oBrowse:SetOnlyFields( {"ZDE_CODPRO"	,;//Cód Produto
							"ZDE_DESCPR"	,;//Descrição Produto
							"ZDE_EMBPR"   	,;//Embalagem Primária
							"ZDE_DESCEP"	,;//Descrição Emb Primária
							"ZDE_SEQPRO"	,;//Sequência do produto
							"ZDE_EMBAL"	    ,;//Embalagem
							"ZDE_DESCEM"	,;//Descrição da Embalagem
							"ZDE_SEQUE"	    ,;//Sequência de cálculo
							"ZDE_QUANT"		;//Quantidade
							 } )
    */
	//Definimos o título que será exibido como método SetDescription
	_oBrowse:SetDescription("Cadastro de Notas com CC-e")
    //Definimos a tabela que será exibida na Browse utilizando o método SetAlias
	_oBrowse:SetAlias("SF2")
    _oBrowse:SetFilterDefault( "F2_IDCCE <> ' ' " ) //Exemplo de como inserir um filtro padrão >>> "TR_ST == 'A'"
	/*
//	//Legenda da grade, é obrigatório carregar antes de montar as colunas
	_oBrowse:AddLegend("SZ2->Z2_TPINTEG=='1'","BLUE" 	   	,"Envio")
	_oBrowse:AddLegend("SZ2->Z2_TPINTEG<>'1'","GREEN"   	,"Recebimento")
	_oBrowse:SetSeek(.T.,_aSeek)
  	_oBrowse:SetUseFilter(.T.)
    //_oBrowse:SetDBFFilter(.T.)
    //_oBrowse:SetFilterDefault( "" ) //Exemplo de como inserir um filtro padrão >>> "TR_ST == ‘A‘"
    //_oBrowse:SetFieldFilter(_aFieFilter)
	_oBrowse:SetLocate()
	_oBrowse:DisableDetails()
	_oBrowse:SetAmbiente(.F.)
	_oBrowse:SetWalkThru(.F.)	
	//Adiciona um filtro ao browse
	_oBrowse:SetFilterDefault( "ZDE_DTCOM = '"+Space(8)+"' " ) //Exemplo de como inserir um filtro padrão >>> "TR_ST == 'A'"
	//Desliga a exibição dos detalhes
	_oBrowse:DisableDetails()
    //Ativamos a classe*/
	
	_oBrowse:Activate()

	SetFunName(cFunBkp)
	RestArea(aArea)

Return Nil

Static Function MenuDef()

	Local aRotina := {}

	ADD OPTION aRotina TITLE "Alterar"      ACTION "VIEWDEF.ZGFEF009" OPERATION 4 ACCESS 0

Return aRotina

//Cria o modelo de dados para cadastro
Static Function ModelDef()
	
	Local oModel
	Local oStruPai 	 := FWFormStruct(1, cTabPai)
	Local oStruFilho := FWFormStruct(1, cTabFilho)
	//Local oStruNeto  := FWFormStruct(1, "GW1", {|cCampo| AllTrim(cCampo) $ "GW1_TPFRET"})
	//Local oStruct3   := FWFormStruct(1, "GW1", {|cCampo| AllTrim(cCampo) $ "GW1_TPFRET"})

	Local aRelation  := {}
	Local bPre       := Nil                //Antes de abrir o formulário.
	Local bPos       := {|| u_fCommit() }  //Ao clicar no confirmar, antes de salvar.
	Local bCommit    := Nil                //Após fechar o formulário quando for salvar.
	Local bCancel    := Nil                //Quando o usuário cancelar o formulário
	
	//Bloqueia alteração no campo (deixa cinza).
	oStruPai:SetProperty('F2_DOC'     , MODEL_FIELD_WHEN,{|| .F. })
	oStruPai:SetProperty('F2_SERIE'   , MODEL_FIELD_WHEN,{|| .F. })
	oStruPai:SetProperty('F2_CLIENTE' , MODEL_FIELD_WHEN,{|| .F. })
	oStruPai:SetProperty('F2_LOJA'    , MODEL_FIELD_WHEN,{|| .F. })
	oStruPai:SetProperty('F2_EMISSAO' , MODEL_FIELD_WHEN,{|| .F. })
	oStruPai:SetProperty('F2_VALBRUT' , MODEL_FIELD_WHEN,{|| .F. })
	oStruPai:SetProperty('F2_CHVNFE'  , MODEL_FIELD_WHEN,{|| .F. })
	//oStruPai:SetProperty('F2_PBRUTO'  , MODEL_FIELD_WHEN,{|| .F. })

	//Bloqueia alteração no campo (deixa cinza).
	oStruFilho:SetProperty('GW8_SEQ'  	, MODEL_FIELD_WHEN,{|| .F. })
	oStruFilho:SetProperty('GW8_ITEM' 	, MODEL_FIELD_WHEN,{|| .F. })
	oStruFilho:SetProperty('GW8_DSITEM' , MODEL_FIELD_WHEN,{|| .F. })
	oStruFilho:SetProperty('GW8_PESOR' 	, MODEL_FIELD_WHEN,{|| .F. })
	oStruFilho:SetProperty('GW8_PESOC'  , MODEL_FIELD_WHEN,{|| .F. })
	oStruFilho:SetProperty('GW8_VALOR' 	, MODEL_FIELD_WHEN,{|| .F. })
	//oStruNeto:SetProperty('GW1_TPFRET'  , MODEL_FIELD_WHEN,{|| .T. })
	//oStruBis:SetProperty('GWU_CDCLFR'   , MODEL_FIELD_WHEN,{|| .F. })

	//Cria o modelo de dados para cadastro
	oModel := MPFormModel():New('ZGFEF08M', bPre, bPos, bCommit, bCancel)
	oModel:AddFields("SF2MASTER", /*cOwner*/, oStruPai)
	// 3. Terceira Tabela (GW1 - Frete)
    //oModel:AddFields("GW1DETAIL", "SF2MASTER", oStruNeto)
    //oModel:SetRelation("GW1DETAIL", {{"GW1_FILIAL", "xFilial('GW1')"}, {"GW1_TPFRET", "GW1_TPFRET"}}, GW1->(IndexKey(1)))
    //oModel:GetModel("GW1DETAIL"):SetDescription("Tipo do Frete")
	oModel:AddGrid("GW8GRID","SF2MASTER", oStruFilho)
	//oModel:AddGrid("GW1GRID","SF2MASTER", oStruNeto)	
	oModel:SetDescription(" " + cTitulo)
	oModel:GetModel("SF2MASTER"):SetDescription("Dados de - " + cTitulo)
	oModel:GetModel("GW8GRID"  ):SetDescription("Grid de - "  + cTitulo)

	//Fazendo o relacionamento (similar ao left join do sql)
	aAdd(aRelation, {"GW8_FILIAL", "FWxFilial('GW8')"}) //Na esquerda é o filho e na direitra é o Pai.
	aAdd(aRelation, {"GW8_NRDC"  , "F2_DOC"}) //Na esquerda é o filho e na direitra é o Pai.
    //oModel:SetRelation("SF2MASTER",{{"GW1_FILIAL","xFilial('GW1')"},{"GW1_CDTPDC","GW8_CDTPDC"},{"GW1_EMISDC","GW8_EMISDC"},{"GW1_SERDC","GW8_SERDC"},{"GW1_NRDC","GW8_NRDC"}},"GW1_FILIAL+GW1_CDTPDC+GW1_EMISDC+GW1_SERDC+GW1_NRDC")

	oModel:SetRelation("GW8GRID", aRelation, GW8->(IndexKey(1)))
	oModel:SetPrimaryKey({})

Return oModel

Static Function ViewDef()

	Local oModel     := FWLoadModel("ZGFEF009")
	Local oStruPai   := FWFormStruct(2, cTabPai  , { |x| Alltrim(x) $ 'F2_DOC, F2_SERIE, F2_CLIENTE, F2_LOJA, F2_EMISSAO, F2_CHVNFE, F2_VALBRUT, F2_PBRUTO, F2_XPESOC '})
	Local oStruFilho := FWFormStruct(2, cTabFilho, { |x| Alltrim(x) $ 'GW8_SEQ, GW8_ITEM, GW8_DSITEM, GW8_PESOR, GW8_PESOC, GW8_VALOR, GW1_TPFRET, GWU_CDCLFR'})
	//Local oStruNeto  := FWFormStruct(2, cTabNeto , { |x| Alltrim(x) $ 'GW1_TPFRET'})
	Local oView 	 := Nil

	//Cria a visualizacao de cadastro
	oView := FWFormView():New()
	oView:SetModel(oModel)
	oView:AddField("VIEW_CAB",oStruPai    ,"SF2MASTER") 
	oView:AddGrid("VIEW_GRID",oStruFilho  ,"GW8GRID")
	//oView:AddGrid("VIEW_GRID",oStruNeto   ,"GW1GRID")

	//Distribuição da tela
	oView:CreateHorizontalBox("CABEC", 60)
	oView:CreateHorizontalBox("GRID" , 40)

	oView:SetOwnerView("VIEW_CAB" , "CABEC")
	oView:SetOwnerView("VIEW_GRID", "GRID")

	//Título
	oView:EnableTitleView("VIEW_CAB" ,"Cabeçalho da Nota Fiscal")
	oView:EnableTitleView("VIEW_GRID","Itens da Nota Fiscal")
	
	oStruPai:RemoveField( 'F2_CLIENT' )

	oStruPai:SetProperty('F2_DOC'  	    , MVC_VIEW_ORDEM , '01')
	oStruPai:SetProperty('F2_SERIE' 	, MVC_VIEW_ORDEM , '02')
	oStruPai:SetProperty('F2_CLIENTE'   , MVC_VIEW_ORDEM , '03')
	oStruPai:SetProperty('F2_LOJA' 		, MVC_VIEW_ORDEM , '04')
	oStruPai:SetProperty('F2_EMISSAO' 	, MVC_VIEW_ORDEM , '05')
	oStruPai:SetProperty('F2_CHVNFE' 	, MVC_VIEW_ORDEM , '06')
	oStruPai:SetProperty('F2_VALBRUT' 	, MVC_VIEW_ORDEM , '07')
	oStruPai:SetProperty('F2_PBRUTO' 	, MVC_VIEW_ORDEM , '08')
	oStruPai:SetProperty('F2_XPESOC' 	, MVC_VIEW_ORDEM , '09')

	//Definindo que não irá usar o botão "Salvar e Criar Novo"
    oView:SetCloseOnOk({|| .T.})	

Return oView

//PE executado ao clicar no botão confirmar. 
//Valida as informações inseridas e chama rotina de rateiro de peso bruto e cubado. 
User Function fCommit()
	Local aArea := GetArea()

	//Pegando o modelo de dados MVC e pegando os campos
	Local oModelAtiv := FWModelActive()
	Local oModelCad  := oModelAtiv:GetModel('SF2MASTER')
	Local oModelGrid := oModelAtiv:GetModel('GW8GRID')
	Local cPBOrig 	 := SF2->F2_PBRUTO 	//Peso Bruto Original
	Local cPCOrig 	 := SF2->F2_XPESOC 	//Peso Cubado Original
	Local nVlrTot 	 := SF2->F2_VALBRUT	//Valor Bruto Original 
	Local cTFOrig 	 := GW1->GW1_TPFRET //Tipo Frete Original
	Local cTMOrig 	 := GWU->GWU_CDCLFR //Tipo Frete Original
	Local nPBNovo 	 := oModelCad:GetValue('F2_PBRUTO')  //Peso Bruto Novo
	Local nPCNovo 	 := oModelCad:GetValue('F2_XPESOC')  //Peso Cubado Novo
	//Local nTFNovo 	 := oModelCad:GetValue('GW1_TPFRET') //Tipo Frete Novo
	//Local nTMNovo 	 := oModelCad:GetValue('GWU_CDCLFR') //Tipo Modal Novo	
	Local lRet 	  	 := .F.
	Local cMsg    	 := " "
	Local nLin  	 := 0
	Local aPesoCub   := {}
	Local aPesoBrt   := {}
	//Local aTipoFre   := {}
	//Local aTipoMod   := {}
	Local nRec 		 := 0
	Local cTpDoc 	 := " "
	Local cDtEmiss 	 := " "
	Local cSerDc 	 := " "
	Local cNrDc 	 := " "
	Local cSeq 		 := ""
	local lok 		 := .F.

	Begin Transaction
		//O valor de peso bruto da SF2 não pode ser alterado.
		lok := oModelCad:SetValue("F2_PBRUTO", cPBOrig)

		If ! lok
			lRet := lok	
			FWAlertInfo("Problemas ao alterar peso bruto, contate ADM.", "Informações gravadas.")
			Return lRet //Retirar isso
			//Disarmtransaction()
		EndIF

		cMsg += "Alterações: " + CRLF
		cMsg += CRLF +  "Peso Cubado Total -> De: " + Alltrim(cValToChar(cPCOrig))  + " para: " + Alltrim(cValtoChar(nPCNovo)) + " " + CRLF
		cMsg += 		"Peso Bruto Total  -> De: " + Alltrim(cValToChar(cPBOrig))  + " para: " + Alltrim(cValToChar(nPBNovo)) + " " + CRLF  
		cMsg += CRLF +  "Tipo de Frete     -> De: " + Alltrim(cValToChar(cTFOrig))  + " para: " + Alltrim(cValtoChar(nTFNovo)) + " " + CRLF
		cMsg += 		"Tipo de Frete     -> De: " + Alltrim(cValToChar(cTMOrig))  + " para: " + Alltrim(cValToChar(nTMNovo)) + " " + CRLF  

		cMsg += CRLF + "[ ATENÇÃO ] - O peso bruto será alterado apenas no rateio dos itens (GW8), não será alterado nas informações da nota (SF2)." + CRLF 
		
		If MsgYesNo(cMsg,"Deseja continuar?")
			//Tratanto cada linha da grid.			
			For nLin := 1 To oModelGrid:Length()
				
				//Posicionando na linha
				oModelGrid:GoLine(nLin)

				//Se a linha não estiver deletada
				If ! oModelGrid:IsDeleted()
					
					cTpDoc 		:= oModelGrid:GetValue("GW8_CDTPDC")
					cDtEmiss 	:= oModelGrid:GetValue("GW8_EMISDC")
					cSerDc 		:= oModelGrid:GetValue("GW8_SERDC")
					cNrDc 		:= oModelGrid:GetValue("GW8_NRDC")
					cSeq 		:= oModelGrid:GetValue("GW8_SEQ")

					DbSelectArea("GW8")
					GW8->(DbSetOrder(2))  //GW8_FILIAL+GW8_CDTPDC+GW8_EMISDC+GW8_SERDC+GW8_NRDC+GW8_SEQ                                                                                                     
					GW8->(DbSeek(FWxFilial("GW8") + cTpDoc + cDtEmiss + cSerDc + cNrDc + cSeq))                                                                         
					nRec := GW8->( Recno() )

					//  aPesoCub ou aPesoBrt [1] == Nome do item
					//  aPesoCub ou aPesoBrt [2] == Peso CUBADO do item | Peso BRUTO do item
					//  aPesoCub ou aPesoBrt [3] == Valor do item GW8
					//  aPesoCub ou aPesoBrt [4] == nRec := GW8->( Recno() )
					AAdd(aPesoCub, {oModelGrid:GetValue("GW8_ITEM") ,oModelGrid:GetValue("GW8_PESOC"), oModelGrid:GetValue("GW8_VALOR"), nRec })
					AAdd(aPesoBrt, {oModelGrid:GetValue("GW8_ITEM") ,oModelGrid:GetValue("GW8_PESOR"), oModelGrid:GetValue("GW8_VALOR"), nRec })
					//AAdd(aPesoBrt, {oModelGrid:GetValue("GW8_ITEM") ,oModelGrid:GetValue("GW1_TPFRET"), nRec })

				EndIf
				
			Next

			//Faz rateio do peso CUBADO.
			If !(empty(aPesoCub))
				//Distribui os valos de Peso Cubado na Grid e grava na GW8
				lRet := fRateioPC(aPesoCub, nPCNovo, nVlrTot)
				If lRet
					cMsg += CRLF + "Rateio de peso cubado gravado com sucesso." + CRLF
				else
					cMsg += CRLF + "Rateio de peso cubado falhou, verifique com ADM sistemas." + CRLF
				EndIf
			EndIf
			
			//Faz rateiro do peso BRUTO -- SEM ALTERAR A SF2
			If !(empty(aPesoBrt))
				//Distribui os valos de Peso Cubado na Grid e grava na GW8
				lRet := fRateioPB(aPesoBrt, nPBNovo, nVlrTot)
				If lRet
					cMsg += "Rateio de peso bruto gravado com sucesso." + CRLF
				else
					cMsg += "Rateio de peso bruto falhou, verifique com ADM sistemas." + CRLF
				EndIf
			EndIf
			
			cMsg += CRLF + "Usuário: " + Upper(FwGetUserName(RetCodUsr())) + CRLF 
			cMsg += "Data: " + DtoC(Date()) + "" + CRLF
			FWAlertInfo(cMsg, "Informações gravadas.")
			
		Else
			lRet := .F.
			Help("",1,"ZGFEF009",,"Dados não alterados.",1) 
		EndIf

	End Transaction
	
	RestArea(aArea)
Return lRet

//Distribui os valores de peso CUBADO na grid e grava na tabela GW8 via RecLock
Static Function fRateioPC(aPesoCub, nPCNovo, nVlrTot)
	Local nLin 		:= 0
	Local nResult 	:= 0
	Local nSomaPC	:= 0
	Local lRet 		:= .F.
	Local aPCItem	:= {}
	Local nRec 		:= 0
	
	Default nVlrTot := 0
	Default nPCNovo := 0

	Begin transaction
		For nLin := 1 To Len(aPesoCub)		
			nResult :=  (nPCNovo / nVlrTot) * (aPesoCub[nLin][3])
			Aadd(aPCItem, nResult)
			nSomaPC := nSomaPC + nResult
			nResult := 0
		Next
		
		//Verificar o total dos novos valores da Grid
		If (nSomaPC == nPCNovo) .and. ! empty(aPCItem)

			//Grava as informações na tabela GW8 (grid)
			For nLin := 1 To Len(aPesoCub)
				nRec := aPesoCub[nLin][4]
				DbSelectArea("GW8")
				GW8->(DbGoTo(nRec))
				
				IF RecLock("GW8", .F.) // .T. ou .F. - Indica se é inclusão.
					GW8->GW8_PESOC := aPCItem[nLin]
					GW8->(MsUnLock())
					lRet := .T.
				EndIf
			Next
			
		Else 
			FWAlertError("Houve um problema ao calcular o novo peso, consulta ADM sistemas.", "Atenção")
			lRet := .F.
			Disarmtransaction()
		EndIf	
	End Transaction

Return lRet

//Alteração de peso bruto apenas da GW8, sem alterar a SF2
//Distribui os valores de peso BRUTO na grid e grava na tabela GW8 via RecLock
Static Function fRateioPB(aPesoBrt, nPBNovo, nVlrTot)
	Local nLin 		:= 0
	Local nResult 	:= 0
	Local nSomaPB	:= 0
	Local lRet 		:= .F.
	Local aPBItem	:= {}
	Local nRec 		:= 0
	
	Default nVlrTot := 0
	Default nPBNovo := 0

	Begin Transaction
		For nLin := 1 To Len(aPesoBrt)		
			nResult :=  (nPBNovo / nVlrTot) * (aPesoBrt[nLin][3])
			Aadd(aPBItem, nResult)
			nSomaPB := nSomaPB + nResult
			nResult := 0
		Next
		
		//Verificar o total dos novos valores da Grid
		If (nSomaPB == nPBNovo) .and. ! empty(aPBItem)

			//Grava as informações na tabela GW8 (grid)
			For nLin := 1 To Len(aPesoBrt)
				nRec := aPesoBrt[nLin][4]
				DbSelectArea("GW8")
				GW8->(DbGoTo(nRec))
				
				IF RecLock("GW8", .F.) // .T. ou .F. - Indica se é inclusão.
					GW8->GW8_PESOR := aPBItem[nLin]
					GW8->(MsUnLock())
					lRet := .T.
				EndIf
			Next
			
		Else 
			FWAlertError("Houve um problema ao calcular o novo peso, consulta ADM sistemas.", "Atenção")
			lRet := .F.
			Disarmtransaction()
		EndIf	
	
	End transaction

Return lRet
