//Bibliotecas

#Include "TOTVS.ch"
#Include "FwMVCDef.ch"

//Variveis Estaticas
Static cTitulo		:= "Tabela de Faturamento Minimo"
Static cAliasMVC	:= "P82"

/*/{Protheus.doc} ZCOMF99 
Cadastro de Regra de Faturamento Mínimo.

@type   User Function
@author Rodrigo Lima
@since  30/03/2025
@update Rafael Riego, 12/11/2025, formatação do fonte e correções.
/*/
User Function ZCOMF99()

    Local aArea     As Array
    Local oBrowse   As Object

    aArea   := FwGetArea()

    //Instanciando o browse
    oBrowse := FwMBrowse():New()
    oBrowse:SetAlias(cAliasMVC)
    oBrowse:SetMainProc("ZCOMF99")
    oBrowse:SetDescription(cTitulo)
    oBrowse:DisableDetails()

    //Ativa a Browse
    oBrowse:Activate()

    FwRestArea(aArea)

Return Nil

/*/{Protheus.doc} MenuDef
Menu de opções da rotina ZCOMF99.

@type   Static Function
@author Rodrigo Lima
@since  30/03/2025
/*/
Static Function MenuDef() As Array

    Local aRotina As Array

    aRotina := {}

    //Adicionando opcoes do menu
    ADD OPTION aRotina TITLE "Visualizar"   ACTION "VIEWDEF.ZCOMF99" OPERATION 1 ACCESS 0
    ADD OPTION aRotina TITLE "Incluir"      ACTION "VIEWDEF.ZCOMF99" OPERATION 3 ACCESS 0
    ADD OPTION aRotina TITLE "Alterar"      ACTION "VIEWDEF.ZCOMF99" OPERATION 4 ACCESS 0
    ADD OPTION aRotina TITLE "Excluir"      ACTION "VIEWDEF.ZCOMF99" OPERATION 5 ACCESS 0

Return aRotina

/*/{Protheus.doc} ModelDef
Modelo de dados da tabela P82.

@type 	Static Function
@author	Rodrigo Lima
@since 	30/03/2025
/*/
Static Function ModelDef() As Object

    Local oModel    As Object
    Local oStruct   As Object
    Local bCancel   As Block
    Local bPos      As Block
    Local bPre      As Block

    oStruct := FwFormStruct(1, cAliasMVC)

    //Cria o modelo de dados para cadastro
    oModel := MPFormModel():New("ZCOMF99M", bPre, bPos, /*bCommit*/, bCancel)
    oModel:AddFields("P82MASTER", /*cOwner*/, oStruct)
    oModel:SetDescription("Modelo de dados - " + cTitulo)
    oModel:GetModel("P82MASTER"):SetDescription( "Dados de - " + cTitulo)
    oModel:SetPrimaryKey({"P82_FILIAL", "P82_FORNEC", "P82_DOCCOM", "P82_EST", "P82_CENTRO"})

Return oModel

/*/{Protheus.doc} ViewDef
Visualizacao de dados da tabela P82.

@type   static function
@author Rodrigo Lima
@since  30/03/2025
/*/
Static Function ViewDef() As Object

    Local oModel    As Object
    Local oStruct   As Object
    Local oView     As Object

    oModel    := FwLoadModel("ZCOMF99")
    oStruct   := FwFormStruct(2, cAliasMVC)

    //Cria a visualizacao do cadastro
    oView := FwFormView():New()
    oView:SetModel(oModel)
    oView:AddField("VIEW_P82", oStruct, "P82MASTER")
    oView:CreateHorizontalBox("TELA" , 100 )
    oView:SetOwnerView("VIEW_P82", "TELA")

Return oView
