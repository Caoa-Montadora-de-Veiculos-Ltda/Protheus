//Bibliotecas
#Include "Totvs.ch"
#Include "FWMVCDef.ch"
#INCLUDE 'TOPCONN.CH'
#include "rwmake.ch"        
#include "TbiConn.ch"
#include "TbiCode.ch"
#include "protheus.ch"

//Variveis Estaticas
Static cTitulo := "Amarração de TES X CFOP X CST/ICMS X CST/IPI"
Static cAliasMVC := "Z10"

/*/{Protheus.doc} User Function CAA05X02
Axcadastro de  Amarração de TES X CFOP X CST/ICMS X CST/IPI
@author Robson Melo
@since 15/10/2024
@version 1.0
@type function
/*/
User Function CAA05X02()
	Local aArea   := FWGetArea()
	Local oBrowse
	Private aRotina := {}

	// //Definicao do menu
	aRotina := MenuDef()

	// //Instanciando o browse
	oBrowse := FWMBrowse():New()
	oBrowse:SetAlias(cAliasMVC)
	oBrowse:SetDescription(cTitulo)
	oBrowse:DisableDetails()
	oBrowse:DisableReport()

	oBrowse:Activate()

	FWRestArea(aArea)
Return Nil

/*/{Protheus.doc} MenuDef
Menu de opcoes
@author Robson Melo
@since 15/10/2024
@version 1.0
@type function
/*/
Static Function MenuDef()
	Local aRotina := {}

	//Adicionando opcoes do menu
    ADD OPTION aRotina TITLE "Incluir"      ACTION "VIEWDEF.CAA05X02" 	OPERATION 3 ACCESS 0
	ADD OPTION aRotina TITLE "Alterar"      ACTION "VIEWDEF.CAA05X02" 	OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE "Excluir"      ACTION "VIEWDEF.CAA05X02" 	OPERATION 5 ACCESS 0
	ADD OPTION aRotina TITLE "Visualizar"   ACTION "VIEWDEF.CAA05X02" 	OPERATION 1 ACCESS 0

Return aRotina

/*/{Protheus.doc} ModelDef
Modelo de dados na funcao CAA05X02
@author Robson Melo
@since 15/10/2024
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
	oModel := MPFormModel():New("CAA05X0M", bPre, bPos, /*bCommit*/, bCancel)
	oModel:AddFields("Z10MASTER", /*cOwner*/, oStruct)
	oModel:SetDescription("Modelo de dados - " + cTitulo)
	oModel:GetModel("Z10MASTER"):SetDescription( "Dados de - " + cTitulo)
	oModel:SetPrimaryKey({})
Return oModel

/*/{Protheus.doc} ViewDef
Visualizacao de dados na funcao CAA05X02
@author Robson Melo
@since 15/10/2024
@version 1.0
@type function
/*/
Static Function ViewDef()
	Local oModel := FWLoadModel("CAA05X02")
	Local oStruct := FWFormStruct(2, cAliasMVC)
	Local oView

	//Cria a visualizacao do cadastro
	oView := FWFormView():New()
	oView:SetModel(oModel)
	oView:AddField("VIEW_Z10", oStruct, "Z10MASTER")
	oView:CreateHorizontalBox("TELA" , 100 )
	oView:SetOwnerView("VIEW_Z10", "TELA")

Return oView
