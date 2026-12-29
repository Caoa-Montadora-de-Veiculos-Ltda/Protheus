#INCLUDE 'TOTVS.CH'
#INCLUDE 'FWMVCDEF.CH'

/*
Autor: Renato
Data: 01/10/2025
Descricao: Rotina MVC ZAP (Layout CAP CAOA)
			Replica do fonte ZRCRECAOA 
*/
User Function ZRCAPCAOA()
    Local aArea         as Array
    Local oBrowse	    as Object
    Local cFiltro       := "ZAP->ZAP_ITEM == '000'"

	// Filtro Avançado
	Private _aParInf 	:= {}
	Private cProFilFil	:= ""
	Private c1Avancado  := ""
	Private c1CpAvanc   := ""
	Private c2Avancado  := ""
	Private c2CpAvanc   := ""
	Private c3Avancado  := ""
	Private c3CpAvanc   := ""
	Private c4Avancado  := ""
	Private c4CpAvanc   := ""
	Private c5Avancado  := ""
	Private c5CpAvanc   := ""
	Private c6Avancado  := ""
	Private c6CpAvanc   := ""
	Private _lCtaPag	:= 	.T.	//( FwIsInCallStack("FINA750") .OR.FwIsInCallStack("FINA050"))

    aArea	:= FwGetArea()
    oBrowse := FwMBrowse():New()
    oBrowse:SetAlias('ZAP')
    oBrowse:SetMenuDef('ZRCAPCAOA')
    oBrowse:SetDescription('Layout CAP CAOA')
    oBrowse:SetFilterDefault(cFiltro)
    oBrowse:DisableReport()
    oBrowse:Activate()

    oBrowse:DeActivate()
    oBrowse:Destroy()

    FwRestArea(aArea)

Return


Static Function MenuDef()

    Local aRotina		as Array

	aRotina		:= {}

	Add Option aRotina Title 'Visualizar'   Action 'u_ZAPFORM(1)' 	Operation 2 Access 0
    Add Option aRotina Title 'Incluir' 		Action 'u_ZAPFORM(2)' 	Operation 3 Access 0
    Add Option aRotina Title 'Alterar' 		Action 'u_ZAPFORM(3)' 	Operation 4 Access 0
    Add Option aRotina Title 'Excluir' 		Action 'u_ZAPFORM(4)' 	Operation 5 Access 0
    Add Option aRotina Title 'Executar' 	Action 'u_ZAPEXECREL(ZAP->ZAP_FILIAL,ZAP->ZAP_COD)' 	Operation 6 Access 0


Return(aRotina)


Static Function ModelDef()

    Local oModel	    as Object
    Local oStruct 	    as Object
 
    oStruct := FwFormStruct(1, 'ZAP')
	oModel  := MpFormModel():New('ZAPMOD', /*PreValid*/, /*Valid*/, /*Save*/)

	oModel:AddFields('FormZAP', , oStruct)
	oModel:SetPrimaryKey({'ZAP_FILIAL', 'ZAP_COD'})
	oModel:GetModel('FormZAP'):SetDescription('Formulário de Cadastro')

	oModel:SetDescription('Layout CAP CAOA')

Return(oModel)
