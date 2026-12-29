#include "protheus.ch"
#include "fwmvcdef.ch"
#include "topconn.ch"

/*/{Protheus.doc} zExeZZV
Cadastro de importação de clientes.
@type function
@version 12.1.2410
@author cirop
@since 31/03/2025
/*/
User Function zExeZZV()

Local oBrowse As Object

oBrowse := FWMBrowse():New()
oBrowse:SetAlias('ZZV')
oBrowse:SetMenuDef("AXCADZZV")
oBrowse:SetDescription('Cliente Dealer x TOTVS')
oBrowse:AddLegend("ZZV_STATUS == 'I'", "GREEN", "Importado com sucesso")
oBrowse:AddLegend("ZZV_STATUS == 'E'", "RED", "Erro na importação")
oBrowse:AddLegend("ZZV_STATUS == 'P' .Or. Empty(ZZV_STATUS)", "YELLOW", "Pendente de importação")

oBrowse:Activate()

Return

/*/{Protheus.doc} MenuDef
Monta o menu do browse da rotina.
@type staticfunction
@version 12.1.2410
@author cirop
@since 31/03/2025
@return array, botões da rotina
/*/
Static Function MenuDef()

Local aRotina As Array

aRotina := {}

ADD OPTION aRotina TITLE 'Visualizar' ACTION 'VIEWDEF.AXCADZZV' OPERATION 2 ACCESS 0
ADD OPTION aRotina TITLE 'Incluir'    ACTION 'VIEWDEF.AXCADZZV' OPERATION 3 ACCESS 0
ADD OPTION aRotina TITLE 'Alterar'    ACTION 'VIEWDEF.AXCADZZV' OPERATION 4 ACCESS 0
ADD OPTION aRotina TITLE 'Excluir'    ACTION 'VIEWDEF.AXCADZZV' OPERATION 5 ACCESS 0
ADD OPTION aRotina TITLE 'Importar'   ACTION 'U_ImpProc1'      OPERATION 6 ACCESS 0

Return aRotina

/*/{Protheus.doc} ModelDef
Monta o Model da tela.
@type staticfunction
@version 12.1.2410
@author cirop
@since 31/03/2025
@return object, objeto da classe MPFormModel
/*/
Static Function ModelDef()

Local oStruZZV As Object
Local oModel As Object

oStruZZV := FWFormStruct(1, 'ZZV', /*bAvalCampo*/, /*lViewUsado*/)

// Cria o objeto do Modelo de Dados.
oModel := MPFormModel():New('AXCADZZV', /*bPreValidacao*/, /*bPosValidacao*/, /*bCommit*/, /*bCancel*/)

// Adiciona ao modelo uma estrutura de formulário de edição por campo.
oModel:AddFields('ZZVMASTER', /*cOwner*/, oStruZZV, /*bPreValidacao*/, /*bPosValidacao*/, /*bCarga*/)

// Adiciona a descricao do Modelo de Dados.
oModel:SetDescription('Cliente Dealer x TOTVS')

// Adiciona a descricao do Componente do Modelo de Dados.
oModel:GetModel('ZZVMASTER'):SetDescription('Cliente Dealer x TOTVS')

oModel:SetPrimaryKey({"ZZV_FILIAL", "ZZV_GRPCLI", "ZZV_CLIPAR", "ZZV_CNPJ"})

Return oModel

/*/{Protheus.doc} ViewDef
Monta a View da rotina.
@type staticfunction
@version 12.1.2410
@author cirop
@since 31/03/2025
@return object, objeto da classe FWFormView
/*/
Static Function ViewDef()

Local oModel As Object
Local oStruZZV As Object
Local oView As Object
Local cCampos As Array

// Cria um objeto de Modelo de Dados baseado no ModelDef do fonte informado.
oModel := FWLoadModel('AXCADZZV')
// Cria a estrutura a ser usada na View.
oStruZZV := FWFormStruct( 2, 'ZZV')
oView    := Nil
cCampos  := {}

// Cria o objeto de View.
oView := FWFormView():New()

// Define qual o Modelo de dados será utilizado.
oView:SetModel(oModel)

// Adiciona no nosso View um controle do tipo FormFields(antiga enchoice).
oView:AddField('VIEW_ZZV', oStruZZV, 'ZZVMASTER')

// Criar um "box" horizontal para receber algum elemento da view.
oView:CreateHorizontalBox('TELA' , 100)

// Relaciona o ID da View com o "box" para exibicao.
oView:SetOwnerView('VIEW_ZZV', 'TELA')

Return oView
