//Bibliotecas
#Include "Totvs.ch"
#Include "FWMVCDef.ch"

//Variveis Estaticas
Static cTitulo := "VERIFIQUE ESTE TÍTULO DUPLICADO ANTES DE INCLUIR"
Static cAliasMVC := "SE2"

/*/{Protheus.doc} User Function CA06SE2
Validação de Títulos Duplicados
@author Robson Melo
@since 27/12/2024
@version 1.0
@type function
/*/

User Function CA06SE2()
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

	//Filtrando
	//oBrowse:SetFilterDefault("SE2->E2_NUM = '000001'")

	//Ativa a Browse
	oBrowse:Activate()

	FWRestArea(aArea)
Return Nil

/*/{Protheus.doc} MenuDef
Menu de opcoes na funcao CA06SE2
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
Modelo de dados na funcao CA06SE2
@author Robson Melo
@since 27/12/2024
@version 1.0
@type function
/*/

Static Function ModelDef()
	Local oStruct := FWFormStruct(1, cAliasMVC)
	Local oModel
	Local bPre := Nil
	Local bPos := Nil
	Local bCancel := Nil


	//Cria o modelo de dados para cadastro
	oModel := MPFormModel():New("CA06SE2M", bPre, bPos, /*bCommit*/, bCancel)
	oModel:AddFields("SE2MASTER", /*cOwner*/, oStruct)
	oModel:SetDescription("VERIFIQUE ESTE TÍTULO DUPLICADO ANTES DE INCLUIR")
	oModel:GetModel("SE2MASTER"):SetDescription( "Dados")
	oModel:SetPrimaryKey({})
Return oModel

/*/{Protheus.doc} ViewDef
Visualizacao de dados na funcao CA06SE2
@author Robson Melo
@since 27/12/2024
@version 1.0
@type function
/*/

Static Function ViewDef()
	Local oModel := FWLoadModel("CA06SE2")
	Local oStruct := FWFormStruct(2, cAliasMVC)
	Local oView

	//Cria a visualizacao do cadastro
	oView := FWFormView():New()
	oView:SetModel(oModel)
	oView:AddField("VIEW_SE2", oStruct, "SE2MASTER")
	oView:CreateHorizontalBox("TELA" , 100 )
	oView:SetOwnerView("VIEW_SE2", "TELA")

Return oView
