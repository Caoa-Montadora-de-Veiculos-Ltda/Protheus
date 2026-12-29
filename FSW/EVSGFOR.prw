

#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"
#INCLUDE "FWEditPanel.CH"
#INCLUDE "TBICONN.CH"
#Include "Totvs.ch"

#DEFINE CRLF CHR(13)+CHR(10)

#Define CR chr(13)+ chr(10)
#Define ALIASM		"SA2" //Alias Master
#Define MDLTITLE	"Cadastro de Prestação de Contas"
#Define MDLDATA 	"MDLSA2"
#Define MDLMASTER	"SA2_MASTER"

/*/{Protheus.doc} u_EVSGFOR() 

Cadastro de Prestação de Contas

@author Victor Ramon - EVS+
@since 06/09/2024
@version 1.0
/*/

User function EVSGFOR()

	Local oBrowse := FWMBrowse():New()

	oBrowse:SetAlias(ALIASM)
	oBrowse:SetDescription(MDLTITLE)

	oBrowse:Activate()

Return

Static Function MenuDef()
	Local aRotina := {}
	ADD OPTION aRotina TITLE "Pesquisar"  	ACTION 'PesqBrw' 		OPERATION 1 ACCESS 0
	ADD OPTION aRotina TITLE "Visualizar" 	ACTION "VIEWDEF.EVSGFOR" OPERATION 2 ACCESS 0
	ADD OPTION aRotina TITLE "Incluir"    	ACTION "VIEWDEF.EVSGFOR" OPERATION 3 ACCESS 0
	ADD OPTION aRotina TITLE "Alterar"    	ACTION "VIEWDEF.EVSGFOR" OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE "Excluir"    	ACTION "VIEWDEF.EVSGFOR" OPERATION 5 ACCESS 0
	ADD OPTION aRotina TITLE "Imprimir" 	ACTION "VIEWDEF.EVSGFOR" OPERATION 8 ACCESS 0

Return aRotina

Static Function ViewDef()
	Local oStrutMaster 	:= FWFormStruct(2, ALIASM, /**/)
	Local oModel   	 	:= FWLoadModel("EVSGFOR")//Nome do Fonte
	Local oView		 	:= FWFormView():New()

	oView:SetModel(oModel)
	oView:AddField("VIEW_MASTER", oStrutMaster, MDLMASTER)
	oView:SetCloseOnOk({|| .T.})

Return oView

Static Function ModelDef()
	Local oStrutMaster	:= FWFormStruct(1, ALIASM, /**/, /*lViewUsado*/)
	Local oModel 		:= MPFormModel():New(MDLDATA, /*bPreValidacao*/, /*bPost*/,/*bCommit*/, /*bCancel*/)

	//Instancia do Objeto de Modelo de Dados Ponto de entrada
	//>> Ponto de Entrada
	oModel	:=	MpFormModel():New("PEEVSGFOR",/*Pre-Validacao*/,/*bPosVal1/*Pos-Validacao*/,/*Commit*/,/*Cancel*/)
	//<<

	oModel:AddFields(MDLMASTER, /*cOwner*/, oStrutMaster, /*bPreValidacao*/, /*bPosValidacao*/, /*bCarga*/)
	oModel:GetModel(MDLMASTER):SetDescription(MDLTITLE)
	oModel:SetDescription(MDLTITLE)
	oModel:SetPrimaryKey({})

Return oModel





