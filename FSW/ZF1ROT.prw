#INCLUDE 'FWMVCDEF.CH'
#INCLUDE 'TOTVS.CH'
#Include "Protheus.ch"
#Include "TopConn.ch"
//------------------------------------------------------------------
/*/{Protheus.doc} ZF1ROT
			Cadastro Amarrações Inteligentes CAOA         
@author 	Wanderley M Silva
@since 		10/12/2025
@version 	1.0
@type 		User function
/*/
//-------------------------------------------------------------------
User Function ZF1ROT()
	Local oBrowse as object

	//CriaÃ§Ã£o do objeoto Browse
	oBrowse := FWMBrowse():New()

	//Seta o Alias Browse
	oBrowse:SetAlias('ZF1')
	oBrowse:SetMenuDef("ZF1ROT")

	//Seta a descriÃ§Ã£o do Browse
	oBrowse:SetDescription('Cadastro Amarrações Inteligentes')

	//Ativa o Browse
	oBrowse:Activate()

Return()
//-------------------------------------------------------------------
/*/{Protheus.doc} MenuDef
Cadastro Amarrações Inteligentes CAOA - Menu Funcional
@author Wanderley M Silva
@since 	10/12/2025
/*/
//-------------------------------------------------------------------
Static Function MenuDef()
	Local aRotina as array

	aRotina := {}

	ADD OPTION aRotina TITLE 'Pesquisar'	ACTION 'PesqBrw'				OPERATION 1 ACCESS 0
	ADD OPTION aRotina TITLE 'Visualizar'	ACTION 'VIEWDEF.ZF1ROT'		OPERATION 2 ACCESS 0
	ADD OPTION aRotina TITLE 'Incluir'		ACTION 'VIEWDEF.ZF1ROT'		OPERATION 3 ACCESS 0
	ADD OPTION aRotina TITLE 'Alterar'		ACTION 'VIEWDEF.ZF1ROT'		OPERATION 4 ACCESS 0
	ADD OPTION aRotina TITLE 'Excluir'		ACTION 'VIEWDEF.ZF1ROT'		OPERATION 5 ACCESS 0

Return aRotina
//-------------------------------------------------------------------
/*/{Protheus.doc} ModelDef
Cadastro Amarrações Inteligentes CAOA - Modelo de Dados
@author Wanderley M Silva
@since 	10/12/2025
/*/
//-------------------------------------------------------------------
Static Function ModelDef()
	// Cria a estrutura a ser usada no Modelo de Dados
	Local oStruZF1 	as object
	Local oModel 	as object

	Local cCampoCod  := "ZF1_COD"

	oStruZF1 	:= FWFormStruct( 1, 'ZF1', /*bAvalCampo*/,/*lViewUsado*/ )

	oStruZF1:SetProperty(cCampoCod, MODEL_FIELD_INIT, {|| GetProxZF1(cCampoCod) })

	oStruZF1:SetProperty(cCampoCod, MODEL_FIELD_WHEN, {|| .F. })

	oStruZF1:SetProperty("ZF1_BCOFAV", MODEL_FIELD_VALID, { | oMdl,cField,xValue,xOldValue| ValidBcoFav( oMdl,cField,xValue,xOldValue ) } ) // { |oMdl| ValidBcoFav( oMdl:GetValue("ZF1MASTER","ZF1_BCOFAV") ) })

	// Cria o objeto do Modelo de Dados
	oModel 		:= MPFormModel():New('M0101301',/*bPreValidacao*/, {|oModel| ValidaCodigo(oModel)}/*bPosValidacao*/, /*bCommit*/, /*bCancel*/ )

	// Adiciona ao modelo uma estrutura de formulÃ¡rio de ediÃ§Ã£o por campo
	oModel:AddFields( 'ZF1MASTER', /*cOwner*/, oStruZF1, /*bPreValidacao*/, /*bPosValidacao*/, /*bCarga*/ )

	//Chave Primaria
	oModel:SetPrimaryKey( {'ZF1_FILIAL','ZF1_COD'})

	// Adiciona a descricao do Modelo de Dados
	oModel:SetDescription( 'Cadastro Amarrações Inteligentes' )

	// Adiciona a descricao do Componente do Modelo de Dados
	oModel:GetModel( 'ZF1MASTER' ):SetDescription( 'Cadastro Amarrações Inteligentes' )

	//oModel:SetUniqueLine(.T.)

Return oModel
//-------------------------------------------------------------------
/*/{Protheus.doc} ViewDef
Cadastro Amarrações Inteligentes CAOA - Interface com usuÃ¡rio
@author 	Wanderley M Silva
@since 		10/12/2025
@version 	12.1.33
/*/
//-------------------------------------------------------------------
Static Function ViewDef()

	// Cria um objeto de Modelo de Dados baseado no ModelDef do fonte informado
	Local oModel  	as object
	// Cria a estrutura a ser usada na View
	Local oStruZF1 	as object
	Local oView 	as object

	oModel   := FWLoadModel( 'ZF1ROT' )
	oStruZF1 := FWFormStruct( 2, 'ZF1', /*bAvalCampo*/)

	// Cria o objeto de View
	oView := FWFormView():New()

	// Define qual o Modelo de dados serÃ¡ utilizado
	oView:SetModel( oModel )

	//Adiciona no nosso View um controle do tipo FormFields(antiga enchoice)
	oView:AddField( 'VIEW_ZF1', oStruZF1, 'ZF1MASTER' )

	// Criar um "box" horizontal para receber algum elemento da view
	oView:CreateHorizontalBox( 'SUPERIOR' , 100 )

	// Relaciona o ID da View com o "box" para exibicao
	oView:SetOwnerView( 'VIEW_ZF1', 'SUPERIOR' )

	//Indica se a janela deve ser fechada ao final da operaÃ§Ã£o. Se ele retornar .T. (verdadeiro) fecha a janela
	oView:bCloseOnOK := {|| .F.}

Return oView

/*
	Rotina de validação de dados (Pós-Validação do Modelo)
*/
Static Function ValidaCodigo(oModel)

	Local oModelZF1   := oModel:GetModel('ZF1MASTER')
	Local cCodigo     := oModelZF1:GetValue("ZF1_COD")
	// Captura os valores de Segmento e Prioridade para validação
	Local cSegto      := oModelZF1:GetValue("ZF1_SEGTO")
	Local cPriori     := Alltrim(STR(oModelZF1:GetValue("ZF1_PRIORI")))

	Local nOpc        := oModel:GetOperation()
	Local lRet        := .T.
	Local cQuery      := ""
	Local cAliasCheck := GetNextAlias()

	// --- 1. Validação de Segmento x Prioridade (Nova) ---
	// Só valida se o passo anterior passou e se os campos tem conteúdo
	If (nOpc == 3 .or. nOpc == 4) .And. !Empty(cSegto) .And. !Empty(cPriori)

		// Monta a Query: Procura se existe OUTRO registro com mesmo Segmento e Prioridade
		cQuery := "SELECT ZF1_COD FROM " + RetSqlName("ZF1")
		cQuery += " WHERE ZF1_FILIAL = '" + xFilial("ZF1") + "'"
		cQuery += " AND ZF1_SEGTO = '" + cSegto + "'"
		cQuery += " AND ZF1_PRIORI = " + cPriori + " "
		// A linha abaixo garante que, na alteração, ele não bloqueie o próprio registro que está sendo editado
		cQuery += " AND ZF1_COD <> '" + cCodigo + "'"
		cQuery += " AND D_E_L_E_T_ = ' ' "

		// Executa a consulta
		cQuery:= ChangeQuery(cQuery)

		cAliasCheck := MPSysOpenQuery(cQuery)

		If (cAliasCheck)->(!Eof())
			// Se entrou aqui, encontrou duplicidade
			Help(, , "ZF1_PRIORI", , "O Segmento [" + AllTrim(cSegto) + "] já possui a prioridade [" + AllTrim(cPriori) + "] vinculada. "+;
                 "Não é permitido repetir a mesma prioridade dentro do mesmo segmento.", 1, 0, , , , , ,{"Informe uma prioridade diferente."})

			lRet := .F.
		EndIf

		(cAliasCheck)->(DbCloseArea())
	EndIf

Return lRet


//-------------------------------------------------------------------
/*/{Protheus.doc} GetProxZF1
Busca o próximo código disponível baseado no último registro gravado.
Usa Query para performance e Soma1 para incremento alfanumérico.
/*/
//-------------------------------------------------------------------
Static Function GetProxZF1(cCampo)
	Local cQuery    := ""
	Local cAliasQry := GetNextAlias()
	Local cProxCod  := ""
	Local nTam      := GetSx3Cache(cCampo, "X3_TAMANHO") // Pega o tamanho do campo no SX3

	// Monta a query para pegar o maior código existente na filial atual
	cQuery := "SELECT MAX(" + cCampo + ") AS ULTCOD "
	cQuery += " FROM " + RetSqlName("ZF1")
	cQuery += " WHERE D_E_L_E_T_ = ' ' "

	// Se a tabela for compartilhada, remova o filtro de filial abaixo
	If !Empty(xFilial("ZF1"))
		cQuery += " AND ZF1_FILIAL = '" + xFilial("ZF1") + "' "
	EndIf

	TCQUERY cQuery NEW ALIAS (cAliasQry)

	If (cAliasQry)->(!Eof()) .And. !Empty((cAliasQry)->ULTCOD)
		// Se achou um código, soma 1 (Ex: 000001 -> 000002)
		cProxCod := Soma1((cAliasQry)->ULTCOD)
	Else
		// Se a tabela está vazia, inicia com 1 preenchido com zeros à esquerda
		cProxCod := StrZero(1, nTam)
	EndIf

	(cAliasQry)->(DbCloseArea())

Return cProxCod


/*---------------------------------------------------------------------*
  Validação do campo ZF1_BCOFAV
  Regras: 
  1. Aceita "*"
  3. Aceita "O" (Letra O maiúscula)
  4. Aceita Números (000 a 999)
 *---------------------------------------------------------------------*/
Static Function ValidBcoFav(oMdl,cField,xValue,xOldValue)

    Local lRet      := .T.
    Local nI        := 0
    Local cChar     := ""
    
    // Remove espaços em branco das pontas
    cValor := AllTrim(xValue)

    // 1. Se for vazio, é falso
    If Empty(cValor)
        lRet := .F.
    EndIf

    // 2. e 3. Verifica caracteres especiais permitidos (* ou O)
    // Nota: "O" deve ser maiusculo. Se quiser aceitar minusculo, use Upper(cValor)
    If lRet
        If cValor == "*" .Or. cValor == "O"
            Return .T.
        EndIf

        // 4. Verifica se é numérico (000 a 999)
        // Primeiro verifica se contem apenas digitos
        For nI := 1 To Len(cValor)
            cChar := SubStr(cValor, nI, 1)
            // Se encontrar algo que não é número (0-9), invalida
            If !(cChar >= "0" .And. cChar <= "9")
                lRet := .F.
                Exit
            EndIf
        Next

        // Se passou no teste de digitos, valida o range (embora o tamanho do campo ja limite)
        If lRet
            If Val(cValor) < 0 .Or. Val(cValor) > 999
                lRet := .F.
            EndIf
        EndIf
    EndIf
    // Se falhou em alguma validação, exibe o Help
    If !lRet

        oMdl:GetModel():SetErrorMessage(oMdl:GetId(),cField,oMdl:GetModel():GetId(),cField,cField,;
        "O campo aceita apenas:" + chr(13)+chr(10) +;
              "- Números de 000 a 999" + chr(13)+chr(10) +;
              "- Caractere '*' (Todos os bancos)" + chr(13)+chr(10) +;
              "- Caractere 'O' (Outros bancos exceto o pagador)" )
    EndIf

Return lRet
