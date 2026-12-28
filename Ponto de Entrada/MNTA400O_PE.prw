#include "totvs.ch"

// Identificação do ponto de entrada (título das mensagens)
#Define PE_NAME        "MNTA400O"

// Filtro padrão do browse: somente O.S. não finalizadas
#Define FILTRO_ABERTAS "TJ_TERMINO = 'N'"

// Posições do array de áreas de manutenção
#Define POS_CODIGO     1
#Define POS_DESCRICAO  2

/*/{Protheus.doc} MNTA400O
Ponto de entrada que altera o filtro padrão do browse do Retorno de O.S. (MNTA435).

Antes de abrir o browse, exibe ao usuário a lista de áreas de manutenção (STD)
da filial corrente. Se uma área for escolhida, o browse mostra apenas as O.S.
abertas dessa área; caso contrário, mantém o filtro padrão (todas as O.S.
abertas).

@type       user function
@author     Filipe Ferreira da Silva Nantes
@since      17/12/2026
@version    12.1.2410
@return     character, Expressão SQL aplicada ao browse da tabela STJ
@example
    // Chamado pelo próprio MNTA435 ao montar o browse:
    // cFiltro := ExecBlock("MNTA400O", .F., .F.)
    // -> "TJ_CODAREA = '000001' AND TJ_TERMINO = 'N'"
@obs        Em execução sem interface (job, web service) não pergunta nada e
            retorna o filtro padrão.
@see        https://tdn.totvs.com/display/public/PROT/DT+PE+MNTA400O+Alteracao+do+filtro+padrao+para+o+browse
/*/
User Function MNTA400O()

    Local aArea    := FWGetArea()
    Local cCodArea := ""
    Local cFiltro  := FILTRO_ABERTAS

    // Sem interface não há como perguntar ao usuário
    If !IsBlind()
        cCodArea := fSelArea()
    EndIf

    If !Empty(cCodArea)
        cFiltro := fFiltroArea(cCodArea)
    EndIf

    FWRestArea(aArea)

Return cFiltro

/*/{Protheus.doc} fFiltroArea
Monta o filtro do browse restrito a uma área de manutenção.

O retorno do ponto de entrada é uma expressão SQL em texto, então o valor não
pode ser passado por bind. As aspas simples são duplicadas para que o código
da área nunca altere a estrutura da expressão.

@type       static function
@author     Filipe Ferreira da Silva Nantes
@since      17/12/2026
@param      cCodArea, character, Código da área de manutenção (TD_CODAREA)
@return     character, Expressão SQL com a área e o filtro padrão
/*/
Static Function fFiltroArea(cCodArea)

    Local cCodSeguro := StrTran(cCodArea, "'", "''")

Return "TJ_CODAREA = '" + cCodSeguro + "' AND " + FILTRO_ABERTAS

/*/{Protheus.doc} fSelArea
Exibe a tela de seleção da área de manutenção.

Confirmar (botão ou duplo clique) devolve a área da linha posicionada.
Fechar pelo botão "Todas as áreas" ou pela tecla Esc devolve vazio, ou seja,
sem filtro por área.

@type       static function
@author     Filipe Ferreira da Silva Nantes
@since      17/12/2026
@return     character, Código da área escolhida ou vazio para todas as áreas
/*/
Static Function fSelArea()

    Local aAreas    := fGetAreas()
    Local cCodArea  := ""
    Local oModal    := Nil
    Local oBrowse   := Nil
    Local bConfirma := Nil

    If Empty(aAreas)
        FWAlertWarning("Nenhuma área de manutenção cadastrada para esta filial.", PE_NAME)
        Return cCodArea
    EndIf

    oModal := FWDialogModal():New()
    oModal:SetTitle("Área de atuação")
    oModal:SetSubTitle("Selecione a área para filtrar as ordens de serviço")
    oModal:SetSize(220, 300)
    oModal:SetEscClose(.T.)
    oModal:CreateDialog()
    oModal:CreateFormBar()

    oBrowse := fCriaBrowse(oModal:GetPanelMain(), aAreas)

    // Mesma ação para o botão Confirmar e para o duplo clique
    bConfirma := {|| cCodArea := fAreaPosic(oBrowse, aAreas), oModal:DeActivate()}

    oBrowse:SetDoubleClick(bConfirma)
    oBrowse:Activate()

    oModal:AddOkButton(bConfirma, "Confirmar")
    oModal:AddCloseButton({|| oModal:DeActivate()}, "Todas as áreas")
    oModal:Activate()

Return cCodArea

/*/{Protheus.doc} fCriaBrowse
Cria o browse em array com as colunas Código e Descrição das áreas.

O browse é devolvido sem ativar, para que quem chama configure as ações
antes do Activate().

@type       static function
@author     Filipe Ferreira da Silva Nantes
@since      17/12/2026
@param      oOwner, object, Painel onde o browse será criado
@param      aAreas, array, Áreas de manutenção no formato {código, descrição}
@return     object, Instância de FWBrowse ainda não ativada
/*/
Static Function fCriaBrowse(oOwner, aAreas)

    Local oBrowse := FWBrowse():New(oOwner)

    oBrowse:SetDataArray()
    oBrowse:SetArray(aAreas)
    oBrowse:DisableConfig()
    oBrowse:DisableReport()

    oBrowse:SetColumns({;
        fNovaColuna("Código",    {|| aAreas[oBrowse:At()][POS_CODIGO]},    TamSX3("TD_CODAREA")[1]),;
        fNovaColuna("Descrição", {|| aAreas[oBrowse:At()][POS_DESCRICAO]}, TamSX3("TD_NOME")[1])   ;
    })

Return oBrowse

/*/{Protheus.doc} fNovaColuna
Cria uma coluna de FWBrowse.

@type       static function
@author     Filipe Ferreira da Silva Nantes
@since      17/12/2026
@param      cTitulo, character, Título da coluna
@param      bDado, codeblock, Bloco que devolve o valor da linha posicionada
@param      nTamanho, numeric, Largura da coluna
@return     object, Instância de FWBrwColumn
/*/
Static Function fNovaColuna(cTitulo, bDado, nTamanho)

    Local oColuna := FWBrwColumn():New()

    oColuna:SetTitle(cTitulo)
    oColuna:SetData(bDado)
    oColuna:SetSize(nTamanho)

Return oColuna

/*/{Protheus.doc} fAreaPosic
Devolve o código da área na linha posicionada do browse.

@type       static function
@author     Filipe Ferreira da Silva Nantes
@since      17/12/2026
@param      oBrowse, object, Browse de seleção das áreas
@param      aAreas, array, Áreas de manutenção no formato {código, descrição}
@return     character, Código da área ou vazio se não houver linha válida
/*/
Static Function fAreaPosic(oBrowse, aAreas)

    Local nLinha   := oBrowse:At()
    Local cCodArea := ""

    If nLinha > 0 .And. nLinha <= Len(aAreas)
        cCodArea := aAreas[nLinha][POS_CODIGO]
    EndIf

Return cCodArea

/*/{Protheus.doc} fGetAreas
Consulta as áreas de manutenção (STD) da filial corrente, ordenadas pela
descrição.

A filial é passada por bind com FWExecStatement, conforme a regra CA2051 do
SonarQube TOTVS.

@type       static function
@author     Filipe Ferreira da Silva Nantes
@since      17/12/2026
@return     array, Áreas no formato {código, descrição}; vazio se não houver
/*/
Static Function fGetAreas()

    Local aAreas    := {}
    Local cQuery    := ""
    Local cAliasQry := ""
    Local oStmt     := Nil

    cQuery := " SELECT STD.TD_CODAREA, STD.TD_NOME "
    cQuery += " FROM " + RetSqlName("STD") + " STD "
    cQuery += " WHERE STD.TD_FILIAL = ? "
    cQuery += " AND STD.D_E_L_E_T_ = ' ' "
    cQuery += " ORDER BY STD.TD_NOME "

    oStmt := FWExecStatement():New(ChangeQuery(cQuery))
    oStmt:SetString(1, FWxFilial("STD"))

    cAliasQry := oStmt:OpenAlias()
    oStmt:Destroy()

    While !(cAliasQry)->(Eof())
        AAdd(aAreas, {(cAliasQry)->TD_CODAREA, AllTrim((cAliasQry)->TD_NOME)})
        (cAliasQry)->(DbSkip())
    EndDo

    (cAliasQry)->(DbCloseArea())

Return aAreas
