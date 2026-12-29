#include "protheus.ch"
#include "fwmvcdef.ch"
#include "topconn.ch"

/*/{Protheus.doc} zExeZZX
Cadastro de importação de fornecedores.
@type function
@version 12.1.2410
@author cirop
@since 31/03/2025
/*/
User Function zExeZZX()

Local oBrowse As Object

oBrowse := FWMBrowse():New()
oBrowse:SetAlias('ZZX')
oBrowse:SetMenuDef("AXCADZZX")
oBrowse:SetDescription('Fornecedores Dealer x TOTVS')
oBrowse:AddLegend("ZZX_STATUS == 'I'", "GREEN", "Importado com sucesso")
oBrowse:AddLegend("ZZX_STATUS == 'E'", "RED", "Erro na importação")
oBrowse:AddLegend("ZZX_STATUS == 'P' .Or. Empty(ZZX_STATUS)", "YELLOW", "Pendente de importação")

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

ADD OPTION aRotina TITLE 'Visualizar' ACTION 'VIEWDEF.AXCADZZX' OPERATION 2 ACCESS 0
ADD OPTION aRotina TITLE 'Incluir'    ACTION 'VIEWDEF.AXCADZZX' OPERATION 3 ACCESS 0
ADD OPTION aRotina TITLE 'Alterar'    ACTION 'VIEWDEF.AXCADZZX' OPERATION 4 ACCESS 0
ADD OPTION aRotina TITLE 'Excluir'    ACTION 'VIEWDEF.AXCADZZX' OPERATION 5 ACCESS 0
ADD OPTION aRotina TITLE 'Importar'   ACTION 'U_ImpProc2'      OPERATION 6 ACCESS 0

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

Local oStruZZX As Object
Local oModel As Object

oStruZZX := FWFormStruct(1, 'ZZX', /*bAvalCampo*/, /*lViewUsado*/)

// Cria o objeto do Modelo de Dados.
oModel := MPFormModel():New('AXCADZZX', /*bPreValidacao*/, /*bPosValidacao*/, /*bCommit*/, /*bCancel*/)

// Adiciona ao modelo uma estrutura de formulário de edição por campo.
oModel:AddFields('ZZXMASTER', /*cOwner*/, oStruZZX, /*bPreValidacao*/, /*bPosValidacao*/, /*bCarga*/)

// Adiciona a descricao do Modelo de Dados.
oModel:SetDescription('Fornecedores Dealer x TOTVS')

// Adiciona a descricao do Componente do Modelo de Dados.
oModel:GetModel('ZZXMASTER'):SetDescription('Fornecedores Dealer x TOTVS')

oModel:SetPrimaryKey({"ZZX_FILIAL", "ZZX_CODFOR", "ZZX_CNPJ", "ZZX_NOM1"})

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
Local oStruZZX As Object
Local oView As Object
Local cCampos As Array

// Cria um objeto de Modelo de Dados baseado no ModelDef do fonte informado.
oModel := FWLoadModel('AXCADZZX')
// Cria a estrutura a ser usada na View.
oStruZZX := FWFormStruct( 2, 'ZZX')
oView    := Nil
cCampos  := {}

// Cria o objeto de View.
oView := FWFormView():New()

// Define qual o Modelo de dados será utilizado.
oView:SetModel(oModel)

// Adiciona no nosso View um controle do tipo FormFields(antiga enchoice).
oView:AddField('VIEW_ZZX', oStruZZX, 'ZZXMASTER')

// Criar um "box" horizontal para receber algum elemento da view.
oView:CreateHorizontalBox('TELA' , 100)

// Relaciona o ID da View com o "box" para exibicao.
oView:SetOwnerView('VIEW_ZZX', 'TELA')

Return oView
