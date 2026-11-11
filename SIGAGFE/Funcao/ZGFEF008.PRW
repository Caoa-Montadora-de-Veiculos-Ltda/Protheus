#INCLUDE 'PROTHEUS.CH'
#include "TOTVS.ch"
#INCLUDE 'FWMVCDEF.CH'
/*/{Protheus.doc} ZGFEF008
//Cadastro de Notas com CC-e (Conversão TL++) - Visualizar e alterar Frete e Peso Cubado
Altera Tipo de Frete e o Modal
@author DAC denilso
@since 23/07/2023
@version 2.0
@return Nil
/*/

Function U_ZGFEF008()
    Local oBrowse
    Local aRotAnt := aRotina
	//Verificar se o Usuário está habilitado no padrão CAOA
	//If !U_ZGENUSER( RetCodUsr() ,"ZGFEF008" ,.T.)	
	//	Return Nil
	//EndIf

	GW1->(DbSetOrder(11))	//GW1_FILIAL+GW1_SERDC+GW1_NRDC
	GW8->(DbSetOrder(01))	//GW8_FILIAL+GW8_CDTPDC+GW8_EMISDC+GW8_SERDC+GW8_NRDC+GW8_ITEM+GW8_UNINEG+GW8_INFO1 
	GWU->(DbSetOrder(01))	//GWU_FILIAL+GWU_CDTPDC+GWU_EMISDC+GWU_SERDC+GWU_NRDC+GWU_SEQ 
    aRotina := {}
    oBrowse := FWMBrowse():New()
    oBrowse:SetAlias("SF2")
    oBrowse:SetDescription("Cadastro de Notas com CC-e")
    oBrowse:SetMenuDef("ZGFEF008")
    // Filtro padrão na SF2
    oBrowse:SetFilterDefault( "F2_FILIAL == '" + FwXFilial("SF2") + "' .And. F2_IDCCE <> ' ' " )
    oBrowse:Activate()
    aRotina := aRotAnt
Return

/*/{Protheus.doc} MenuDef
//Menu
@author DAC denilso
@since 23/07/2023
@version 1.0
@return array
/*/
Static Function MenuDef()
Local aRotina := {}        As Array
    
    ADD OPTION aRotina TITLE 'Visualizar Frete' ACTION 'U_ZGFEF8MV(2)' OPERATION 2 ACCESS 0
    ADD OPTION aRotina TITLE 'Alterar Frete'    ACTION 'U_ZGFEF8MV(4)' OPERATION 4 ACCESS 0
Return aRotina

/*/{Protheus.doc} ZGFEF8MV
//Cria o modelo de dados para cadastro
@author DAC denilso
@since 23/07/2023
@version 1.0
@return object
/*/
Function U_ZGFEF8MV(nOpc)
Local aArea     := GetArea()            As Array
Local aAreaSF2  := SF2->(GetArea())     As Array
Local cAliasQry := GetNextAlias()       As Character
Local cFunOld   := FunName()            As Character    // Guarda o nome da rotina original (ZGFEF008)
Local nRecGW1   := 0                    As Numeric

    BeginSql Alias cAliasQry
        SELECT NVL(GW1.R_E_C_N_O_,0) NREGGW1  
        FROM %Table:GW1% GW1
        WHERE GW1.GW1_FILIAL 	= %xFilial:GW1%
            AND GW1.GW1_SERDC 	= %Exp:SF2->F2_SERIE%
            AND GW1.GW1_NRDC 	= %Exp:SF2->F2_DOC%
            AND GW1.%NotDel%
    EndSql

    If (cAliasQry)->(!Eof()) .And. (cAliasQry)->NREGGW1 > 0
        nRecGW1 := (cAliasQry)->NREGGW1
    EndIf 

    (cAliasQry)->(DbCloseArea())

    If nRecGW1 > 0
        GW1->(DbGoto(nRecGW1))
        SetFunName("ZGFEF008A")
		If nOpc == 2
			nOpc := 0
		Endif
        // Executa a View chamando as funções ModelDef/ViewDef do arquivo ZGFEF008
        FWExecView("Documento de Frete", "ZGFEF008", nOpc, /*oDlg*/, {|| .T. })

        // Restaura a rotina ativa para o Browse da SF2
        SetFunName(cFunOld)
    Else
        MsgAlert("Não foi localizado um Documento de Frete (GW1) correspondente à Nota Fiscal " + AllTrim(SF2->F2_DOC) + ".", "Atenção")
    EndIf

    RestArea(aAreaSF2)
    RestArea(aArea)

Return Nil

/*/{Protheus.doc} ModelDef
//Cria o modelo de dados para cadastro
@author DAC denilso
@since 23/07/2023
@version 1.0
@return object
/*/
Static Function ModelDef()
Local oModel        As Object
Local oStGW1 := FWFormStruct(1, "GW1", {|c| AllTrim(c) $ "GW1_FILIAL|GW1_CDTPDC|GW1_EMISDC|GW1_SERDC|GW1_NRDC|GW1_TPFRET"})                                                     As Object
Local oStGW8 := FWFormStruct(1, "GW8", {|c| AllTrim(c) $ "GW8_FILIAL|GW8_CDTPDC|GW8_EMISDC|GW8_SERDC|GW8_NRDC|GW8_SEQ|GW8_ITEM|GW8_DSITEM|GW8_PESOR|GW8_PESOC|GW8_VALOR"})      As Object
Local oStGWU := FWFormStruct(1, "GWU", {|c| AllTrim(c) $ "GWU_FILIAL|GWU_CDTPDC|GWU_EMISDC|GWU_SERDC|GWU_NRDC|GWU_SEQ|GWU_CDCLFR"})                                             As Object

    // Instancia o Modelo
    oModel := MPFormModel():New("ZGFEFM008")
    oModel:SetDescription("Manutenção de Frete via SF2")

    // Pai (GW1)
    oModel:AddFields("GW1MASTER", /*cOwner*/, oStGW1)

    oModel:AddGrid("GW8DETAIL", "GW1MASTER", oStGW8)
    oModel:SetRelation("GW8DETAIL", { ;
        								{"GW8_FILIAL", "GW1_FILIAL"}, ;
        								{"GW8_CDTPDC", "GW1_CDTPDC"}, ;
        								{"GW8_EMISDC", "GW1_EMISDC"}, ;
        								{"GW8_SERDC",  "GW1_SERDC"}, ;
        								{"GW8_NRDC",   "GW1_NRDC"} ;
    								}, GW8->(IndexKey(1)))
    oModel:GetModel("GW8DETAIL"):SetOptional(.T.)
    oModel:GetModel("GW8DETAIL"):SetNoInsertLine(.T.)
    oModel:GetModel("GW8DETAIL"):SetNoDeleteLine(.T.)
    //oModel:GetModel("GW8DETAIL"):SetOnlyView(.T.) // Transforma o submodelo apenas em visualização

    oStGWU:SetProperty("GWU_SEQ"	,   MODEL_FIELD_WHEN, {|| .F.})
    oStGWU:SetProperty("GWU_SERDC"	,   MODEL_FIELD_WHEN, {|| .F.})
    oStGWU:SetProperty("GWU_NRDC"	,   MODEL_FIELD_WHEN, {|| .F.})
    oStGWU:SetProperty("GWU_CDCLFR"	,   MODEL_FIELD_WHEN, {|| .T.})

    // --- CONFIGURAÇÃO DA GW8 (ITENS) ---
    // Regras de edição por campo para a GW8
    oStGW8:SetProperty("GW8_SEQ"   , MODEL_FIELD_WHEN, {|| .F.})
    oStGW8:SetProperty("GW8_ITEM"  , MODEL_FIELD_WHEN, {|| .F.})
    oStGW8:SetProperty("GW8_DSITEM", MODEL_FIELD_WHEN, {|| .F.})
    oStGW8:SetProperty("GW8_PESOR" , MODEL_FIELD_WHEN, {|| .F.})
    oStGW8:SetProperty("GW8_VALOR" , MODEL_FIELD_WHEN, {|| .T.})

    // Libera a edição do campo GW8_PESOC
    oStGW8:SetProperty("GW8_PESOC" , MODEL_FIELD_WHEN, {|| .T.})
 
    oModel:AddGrid("GW8DETAIL", "GW1MASTER", oStGW8)
    
    oModel:AddGrid("GWUDETAIL", "GW8DETAIL", oStGWU)
    oModel:SetRelation("GWUDETAIL", { ;
        								{"GWU_FILIAL" 	,"GW8_FILIAL"}, ;
        								{"GWU_CDTPDC" 	,"GW8_CDTPDC"}, ;
        								{"GWU_EMISDC" 	,"GW8_EMISDC"}, ;
        								{"GWU_SERDC"  	,"GW8_SERDC"}, ;
        								{"GWU_NRDC"   	,"GW8_NRDC"}, ;
        								{"GWU_SEQ"   	,"GW8_SEQ"} ;
    								}, GWU->(IndexKey(1)))
    oModel:GetModel("GWUDETAIL"):SetOptional(.T.)
    oModel:GetModel("GWUDETAIL"):SetNoInsertLine(.T.)
    oModel:GetModel("GWUDETAIL"):SetNoDeleteLine(.T.)
    //oModel:GetModel("GWUDETAIL"):SetOnlyView(.T.) // Transforma o submodelo apenas em visualização

 	//oModel:SetPrimaryKey({"GW1_FILIAL", "GW1_CDTPDC","GW1_EMISDC","GW1_SERDC","GW1_NRDC"})
Return oModel

/*/{Protheus.doc} ViewDef
//Cria o view de dados para cadastro
@author DAC denilso
@since 23/07/2023
@version 1.0
@return object
/*/
Static Function ViewDef()
Local oModel := FWLoadModel("ZGFEF008")                 As Object
Local oView  := FWFormView():New()                      As Object
Local oStGW1 := FWFormStruct(2, "GW1", {|c| AllTrim(c) $ "GW1_SERDC|GW1_NRDC|GW1_CDTPDC|GW1_TPFRET"})                       As Object
Local oStGW8 := FWFormStruct(2, "GW8", {|c| AllTrim(c) $ "GW8_SEQ|GW8_ITEM|GW8_DSITEM|GW8_PESOR|GW8_PESOC|GW8_VALOR"})      As Object
Local oStGWU := FWFormStruct(2, "GWU", {|c| AllTrim(c) $ "GWU_SEQ|GWU_SERDC|GWU_NRDC|GWU_CDCLFR"})                          As Object

    oView:SetModel(oModel)
    oView:AddField("VIEW_GW1", oStGW1, "GW1MASTER")
    oView:AddGrid("VIEW_GW8",  oStGW8, "GW8DETAIL")
    oView:AddGrid("VIEW_GWU",  oStGWU, "GWUDETAIL")

    oView:CreateHorizontalBox("CABEC"	, 030)
    oView:CreateHorizontalBox("GRIDGW8"	, 035)
    oView:CreateHorizontalBox("GRIDGWU"	, 035)
    
   	oView:SetOwnerView("VIEW_GW1", "CABEC")
	oView:SetOwnerView("VIEW_GW8", "GRIDGW8")
	oView:SetOwnerView("VIEW_GWU", "GRIDGWU")

    oView:EnableTitleView("VIEW_GW1", "Documento de Frete")
    oView:EnableTitleView("VIEW_GW1", "Item de Frete")
    oView:EnableTitleView("VIEW_GW1", "Unidade de Frete")

Return oView
