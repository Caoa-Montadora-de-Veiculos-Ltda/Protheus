#INCLUDE 'FWMVCDEF.CH'
#INCLUDE 'TOTVS.CH'

//------------------------------------------------------------------
/*/{Protheus.doc} F0101303
Cadastro de Aprovadores Substitutos (ZE6).
@author 	Wanderley M Silva
@since 		14/08/2025
@version 	1.0
@type 		User function
@history    14/08/2025; Wanderley M Silva; Criação da rotina de cadastro e legendas.
@history    16/12/2026; Joni; Versão do projeto, incluída no pacote de atualização de Produção.
/*/
//-------------------------------------------------------------------
User Function F0101303()
	//--- Declaração de Variáveis ---
	Local oBrowse As Object
	//--- Inicialização de Variáveis ---
	oBrowse := Nil

	//Criação do objeto Browse
	oBrowse := FWMBrowse():New()

	//Seta o Alias do Browse
	oBrowse:SetAlias('ZE6')
	oBrowse:SetMenuDef("F0101303")

	//Seta a descrição do Browse
	oBrowse:SetDescription('Cadastro de Aprovador Substituto')
	
	// --- IMPLEMENTAÇÃO DAS LEGENDAS DE CORES ---
	
	// REGRA VERDE: Ativo e dentro do período de vigência
	oBrowse:AddLegend("ZE6_ATIVO == 'S' .AND. ZE6_DATINI <= dDataBase .AND. ZE6_DATFIM >= dDataBase", "GREEN", "Ativo e Vigente")
	
	// REGRA AMARELO: Ativo, porém fora do período de vigência (agendado ou expirado)
	oBrowse:AddLegend("ZE6_ATIVO == 'S' .AND. (ZE6_DATINI > dDataBase .OR. ZE6_DATFIM < dDataBase)", "YELLOW", "Ativo, Fora de Vigência")
	
	// REGRA VERMELHO: Inativo
	oBrowse:AddLegend("ZE6_ATIVO == 'N'", "RED", "Inativo")

	//Ativa o Browse
	oBrowse:Activate()

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} MenuDef
Define o menu de opções (Ações Relacionadas) para o browse da tabela ZE6.
@author Wanderley M Silva	
@since 	14/08/2025
@type 		Static Function
@return aRotina, Array, Array com as definições de menu para o browse.
/*/
//-------------------------------------------------------------------
Static Function MenuDef()
	//--- Declaração de Variáveis ---
	Local aRotina As Array
	//--- Inicialização de Variáveis ---
	aRotina := {}

	ADD OPTION aRotina TITLE 'Pesquisar'	ACTION 'PesqBrw'			OPERATION 1 ACCESS 0
	ADD OPTION aRotina TITLE 'Visualizar'	ACTION 'VIEWDEF.F0101303'	OPERATION 2 ACCESS 0
	ADD OPTION aRotina TITLE 'Incluir'		ACTION 'VIEWDEF.F0101303'	OPERATION 3 ACCESS 0
	ADD OPTION aRotina TITLE 'Alterar'		ACTION 'VIEWDEF.F0101303'	OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE 'Excluir'		ACTION 'VIEWDEF.F0101303'	OPERATION 5 ACCESS 0

Return aRotina

//-------------------------------------------------------------------
/*/{Protheus.doc} ModelDef
Define o modelo de dados MVC (MPFormModel) para a manutenção dos registros
da tabela ZE6.
@author Wanderley M Silva
@since 	14/08/2025
@type 		Static Function
@return oModel, Object, Objeto de modelo de dados (MPFormModel) configurado.
/*/
//-------------------------------------------------------------------
Static Function ModelDef()
	// Cria a estrutura a ser usada no Modelo de Dados
	Local oStruZE6 	as object
	Local oModel 	as object

	oStruZE6 	:= FWFormStruct( 1, 'ZE6', /*bAvalCampo*/,/*lViewUsado*/ )

	// Cria o objeto do Modelo de Dados
    oModel 		:= MPFormModel():New('M0101303',/*bPreValidacao*/, /*bPosValidacao*/, /*bCommit*/, /*bCancel*/ )


	// Adiciona ao modelo uma estrutura de formulÃ¡rio de ediÃ§Ã£o por campo
	oModel:AddFields( 'ZE6MASTER', /*cOwner*/, oStruZE6, /*bPreValidacao*/, /*bPosValidacao*/, /*bCarga*/ )

	//Chave Primaria
	oModel:SetPrimaryKey( {'ZE6_FILIAL','ZE6_USER'})

	// Adiciona a descricao do Modelo de Dados
	oModel:SetDescription( 'Cadastro de Tipo de Documento CAOA ' )

	// Adiciona a descricao do Componente do Modelo de Dados
	oModel:GetModel( 'ZE6MASTER' ):SetDescription( 'Cadastro de Tipo de Documento CAOA ' )

    //oModel:SetUniqueLine(.T.)

Return oModel

//-------------------------------------------------------------------
/*/{Protheus.doc} ViewDef
Define a visualização MVC (FWFormView) para a tela de inclusão/alteração
dos dados da tabela ZE6.
@author 	Wanderley M Silva
@since 		14/08/2025
@type 		Static Function
@return oView, Object, Objeto de visualização (FWFormView) configurado.
/*/
//-------------------------------------------------------------------
Static Function ViewDef()
	// Cria um objeto de Modelo de Dados baseado no ModelDef do fonte informado
	Local oModel  	as object
	// Cria a estrutura a ser usada na View
	Local oStruZE6 	as object
	Local oView 	as object

	oModel   := FWLoadModel( 'F0101303' )
	oStruZE6 := FWFormStruct( 2, 'ZE6', /*bAvalCampo*/)

	// Cria o objeto de View
	oView := FWFormView():New()

	// Define qual o Modelo de dados serÃ¡ utilizado
	oView:SetModel( oModel )

	//Adiciona no nosso View um controle do tipo FormFields(antiga enchoice)
	oView:AddField( 'VIEW_ZE6', oStruZE6, 'ZE6MASTER' )

	// Criar um "box" horizontal para receber algum elemento da view
	oView:CreateHorizontalBox( 'SUPERIOR' , 100 )

	// Relaciona o ID da View com o "box" para exibicao
	oView:SetOwnerView( 'VIEW_ZE6', 'SUPERIOR' )

    //Indica se a janela deve ser fechada ao final da operaÃ§Ã£o. Se ele retornar .T. (verdadeiro) fecha a janela
	oView:bCloseOnOK := {|| .F.}

Return oView

#Include "Protheus.ch"

//-----------------------------------------------------------------------------
/*/{Protheus.doc} AprSubst
Consulta a tabela ZE6 e retorna uma string formatada para SQL com todos
os usuários originais que um determinado substituto está cobrindo.
@type User Function
@author Wanderley M Silva
@since 14/08/2025
@version 2.0
@history 14/08/2025; Wanderley M Silva; Alterada para retornar múltiplos usuários em formato de string SQL.
@param cSubstituto, Character, Código do usuário substituto (geralmente o usuário logado).
@return cUsrList, Character, String formatada para cláusula IN (ex: "'USR01','USR02'") ou string vazia.
/*/
//-----------------------------------------------------------------------------
User Function AprSubst(cSubstituto)
	//--- Declaração de Variáveis ---
	Local cUsrList       As Character
	Local cQuery         As Character
	Local aResultado     As Array
	Local cDataHoje      As Character
	Local i              As Number
	//--- Inicialização de Variáveis ---
	cUsrList := ""
	cQuery         := ""
	aResultado     := {}
	cDataHoje      := DToS(dDataBase)
	i              := 0
	
	// Validação do parâmetro de entrada
	If Empty(cSubstituto)
		Return ""
	EndIf

	// Monta a query para buscar TODOS os usuários originais
	cQuery := " SELECT ZE6_USER "
	cQuery += "  FROM " + RetSqlName("ZE6")
	cQuery += " WHERE ZE6_NEWUSR = '" + cSubstituto + "' "
	cQuery += "   AND ZE6_ATIVO = 'S' "
	cQuery += "   AND '" + cDataHoje + "' BETWEEN ZE6_DATINI AND ZE6_DATFIM "
	cQuery += "   AND D_E_L_E_T_ = ' ' "

	// Executa a query
	TCSqlToArr(ChangeQuery(cQuery), @aResultado)
	
	// Se encontrou resultados, formata a string de retorno
	If !Empty(aResultado)
		For i := 1 to Len(aResultado)
			// Concatena os resultados no formato "'CODIGO',"
			cUsrList += "'" + AllTrim(aResultado[i, 1]) + "',"
		Next i
		
		// Remove a última vírgula desnecessária
		cUsrList := Left(cUsrList, Len(cUsrList) - 1)
	EndIf
	
Return(cUsrList)


#Include "Protheus.ch"

//-----------------------------------------------------------------------------
/*/{Protheus.doc} GetSubst
Consulta a tabela de aprovadores substitutos (ZE6) e retorna o código
do substituto para um determinado usuário, se houver um ativo e vigente.
@type User Function
@author Wanderley M Silva
@since 14/08/2025
@version 1.0
@history 14/08/2025; Wanderley M Silva; Criação da função de busca.
@param cUsuario, Character, Código do usuário original para o qual se busca um substituto.
@return cSubstituto, Character, Código do usuário substituto ou uma string vazia se não houver um válido.
/*/
//-----------------------------------------------------------------------------
User Function GetSubst(cUsuario)
	//--- Declaração de Variáveis ---
	Local cSubstituto As Character
	Local cQuery      As Character
	Local aResultado  As Array
	Local cDataHoje   As Character
	//--- Inicialização de Variáveis ---
	cSubstituto := ""
	cQuery      := ""
	aResultado  := {}
	cDataHoje   := DToS(dDataBase)
	
	// Validação do parâmetro de entrada
	If Empty(cUsuario)
		Return ""
	EndIf

	// Monta a query para buscar o substituto válido
	cQuery := " SELECT ZE6_NEWUSR "
	cQuery += "  FROM " + RetSqlName("ZE6")
	cQuery += " WHERE ZE6_USER = '" + cUsuario + "' "
	cQuery += "   AND ZE6_ATIVO = 'S' " // Regra: Apenas substitutos ativos
	cQuery += "   AND '" + cDataHoje + "' BETWEEN ZE6_DATINI AND ZE6_DATFIM " // Regra: Data atual deve estar no período de vigência
	cQuery += "   AND D_E_L_E_T_ = ' ' "

	// Executa a query
	TCSqlToArr(ChangeQuery(cQuery), @aResultado)
	
	// Se a query encontrou um resultado, atribui à variável de retorno
	If !Empty(aResultado)
		cSubstituto := AllTrim(aResultado[1, 1])
	EndIf
	
Return cSubstituto
