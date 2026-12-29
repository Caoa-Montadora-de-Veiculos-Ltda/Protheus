#INCLUDE 'TOTVS.CH'
#INCLUDE 'FWMVCDEF.CH'

/*
Autor: Eduardo Fiilho
Data: 28/04/2025
Descricao: Rotina MVC ZCR (Layout CRE CAOA)
*/
User Function ZRCRECAOA()
    Local aArea         as Array
    Local oBrowse	    as Object
    Local cFiltro       := "ZCR->ZCR_ITEM == '000'"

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
	Private _lCtaPag	:= 	( FwIsInCallStack("FINA750") .OR.FwIsInCallStack("FINA050"))

    aArea	:= FwGetArea()
    oBrowse := FwMBrowse():New()
    oBrowse:SetAlias('ZCR')
    oBrowse:SetMenuDef('ZRCRECAOA')
    oBrowse:SetDescription('Layout CRE CAOA')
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

	Add Option aRotina Title 'Visualizar'   Action 'u_ZCRFORM(1)' 	Operation 2 Access 0
    Add Option aRotina Title 'Incluir' 		Action 'u_ZCRFORM(2)' 	Operation 3 Access 0
    Add Option aRotina Title 'Alterar' 		Action 'u_ZCRFORM(3)' 	Operation 4 Access 0
    Add Option aRotina Title 'Excluir' 		Action 'u_ZCRFORM(4)' 	Operation 5 Access 0
    Add Option aRotina Title 'Executar' 	Action 'u_ZCREXECREL(ZCR->ZCR_FILIAL,ZCR->ZCR_COD)' 	Operation 2 Access 0


Return(aRotina)


Static Function ModelDef()

    Local oModel	    as Object
    Local oStruct 	    as Object
 
    oStruct := FwFormStruct(1, 'ZCR')
	oModel  := MpFormModel():New('ZCRMOD', /*PreValid*/, /*Valid*/, /*Save*/)

	oModel:AddFields('FormZCR', , oStruct)
	oModel:SetPrimaryKey({'ZCR_FILIAL', 'ZCR_COD'})
	oModel:GetModel('FormZCR'):SetDescription('Formulário de Cadastro')

	oModel:SetDescription('Layout CRE CAOA')

Return(oModel)

