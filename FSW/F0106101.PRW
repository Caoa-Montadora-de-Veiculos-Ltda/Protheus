#Include 'Protheus.ch'
#Include 'Parmtype.ch'
#Include 'FWMVCDEF.CH'

//-----------------------------------------------------------------------------
/*/{Protheus.doc} F0106101
Ponto de entrada para a tela de cadastro e manutenção da Alçada de Estornos
Financeiros, utilizando a tabela P21.
@type function
@version 2.0
@author Alan Oliveira 
@since 09/09/22
/*/
//-----------------------------------------------------------------------------
User function F0106101()
	//--- Declaração de Variáveis ---
    Local _oBrowse As Object
    //--- Inicialização de Variáveis ---
    _oBrowse := Nil

    Private _oModel := Nil

    Chkfile("P21")

    _oBrowse:= FWMBrowse():New()
    _oBrowse:SetDescription('Alçada de Estorno')
    _oBrowse:SetAlias('P21')
    _oBrowse:SetMenuDef("F0106101")
    _oBrowse:SetCacheView( .F. )

    _oBrowse:AddLegend('P21_ATIVO == "S"','GREEN' ,'Ativo')
    _oBrowse:AddLegend('P21_ATIVO == "N"','RED'   ,'Bloqueado')

    _oBrowse:Activate()

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} MENUDEF
Define o menu de opções (Ações Relacionadas) para o browse da tabela P21.
@type function
@author Alan Oliveira 
@since 09/09/22
@return _aRotina, Array, Array com as definições de menu para FWMBrowse.
/*/
//-----------------------------------------------------------------------------
Static Function MENUDEF()
	//--- Declaração de Variáveis ---
    Local _aRotina As Array
    //--- Inicialização de Variáveis ---
    _aRotina := {}

    ADD OPTION _aRotina Title 'Pesquisar'	Action 'PesqBrw'           	OPERATION 1 ACCESS 0 
    ADD OPTION _aRotina Title 'Visualizar'	Action 'VIEWDEF.F0106101'	OPERATION 2 ACCESS 0
    ADD OPTION _aRotina Title 'Incluir'		Action 'VIEWDEF.F0106101'	OPERATION 3 ACCESS 0
    ADD OPTION _aRotina Title 'Alterar'		Action 'VIEWDEF.F0106101'	OPERATION 4 ACCESS 0
    ADD OPTION _aRotina Title 'Excluir'		Action 'VIEWDEF.F0106101'	OPERATION 5 ACCESS 0

Return(_aRotina)                                          

//-----------------------------------------------------------------------------
/*/{Protheus.doc} MODELDEF
Define o modelo de dados MVC (MPFormModel) para a manutenção dos registros da
tabela P21.
@type function
@author Alan Oliveira 
@since 09/09/22
@return _oModel, Object, Objeto de modelo de dados (MPFormModel) configurado.
/*/
//-----------------------------------------------------------------------------
Static Function MODELDEF()     
	//--- Declaração de Variáveis ---
    Local _oStruForm  As Object
    //--- Inicialização de Variáveis ---
    _oStruForm  := FWFormStruct(1,'P21')

    _oModel     := MPFormModel():New('U_F0106101',/*bPreValidacao*/,,,/*bCancel*/)
    _oModel:AddFields('P21MASTER',/*cOwner*/,_oStruForm)
    _oModel:SetDescription('Alçada de Estorno') 
    _oModel:GetModel('P21MASTER'):SetDescription('Formulario')
    _oModel:SetPrimaryKey({'P21_FILIAL','P21_CODUSR'})

Return(_oModel)

//-----------------------------------------------------------------------------
/*/{Protheus.doc} VIEWDEF
Define a visualização MVC (FWFormView) para o modelo de dados da tabela P21.
@type function
@author Alan Oliveira 
@since 09/09/22
@return _oView, Object, Objeto de visualização (FWFormView) configurado.
/*/
//-----------------------------------------------------------------------------
Static Function VIEWDEF()
	//--- Declaração de Variáveis ---
    Local _oModel   	As Object
    Local _oStruForm	As Object
    Local _oView        As Object
    //--- Inicialização de Variáveis ---
    _oModel   	:= FWLoadModel('F0106101')
    _oStruForm	:= FWFormStruct(2,'P21')
    
    _oView := FWFormView():New()
    _oView:SetModel(_oModel)
    _oView:AddField('VIEW_P21',_oStruForm,'P21MASTER')

Return(_oView)
