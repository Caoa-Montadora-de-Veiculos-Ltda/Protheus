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
Static cAliasMVC := "P27"

/*/{Protheus.doc} User Function F01IDE03
Axcadastro de  Amarração de TES X CFOP X CST/ICMS X CST/IPI
@author Gilvan Reis
@since 07/06/2025
@version 1.0
@type function
/*/
User Function F01IDE03()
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
@author Gilvan Reis
@since 07/06/2025
@version 1.0
@type function
/*/
Static Function MenuDef()
	Local aRotina := {}

	//Adicionando opcoes do menu
    ADD OPTION aRotina TITLE "Incluir"      ACTION "VIEWDEF.F01IDE03" 	OPERATION 3 ACCESS 0
	ADD OPTION aRotina TITLE "Alterar"      ACTION "VIEWDEF.F01IDE03" 	OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE "Excluir"      ACTION "VIEWDEF.F01IDE03" 	OPERATION 5 ACCESS 0
	ADD OPTION aRotina TITLE "Visualizar"   ACTION "VIEWDEF.F01IDE03" 	OPERATION 1 ACCESS 0

Return aRotina

/*/{Protheus.doc} ModelDef
Modelo de dados na funcao F01IDE03
@author Gilvan Reis
@since 07/06/2025
@version 1.0
@type function
/*/
Static Function ModelDef()
	Local oStruct := FWFormStruct(1, cAliasMVC)
	Local oModel

	//Cria o modelo de dados para cadastro
	//oModel := MPFormModel():New("F01IDE0M", bPre, bTok, /*bCommit*/, bCancel)
	oModel := MPFormModel():New('F01IDE0M', /*bPreValidacao*/, {|oModel| F01IDEOK(oModel)}, /*bCommit*/, /*bCancel*/ )

	oModel:AddFields("P27MASTER", /*cOwner*/, oStruct)
	oModel:SetDescription("Modelo de dados - " + cTitulo)
	oModel:GetModel("P27MASTER"):SetDescription( "Dados de - " + cTitulo)
	oModel:SetPrimaryKey({})
Return oModel

/*/{Protheus.doc} ViewDef
Visualizacao de dados na funcao F01IDE03
@author Gilvan Reis
@since 07/06/2025
@version 1.0
@type function
/*/
Static Function ViewDef()
	Local oModel := FWLoadModel("F01IDE03")
	Local oStruct := FWFormStruct(2, cAliasMVC)
	Local oView

	//Cria a visualizacao do cadastro
	oView := FWFormView():New()
	oView:SetModel(oModel)
	oView:AddField("VIEW_P27", oStruct, "P27MASTER")
	oView:CreateHorizontalBox("TELA" , 100 )
	oView:SetOwnerView("VIEW_P27", "TELA")

Return oView

/*/{Protheus.doc} F01IDEOK
Valida a inclusão do registro
@author Gilvan Reis
@since 07/06/2025
@version 1.0
@type function
/*/

Static Function F01IDEOK(oModel)

	Local oModelMain := oModel:GetModel('P27MASTER')
	Local cTes       := oModelMain:GetValue('P27_TES')
	Local cCfop      := oModelMain:GetValue('P27_CFOP')
	Local cCst       := oModelMain:GetValue('P27_CST')
	Local cCstPis    := oModelMain:GetValue('P27_CSTPIS')
	Local cCstCof    := oModelMain:GetValue('P27_CSTCOF')
	Local cCstIpi    := oModelMain:GetValue('P27_CSTIPI')
	Local nOpc       := Alltrim(Str(oModelMain:GetOperation()))
	Local cQry       := GetNextAlias()
	Local lRet       := .T.

	If nOpc $ ('3/4') //Incluir e alterar

		BeginSQL alias cQry

		SELECT P27.P27_TES
		FROM  %Table:P27% P27       
		WHERE P27.%NotDel%
		AND   P27.P27_FILIAL = %Exp:cFilAnt%
		AND   P27.P27_TES    = %Exp:cTes%
		AND   P27.P27_CFOP   = %Exp:cCfop%
		AND   P27.P27_CST    = %Exp:cCst%
		AND   P27.P27_CSTPIS = %Exp:cCstPis%
		AND   P27.P27_CSTCOF = %Exp:cCstCof%
		AND   P27.P27_CSTIPI = %Exp:cCstIpi%
		
		FETCH FIRST 1 ROWS ONLY 

		EndSQL

		(cQry)->(DbGoTop())

		IF (cQry)->(!EOF())

			Help( , , 'Atenção' , , 'Já existe um cadastro com esta mesma configuração', 1, 0, , , , , , {"Revise os campos ou altere o cadastro existente"})
			lRet    := .F.

		Endif

		(cQry)->(DbCloseArea())

	Endif

Return lRet
