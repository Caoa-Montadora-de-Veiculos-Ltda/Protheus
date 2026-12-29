//Bibliotecas
#Include 'Protheus.ch' 
#Include 'FWMVCDef.ch'
 
//Variáveis Estáticas
Static cTitulo := "Tipos de requisições"
 
/*/{Protheus.doc} EVSSLA01
Função para cadastro dos Tipos de requisições
@author Victor Ramon
@since 02/08/2024
@version 1.0
    @return Nil, Função não tem retorno
    @example
    u_EVSSLA01()
    @obs Não se pode executar função MVC dentro do fórmulas
/*/
 
User Function EVSSLA01()
    Local aArea   := GetArea()
    Local oBrowse
     
    //Instânciando FWMBrowse - Somente com dicionário de dados
    oBrowse := FWMBrowse():New()
     
    //Setando a tabela de cadastro de Autor/Interprete
    oBrowse:SetAlias("Z06")
 
    //Setando a descrição da rotina
    oBrowse:SetDescription(cTitulo)
     
    //Legendas
//    oBrowse:AddLegend( "Z06->BM_PROORI == '1'", "GREEN",    "Original" )
//    oBrowse:AddLegend( "Z06->BM_PROORI == '0'", "RED",    "Não Original" )
     
    //Ativa a Browse
    oBrowse:Activate()
     
    RestArea(aArea)
Return Nil
 
/*---------------------------------------------------------------------*
 | Func:  MenuDef                                                      |
 | Autor: Victor Ramon                                        |
 | Data:  02/08/2024                                                   |
 | Desc:  Criação do menu MVC                                          |
 | Obs.:  /                                                            |
 *---------------------------------------------------------------------*/
 
Static Function MenuDef()
    Local aRot := {}
     
    //Adicionando opções
    ADD OPTION aRot TITLE 'Visualizar' ACTION 'VIEWDEF.EVSSLA01' OPERATION MODEL_OPERATION_VIEW   ACCESS 0 //OPERATION 1
    //ADD OPTION aRot TITLE 'Legenda'    ACTION 'u_zMVC01Leg'     OPERATION 6                      ACCESS 0 //OPERATION X
    ADD OPTION aRot TITLE 'Incluir'    ACTION 'VIEWDEF.EVSSLA01' OPERATION MODEL_OPERATION_INSERT ACCESS 0 //OPERATION 3
    ADD OPTION aRot TITLE 'Alterar'    ACTION 'VIEWDEF.EVSSLA01' OPERATION MODEL_OPERATION_UPDATE ACCESS 0 //OPERATION 4
    ADD OPTION aRot TITLE 'Excluir'    ACTION 'VIEWDEF.EVSSLA01' OPERATION MODEL_OPERATION_DELETE ACCESS 0 //OPERATION 5
 
Return aRot
 
/*---------------------------------------------------------------------*
 | Func:  ModelDef                                                     |
 | Autor: Victor Ramon                                        |
 | Data:  02/08/2024                                                   |
 | Desc:  Criação do modelo de dados MVC                               |
 | Obs.:  /                                                            |
 *---------------------------------------------------------------------*/
 
Static Function ModelDef()
    Local oModel         := Nil
    Local oStZ06         := FWFormStruct(1, 'Z06')
     
    //Criando o modelo e os relacionamentos
    oModel := MPFormModel():New('PEEVSSLA01')
    oModel:AddFields('Z06MASTER',/*cOwner*/,oStZ06)
    oModel:SetPrimaryKey({'Z06_FILIAL','Z06_CODIGO'})                 

    //Setando as descrições
    oModel:SetDescription("Tipos de requisições")
    oModel:GetModel('Z06MASTER'):SetDescription('Tipos de requisições')
 
    
Return oModel
 
/*---------------------------------------------------------------------*
 | Func:  ViewDef                                                      |
 | Autor: Victor Ramon                                        |
 | Data:  02/08/2024                                                   |
 | Desc:  Criação da visão MVC                                         |
 | Obs.:  /                                                            |
 *---------------------------------------------------------------------*/
 
Static Function ViewDef()
    Local oView        := Nil
    Local oModel        := FWLoadModel('EVSSLA01')
    Local oStZ06        := FWFormStruct(2, 'Z06')
    
    //Criando a View
    oView := FWFormView():New()
    oView:SetModel(oModel)
     
    //Adicionando os campos do cabeçalho e o grid dos filhos
    oView:AddField('VIEW_Z06',oStZ06,'Z06MASTER')
     
    //Setando o dimensionamento de tamanho
    oView:CreateHorizontalBox('TELA',100)
    oView:SetCloseOnOk({||.T.}) 
    //Amarrando a view com as box
    oView:SetOwnerView('VIEW_Z06','TELA')

Return oView
