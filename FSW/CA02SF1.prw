//Bibliotecas
#Include "Totvs.ch"
#Include "FWMVCDef.ch"

//Variveis Estaticas
Static cTitulo := "VERIFIQUE NOTA JÁ EXISTENTE ANTES DE INCLUIR"
Static cTabPai := "SF1"
Static cTabFilho := "SD1"

/*/{Protheus.doc} User Function CA02SF1
Validação de Notas Duplicadas
@author Robson Melo
@since 27/12/2024
@version 1.0
@type function
/*/

User Function CA02SF1()
	Local aArea   := FWGetArea()
	Local oBrowse
	Local nIgnore := 1
	Private aRotina := {}

	//Definicao do menu
	aRotina := MenuDef()

	//Instanciando o browse
	oBrowse := FWMBrowse():New()
	oBrowse:SetAlias(cTabPai)
	oBrowse:SetDescription(cTitulo)
	oBrowse:DisableDetails()

	//Filtrando
	//oBrowse:SetFilterDefault("SD1->D1_DOC = '000000001'")

	//Ativa a Browse
	oBrowse:Activate()

	//Tratativa para ignorar warnings de ViewDef e ModelDef nunca chamados
	If nIgnore == 0
		ModelDef()
		ViewDef()
	EndIf

	FWRestArea(aArea)
Return Nil

/*/{Protheus.doc} MenuDef
Menu de opcoes na funcao CA02SF1
@author Robson Melo
@since 27/12/2024
@version 1.0
@type function
/*/

Static Function MenuDef()
	Local aRotina := {}

	//Adicionando opcoes do menu
	ADD OPTION aRotina TITLE "Vizualizar" ACTION "AXVISUAL" OPERATION 1 ACCESS 0

Return aRotina

/*/{Protheus.doc} ModelDef
Modelo de dados na funcao CA02SF1
@author Robson Melo
@since 27/12/2024
@version 1.0
@type function
/*/

Static Function ModelDef()
	Local oStruPai := FWFormStruct(1, cTabPai)
	Local oStruFilho := FWFormStruct(1, cTabFilho)
	Local aRelation := {}
	Local oModel
	Local bPre := Nil
	Local bPos := Nil
	Local bCancel := Nil

	//Cria o modelo de dados para cadastro
	oModel := MPFormModel():New("CA02SF1M", bPre, bPos, /*bCommit*/, bCancel)
	oModel:AddFields("SF1MASTER", /*cOwner*/, oStruPai)
	oModel:AddGrid("SD1DETAIL","SF1MASTER",oStruFilho,/*bLinePre*/, /*bLinePost*/,/*bPre - Grid Inteiro*/,/*bPos - Grid Inteiro*/,/*bLoad - Carga do modelo manualmente*/)
	oModel:SetDescription("VERIFIQUE NOTA JÁ EXISTENTE ANTES DE INCLUIR")
	oModel:GetModel("SF1MASTER"):SetDescription( "Dados")
	oModel:GetModel("SD1DETAIL"):SetDescription( "Grid")
	oModel:SetPrimaryKey({})

	//Fazendo o relacionamento
	aAdd(aRelation, {"D1_FILIAL", "FWxFilial('SD1')"} )
	aAdd(aRelation, {"D1_FILIAL", "F1_FILIAL"})
	aAdd(aRelation, {"D1_DOC", "F1_DOC"})
	aAdd(aRelation, {"D1_SERIE", "F1_SERIE"})
	aAdd(aRelation, {"D1_FORNECE", "F1_FORNECE"})
	aAdd(aRelation, {"D1_LOJA", "F1_LOJA"})
	oModel:SetRelation("SD1DETAIL", aRelation, SD1->(IndexKey(1)))

Return oModel

/*/{Protheus.doc} ViewDef
Visualizacao de dados na funcao CA02SF1
@author Robson Melo
@since 27/12/2024
@version 1.0
@type function
/*/

Static Function ViewDef()
	Local oModel := FWLoadModel("CA02SF1")
	Local oStruPai := FWFormStruct(2, cTabPai)
	Local oStruFilho := FWFormStruct(2, cTabFilho)
	Local oView

	//Cria a visualizacao do cadastro
	oView := FWFormView():New()
	oView:SetModel(oModel)
	oView:AddField("VIEW_SF1", oStruPai, "SF1MASTER")
	oView:AddGrid("VIEW_SD1",  oStruFilho,  "SD1DETAIL")

	//Partes da tela
	oView:CreateHorizontalBox("CABEC", 30)
	oView:CreateHorizontalBox("GRID", 70)
	oView:SetOwnerView("VIEW_SF1", "CABEC")
	oView:SetOwnerView("VIEW_SD1", "GRID")

	//Titulos
	oView:EnableTitleView("VIEW_SF1", "Cabecalho - NOTA")
	oView:EnableTitleView("VIEW_SD1", "Grid - NOTA")

Return oView
