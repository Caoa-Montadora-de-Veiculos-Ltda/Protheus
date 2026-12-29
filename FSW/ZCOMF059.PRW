#Include "Protheus.ch"
#Include "TopConn.ch"

/*/{Protheus.doc} ZCOMF059
Gerenciamento de anexos do Pedido de Compra usando Banco de Conhecimento
@type function
@author Patini   | CAOA
@since 15/12/2025
@version 1.0

CAMPOS CUSTOMIZADOS:
- C7_XANEXO (Caractere 3) - Indica se o pedido possui anexos vinculados
  * "Sim" = Pedido com anexos
  * "Não" = Pedido sem anexos
  * Atualizado automaticamente

PARÂMETROS:
- MV_DIRDOC (Caractere) - Diretório onde serão armazenados os arquivos anexados
  * Exemplo: \dirdoc\ ou \system\knowledge\
  * Diretório deve existir no servidor e ter permissão de leitura/escrita

TABELAS UTILIZADAS:
- SC7 - Pedidos de Compra
- ACB - Objetos do Banco de Conhecimento
- AC9 - Relacionamento Entidade x Objeto

FUNCIONALIDADES:
- Gerenciar anexos usando tela padrão do Protheus (MsDocument)
- Atualização automática do campo C7_XANEXO
/*/
User Function ZCOMF059()
    Local cNumPed := SC7->C7_NUM
    // Importante: no browse pode haver várias filiais. Use a filial do REGISTRO selecionado, não a filial logada.
    Local cFilSC7 := SC7->C7_FILIAL
    
    // Posiciona no primeiro item do pedido para usar o MsDocument
    DbSelectArea("SC7")
    SC7->(DbSetOrder(1)) // C7_FILIAL + C7_NUM + C7_ITEM + C7_SEQUEN
    SC7->(DbSeek(xFilial("SC7") + cNumPed))
    
    // Chama a função padrão do Protheus para gerenciar documentos/anexos
    // Esta função permite: incluir, visualizar, baixar e excluir anexos
    MsDocument("SC7", SC7->(Recno()), 4)

    // Garante que o KB já esteja atualizado no cache (inclusão/exclusão em MsDocument)
    TCRefresh(RetSqlName("AC9"))
    TCRefresh(RetSqlName("ACB"))
    Sleep(200)
    
    // === ATUALIZAÇÃO AUTOMÁTICA DO FLAG (igual MTA094RO_PE) ===
    
    // Atualiza TODOS os itens do pedido com o flag correto
    CAO59ATUANX(cFilSC7, cNumPed)
    
    // Força refresh da tabela SC7
    TCRefresh(RetSqlName("SC7"))
    Sleep(100)
    
    // Reposiciona no pedido
    DbSelectArea("SC7")
    SC7->(DbSetOrder(1))
    SC7->(DbSeek(xFilial("SC7") + cNumPed))
    
    // Força refresh do browse
    CAORefBrw()
    ProcessMessages()
    
    // === FIM: ATUALIZAÇÃO AUTOMÁTICA DO FLAG ===

Return

/*/{Protheus.doc} CAO59ATUANX
Atualiza campo C7_XANEXO para TODOS os itens do pedido (igual MT94ATUANX)
@type Static function
@author CAOA- Patini
@since 18/12/2025
@version 1.0
@param cFilSC7, character, Filial do pedido
@param cNumPed, character, Número do pedido
/*/
Static Function CAO59ATUANX(cFilSC7, cNumPed)
    Local aArea    := GetArea()
    Local aAreaSC7 := SC7->(GetArea())
    
    DbSelectArea("SC7")
    SC7->(DbSetOrder(1)) // C7_FILIAL + C7_NUM
    SC7->(DbSeek(cFilSC7 + cNumPed))
    
    // Percorre TODOS os itens do pedido
    While SC7->(!Eof()) .And. SC7->C7_FILIAL == cFilSC7 .And. SC7->C7_NUM == cNumPed
        // Atualiza cada item
        CAO59SETANX(cFilSC7, cNumPed)
        SC7->(DbSkip())
    EndDo
    
    RestArea(aAreaSC7)
    RestArea(aArea)
Return

/*/{Protheus.doc} CAO59SETANX
Atualiza campo C7_XANEXO no item atual da SC7 (igual MT94SETANX)
@type Static function
@author CAOA- Patini
@since 18/12/2025
@version 1.0
@param cFilSC7, character, Filial do pedido
@param cNumPed, character, Número do pedido
/*/
Static Function CAO59SETANX(cFilSC7, cNumPed)
    Local lTemAnexo := .F.
    Local cValor    := "Não"
    
    // Verifica se está posicionado na SC7
    If SC7->(Eof()) .Or. SC7->(Bof())
        Return
    EndIf
    
    // Verifica se o campo existe
    If SC7->(FieldPos("C7_XANEXO")) == 0
        Return
    EndIf
    
    // Verifica se o pedido tem anexos
    lTemAnexo := CAO59CHKANX(cFilSC7, cNumPed)
    
    // Define valor: "Sim" ou "Não"
    cValor := IIf(lTemAnexo, "Sim", "Não")
    
    // Atualiza o campo apenas se conseguir lock
    If RecLock("SC7", .F.)
        SC7->C7_XANEXO := cValor
        SC7->(MsUnlock())
    EndIf
Return

/*/{Protheus.doc} CAO59CHKANX
Verifica se o pedido possui anexos (igual MT94CHKANX)
@type Static function
@author CAOA- Patini
@since 18/12/2025
@version 1.0
@param cFilSC7, character, Filial do pedido
@param cNumPed, character, Número do pedido
@return logical, .T. se tem anexo, .F. se não tem
/*/
Static Function CAO59CHKANX(cFilSC7, cNumPed)
    Local lTemAnexo := .F.
    Local cQuery    := ""
    Local cAliasQry := GetNextAlias()
    Local nTotal    := 0
    Local cChave    := ""
    Local nTamPed   := 0
    
    // Monta chave FILIAL(da entidade) + PEDIDO com o tamanho real do dicionário
    // (não usar filial logada: o browse pode estar mostrando várias filiais)
    nTamPed := TamSx3("C7_NUM")[1]
    cChave  := cFilSC7 + PadL(AllTrim(cNumPed), nTamPed, "0")
    
    // Busca anexos vinculados ao pedido por FILIAL+PEDIDO
    // Faz exato (=) e por prefixo (LIKE chave%) para cobrir variações do AC9_CODENT (sem gerar falso positivo).
    cQuery := " SELECT COUNT(*) AS TOTAL "
    cQuery += " FROM " + RetSqlName("AC9") + " AC9 "
    // AC9_FILENT = filial da entidade (SC7) do registro
    // Não filtrar por AC9_FILIAL (KB) para funcionar independente da filial logada / empresa do KB.
    cQuery += " WHERE AC9.AC9_FILENT = '" + cFilSC7 + "' "
    cQuery += "   AND AC9.AC9_ENTIDA = 'SC7' "
    cQuery += "   AND AC9.AC9_CODENT LIKE '" + cChave + "%' "
    cQuery += "   AND AC9.D_E_L_E_T_ = ' ' "
    
    cQuery := ChangeQuery(cQuery)
    
    If Select(cAliasQry) > 0
        (cAliasQry)->(DbCloseArea())
    EndIf
    
    DbUseArea(.T., "TOPCONN", TcGenQry(,,cQuery), cAliasQry, .F., .T.)
    
    nTotal := (cAliasQry)->TOTAL
    
    If nTotal > 0
        lTemAnexo := .T.
    EndIf
    
    (cAliasQry)->(DbCloseArea())
    
Return lTemAnexo

/*/{Protheus.doc} CAORefBrw
Força refresh do browse de múltiplas formas
@type Static function
@author Patini   | CAOA
@since 18/12/2025
@version 1.0
/*/
Static Function CAORefBrw()
    Local oWnd := GetWndDefault()
    Local nRecnoAtual := SC7->(Recno())
    Local nRecnoAnt := 0
    Local nRecnoProx := 0
    
    // Técnica 1: Movimento forçado no browse para reler dados
    DbSelectArea("SC7")
    nRecnoAnt := nRecnoAtual
    
    // Move para o próximo registro
    SC7->(DbSkip())
    nRecnoProx := SC7->(Recno())
    
    // Volta para o registro original
    SC7->(DbGoTo(nRecnoAtual))
    
    // Move novamente (força releitura)
    If nRecnoProx != nRecnoAtual
        SC7->(DbGoTo(nRecnoProx))
        SC7->(DbGoTo(nRecnoAtual))
    Else
        SC7->(DbSkip(-1))
        SC7->(DbGoTo(nRecnoAtual))
    EndIf
    
    // Técnica 2: Tenta refresh do browse padrão
    If Type("oBrowse") == "O"
        oBrowse:Refresh(.T.)
        oBrowse:Refresh()
        
        // Se for FWMBrowse
        If ValType(oBrowse:ClassName) == "C" .And. "FWMBROWSE" $ Upper(oBrowse:ClassName())
            oBrowse:UpdateBrowse(.T.)
            oBrowse:Refresh(.T.)
        EndIf
    EndIf
    
    // Técnica 3: Tenta refresh do GetDados
    If Type("oGetDad") == "O"
        oGetDad:oBrowse:Refresh()
        oGetDad:Refresh()
    EndIf
    
    // Técnica 4: Tenta refresh do FWMBrowse
    If Type("oMBrowse") == "O"
        oMBrowse:Refresh(.T.)
        oMBrowse:UpdateBrowse(.T.)
        oMBrowse:Refresh()
    EndIf
    
    // Técnica 5: Tenta refresh da tela principal
    If Type("oDlg") == "O"
        oDlg:Refresh()
    EndIf
    
    // Técnica 6: Tenta refresh da janela ativa
    If oWnd != Nil
        oWnd:Refresh()
    EndIf
    
    // Técnica 7: Força repaint da tela
    SysRefresh()
    
    // Técnica 8: Simula tecla de seta para forçar refresh visual
    // Isso força o browse a redesenhar
    SC7->(DbGoTo(nRecnoAtual))

Return

/*/{Protheus.doc} CAOForceVisualRefresh
Força atualização visual do browse simulando movimento
@type Static function
@author Patini   | CAOA
@since 18/12/2025
@version 1.0
/*/
Static Function CAOForceVisualRefresh()
    Local nRecAtual := SC7->(Recno())
    
    // Simula movimento no browse para forçar redesenho
    If Type("oBrowse") == "O"
        // Salva posição atual
        SC7->(DbGoTo(nRecAtual))
        
        // Simula seta para baixo
        SC7->(DbSkip())
        ProcessMessages()
        
        // Volta para posição original
        SC7->(DbGoTo(nRecAtual))
        ProcessMessages()
        
        // Força refresh final
        oBrowse:Refresh()
        ProcessMessages()
    EndIf
    
Return

/*/{Protheus.doc} CAOTimerRefresh
Agenda refresh com timer para garantir atualização visual
@type Static function
@author Patini   | CAOA
@since 18/12/2025
@version 1.0
@param cNumPed, character, Número do pedido
/*/
Static Function CAOTimerRefresh(cNumPed)
    Local oTimer
    
    // Cria timer para executar refresh após 300ms
    oTimer := TTimer():New(300, {|| CAOExecRefresh(cNumPed, @oTimer) }, GetWndDefault())
    oTimer:Activate()
    
Return

/*/{Protheus.doc} CAOExecRefresh
Executa refresh agendado pelo timer
@type Static function
@author Patini   | CAOA
@since 18/12/2025
@version 1.0
@param cNumPed, character, Número do pedido
@param oTimer, object, Objeto timer (passado por referência para desativar)
/*/
Static Function CAOExecRefresh(cNumPed, oTimer)
    
    // Desativa o timer
    If ValType(oTimer) == "O"
        oTimer:DeActivate()
    EndIf
    
    // Força refresh das tabelas
    TCRefresh(RetSqlName("SC7"))
    TCRefresh(RetSqlName("AC9"))
    TCRefresh(RetSqlName("ACB"))
    
    // Reposiciona no pedido
    DbSelectArea("SC7")
    SC7->(DbSetOrder(1))
    SC7->(DbSeek(xFilial("SC7") + cNumPed))
    
    // Força refresh do browse
    If Type("oBrowse") == "O"
        oBrowse:Refresh(.T.)
        oBrowse:Refresh()
        ProcessMessages()
    EndIf
    
    // Força refresh da janela
    If Type("oDlg") == "O"
        oDlg:Refresh()
    EndIf
    
    SysRefresh()
    
Return

/*/{Protheus.doc} CAO59VANX
Função para inicializador padrão do campo virtual C7_XANEXO
Usar no X3_RELACAO: U_CAO59VANX()
Usar no X3_INIBRW: U_CAO59VANX()
@type User function
@author CAOA- Patini
@since 18/12/2025
@version 1.0
@return character, "Sim" se tem anexo, "Não" se não tem
/*/
User Function CAO59VANX()
    Local cRetorno  := "Não"
    Local lTemAnexo := .F.
    Local cNumPed   := ""
    Local cFilSC7   := ""
    
    // Verifica se está na tabela SC7
    If Select("SC7") == 0 .Or. SC7->(Eof()) .Or. SC7->(Bof())
        Return "Não"
    EndIf
    
    // Captura dados do registro
    cNumPed := SC7->C7_NUM
    cFilSC7 := SC7->C7_FILIAL
    
    // Verifica se tem anexos
    lTemAnexo := CAO59CHKANX(cFilSC7, cNumPed)
    
    // Retorna "Sim" ou "Não"
    cRetorno := IIf(lTemAnexo, "Sim", "Não")
    
Return cRetorno

/*/{Protheus.doc} CAOCHKAX
Verifica se o pedido possui anexos (MANTIDA PARA COMPATIBILIDADE)
Usa a nova função CAO59CHKANX internamente
@type function
@author Patini   | CAOA
@since 16/12/2025
@version 1.0
@param cNumPed, character, Número do pedido (opcional, usa SC7 posicionado se não informado)
@return logical, .T. se tem anexo, .F. se não tem
/*/
User Function CAOCHKAX(cNumPed)
    Local cFilSC7 := xFilial("SC7")
    
    Default cNumPed := SC7->C7_NUM
    
    // Usa a nova função padronizada
Return CAO59CHKANX(cFilSC7, cNumPed)
