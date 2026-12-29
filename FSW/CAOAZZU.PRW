#include "protheus.ch"
#include "fwmvcdef.ch"
#include "topconn.ch"

/*/{Protheus.doc} zExeZZU
Cadastro codigos razao especial.
@type function
@author Claudio Guidi
@since 15/04/2025
/*/
User Function zExeZZU()

    Local oBrowse As Object

    oBrowse := FWMBrowse():New()
    oBrowse:SetAlias('ZZU')
    oBrowse:SetMenuDef("CAOAZZU")
    oBrowse:SetDescription('Codigo razão especial')
    oBrowse:Activate()

Return

/*/{Protheus.doc} MenuDef
Monta o menu do browse da rotina.
@type function
@author Claudio Guidi
@since 15/04/2025
/*/
Static Function MenuDef()

    Local aRotina As Array

    aRotina := {}

    ADD OPTION aRotina TITLE 'Visualizar' ACTION 'VIEWDEF.CAOAZZU' OPERATION 2 ACCESS 0
    ADD OPTION aRotina TITLE 'Incluir'    ACTION 'VIEWDEF.CAOAZZU' OPERATION 3 ACCESS 0
    ADD OPTION aRotina TITLE 'Alterar'    ACTION 'VIEWDEF.CAOAZZU' OPERATION 4 ACCESS 0
    ADD OPTION aRotina TITLE 'Excluir'    ACTION 'VIEWDEF.CAOAZZU' OPERATION 5 ACCESS 0

Return aRotina

/*/{Protheus.doc} ModelDef
Monta o Model da tela.
@type staticfunction
@author Claudio Guidi
@since 15/04/2025
@return object, objeto da classe MPFormModel
/*/
Static Function ModelDef()

    Local oStruZZU As Object
    Local oModel As Object

    oStruZZU := FWFormStruct(1, 'ZZU', /*bAvalCampo*/, /*lViewUsado*/)
    // Cria o objeto do Modelo de Dados.
    oModel := MPFormModel():New('CAOAZZU', /*bPreValidacao*/, /*bPosValidacao*/, /*bCommit*/, /*bCancel*/)
    // Adiciona ao modelo uma estrutura de formulário de edição por campo.
    oModel:AddFields('ZZUMASTER', /*cOwner*/, oStruZZU, /*bPreValidacao*/, /*bPosValidacao*/, /*bCarga*/)
    // Adiciona a descricao do Modelo de Dados.
    oModel:SetDescription('Codigo razão especial')
    // Adiciona a descricao do Componente do Modelo de Dados.
    oModel:GetModel('ZZUMASTER'):SetDescription('Codigo razão especial')
    oModel:SetPrimaryKey({"ZZU_FILIAL", "ZZU_CONTA", "ZZU_CODRAZ", "ZZU_DESCRI"})

Return oModel

/*/{Protheus.doc} ViewDef
Monta a View da rotina.
@type staticfunction
@author Claudio Guidi
@since 15/04/2025
@return object, objeto da classe FWFormView
/*/
Static Function ViewDef()

    Local oModel As Object
    Local oStruZZU As Object
    Local oView As Object
    Local cCampos As Array

    // Cria um objeto de Modelo de Dados baseado no ModelDef do fonte informado.
    oModel := FWLoadModel('CAOAZZU')
    // Cria a estrutura a ser usada na View.
    oStruZZU := FWFormStruct( 2, 'ZZU')
    oView    := Nil
    cCampos  := {}

    // Cria o objeto de View.
    oView := FWFormView():New()
    // Define qual o Modelo de dados será utilizado.
    oView:SetModel(oModel)
    // Adiciona no nosso View um controle do tipo FormFields(antiga enchoice).
    oView:AddField('VIEW_ZZU', oStruZZU, 'ZZUMASTER')
    // Criar um "box" horizontal para receber algum elemento da view.
    oView:CreateHorizontalBox('TELA' , 100)
    // Relaciona o ID da View com o "box" para exibicao.
    oView:SetOwnerView('VIEW_ZZU', 'TELA')

Return oView
