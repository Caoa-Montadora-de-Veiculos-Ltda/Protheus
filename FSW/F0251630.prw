#Include 'TOTVS.ch'
#Include 'FwMVCDef.ch'


/*/{Protheus.doc} F0251630()
GAP 516 - Rastreabilidade dos Titulos Reembolso
@type function
@version  
@author 	Plinio Ribeiro
@since  	22/01/2026
@history    27/02/2026, Plinio Ribeiro, Relacionamento das Tabelas SE2 x SE5
/*/
User Function F0251630() 

	Local oBrowse 	As Object
	Local aRegras	As Array
	Local nI		As Numeric

	Private aLeg516	:= {}	//PE: F040URET

	oBrowse := FWMBrowse():New()

	oBrowse:SetAlias("SE2")
	oBrowse:SetDescription("Rastreabilidade Reembolso - Titulos a Pagar")
	oBrowse:SetMenuDef("F0251630")
	oBrowse:SetMainProc("F0251630")
    oBrowse:SetFilterDefault("@E2_XIDREE='1' AND E2_XREEMB<>' '")
    oBrowse:SetSeeAll(.T.)
    oBrowse:SetUseFilter(.T.)
    oBrowse:SetIgnoreARotina(.T.)
    oBrowse:SetLocate()
    oBrowse:DisableReport()
    oBrowse:DisableDetails()
    oBrowse:ForceQuitButton()

	//Regras da Legenda Contas a Pagar
	aRegras	:= Fa040Legenda("SE2")
	For nI := 1 To Len(aRegras)
		oBrowse:AddLegend(aRegras[nI][01],aRegras[nI][02],"",,.F.)
	Next

	//Legenda customizada Contas a Pagar
	If !Empty(aLeg516) .And. ExistBlock("FINALEG")
		aLeg516 := ExecBlock("FINALEG",.F.,.F.,{0,"SE2",{},aLeg516})
	EndIf 

	oBrowse:Activate()

Return Nil


/*/{Protheus.doc} MenuDef
Definicao do Menu
@type  	Static Function
@author Plinio Filho
@since 	22/01/2026
@return aRotina ,Array
/*/
Static Function MenuDef()

	Local aRotina 	:= {}
	
	ADD OPTION aRotina TITLE 'Visualizar'	ACTION 'VIEWDEF.F0251630' 	OPERATION 2	ACCESS 0
	ADD OPTION aRotina TITLE 'Relatório'	ACTION 'U_F0251640' 		OPERATION 6	ACCESS 0

	If !Empty(aLeg516)
		ADD OPTION aRotina TITLE 'Legenda'	ACTION 'BrwLegenda("Legenda","",aLeg516)'	OPERATION 6	ACCESS 0
	EndIf

Return aRotina


/*/{Protheus.doc} ModelDef
Definicao do Modelo
@type  	Static Function
@author Plinio Filho
@since 	22/01/2026
@return oModel  ,Object ,Modelo do MVC
/*/
Static Function ModelDef()

	Local oModel    := MPFormModel():New("M0251630")
	Local oStruc1   := FWFormStruct(1,"SE2")
	Local oStruc2   := FWFormStruct(1,"SE5",,.F.,.F.,.T.)

	oModel:AddFields("MASTER",,oStruc1)
	oModel:AddGrid("DETAIL","MASTER",oStruc2) 
	
	oModel:SetRelation("DETAIL",{{"E5_FILIAL","xFilial('SE5')"},{"E5_XREEMB","E2_XREEMB"}},SE5->(IndexKey(7)))
    oModel:SetPrimaryKey({})

Return oModel


/*/{Protheus.doc} ViewDef
Definicao da Visao
@type  	Static Function
@author Plinio Filho
@since 	22/01/2026
@return oView   ,Object ,Visao do MVC
/*/
Static Function VIEWDEF()

	Local oModel  := FWLoadModel("F0251630")
	Local oView   := FWFormView():New()
	Local oStruc1 := FWFormStruct(2,"SE2")
	Local oStruc2 := FWFormStruct(2,"SE5",,.F.,.F.,.T.)

	oView:SetModel(oModel)
	
	oView:AddField("VIEW_CAB",oStruc1,"MASTER")
	oView:AddGrid ("VIEW_DET",oStruc2,"DETAIL")
	 
	oView:CreateHorizontalBox("SUPERIOR",65) 
	oView:CreateHorizontalBox("INFERIOR",35) 	
	
	oView:SetOwnerView("VIEW_CAB","SUPERIOR")
	oView:SetOwnerView("VIEW_DET","INFERIOR")
	
	oView:EnableTitleView("VIEW_DET", "Titulos baixados no Contas a Receber")

	oView:SetCloseOnOk({||.T.})

Return oView
