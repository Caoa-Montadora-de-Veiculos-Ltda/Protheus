#INCLUDE 'TOTVS.CH'
#INCLUDE 'FWMVCDEF.CH'

/*/{Protheus.doc} P0100001
Rotinas para Cadastro de Importação de Dados
@author	 Reinaldo Dias
@since	 14/01/2020
@version P12.1.27
@type    User Function   
@return  Nil
@project Athena Saúde => MIT044 - P01000 – Carga de Dados
@history 14/01/2020, Reinaldo Dias, Desenvolvimento inicial
@history 11/03/2020, Reinaldo Dias, Q.A.
/*/

User Function P0101()

	Local oBrowse := FWMBrowse():New()

	Private cTab     := "P31"
	Private cNomeTab := FWX2Nome(cTab)
	
	oBrowse:SetAlias(cTab)
	oBrowse:SetDescription(cNomeTab)
	oBrowse:SetMenuDef("P0101")
	oBrowse:SetMainProc("P0101")
	oBrowse:Activate()

Return Nil


/*/{Protheus.doc} MenuDef
Função do Menu
@author  Reinaldo Dias
@since   14/01/2020
@version P12.1.25
@param   undefined
@return  aRotina
/*/
Static Function MenuDef()

	Local aRotina := {}

	ADD OPTION aRotina TITLE 'Visualizar' ACTION 'VIEWDEF.P0101' OPERATION 2 ACCESS 0
	ADD OPTION aRotina TITLE 'Incluir'    ACTION 'VIEWDEF.P0101' OPERATION 3 ACCESS 0
	ADD OPTION aRotina TITLE 'Alterar'    ACTION 'VIEWDEF.P0101' OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE 'Excluir'    ACTION 'VIEWDEF.P0101' OPERATION 5 ACCESS 0

Return aRotina


/*/{Protheus.doc} MODELDEF
Função do Modelo
@author  Reinaldo Dias
@since   14/01/2020
@version P12.1.25
@param   undefined
@return  oModel
/*/
Static Function MODELDEF()

	Local oModel  := MPFormModel():New("M0101")
	Local oStruMD := FWFormStruct(1, cTab)

	oModel:AddFields("MASTER",, oStruMD)
	oModel:SetDescription(cNomeTab)
	oModel:SetPrimaryKey({})
	oModel:GetModel("MASTER"):SetDescription(cNomeTab)
	
Return oModel


/*/{Protheus.doc} VIEWDEF
Função View
@author  Reinaldo Dias
@since   14/01/2020
@version P12.1.25
@param   undefined
@return  oView
/*/
Static Function VIEWDEF()

	Local oModel  := FWLoadModel("P0101")
	Local oView   := FWFormView():New()
	Local oStruVW := FWFormStruct(2, cTab)

	oView:SetModel(oModel)
	oView:AddField('VIEW_TAB', oStruVW, "MASTER")
	oView:CreateHorizontalBox('SUPERIOR', 100)
	oView:SetOwnerView('VIEW_TAB', 'SUPERIOR')

Return oView
