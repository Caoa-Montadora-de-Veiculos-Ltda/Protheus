#Include "TOTVS.ch"

Static __lElabora := .F.
Static __lGrvElab := .F.

/*/{Protheus.doc} F0144801
Realiza a finalização da elaboração de PC através da execauto do MATA121 gravando o campo customizado C7_XSTATU2 como "2"=Não.

@type   User Function
@author Rafael Riego
@since  26/12/2025
/*/
User Function F0144801()

    Local aArea         As Array
    Local aCabecalho    As Array
    Local aItens        As Array
    Local cMensagem     As Character
    Local cSolucao      As Character

    cMensagem := "Deseja finalizar a elaboração do pedido de compras? Caso confirme, a estratégia de " +;
        "aprovação será gerada e não será possível retornar ao status 1=Em Elaboração."

    If SC7->C7_XSTATUS == "1"
        cMensagem   := "Não foi possível finalizar a elaboração do pedido de compra, pois o pedido de compra se encontra cancelado."
        cSolucao    := "Não se aplica."
        Help(Nil, Nil, "Pedido Em Elaboração", Nil, cMensagem,;
            1, 0, Nil, Nil, Nil, Nil, Nil, {cSolucao})
    ElseIf SC7->C7_XSTATU2 != "1"
        cMensagem   := "Não foi possível finalizar a elaboração do pedido de compra, pois o pedido de compra já se encontra" +;
            " com status diferente de 1 (Em Elaboração)."
        cSolucao    := "Não se aplica."
        Help(Nil, Nil, "Pedido Em Elaboração", Nil, cMensagem,;
            1, 0, Nil, Nil, Nil, Nil, Nil, {cSolucao})
    ElseIf FwAlertYesNo(cMensagem, "Finalização de Elaboração")

        aArea := {SC7->(GetArea()), GetArea()}

        cChaveSC7   := SC7->(C7_FILIAL + C7_NUM)

        SC7->(DbGoTop())
        SC7->(MsSeek(cChaveSC7))

        aCabecalho := { {"C7_FILIAL",   SC7->C7_FILIAL,     Nil},;
                        {"C7_NUM",      SC7->C7_NUM,        Nil},;
                        {"C7_EMISSAO",  SC7->C7_EMISSAO,    Nil},;
                        {"C7_FORNECE",  SC7->C7_FORNECE,    Nil},;
                        {"C7_LOJA",     SC7->C7_LOJA,       Nil},;
                        {"C7_COND",     SC7->C7_COND,       Nil},;
                        {"C7_CONTATO ", SC7->C7_CONTATO,    Nil},;
                        {"C7_FILENT",   SC7->C7_FILENT,     Nil};
        }        

        aItens := {}

        While SC7->(!EoF()) .And. cChaveSC7 == SC7->(C7_FILIAL + C7_NUM)
            aItem := {  {"C7_ITEM",      SC7->C7_ITEM,      Nil},;
                        {"C7_XSTATU2",  "2",                Nil},;
                        {"C7_PRODUTO ", SC7->C7_PRODUTO,    Nil},;
                        {"C7_QUANT",    SC7->C7_QUANT,      Nil},;
                        {"C7_PRECO",    SC7->C7_PRECO,      Nil},;
                        {"C7_DATPRF",   SC7->C7_DATPRF,     Nil},;
                        {"C7_TOTAL",    SC7->C7_TOTAL,      Nil},;
                        {"C7_FILENT",   SC7->C7_FILENT,     Nil},;
                        {"C7_CC",       SC7->C7_CC,         Nil},;
                        {"C7_ENCER",    " ",                Nil},; //Limpa o campo C7_ENCER para liberar uso no TOTVS Colaboração
                        {"LINPOS",      "C7_ITEM",          SC7->C7_ITEM},;
                        {"AUTDELETA",   "N",                Nil},;
                        {"C7_REC_WT",   SC7->(RecNo()),     Nil};
            }

            AAdd(aItens, AClone(aItem))
            FwFreeArray(aItem)
            SC7->(DbSkip())
        End

        AEval(aArea, {|area| FwRestArea(area)})

        SetFunName("MATA121")

        Private lMsErroAuto := .F.
        Private lMsHelpAuto := .T.
        
        MSExecAuto({|tipo, cabecalho, itens, operacao| MATA120(tipo, cabecalho, itens, operacao)}, 1, aCabecalho, aItens, 4)

        If lMsErroAuto
            //cMensagem   := "Não foi possível finalizar a elaboração do pedido de compra."
            //cSolucao    := "Entre em contato com o admnistrador do sistema para mais informações."
            MostraErro()
        Else
            FwAlertSuccess("Sucesso ao finalizar a elaboração do pedido de compra!", "Elaboração de PC")
        EndIf

        AEval(aArea, {|area| FwRestArea(area)})
        FwFreeArray(aCabecalho)
        FwFreeArray(aItens)
    EndIf

Return Nil

/*/{Protheus.doc} F0144802
Modifica query que busca pedidos e itens do pedido nas rotinas documento de entrada e pré-nota de entrada.

@type       User Function
@author     Rafael Riego
@since      26/12/2025
@param      cQuery, caracter, query com filtros padrão
@param      nExecucao, numeric, momento da execuçao sendo: 1=Pedido (A103ForF4); 2=Item do Pedido (A103ItemPC)
@return     character, query com filtros customizados
/*/
User Function F0144802(cQuery As Character, nExecucao As Numeric) As Character

    cQuery := StrTran(cQuery, "ORDER BY", " AND C7_XSTATU2 <> '1' ORDER BY")

Return cQuery

/*/{Protheus.doc} F0144803
Valida campo status em elaboração.

@type       User Function
@author     Rafael Riego
@since      26/12/2025
@return     logical, verdadeiro caso permita executar
/*/
User Function F0144803(lHelp As Logical) As Logical

    Local lOk   As Logical

    Default lHelp := .T.

    If (lOK := SC7->C7_XSTATU2 == "1")
        If lHelp
            Help(Nil, Nil, "Pedido Em Elaboração", Nil, "Não é possível realizar nenhuma movimentação no pedido selecionado.",;
                1, 0, Nil, Nil, Nil, Nil, Nil, {"Selecione um pedido com Status diferente de 'Em Elaboração'."})
        EndIF
    EndIf

Return !lOk

/*/{Protheus.doc} F0144804
Reseta os campos de "em elaboração" para que na cópia o pedido já se inicie como "em elaboração" igual a Sim.

@type   User Function
@author Rafael Riego
@since  26/12/2025
/*/
User Function F0144804()

    Local aArea         As Array
    Local nLinha        As Numeric
    Local nPosEmElab    As Numeric

    aArea := {SC7->(GetArea()), GetArea()}

    DbSelectArea("SC7")

    //Só preenche caso o campo customizado esteja no dicionário de dados
    If (nPosEmElab := AScan(aHeader, {|cabecalho| cabecalho[2] == "C7_XSTATU2"})) > 0
        For nLinha := 1 To Len(aCols)
                aCols[nLinha][nPosEmElab] := "1"
        Next nLinha
    EndIf

    AEval(aArea, {|area| FwRestArea(area)})

Return Nil

/*/{Protheus.doc} F0144805
Verifica se o pedido posicionado é um pedido de compra em elaboração.

@type   User Function
@author Rafael Riego
@since  27/12/2025
@return logical, verdadeiro caso deva gerar alçada
/*/
User Function F0144805() As Logical
Return SC7->C7_XSTATU2 == "1"

/*/{Protheus.doc} F0144806
Atualiza campo C7_ENCER do pedido de compra para que o mesmo não seja usado na rotina totvs colaboração.

@type   User Function
@author Rafael Riego
@since  06/01/2026
@param  cPedido, character, número do pedido atual
/*/
User Function F0144806(cPedido As Character)

    Local aArea As Array

    //Id 625 - Quando o pedido não é criado/alterado/copiado como Em Elaboração não deve atualizar o campo
    If __lGrvElab
        aArea := {SC7->(GetArea()), GetArea()}

        cChaveSC7 := FwXFilial("SC7") + cPedido

        SC7->(DbSetOrder(1))
        SC7->(MsSeek(cChaveSC7))
        While SC7->(!EoF()) .And. cChaveSC7 == SC7->(C7_FILIAL + C7_NUM)
            RecLock("SC7", .F.)
            SC7->C7_ENCER := "E"
            SC7->(MsUnlock())
            SC7->(DbSkip())
        End

        AEval(aArea, {|area| FwRestArea(area)})
    EndIf

Return Nil

/*/{Protheus.doc} F0144807
Verifica posicionado é um pedido de compra em elaboração.

@type   User Function
@author Rafael Riego
@since  27/12/2025
@return logical, verdadeiro caso deva gerar alçada
/*/
User Function F0144807(lElabora As Logical, nOperacao As Numeric, lCopia As Logical)

    Default lElabora := Nil

    If FunName() == "MATA121"
        If ValType(lElabora) == "U"
            If nOperacao == 3 .Or. lCopia
                __lElabora := .T.
            Else
                __lElabora := SC7->C7_XSTATU2 == "1"
            EndIf
        Else
            __lElabora := lElabora
        EndIf
    Else
        __lElabora := .F.
    EndIf

Return Nil

/*/{Protheus.doc} F0144808
Verifica se o pedido posicionado é um pedido de compra em elaboração.

@type   User Function
@author Rafael Riego
@since  27/12/2025
@return logical, verdadeiro caso deva gerar alçada
/*/
User Function F0144808() As Logical
Return __lElabora

/*/{Protheus.doc} F0144809
Questiona ao usuário se deve gravar o pedido com status (C7_XSTATU2) como = 1-Em Elaboração.

@type   User Function
@author Rafael Riego
@since  22/01/2026
@Obs    Id 542
/*/
User Function F0144809(lInclusao) As Logical

    //Apenas pedidos originados via MATA121
    If FunName() == "MATA121"
        //Inclusão ou Alteração onde o pedido ainda está com status de Em Elaboração
        If lInclusao .Or. SC7->C7_XSTATU2 == "1"
            //Somente se não possuir tela
            If !(IsBlind())
                __lGrvElab :=  FwAlertYesNo("Deseja gravar o pedido atual com status Em Elaboração?" + CRLF +;
                    "Caso não, a estratégia de aprovação será criada e o pedido não poderá voltar ao " +;
                    "status 'em elaboração'.", "Pedido Em Elaboração")
                GravaElab()
            EndIf
        EndIf
    EndIf

Return Nil

/*/{Protheus.doc} GravaElab
Atualiza aCols e em caso de tela, atualiza variável pública presente no fonte ZCOMF028/029 para não gravar errado no banco de dados.

@type   Static Function
@author Rafael Riego
@since  22/01/2026
@Obs    Id 542
/*/
Static Function GravaElab() 

    Local aArea         As Array
    Local cStatus       As Character
    Local nLinha        As Numeric
    Local nPosEmElab    As Numeric

    aArea := {SC7->(GetArea()), GetArea()}

    DbSelectArea("SC7")

    //Só preenche caso o campo customizado esteja no dicionário de dados
    If (nPosEmElab := AScan(aHeader, {|cabecalho| cabecalho[2] == "C7_XSTATU2"})) > 0
        cStatus := IIf(__lGrvElab, "1", "2")
        For nLinha := 1 To Len(aCols)
                aCols[nLinha][nPosEmElab] := cStatus
        Next nLinha
    EndIf
    //Atualiza campo de tela quando não for rotina automática
    If Type("cC7_XSTAT2") == "C"
        cC7_XSTAT2 := cStatus
    EndIf

    AEval(aArea, {|area| FwRestArea(area)})

Return Nil

/*/{Protheus.doc} F0144810
Atribui valor informado por parâmetro na variável static __lGrvElab. Usado para resetar a variável no final do pedido (PE MT120FIM).

@type   User Function
@author Rafael Riego
@since  22/01/2026
@Obs    Id 542
/*/
User Function F0144810(lGrvElabor As Logical)

    Default lGrvElabor := .F.

    __lGrvElab := lGrvElabor

Return Nil
