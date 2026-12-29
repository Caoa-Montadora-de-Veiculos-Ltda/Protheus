#Include "Protheus.ch"
#Include "FWMVCDef.ch"

//-----------------------------------------------------------------------------
/*/{Protheus.doc} C121VCPO
Ponto de Entrada para manipular a estrutura da View da CNTA121.
Utilizado para definir valores iniciais (padrão) para os campos do requisitante
na INCLUSÃO de uma nova medição.
@type User Function
@author Wanderley M Silva
@since 06/10/2025
@version 1.0
@history 06/10/2025; Wanderley M Silva; Criação da rotina para preenchimento de campos customizados na CND.
@return Nil, a função não possui retorno.
/*/
//-----------------------------------------------------------------------------
User Function C121VCPO()
	//--- Declaração de Variáveis ---
	Local oStruCND	As Object
	Local oView		As Object
	Local oModel	As Object
	Local nBotao	As Numeric
	//--- Inicialização de Variáveis ---
	oStruCND := PARAMIXB[1]
	oView    := PARAMIXB[4]
	oModel   := oView:GetModel()

	// A lógica só deve ser executada ao INCLUIR um novo registro
	If oModel:GetOperation() == MODEL_OPERATION_INSERT
	
		// Define o VALOR INICIAL para cada campo customizado.
		// A função _GetUserInfo será chamada para cada campo no momento da abertura da tela.
		oStruCND:SetProperty("CND_XCODRE", MODEL_FIELD_INIT, {|| _GetUserInfo("CND_XCODRE") })
		oStruCND:SetProperty("CND_XREQUI", MODEL_FIELD_INIT, {|| _GetUserInfo("CND_XREQUI") })
		oStruCND:SetProperty("CND_XREQFO", MODEL_FIELD_INIT, {|| _GetUserInfo("CND_XREQFO") })
		oStruCND:SetProperty("CND_XMAILR", MODEL_FIELD_INIT, {|| _GetUserInfo("CND_XMAILR") })
		
	Endif

	//Id 573 - Troca função do botão de aprovação
	If !(oModel:GetOperation() == MODEL_OPERATION_INSERT .Or. oModel:GetOperation() == MODEL_OPERATION_UPDATE)
		If ValType(oView:aUserButtons) == "A" .And. Len(oView:aUserButtons) > 0
			For nBotao := 1 To Len(oView:aUserButtons)
				If "LOG DE APROVACAO" == FwNoAccent(Upper(oView:aUserButtons[nBotao][1]))
					oView:aUserButtons[nBotao][3] := {|| U_F0157301("CND", CND->(RECNO()), 2, "IM", .F.)}
					Exit
				EndIf
			Next nBotao
		Else //adiciona caso não encontre o botão para substituir
			oView:AddUserButton("Log de Aprovação",'BUDGET', {|| U_F0157301("CND", CND->(RECNO()), 2, "IM", .F.)})
		EndIf
	EndIf

	//Id 124 - Habilita pesquisa (GridSeek) no grid de itens da medicao (CNE)
	If FindFunction("U_F0112403")
		U_F0112403(PARAMIXB)
	EndIf

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} TrgUsrCT
Utilizado para definir valores para os campos do requisitante via gatilho do campo CND_CONTRA. 
@type Static Function
@author Wanderley M Silva
@since 06/10/2025
@version 1.3
@history 06/10/2025; Wanderley M Silva; Padronização completa e melhoria na busca do nome do usuário.
@param cCampo, Character, Nome do campo customizado a ser retornado (ex: "CND_XCODRE").
@return cRet, Character, Conteúdo do campo solicitado.
/*/
//-----------------------------------------------------------------------------

User Function TrgUsrCT(cCampo)
Local cRet

cRet := _GetUserInfo(cCampo)

Return(cRet)

//-----------------------------------------------------------------------------
/*/{Protheus.doc} _GetUserInfo
[FUNÇÃO INTERNA] Busca informações do usuário logado em fontes padrão e
customizadas (SAI) para preenchimento automático em PEs.
Utiliza variáveis estáticas para otimização, realizando a busca no banco
de dados apenas uma vez por execução da rotina principal.
@type Static Function
@author Wanderley M Silva
@since 06/10/2025
@version 1.3
@history 06/10/2025; Wanderley M Silva; Padronização completa e melhoria na busca do nome do usuário.
@param cCampo, Character, Nome do campo customizado a ser retornado (ex: "CND_XCODRE").
@return cInfo, Character, Conteúdo do campo solicitado.
/*/
//-----------------------------------------------------------------------------
Static Function _GetUserInfo(cCampo)
	//--- Declaração de Variáveis Estáticas (mantêm o valor entre chamadas) ---
	Local s_cCodUser  As Character
	Local s_cNomeUser As Character
	Local s_cFoneUser As Character
	Local s_cMailUser As Character
	Local s_lJaBuscou As Logical
	//--- Declaração de Variáveis Locais ---
	Local cInfo As Character
	Local aArea As Array
	//--- Inicialização de Variáveis Locais ---
	cInfo := ""
	aArea := {}

	// A inicialização das estáticas é feita dentro do bloco IF abaixo

	// Otimização para evitar múltiplas buscas no banco
	//IF !s_lJaBuscou
		s_lJaBuscou := .T.
		
		// Inicializa as variáveis
		s_cCodUser  := RetCodUsr()
		s_cNomeUser := UsrRetName(s_cCodUser) // <-- MELHORIA: Usar UsrRetName é mais robusto
		s_cFoneUser := ""
		s_cMailUser := ""

		aArea := FWGetArea() // Salva o contexto atual

		DbSelectArea("SAI")
		SAI->(DbSetOrder(2)) // Ordem: AI_FILIAL + AI_USER
		If SAI->(DbSeek(FWxFilial("SAI") + s_cCodUser))
			s_cFoneUser := AllTrim(SAI->AI_XRECFON)
			s_cMailUser := AllTrim(SAI->AI_XMAILRE)
		Endif

		FWRestArea(aArea) // Restaura o contexto
	//ENDIF

	// Retorna a informação solicitada com base no cache
	DO CASE
		CASE Upper(cCampo) == "CND_XCODRE"
			cInfo := s_cCodUser
		CASE Upper(cCampo) == "CND_XREQUI"
			cInfo := s_cNomeUser
		CASE Upper(cCampo) == "CND_XREQFO"
			cInfo := s_cFoneUser
		CASE Upper(cCampo) == "CND_XMAILR"
			cInfo := s_cMailUser
	ENDCASE

Return cInfo
