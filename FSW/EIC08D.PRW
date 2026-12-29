//Bibliotecas
#Include "Totvs.ch"
#Include "FWMVCDef.ch"
#Include "TopConn.ch"
#Include "TbiConn.ch"

/*
Autor: Eduatdo Filho (Hub Totvs)
Data: 01/10/2025
Descricao: FUNCAO RESPONSAVEL POR CADASTRO DE DESPESAS DA CARTA DE CREDITO (EICLC100)
*/

//Variveis Estaticas
Static cTitulo := "Carta de Credito - Despesas"
Static cAliasMVC := "Z15"

User Function EIC08D()

	Local aArea   := FWGetArea()
	Local oBrowse
	Private aRotina := {}

	//Definicao do menu
	aRotina := MenuDef()

	//Instanciando o browse
	oBrowse := FWMBrowse():New()
	oBrowse:SetAlias(cAliasMVC)
	oBrowse:SetDescription(cTitulo)
	If Findfunction("EICLC100")
		cFiltro := " Z15_FILIAL = '"+SWC->WC_FILIAL+"' AND Z15_LC = '"+SWC->WC_LC_NUM+"' " 
		oBrowse:SetFilterDefault("@" + cFiltro)
	EndIf
	oBrowse:DisableDetails()

	//Ativa a Browse
	oBrowse:Activate()

	FWRestArea(aArea)

Return Nil

Static Function MenuDef()

	Local aRotina := {}

	//Adicionando opcoes do menu
	ADD OPTION aRotina TITLE "Visualizar"    	ACTION "VIEWDEF.EIC08D" OPERATION 1 ACCESS 0
	ADD OPTION aRotina TITLE "Incluir" 	     	ACTION "VIEWDEF.EIC08D" OPERATION 3 ACCESS 0
	ADD OPTION aRotina TITLE "Alterar" 	     	ACTION "VIEWDEF.EIC08D" OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE "Excluir"       	ACTION "VIEWDEF.EIC08D" OPERATION 5 ACCESS 0
	ADD OPTION aRotina TITLE "Copiar"     	 	ACTION "VIEWDEF.EIC08D" OPERATION 9 ACCESS 0
	ADD OPTION aRotina TITLE "Gerar Titulo"  	ACTION "U_HUBEIC08(9)"  OPERATION 9 ACCESS 0
	ADD OPTION aRotina TITLE "Excluir Titulo"	ACTION "U_HUBEIC08(10)" OPERATION 9 ACCESS 0

Return aRotina

Static Function ModelDef()

	Local oStruct := FWFormStruct(1, cAliasMVC)
	Local oModel
	Local bPre := Nil
	Local bPos := Nil
	Local bCancel := Nil


	//Cria o modelo de dados para cadastro
	oModel := MPFormModel():New("EIC08DM", bPre, bPos, /*bCommit*/, bCancel)
	oModel:AddFields("EIC08DMASTER", /*cOwner*/, oStruct)
	oModel:SetDescription(cTitulo)
	oModel:GetModel("EIC08DMASTER"):SetDescription(cTitulo)
	oModel:SetPrimaryKey({})

Return oModel

Static Function ViewDef()

	Local oModel := FWLoadModel("EIC08D")
	Local oStruct := FWFormStruct(2, cAliasMVC)
	Local oView

	//Cria a visualizacao do cadastro
	oView := FWFormView():New()
	oView:SetModel(oModel)
	oView:AddField("VIEW_EIC08D", oStruct, "EIC08DMASTER")
	oView:CreateHorizontalBox("TELA" , 100 )
	oView:SetOwnerView("VIEW_EIC08D", "TELA")
	
	If Findfunction("EICLC100")
		oView:SetAfterViewActivate({|| 	fDadosSWC()})
	EndIf
	
Return oView

Static Function fDadosSWC()

	Local oModel := FWModelActive()
	Local cFilLC := SWC->WC_FILIAL
	Local cNumLC := SWC->WC_LC_NUM
	Local nOperation := oModel:GetOperation()

	// Somente exibe ParamBox na inclusão (operação 3)
	If nOperation == 3
		oModel:GetModel("EIC08DMASTER"):LoadValue("Z15_FILIAL", cFilLC)
		oModel:GetModel("EIC08DMASTER"):LoadValue("Z15_LC", cNumLC)
	EndIf

	oView := FwViewActive()
	oView:Refresh()

Return nil
