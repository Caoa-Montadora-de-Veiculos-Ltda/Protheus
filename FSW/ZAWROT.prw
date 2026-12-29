//Bibliotecas
#Include 'Protheus.ch'
#Include 'FWMVCDef.ch'


/*

Descricao: Rotina MVC para monitoramente da CAOA - Integração REST
Data: 05/05/2025
Autor: Eduardo Filho

*/


User function ZAWROT()

    local oBrowse as object

    oBrowse := FWLoadBrw("ZAWROT")
    oBrowse:Activate()
    oBrowse:DeActivate()
    oBrowse:Destroy()
    FreeObj(oBrowse)
    oBrowse := nil

return nil


Static function BrowseDef()

    local oBrowse as object

    oBrowse := FWMBrowse():New()
    oBrowse:SetAlias("ZAW")
    oBrowse:SetDescription("CAOA - Integração REST")

    //oBrowse:AddLegend( "ZAW->ZAW_STATUS == 'P'", "BLUE",    "Pedente Integração" )
    oBrowse:AddLegend( "ZAW->ZAW_STATUS == 'I'", "GREEN",   "Integrado com Sucesso" )
    oBrowse:AddLegend( "ZAW->ZAW_STATUS == 'E'", "RED",     "Erro Integração" )
    
return oBrowse


Static function MenuDef()

    local aRotina as array

    aRotina := {}       

    Add Option aRotina Title "Pesquisar"        Action "PesqBrw"           OPERATION OP_PESQUISAR   Access 0
    Add Option aRotina Title "Visualizar"       Action "ViewDef.ZAWROT"    OPERATION OP_VISUALIZAR   Access 0
    Add Option aRotina Title 'Legenda'          Action 'u_ZLEGZAWROT'      OPERATION 6               ACCESS 0 //OPERATION X
    
    //Add Option aRotina Title "Incluir"          Action "ViewDef.ZAWROT"    OPERATION OP_INCLUIR     Access 0
    //Add Option aRotina Title "Alterar"          Action "ViewDef.ZAWROT"    OPERATION OP_ALTERAR     Access 0
    //Add Option aRotina Title "Excluir"          Action "ViewDef.ZAWROT"    OPERATION OP_EXCLUIR     Access 0
    //Add Option aRotina Title "Imprimir"         Action "ViewDef.ZAWROT"    OPERATION OP_IMPRIMIR     Access 0
    
    
    
    
return aRotina


Static function ModelDef()

    local oModel as object
    local oStruct as object    

    oModel := MPFormModel():New( "MODEL_ZAW", /*bPre*/ , /*bPos*/, /*bCommit*/, /*bCancel*/ )
    oStruct := FwFormStruct( 1, "ZAW", /*bFiltro*/ )
    oModel:AddFields( "FIELDS_ZAW", /*Owner*/ , oStruct, /*bPre*/ , /*bPos*/ , /*bLoad*/ )
    
    //Setando as descrições
    oModel:SetDescription("CAOA - Integração REST.")
    oModel:GetModel('FIELDS_ZAW'):SetDescription('Modelo Cabecario')

    oModel:SetPrimaryKey({ 'ZAW_FILIAL','ZAW_COD','ZAW_IDINT'})

return oModel


Static function ViewDef()

    local oView as object
    local oStruct as object
    local oModel as object

    oView := FwFormView():New()
    oModel := FwLoadModel("ZAWROT")
    oStruct := FwFormStruct( 2, "ZAW", /*bFiltro*/ )
    
    oView:SetModel(oModel)
    oView:AddField( "VIEW_ZAW", oStruct, "FIELDS_ZAW" )

    //Setando o dimensionamento de tamanho
    oView:CreateHorizontalBox('CABEC',100)
    
    //Amarrando a view com as box
    oView:SetOwnerView('VIEW_ZAW','CABEC')
    
    //Habilitando título
    oView:EnableTitleView('VIEW_ZAW','Dados da Integração')

return oView

