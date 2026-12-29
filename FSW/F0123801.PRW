#Include "TOTVS.ch"

#Define DEF_SELECT  1
#Define DEF_COD     2
#Define DEF_NOME    3

Static __aSelect    := {}
Static __cRetorno   := ""
Static __nTamPerg   := 99
Static __nOperaca   := 01

/*/{Protheus.doc} F0123801
Consulta padrão para retornar uma lista com CheckBox.

@type   User Function
@author Rafael Riego
@since  15/12/2025
/*/
User Function F0123801(nOperacao As Numeric)

    Local aDadosFilt    As Array        //Array para armazenar os dados filtrados
    Local cItem         As Character    //Campo para o termo de busca
    Local cOpcao        As Character    //Padrão: 1 (Código)
    Local cTitulo       As Character
    Local oBrowse       As Object
    Local oDlg          As Object
    Local oFont         As Object
    Local oFont2        As Object
    Local oGet          As Object
    Local oPanel        As Object

    Private lMarker     := .T.
    Private aDados      := {}

    SetConsult(nOperacao)

    If __nOperaca == 1
        cItem       := Space(TamSX3("Y1_NOME")[1])
        cTitulo     := "Compradores"
    ElseIf __nOperaca == 2       
        cItem       := Space(TamSX3("Z06_DESC")[1])
        cTitulo     := "Tipos de Requisição"
    Else                        
        cItem       := Space(TamSX3("AJ_DESC")[1])
        cTitulo     := "Grupos de Compras"
    EndIf
    
    aDados      := BuscaDados()
    __aSelect   := StrTokArr2(__cRetorno, ";", .F.)
    
    cOpcao      := ""
    oFont       := TFont():New("Arial",, 20,, .F.,,,,, .F., .F.)
    oFont2      := TFont():New("Arial",, 18,, .F.,,,,, .F., .F.)

    //Alimenta o array do Browse
    Filtro(Nil, "", aDados, @aDadosFilt, "Limpa")

    AtuStatic(aDadosFilt)

    //Define o Browse
    DEFINE MsDIALOG oDlg TITLE cTitulo From 0, 4 To 500, 1090 Pixel

    oPanel       := TPanel():New(0, 0,, oDlg,,,,,, 0, 0)
    oPanel:Align := CONTROL_ALIGN_ALLCLIENT

    //Campo de busca
    If nOperacao == 1
        @ 16, 070 SAY "Filtrar Comprador:" SIZE 100, 19 FONT oFont2 Pixel
    Else
        @ 12, 070 SAY "Filtrar" SIZE 100, 19 FONT oFont2 Pixel
        If nOperacao == 2
            @ 20, 070 SAY "Tipo de Requisição:" SIZE 100, 19 FONT oFont2 Pixel
        Else
            @ 20, 070 SAY "Grupo de Compras:" SIZE 100, 19 FONT oFont2 Pixel
        EndIf
    EndIf

    @ 10, 130 GET oGet VAR cItem SIZE 160, 19 FONT oFont2 Pixel

    //Lista suspensa para escolher o campo a ser filtrado
    @ 16, 294 SAY "Filtro por:" SIZE 50, 19 FONT oFont Pixel
    @ 13, 333 COMBOBOX cOpcao ITEMS {"Código", "Nome"} SIZE 050, 19 PIXEL

    @ 11, 397 BUTTON "Filtrar" ACTION Filtro(oBrowse, cItem, aDados, @aDadosFilt, cOpcao) SIZE 065, 19 FONT oFont2 Pixel
    @ 11, 467 BUTTON "Confirma" ACTION oDlg:End() SIZE 065, 19 FONT oFont2 Pixel
    @ 03, 002 BUTTON "Limpar Filtro" ACTION Filtro(oBrowse, cItem, aDados, @aDadosFilt, "Limpa") SIZE 061, 15 FONT oFont2 Pixel

    oBrowse := FwBrowse():New()
    oBrowse:SetOwner(oPanel)
    oBrowse:SetDataArray()
    oBrowse:SetArray(aDadosFilt)
    oBrowse:DisableConfig()
    oBrowse:DisableLocate()

    //Create Mark Column
    oBrowse:AddMarkColumns({|| IIf(aDadosFilt[oBrowse:nAt][DEF_SELECT], "LBOK", "LBNO")},; //Code-Block image
        {|| Seleciona(oBrowse, aDadosFilt)})  //Code-Block Double Click

    //Adiciona colunas ao Browse
    oBrowse:AddColumn({"Código",    {|| aDadosFilt[oBrowse:nAt][DEF_COD]}, "C", "@!", 1,  TamSX3("Y1_COD")[1],, .T.,, .F.,,;
        "aDadosFilt[oBrowse:nAt][02]",, .F., .T.,, "ETDESPES1"})
    oBrowse:AddColumn({"Nome",      {|| aDadosFilt[oBrowse:nAt][DEF_NOME]}, "C", "@!", 1, TamSX3("Y1_NOME")[1],, .T.,, .F.,,;
        "aDadosFilt[oBrowse:nAt][03]",, .F., .T.,, "ETDESPES2"})

    oBrowse:Activate(.T.)

    Activate MsDialog oDlg

Return .T.

/*/{Protheus.doc} Filtro
Função que realiza o filtro dos dados e atualiza o Browse.

@type   Static Function
@author Rafael Riego
@since  15/12/2025
@param  oBrowse, object, objeto do browse
@param  cItem, character, item a ser buscado
@param  aDados, array, dados completos
@param  aDadosFilt, array, dados filtrados
/*/
Static Function Filtro(oBrowse As Object, cItem As Character, aDados As Array, aDadosFilt As Array, cOpcao As Character)

    Local cItemAux      As Character
    Local cSelect       As Character
    Local nTipoFiltr    As Numeric

    //Limpa o array filtrado
    FwFreeArray(aDadosFilt)
    aDadosFilt := {}

    If cOpcao != "Limpa"
        //caso não seja por código será por nome
        nTipoFiltr  := IIf(cOpcao == "Código", DEF_COD, DEF_NOME)
        cItemAux    := Upper(AllTrim(cItem))

        AEval(aDados, {|dados| IIf(cItemAux $ Upper(AllTrim(dados[nTipoFiltr])), AAdd(aDadosFilt, AClone(dados)), Nil)})

        //Se não houver resultados do filtro, mostra uma mensagem
        If Len(aDadosFilt) == 0
            aDadosFilt := AClone(aDados)
            MsgStop("Nenhum dado encontrado com o filtro especificado!", "Erro")
        EndIf
    Else
        aDadosFilt := AClone(aDados)
        AEval(__aSelect, {|selecionado| cSelect := selecionado,;
            AEval(aDadosFilt, {|dados| IIf(cSelect == dados[DEF_COD], dados[DEF_SELECT] := .T., Nil)})})
    EndIf

    If oBrowse != Nil
        //Atualiza o Browse com o array filtrado e volta para o topo
        oBrowse:SetArray(aDadosFilt)
        oBrowse:Refresh()
        oBrowse:GoTop()
    EndIf

Return Nil

/*/{Protheus.doc} AtuStatic
Remonta o array __aSelect conforme dados existentes na consulta. Caso o código não exista na tabela o mesmo é removido.

@type   Static Function
@author Rafael Riego
@since  16/12/2025
@param  aDados, array, dados da tabela
/*/
Static Function AtuStatic(aDados As Array)

    Local cCodigo   As Character

    FwFreeArray(__aSelect)
    __aSelect := {}

    AEval(aDados, {|dados| cCodigo := dados[DEF_COD], IIf(dados[DEF_SELECT],;
        IIf(AScan(__aSelect, {|selecionado| selecionado == cCodigo}) == 0, AAdd(__aSelect, cCodigo), Nil),;
        Nil)})

    __cRetorno := ArrTokStr(__aSelect, ";") //Atualiza o retorno da Consulta Padrao
    
Return Nil

/*/{Protheus.doc} Seleciona
Função para seleção de um item da lista.

@type   Static Function
@author Rafael Riego
@since  15/12/2025
@param  oBrowse, object, objeto do browse
@param  aArquivo, array, array contendo itens para seleção
/*/
Static Function Seleciona(oBrowse As Object, aArquivo As Array)

    Local aDelete   As Array
    Local lMarca    As Logical
    Local nPosicao  As Numeric

    lMarca  := !aArquivo[oBrowse:nAt][DEF_SELECT]

    If !lMarca .Or. !(MaximoSel())
        aDelete := {}

        //Marca ou Desmarca todos com código igual
        AEval(aArquivo, {|item| IIf(item[DEF_COD] == aArquivo[oBrowse:nAt][DEF_COD], item[DEF_SELECT] := lMarca, Nil)})

        If aArquivo[oBrowse:nAt][DEF_SELECT]
            AAdd(__aSelect, aArquivo[oBrowse:nAt][DEF_COD]) //Adiciona o selecionado no array __aSelect
        Else
            aDelete := AClone(__aSelect)            //Clona o Array __aSelect no Array aDelete
            //Busca no aDelete o item a ser excluído
            If (nPosicao := AScan(aDelete, {|item| item == aArquivo[oBrowse:nAt][DEF_COD]})) > 0
                ADel(aDelete, nPosicao)             //Exclui o item selecionado do array aDelete
                ASize(aDelete, Len(aDelete) - 1)    //Redimenciona o array aDelete, para ficar do tamanho -1 item
                __aSelect := AClone(aDelete)        //Cola o array aDelete (ajustado) para o __aSelect novamente
            EndIf
        EndIf

        __cRetorno := ""                        //Limpa o retorno da Consulta Padrao
        __cRetorno := ArrTokStr(__aSelect, ";") //Atualiza o retorno da Consulta Padrao
        oBrowse:Refresh()
    EndIf

Return Nil

/*/{Protheus.doc} MaximoSel
Verifica se já atingiu o número máximo de itens na seleção

@type   Static Function
@author Rafael Riego
@since  19/12/2025
@return logical, verdadeiro caso já tenha sido selecionda o número máximo de itens
/*/
Static Function MaximoSel() As Logical

    Local cCampo        As Character
    Local lMaxSelect    As Logical
    Local nMaxItem      As Numeric

    If __nOperaca == 1
        cCampo := "Y1_COD"
    ElseIf __nOperaca == 2
        cCampo := "Z06_CODIGO"
    Else
        cCampo := "AJ_GRCOM"
    EndIf

    // 99 / 4 == 25, porém com a separação (;) o tamanho/número diminui
    nMaxItem := Ceiling(__nTamPerg / (TamSX3(cCampo)[1] + 1))

    If (lMaxSelect := nMaxItem < (Len(__aSelect) + 1))
        If __nOperaca == 1
            Help(Nil, Nil, "Comprador", Nil, "Somente é possível selecionar " + AllTrim(Str(nMaxItem)) +;
                " compradores de cada vez.", 1, 0, Nil, Nil, Nil, Nil, Nil,;
                {"Desmarque outro comprador para selecionar o desejado."})
        ElseIf __nOperaca == 2
            Help(Nil, Nil, "Tipo de Requisição", Nil, "Somente é possível selecionar " + AllTrim(Str(nMaxTamanh)) +;
                " Tipos de Requisição de cada vez.", 1, 0, Nil, Nil, Nil, Nil, Nil,;
                {"Desmarque outro tipo de requisição para selecionar o desejado."})
        Else
            Help(Nil, Nil, "Grupo de Compras", Nil, "Somente é possível selecionar " + AllTrim(Str(nMaxTamanh)) +;
                " Grupos de Compras de cada vez.", 1, 0, Nil, Nil, Nil, Nil, Nil,;
                {"Desmarque outro Grupo de Compra para selecionar o desejado."})
        EndIf
    EndIf

Return lMaxSelect

/*/{Protheus.doc} F0123802
Função de retorno dos itens selecionados na consulta padrão.

@type   User Function
@author Rafael Riego
@since  15/12/2025
/*/
User Function F0123802()
Return __cRetorno

/*/{Protheus.doc} F0123803
Valida código(s) selecionado(s).

@type   User Function
@author Rafael Riego
@since  15/12/2025
/*/
User Function F0123803(nOperacao As Numeric) As Logical

    Local aDados        As Array
    Local aDadosFilt    As Array
    Local cCodigoAtu    As Character
    Local cTexto        As Character
    Local lValido       As Logical
    Local nItem         As Numeric

    lValido     := .T.

    SetConsult(nOperacao)

    __aSelect   := StrTokArr2(AllTrim(__cRetorno), ";", .F.)

    //validar se os códigos existem na base de dados (SY1)
    If !(Empty(__aSelect))
        aDadosFilt  := {}
        aDados      := BuscaDados()
        __aSelect   := ASort(__aSelect)
        RemoveDup()
        For nItem := 1 To Len(__aSelect)
            If AScan(aDados, {|dados| dados[DEF_COD] == __aSelect[nItem]}) == 0
                cCodigoAtu  := AllTrim(__aSelect[nItem])
                lValido     := .F.
                //Alimenta o array do Browse
                Filtro(Nil, "", BuscaDados(), aDadosFilt, "Limpa")
                AtuStatic(aDadosFilt)
                FwFreeArray(aDadosFilt)
                Exit
            EndIf
        Next nItem

        FwFreeArray(aDados)

        If !lValido
            If __nOperaca == 1
                cTexto :=  "Comprador"
            ElseIf __nOperaca == 2
                cTexto := "Tipo de Requisição"
            Else
                cTexto := "Grupo de Compras"
            EndIf
            
            Help(Nil, Nil, cTexto, Nil, cTexto + " " + cCodigoAtu +;
                " não encontrado na base de dados.", 1, 0, Nil, Nil, Nil, Nil, Nil,;
                {"Os códigos não encontrados foram retirados automaticamente."})
        EndIf
    EndIf

    //mantém o tamanho máximo do campo para entrada manual
    If __nOperaca == 1
        MV_PAR02 := __cRetorno + Space(__nTamPerg - Len(__cRetorno))
    ElseIf __nOperaca == 2
        MV_PAR01 := __cRetorno + Space(__nTamPerg - Len(__cRetorno))
    Else
        MV_PAR10 := __cRetorno + Space(__nTamPerg - Len(__cRetorno))
    EndIf

Return .T.

/*/{Protheus.doc} RemoveDup
Remove códigos duplicados caso o usuário os insira manualmente.

@type   Static Function
@author Rafael Riego
@since  18/12/2025
/*/
Static Function RemoveDup()

    Local aArray    As Array
    Local cAnterior As Character
    Local nItem     As Numeric

    aArray      := {}
    cAnterior   := ""

    If !(Empty(__aSelect))
        For nItem := 1 To Len(__aSelect)
            If cAnterior != __aSelect[nItem]
                AAdd(aArray, (cAnterior := __aSelect[nItem]))
            EndIf
        Next nItem
    EndIf

    FwFreeArray(__aSelect)
    __aSelect := AClone(aArray)
    __cRetorno := ArrTokStr(__aSelect, ";") //Atualiza o retorno da Consulta Padrao

Return Nil

/*/{Protheus.doc} BuscaDados
Busca dados conforme F3 selecionado.

@type   Static Function
@author Rafael Riego
@since  14/01/2026
@return array, dados da tabela selecionada
/*/
Static Function BuscaDados() As Array

    Local aDados    As Array

    If __nOperaca == 1
        aDados := BuscaCompr()
    ElseIf __nOperaca == 2
        aDados := BuscaTpReq()
    Else
        aDados := BuscaGrCom()
    EndIf

Return aDados

/*/{Protheus.doc} BuscaCompr
Busca a lista de itens da tabela SY1 para exibir no browse.

@type   Static Function
@author Rafael Riego
@since  15/12/2025
@return array, dados da tabela SY1 (Compradores)
/*/
Static Function BuscaCompr() As Array

    Local aArea     As Array
    Local aDados    As Array
    Local cAliasSY1 As Character
    Local cQuery    As Character

    aArea   := {GetArea()}
    aDados	:= {}

    cQuery := " SELECT Y1_COD, Y1_NOME "
    cQuery += " FROM " + RetSQLName("SY1")
    cQuery += " WHERE D_E_L_E_T_ = ? "
    cQuery += " GROUP BY Y1_COD, Y1_NOME"
    cQuery += " ORDER BY Y1_COD "

    cAliasSY1 := MPSysOpenQuery(ChangeQuery(cQuery),,,, {Space(1)})

    (cAliasSY1)->(DbGoTop())

    While (cAliasSY1)->(!(EoF()))
        AAdd(aDados,{.F., AllTrim((cAliasSY1)->Y1_COD), AllTrim((cAliasSY1)->Y1_NOME)})
        (cAliasSY1)->(DbSkip())
    End

    (cAliasSY1)->(DbCloseArea())

    AEval(aArea, {|area| FwRestArea(area)})

Return aDados

/*/{Protheus.doc} BuscaTpReq
Busca a lista de itens da tabela Z06 para exibir no browse.

@type   Static Function
@author Rafael Riego
@since  14/01/2026
@return array, dados da tabela Z06 (Tipos de Requisição)
/*/
Static Function BuscaTpReq() As Array

    Local aArea     As Array
    Local aDados    As Array
    Local cAliasZ06 As Character
    Local cQuery    As Character

    aArea   := {GetArea()}
    aDados	:= {}

    cQuery := " SELECT Z06_CODIGO, Z06_DESC "
    cQuery += " FROM " + RetSQLName("Z06")
    cQuery += " WHERE D_E_L_E_T_ = ? "
    cQuery += " GROUP BY Z06_CODIGO, Z06_DESC"
    cQuery += " ORDER BY Z06_CODIGO "

    cAliasZ06 := MPSysOpenQuery(ChangeQuery(cQuery),,,, {Space(1)})

    (cAliasZ06)->(DbGoTop())

    While (cAliasZ06)->(!(EoF()))
        AAdd(aDados,{.F., AllTrim((cAliasZ06)->Z06_CODIGO), AllTrim((cAliasZ06)->Z06_DESC)})
        (cAliasZ06)->(DbSkip())
    End

    (cAliasZ06)->(DbCloseArea())

    AEval(aArea, {|area| FwRestArea(area)})

Return aDados

/*/{Protheus.doc} BuscaGrCom
Busca a lista de itens da tabela SAJ para exibir no browse.

@type   Static Function
@author Rafael Riego
@since  14/01/2026
@return array, dados da tabela SAJ (Grupo de Compras)
/*/
Static Function BuscaGrCom() As Array

    Local aArea     As Array
    Local aDados    As Array
    Local cAliasSAJ As Character
    Local cQuery    As Character

    aArea   := {GetArea()}
    aDados	:= {}

    cQuery := " SELECT AJ_GRCOM, AJ_DESC "
    cQuery += " FROM " + RetSQLName("SAJ")
    cQuery += " WHERE D_E_L_E_T_ = ? "
    cQuery += " GROUP BY AJ_GRCOM, AJ_DESC"
    cQuery += " ORDER BY AJ_GRCOM "

    cAliasSAJ := MPSysOpenQuery(ChangeQuery(cQuery),,,, {Space(1)})

    (cAliasSAJ)->(DbGoTop())

    While (cAliasSAJ)->(!(EoF()))
        AAdd(aDados,{.F., AllTrim((cAliasSAJ)->AJ_GRCOM), AllTrim((cAliasSAJ)->AJ_DESC)})
        (cAliasSAJ)->(DbSkip())
    End

    (cAliasSAJ)->(DbCloseArea())

    AEval(aArea, {|area| FwRestArea(area)})

Return aDados

/*/{Protheus.doc} SetConsult
Determina qual é a consulta padrão sendo executada.

@type   Static Function
@author Rafael Riego
@since  15/01/2026
@return nOperacao, numeric, código da consulta
/*/
Static Function SetConsult(nOperacao As Numeric)

    //Garante que sempre que sair do campo atribui o valor digitado
    __nOperaca := nOperacao

    If nOperacao == 1
        __cRetorno  := AllTrim(MV_PAR02)
    ElseIf nOperacao == 2
        __cRetorno  := AllTrim(MV_PAR01)
    Else
        __cRetorno  := AllTrim(MV_PAR10)
    EndIf

Return Nil
