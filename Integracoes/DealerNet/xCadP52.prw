#Include 'TOTVS.ch'
#Include 'FwMVCDef.ch'


/*/{Protheus.doc} xCadP52
Tabela DePara Centro de Custo x Classes de Valor - DealerNet
@type 	User Function
@author Plinio Ribeiro
@since 	01/06/2026
/*/
User Function xCadP52() 

	Local   oBrowse := FWMBrowse():New()

	Private cTable  := "P52"
	Private cTitle	:= FWX2Nome(cTable)

	oBrowse:SetAlias(cTable)
	oBrowse:SetDescription(cTitle)
	oBrowse:SetMenuDef("xCadP52")
	oBrowse:SetMainProc("xCadP52")
    oBrowse:SetSeeAll(.T.)
    oBrowse:SetUseFilter(.T.)
    oBrowse:SetIgnoreARotina(.T.)
    oBrowse:SetLocate()
    oBrowse:DisableReport()
    oBrowse:DisableDetails()
    oBrowse:ForceQuitButton()

	oBrowse:Activate()

	oBrowse:DeActivate()

Return Nil


/*/{Protheus.doc} MenuDef
Definicao do Menu
@type  	Static Function
@author Plinio Ribeiro
@since  01/06/2026
@return aRotina
/*/
Static Function MenuDef()

	Local aRotina := {}

	ADD OPTION aRotina TITLE 'Visualizar' 			ACTION 'VIEWDEF.XCADP52' 	OPERATION  2 ACCESS 0
	ADD OPTION aRotina TITLE 'Incluir'    			ACTION 'VIEWDEF.XCADP52' 	OPERATION  3 ACCESS 0
	ADD OPTION aRotina TITLE 'Alterar'    			ACTION 'VIEWDEF.XCADP52' 	OPERATION  4 ACCESS 0
	ADD OPTION aRotina TITLE 'Excluir'    			ACTION 'VIEWDEF.XCADP52' 	OPERATION  5 ACCESS 0

Return aRotina


/*/{Protheus.doc} ModelDef
Definicao do Modelo
@type  	Static Function
@author Plinio Ribeiro
@since 	01/06/2026
@return aModel, Object, Modelo do MVC
/*/
Static Function ModelDef()

	Local oModel	:= MPFormModel():New("MXCADP52",/*bPre*/,{|oModel|MDPosVld(oModel)},/*bCommit*/,/*bCancel*/)
	Local oStP52	:= FWFormStruct(1,"P52")

	//Habilita somente na inclusao
	oStP52:SetProperty("P52_CCUSTO",MODEL_FIELD_WHEN,FwBuildFeature(STRUCT_FEATURE_WHEN,'INCLUI'))

	//Gatilhos do campos virtuais
	oStP52:AddTrigger("P52_CCUSTO","P52_DCUSTO",,{||Posicione("CTT",1,xFilial("CTT")+FwFldGet("P52_CCUSTO"),"CTT_DESC01")})
	oStP52:AddTrigger("P52_CVALOR","P52_DVALOR",,{||Posicione("CTH",1,xFilial("CTH")+FwFldGet("P52_CVALOR"),"CTH_DESC01")})

	oModel:AddFields("FORMP52",/*cOwner*/,oStP52)
	oModel:SetDescription(cTitle)
	oModel:GetModel("FORMP52"):SetDescription(cTitle)

	oModel:SetPrimaryKey({{"P52_FILIAL","P52_CCUSTO"}})

Return oModel


/*/{Protheus.doc} VIEWDEF
Definicao da Visao
@type  	Static Function
@author Plinio Ribeiro
@since 	01/06/2026
@return aView, Object, Visao do MVC
/*/
Static Function ViewDef()

	Local oModel	:= FWLoadModel("XCADP52")
	Local oStP52	:= FWFormStruct(2,"P52")
	Local oView		:= FWFormView():New()

	oView:SetModel(oModel)
	oView:AddField("VIEW_P52", oStP52, "FORMP52")
	oView:CreateHorizontalBox("TELA",100)
	oView:EnableTitleView('VIEW_P52',cTitle)
	oView:SetOwnerView("VIEW_P52","TELA")

Return oView


/*/{Protheus.doc} MDPosVld
Pos validacao do Modelo
@author	 Plinio Ribeiro
@since	 01/06/2026
@return  Logical
/*/
Static Function MDPosVld(oModel)

	Local lRet	As Logical

	//Validacao da Centro de Custo
	lRet := ExistChav("P52",FwFldGet("P52_CCUSTO"))

Return lRet
