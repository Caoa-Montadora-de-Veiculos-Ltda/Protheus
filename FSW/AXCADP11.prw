//#include "protheus.ch"
//#include "fwmvcdef.ch"
//#include "topconn.ch"

/*/{Protheus.doc} zExeP11
Cadastro de importação de Contabil
@type function
@version 12.1.2410
@author cirop
@since 31/03/2025
@history 16/06/2026 ,Plinio Ribeiro ,Executar User Function xCadP10
/*/
User Function zExeP11()

/*
Local oBrowse As Object

oBrowse := FWMBrowse():New()
oBrowse:SetAlias('P11')
oBrowse:SetMenuDef("AXCADP11")
oBrowse:SetDescription('Contabil Dealer x TOTVS')
oBrowse:AddLegend("P11_STATUS == 'I'", "GREEN", "Importado com sucesso")
oBrowse:AddLegend("P11_STATUS == 'E'", "RED", "Erro na importação")
oBrowse:AddLegend("P11_STATUS == 'P' .Or. Empty(P11_STATUS)", "YELLOW", "Pendente de importação")

oBrowse:Activate()
*/

U_xCadP10()

Return

/*/{Protheus.doc} MenuDef
Monta o menu do browse da rotina.
@type staticfunction
@version 12.1.2410
@author cirop
@since 31/03/2025
@return array, botões da rotina
/*/
/*
Static Function MenuDef()

Local aRotina As Array

aRotina := {}

ADD OPTION aRotina TITLE 'Visualizar' ACTION 'VIEWDEF.AXCADP11' OPERATION 2 ACCESS 0
ADD OPTION aRotina TITLE 'Incluir'    ACTION 'VIEWDEF.AXCADP11' OPERATION 3 ACCESS 0
ADD OPTION aRotina TITLE 'Alterar'    ACTION 'VIEWDEF.AXCADP11' OPERATION 4 ACCESS 0
ADD OPTION aRotina TITLE 'Excluir'    ACTION 'VIEWDEF.AXCADP11' OPERATION 5 ACCESS 0
ADD OPTION aRotina TITLE 'Importar'   ACTION 'U_ImpProc3'      OPERATION 2 ACCESS 0

Return aRotina
*/

/*/{Protheus.doc} ModelDef
Monta o Model da tela.
@type staticfunction
@version 12.1.2410
@author cirop
@since 31/03/2025
@return object, objeto da classe MPFormModel
/*/
/*
Static Function ModelDef()

Local oStruP11 As Object
Local oModel As Object

oStruP11 := FWFormStruct(1, 'P11'), ,)

// Cria o objeto do Modelo de Dados.
oModel := MPFormModel():New('AXCADP11', , , , )

// Adiciona ao modelo uma estrutura de formulário de edição por campo.
oModel:AddFields('P11MASTER', , oStruP11, , , )

// Adiciona a descricao do Modelo de Dados.
oModel:SetDescription('Contabil Dealer x TOTVS')

// Adiciona a descricao do Componente do Modelo de Dados.
oModel:GetModel('P11MASTER'):SetDescription('Contabil Dealer x TOTVS')

oModel:SetPrimaryKey({"P11_FILIAL", "P11_EMP", "P11_DIVIS", "P11_DATA" , "P11_NUMDOC" })

Return oModel	
*/

/*/{Protheus.doc} ViewDef
Monta a View da rotina.
@type staticfunction
@version 12.1.2410
@author cirop
@since 31/03/2025
@return object, objeto da classe FWFormView
/*/
/*
Static Function ViewDef()

Local oModel As Object
Local oStruP11 As Object
Local oView As Object
Local cCampos As Array

// Cria um objeto de Modelo de Dados baseado no ModelDef do fonte informado.
oModel := FWLoadModel('AXCADP11')
// Cria a estrutura a ser usada na View.
oStruP11 := FWFormStruct( 2, 'P11')
oView    := Nil
cCampos  := {}

// Cria o objeto de View.
oView := FWFormView():New()

// Define qual o Modelo de dados será utilizado.
oView:SetModel(oModel)

// Adiciona no nosso View um controle do tipo FormFields(antiga enchoice).
oView:AddField('VIEW_P11', oStruP11, 'P11MASTER')

// Criar um "box" horizontal para receber algum elemento da view.
oView:CreateHorizontalBox('TELA' , 100)

// Relaciona o ID da View com o "box" para exibicao.
oView:SetOwnerView('VIEW_P11', 'TELA')

Return oView
*/
