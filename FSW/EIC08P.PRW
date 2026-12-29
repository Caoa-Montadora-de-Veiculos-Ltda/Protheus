//Bibliotecas
#Include "Totvs.ch"
#Include "FWMVCDef.ch"
#Include "TopConn.ch"
#Include "TbiConn.ch"


//Variveis Estaticas
Static cTitulo := "Processos(invoices)"
Static cAliasMVC := "Z16"



User Function EIC08P()
	Local aArea   := FWGetArea()
	Local oBrowse
	Private aRotina := {}

	//Definicao do menu
	aRotina := MenuDef()

	//Instanciando o browse
	oBrowse := FWMBrowse():New()
	oBrowse:SetAlias(cAliasMVC)
	oBrowse:SetDescription(cTitulo)
	oBrowse:DisableDetails()

	//Ativa a Browse
	oBrowse:Activate()

	FWRestArea(aArea)
Return Nil


Static Function MenuDef()
	Local aRotina := {}

	//Adicionando opcoes do menu
	ADD OPTION aRotina TITLE "Visualizar"    ACTION "VIEWDEF.EIC08P" OPERATION 1 ACCESS 0
	ADD OPTION aRotina TITLE "Incluir" 	     ACTION "VIEWDEF.EIC08P" OPERATION 3 ACCESS 0
	ADD OPTION aRotina TITLE "Alterar" 	     ACTION "VIEWDEF.EIC08P" OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE "Excluir"       ACTION "VIEWDEF.EIC08P" OPERATION 5 ACCESS 0
	ADD OPTION aRotina TITLE "Copiar"     	 ACTION "VIEWDEF.EIC08P" OPERATION 9 ACCESS 0

Return aRotina


Static Function ModelDef()
	Local oStruct := FWFormStruct(1, cAliasMVC)
	Local oModel
	Local bPre := Nil
	Local bPos := Nil
	Local bCancel := Nil


	//Cria o modelo de dados para cadastro
	oModel := MPFormModel():New("EIC08PM", bPre, bPos, /*bCommit*/, bCancel)
	oModel:AddFields("EIC08PMASTER", /*cOwner*/, oStruct)
	oModel:SetDescription("Modelo de dados - " + cTitulo)
	oModel:GetModel("EIC08PMASTER"):SetDescription( "Dados de - " + cTitulo)
	oModel:SetPrimaryKey({})
Return oModel



Static Function ViewDef()
	Local oModel := FWLoadModel("EIC08P")
	Local oStruct := FWFormStruct(2, cAliasMVC)
	Local oView

	//Cria a visualizacao do cadastro
	oView := FWFormView():New()
	oView:SetModel(oModel)
	oView:AddField("VIEW_EIC08P", oStruct, "EIC08PMASTER")
	oView:CreateHorizontalBox("TELA" , 100 )
	oView:SetOwnerView("VIEW_EIC08P", "TELA")

		oView:SetAfterViewActivate({|| 	u_cNumCCP()})


Return oView




User Function cNumCCP()
	Local cNumCC := wc_lc_num
	local oModel := FWModelActive()

	oModel:GetModel("EIC08PMASTER"):LoadValue("Z16_LC", cNumCC)

Return nil	
