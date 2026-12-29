//Bibliotecas
#Include "Totvs.ch"
#Include "FWMVCDef.ch"
#Include "TOPCONN.CH"

/*/{Protheus.doc} CAEICM01
Monta a tela com a marcação de dados
@author Luciano Garcia
@since 29/01/2025  
@version 1.0
@type function
/*/  
User Function CAEICM01()
 
    Local aArea         := GetArea()
    Local aCampos := {}
    Local oTempTable := Nil
    Local aColunas := {}
    Local cFontPad    := 'Tahoma'
    Local oFontGrid   := TFont():New(cFontPad,,-14)
    //Janela e componentes
    Private oDlgMark
    Private oPanGrid
    Private oMarkBrowse
    Private cAliasTmp := GetNextAlias()
    Private aRotina   := MenuDef()
    //Tamanho da janela
    Private aTamanho := MsAdvSize()
    Private nJanLarg := aTamanho[5]
    Private nJanAltu := aTamanho[6]

    //Adiciona as colunas que serão criadas na temporária
    aAdd(aCampos, { 'OK'       , 'C', 2 , 0}) //Flag para marcação
    aAdd(aCampos, {"W2_FILIAL" , 'C', FWSizeFilial(), 0})
    aAdd(aCampos, {"W2_PO_NUM" , 'C', 30, 0})
    aAdd(aCampos, {"W2_PO_DT"  , 'D', 08, 0})
    aAdd(aCampos, {"W2_FORN"   , 'C', 06, 0})
    aAdd(aCampos, {"W2_FORLOJ" , 'C', 02, 0})
    aAdd(aCampos, {"A2_NOME"   , 'C', 40, 0})
    aAdd(aCampos, {"W2_ORIGEM" , 'C', 03, 0})
    aAdd(aCampos, {"W2_DEST"   , 'C', 03, 0})
    aAdd(aCampos, {"W2_FOB_TOT", 'N', 16, 2})

    //Cria a tabela temporária
    oTempTable:= FWTemporaryTable():New(cAliasTmp)
    oTempTable:SetFields(aCampos)
    oTempTable:Create()

    //Popula a tabela temporária
    Processa({|| CAEIC01A()}, 'Processando...')

    //Adiciona as colunas que serão exibidas no FWMarkBrowse
    aColunas := CAEIC01B()

    //Criando a janela
    DEFINE MSDIALOG oDlgMark TITLE 'Aprovação - Capa de Purchase Order' FROM 000, 000  TO nJanAltu, nJanLarg COLORS 0, 16777215 PIXEL
    //Dados
    oPanGrid := tPanel():New(001, 001, '', oDlgMark, , , , RGB(000,000,000), RGB(254,254,254), (nJanLarg/2)-1,     (nJanAltu/2 - 1))
    oMarkBrowse := FWMarkBrowse():New()
    oMarkBrowse:SetAlias(cAliasTmp)
    oMarkBrowse:SetDescription('Controle de Alçadas')
    oMarkBrowse:DisableFilter()
    oMarkBrowse:DisableConfig()
    oMarkBrowse:DisableSeek()
    oMarkBrowse:DisableSaveConfig()
    oMarkBrowse:SetFontBrowse(oFontGrid)
    oMarkBrowse:SetFieldMark('OK')
    oMarkBrowse:SetTemporary(.T.)
    oMarkBrowse:SetColumns(aColunas)
    //oMarkBrowse:AllMark()
    oMarkBrowse:SetOwner(oPanGrid)
    oMarkBrowse:Activate()
    ACTIVATE MsDialog oDlgMark CENTERED

    //Deleta a temporária e desativa a tela de marcação
    oTempTable:Delete()
    oMarkBrowse:DeActivate()

    RestArea(aArea)
Return

/*/{Protheus.doc} MenuDef
Botões usados no Browse
@author Luciano Garcia
@since 29/01/2025
@version 1.0
@type function
/*/
Static Function MenuDef()

    Local aRotina := {}

    //Criação das opções
    Add Option aRotina Title 'Aprovar'     Action 'U_CAEIC01C("1")'        Operation 2 Access 0
    Add Option aRotina Title 'Rejeitar'    Action 'U_CAEIC01C("3")'        Operation 2 Access 0

Return aRotina

/*/{Protheus.doc} CAEIC01A
Executa a query SQL e popula essa informação na tabela temporária usada no browse
@author Luciano Garcia
@since 29/01/2025
@version 1.0
@type function
/*/
Static Function CAEIC01A()
    Local nTotal := 0
    Local nAtual := 0

    cQuery := " SELECT W2_FILIAL, W2_PO_NUM, W2_PO_DT, W2_FORN, W2_FORLOJ, A2_NOME, W2_ORIGEM, W2_DEST, W2_FOB_TOT "
    cQuery += " FROM "
    cQuery +=  retsqlname("SW2") + " SW2,"
    cQuery +=  retsqlname("SA2") + " SA2 "
    cQUery += " WHERE "
    cQuery += " W2_FILIAL = '" + xFilial("SW2") + "' "
    cQuery += " AND W2_FORN = A2_COD "
    cQuery += " AND W2_FORLOJ = A2_LOJA "
    cQuery += " AND W2_XAPROV = '2' " //--Aguardando aprovação -> 1-Aprovado | 2-Bloqueado | 3-Rejeitado
    cQuery += " AND SW2.D_E_L_E_T_ <> '*' "
    cQuery += " AND SA2.D_E_L_E_T_ <> '*' "

    cQuery := ChangeQuery(cQuery)
    TCQuery cQuery Alias "TMP" New

    //Definindo o tamanho da régua
    DbSelectArea('TMP')
    Count to nTotal
    ProcRegua(nTotal)
    TMP->(DbGoTop())

    //Enquanto houver registros, adiciona na temporária
    While TMP->(!EoF())
        nAtual++
        IncProc('Analisando registro ' + cValToChar(nAtual) + ' de ' + cValToChar(nTotal) + '...')

        RecLock(cAliasTmp, .T.)
        //        (cAliasTmp)->OK := Space(2)
        (cAliasTmp)->W2_FILIAL   := TMP->W2_FILIAL
        (cAliasTmp)->W2_PO_NUM   := TMP->W2_PO_NUM
        (cAliasTmp)->W2_PO_DT    := ctod(subs(TMP->W2_PO_DT,7,2)+'/'+subs(TMP->W2_PO_DT,5,2)+'/'+subs(TMP->W2_PO_DT,1,4)) // 20250131 esse -e o campo, converte para data
        (cAliasTmp)->W2_FORN     := TMP->W2_FORN
        (cAliasTmp)->W2_FORLOJ   := TMP->W2_FORLOJ
        (cAliasTmp)->A2_NOME     := TMP->A2_NOME
        (cAliasTmp)->W2_ORIGEM   := TMP->W2_ORIGEM
        (cAliasTmp)->W2_DEST     := TMP->W2_DEST
        (cAliasTmp)->W2_FOB_TOT  := TMP->W2_FOB_TOT
        (cAliasTmp)->(MsUnlock())

        TMP->(DbSkip())
    EndDo
    TMP->(DbCloseArea())
    (cAliasTmp)->(DbGoTop())
Return

/*/{Protheus.doc} CAEIC01B
Função que gera as colunas usadas no browse (similar ao antigo aHeader)
@author Luciano Garcia
@since 29/01/2025
@version 1.0
@type function
/*/
Static Function CAEIC01B()
    Local nAtual       := 0
    Local aColunas := {}
    Local aEstrut  := {}
    Local oColumn

    //Adicionando campos que serão mostrados na tela
    //[1] - Campo da Temporaria
    //[2] - Titulo
    //[3] - Tipo
    //[4] - Tamanho
    //[5] - Decimais
    //[6] - Máscara
    aAdd(aEstrut, {"W2_FILIAL" , "Filial"     , 'C', FWSizeFilial(), 0, ''})
    aAdd(aEstrut, {"W2_PO_NUM" , "Número PO"  , 'C', 30, 0 , ''})
    aAdd(aEstrut, {"W2_PO_DT"  , "Data PO"    , 'D', 08, 0 , ''})
    aAdd(aEstrut, {"W2_FORN"   , "Fornecedor" , 'C', 06, 0 , ''})
    aAdd(aEstrut, {"W2_FORLOJ" , "Loja"       , 'C', 02, 0 , ''})
    aAdd(aEstrut, {"A2_NOME"   , "Nome"       , 'C', 40, 0 , ''})
    aAdd(aEstrut, {"W2_ORIGEM" , "Origem"     , 'C', 03, 0 , ''})
    aAdd(aEstrut, {"W2_DEST"   , "Destino"    , 'C', 03, 0 , ''})
    aAdd(aEstrut, {"W2_FOB_TOT", "Total do PO", 'N', 16, 2 , "@E 999,999,999.99"})

    //Percorrendo todos os campos da estrutura
    For nAtual := 1 To Len(aEstrut)
        //Cria a coluna
        oColumn := FWBrwColumn():New()
        oColumn:SetData(&('{|| ' + cAliasTmp + '->' + aEstrut[nAtual][1] +'}'))
        oColumn:SetTitle(aEstrut[nAtual][2])
        oColumn:SetType(aEstrut[nAtual][3])
        oColumn:SetSize(aEstrut[nAtual][4])
        oColumn:SetDecimal(aEstrut[nAtual][5])
        oColumn:SetPicture(aEstrut[nAtual][6])

        //Adiciona a coluna
        aAdd(aColunas, oColumn)
    Next
Return aColunas

/*/{Protheus.doc} CAEIC01C
Função que percorre os registros da tela
@author Luciano Garcia
@since 29/01/2025
@version 1.0
@type function
/*/
User Function CAEIC01C(cBloqueio)
    Local aArea     := FWGetArea()
    Local cMarca    := oMarkBrowse:Mark()
    Local nAtual    := 0
    Local nTotMarc := 0

    SW2->(DBSetOrder(1)) // W2_FILIAL + W2_NUM_PO
    DbSelectArea(cAliasTmp)
    (cAliasTmp)->(DbGoTop())
    While !(cAliasTmp)->(EoF())

        //Caso esteja marcado
        If oMarkBrowse:IsMark(cMarca)
            nAtual++
            _cFilial := avkey((cAliasTmp)->W2_FILIAL, "W2_FILIAL")
            _cPoNum  := avkey((cAliasTmp)->W2_PO_NUM, "W2_PO_NUM")
            if SW2->(msseek(_cFilial + _cPoNum))
                nTotMarc++
                if cBloqueio = "1" //--Aprovado
                    RecLock("SW2", .F.)
                    SW2->W2_XAPROV := '1'
                    SW2->(MsUnlock())
                elseif cBloqueio = "3" //-- Rejeitado
                    RecLock("SW2", .F.)
                    SW2->W2_XAPROV := '3'
                    SW2->(MsUnlock())
                endif
            endif
            Reclock((cAliasTmp),.f.)
            (cAliasTmp)->(DbDelete())
            MsUnlock()
            /*
            //Aqui dentro você pode fazer o seu processamento
            Alert((cAliasTmp)->B1_COD)
            */
        EndIf 

        (cAliasTmp)->(DbSkip())
    EndDo

    oMarkBrowse:oBrowse:Refresh()

    if nAtual <= 0
        fwAlertError("Não existem itens marcados", "Marcação de Itens")
        return(.f.)
    endif

    FWRestArea(aArea)
Return
