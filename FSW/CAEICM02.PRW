//Bibliotecas
#Include "Totvs.ch"
#Include "FWMVCDef.ch"
#Include "TOPCONN.CH"

/*/{Protheus.doc} CAEICM02
Monta a tela com a marcação de dados
@author Luciano Garcia
@since 29/01/2025
@version 1.0
@type function
/*/
User Function CAEICM02()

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
    aAdd(aCampos, {"W6_FILIAL" , 'C', FWSizeFilial(), 0})
    aAdd(aCampos, {"W6_HAWB"   , 'C', 30, 0})
    aAdd(aCampos, {"W6_PO_NUM" , 'C', 30, 0})
    aAdd(aCampos, {"W6_DT_HAWB", 'D', 08, 0})
    aAdd(aCampos, {"W6_FORNECF", 'C', 06, 0})
    aAdd(aCampos, {"W6_LOJAF"  , 'C', 02, 0})
    aAdd(aCampos, {"A2_NOME"   , 'C', 40, 0})
    aAdd(aCampos, {"W6_ORIGEM" , 'C', 03, 0})
    aAdd(aCampos, {"W6_DEST"   , 'C', 03, 0})
    aAdd(aCampos, {"W6_XVLRDIF", 'N', 15, 2})
    aAdd(aCampos, {"W6_FOB_TOT", 'N', 16, 2})

    //Cria a tabela temporária
    oTempTable:= FWTemporaryTable():New(cAliasTmp)
    oTempTable:SetFields(aCampos)
    oTempTable:Create()

    //Popula a tabela temporária
    Processa({|| CAEIC02A()}, 'Processando...')

    //Adiciona as colunas que serão exibidas no FWMarkBrowse
    aColunas := CAEIC02B()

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
    Add Option aRotina Title 'Aprovar'     Action 'U_CAEIC02C("1")'        Operation 2 Access 0
    Add Option aRotina Title 'Rejeitar'    Action 'U_CAEIC02C("3")'        Operation 2 Access 0

Return aRotina

/*/{Protheus.doc} CAEIC02A
Executa a query SQL e popula essa informação na tabela temporária usada no browse
@author Luciano Garcia
@since 29/01/2025
@version 1.0
@type function
/*/
Static Function CAEIC02A()
    Local nTotal := 0
    Local nAtual := 0

    cQuery := " SELECT W6_FILIAL, W6_PO_NUM, W6_HAWB, W6_DT_HAWB, W6_FORNECF, W6_LOJAF, A2_NOME, W6_ORIGEM, W6_DEST, W6_FOB_TOT, W6_XVLRDIF "
    cQuery += " FROM "
    cQuery +=  retsqlname("SW6") + " SW6,"
    cQuery +=  retsqlname("SA2") + " SA2 "
    cQUery += " WHERE "
    cQuery += " W6_FILIAL = '" + xFilial("SW6") + "' "
    cQuery += " AND W6_FORNECF = A2_COD "
    cQuery += " AND W6_LOJAF = A2_LOJA "
    cQuery += " AND W6_XAPROV = '2' " //--Aguardando aprovação -> 1-Aprovado | 2-Bloqueado | 3-Rejeitado
    cQuery += " AND SW6.D_E_L_E_T_ <> '*' "
    cQuery += " AND SA2.D_E_L_E_T_ <> '*' "
    cQuery += " ORDER BY W6_FILIAL, W6_PO_NUM "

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
        (cAliasTmp)->W6_FILIAL   := TMP->W6_FILIAL
        (cAliasTmp)->W6_HAWB     := TMP->W6_HAWB
        (cAliasTmp)->W6_PO_NUM   := TMP->W6_PO_NUM
        (cAliasTmp)->W6_DT_HAWB  := ctod(subs(TMP->W6_DT_HAWB,7,2)+'/'+subs(TMP->W6_DT_HAWB,5,2)+'/'+subs(TMP->W6_DT_HAWB,1,4))
        (cAliasTmp)->W6_FORNECF  := TMP->W6_FORNECF
        (cAliasTmp)->W6_LOJAF    := TMP->W6_LOJAF
        (cAliasTmp)->A2_NOME     := TMP->A2_NOME
        (cAliasTmp)->W6_ORIGEM   := TMP->W6_ORIGEM
        (cAliasTmp)->W6_DEST     := TMP->W6_DEST
        (cAliasTmp)->W6_XVLRDIF  := TMP->W6_XVLRDIF
        (cAliasTmp)->W6_FOB_TOT  := TMP->W6_FOB_TOT
        (cAliasTmp)->(MsUnlock())

        TMP->(DbSkip())
    EndDo
    TMP->(DbCloseArea())
    (cAliasTmp)->(DbGoTop())

    //w6_xvlrdif - novo campo 
Return

/*/{Protheus.doc} CAEIC02B
Função que gera as colunas usadas no browse (similar ao antigo aHeader)
@author Luciano Garcia
@since 29/01/2025
@version 1.0
@type function
/*/
Static Function CAEIC02B()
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
    aAdd(aEstrut, {"W6_FILIAL" , "Filial"     , 'C', FWSizeFilial(), 0, ''})
    aAdd(aEstrut, {"W6_HAWB"   , "Processo"   , 'C', 30, 0 , ''})
    aAdd(aEstrut, {"W6_PO_NUM" , "Número PO"  , 'C', 30, 0 , ''})
    aAdd(aEstrut, {"W6_DT_HAWB", "Data PO"    , 'D', 08, 0 , ''})
    aAdd(aEstrut, {"W6_FORNECF", "Fornecedor" , 'C', 06, 0 , ''})
    aAdd(aEstrut, {"W6_LOJAF"  , "Loja"       , 'C', 02, 0 , ''})
    aAdd(aEstrut, {"A2_NOME"   , "Nome"       , 'C', 40, 0 , ''})
    aAdd(aEstrut, {"W6_ORIGEM" , "Origem"     , 'C', 03, 0 , ''})
    aAdd(aEstrut, {"W6_DEST"   , "Destino"    , 'C', 03, 0 , ''})
    aAdd(aEstrut, {"W6_FOB_TOT"  , "Total do PO"      , 'N', 16, 2 , "@E 999,999,999.99"})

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

/*/{Protheus.doc} CAEIC02C
Função que percorre os registros da tela
@author Luciano Garcia
@since 29/01/2025
@version 1.0
@type function
/*/
User Function CAEIC02C(cBloqueio)
    Local aArea     := FWGetArea()
    Local cMarca    := oMarkBrowse:Mark()
    Local nAtual    := 0
   // Local nTotal    := 0
    Local nTotMarc := 0

    //Define o tamanho da régua
    DbSelectArea(cAliasTmp)

    SW6->(DBSetOrder(1)) // W6_FILIAL + W6_NUM_PO
    //Percorrendo os registros
    (cAliasTmp)->(DbGoTop())

    While !(cAliasTmp)->(EoF())
        //Caso esteja marcado
        If oMarkBrowse:IsMark(cMarca)
            nAtual++
            _cFilial   := avkey((cAliasTmp)->W6_FILIAL, "W6_FILIAL")
            _cProcesso := avkey((cAliasTmp)->W6_HAWB  , "W6_HAWB")
            if SW6->(msseek(_cFilial + _cProcesso))
                nTotMarc++
                if cBloqueio = "1" //--Aprovado
                    RecLock("SW6", .F.)
                    SW6->W6_XAPROV := '1'
                    SW6->(MsUnlock())
                elseif cBloqueio = "3" //-- Rejeitado
                    RecLock("SW6", .F.)
                    SW6->W6_XAPROV := '3'
                    SW6->(MsUnlock())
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
