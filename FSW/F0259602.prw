#INCLUDE 'FWMVCDEF.CH'
#INCLUDE 'TOTVS.CH'

//------------------------------------------------------------------
/*/{Protheus.doc} F0259602
Cadastro de Finalidades (Tabela SX5 - ZF)
@author 	Gemini AI
@since 		13/03/2026
@version 	1.0
@type 		User function
/*/
//-------------------------------------------------------------------
User Function F0259602()
    Local oBrowse as object

    oBrowse := FWMBrowse():New()
    oBrowse:SetAlias('SX5')
    oBrowse:SetMenuDef("F0259602")
    oBrowse:SetDescription('Cadastro de Finalidades (Tabela ZF)')
    
    // Filtro para exibir apenas a tabela ZF
    oBrowse:SetFilterDefault("X5_TABELA == 'ZF'")
    
    oBrowse:Activate()
Return()

//-------------------------------------------------------------------
/*/{Protheus.doc} MenuDef
Menu funcional para cadastro de finalidades
/*/
//-------------------------------------------------------------------
Static Function MenuDef()
    Local aRotina := {}

    ADD OPTION aRotina TITLE 'Pesquisar'  ACTION 'PesqBrw'           OPERATION 1 ACCESS 0
    ADD OPTION aRotina TITLE 'Visualizar' ACTION 'VIEWDEF.F0259602' OPERATION 2 ACCESS 0
    ADD OPTION aRotina TITLE 'Incluir'    ACTION 'VIEWDEF.F0259602' OPERATION 3 ACCESS 0
    ADD OPTION aRotina TITLE 'Alterar'    ACTION 'VIEWDEF.F0259602' OPERATION 4 ACCESS 0
    ADD OPTION aRotina TITLE 'Excluir'    ACTION 'VIEWDEF.F0259602' OPERATION 5 ACCESS 0

Return aRotina

//-------------------------------------------------------------------
/*/{Protheus.doc} ModelDef
Modelo de Dados para a SX5 (ZF)
/*/
//-------------------------------------------------------------------
Static Function ModelDef()
	Local oStruSX5 := FWFormStruct( 1, 'SX5', {|cCampo| AllTrim(cCampo) $ "X5_TABELA|X5_CHAVE|X5_DESCRI" } )
    Local oModel   := MPFormModel():New('M0259602')

    // CORREÇÃO: Define o valor padrão "ZF" para o campo X5_TABELA na estrutura
    oStruSX5:SetProperty('X5_TABELA', MODEL_FIELD_INIT, { || "ZF" })
    
    // Opcional: Bloquear o campo para o usuário não mudar o "ZF" para outra tabela
    oStruSX5:SetProperty('X5_TABELA', MODEL_FIELD_WHEN, { || .F. })

    oModel:AddFields( 'SX5MASTER', NIL, oStruSX5 )
    
    oModel:SetPrimaryKey( {'X5_FILIAL', 'X5_TABELA', 'X5_CHAVE'} )
    oModel:SetDescription( 'Cadastro de Finalidades' )

Return oModel

//-------------------------------------------------------------------
/*/{Protheus.doc} ViewDef
Interface do Usuário
/*/
//-------------------------------------------------------------------
Static Function ViewDef()
    Local oModel   := FWLoadModel( 'F0259602' )
    Local oStruSX5 := FWFormStruct( 2, 'SX5', {|cCampo| AllTrim(cCampo) $ "X5_CHAVE|X5_DESCRI" } )
    Local oView    := FWFormView():New()

    oView:SetModel( oModel )
    oView:AddField( 'VIEW_SX5', oStruSX5, 'SX5MASTER' )
    
    oView:CreateHorizontalBox( 'TELA_UNICA', 100 )
    oView:SetOwnerView( 'VIEW_SX5', 'TELA_UNICA' )
    
    oView:EnableTitleView('VIEW_SX5', 'Dados da Finalidade')

Return oView
