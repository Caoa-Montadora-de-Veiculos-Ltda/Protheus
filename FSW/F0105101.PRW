#Include "Protheus.ch"
#Include "FwMVCDef.ch"

/*/{Protheus.doc} F0105101
Gatilho do campo Classificacao. Retorna o valor conforme tipo e flag de importacao do produto (B1_TIPO / B1_IMPORT).

@type   function
@author Saulo Colpa
@since  15/04/2026
@param  cProduto, character, Codigo do produto
@return character, "1" (Ordem Interna - Ativo/Imobilizado) | "6" (Servico - Sem Ordem Interna) | "" (usuario preenche)
@history 13/11/2026, TOTVS, MIT031 ID244 - nova lista da Classificacao (6 opcoes): AI passa de "2" para "1" e SV de "5"
         para "6"; codigos pela U_F0124401
/*/
User Function F0105101(cProduto)

    Local cChave  := FwXFilial("SB1") + AllTrim(cProduto)
    Local cTipo   := ""
    Local cRet    := ""

    If (AllTrim(Posicione("SB1", 1, cChave, "B1_IMPORT"))) == "S"
        Return ""
    EndIf

    cTipo := AllTrim(Posicione("SB1", 1, cChave, "B1_TIPO"))

    //MIT031 ID244 - AI -> "1", SV -> "6", demais -> "" (regra na U_F0124401)
    cRet := U_F0124401("GATILHO", cTipo)

Return cRet

/*/{Protheus.doc} F0105102
Valid do campo Classificacao. Exibe HELP bloqueante quando o valor informado for incompativel com o tipo do produto
(AI ou SV) e o produto nao for importado (B1_IMPORT = N).
Cobre tambem a obrigatoriedade: campo vazio com produto nao importado bloqueia a linha.

@type   function
@author Saulo Colpa
@since  15/04/2026
@param  cProduto, character, Codigo do produto
@param  cClassif, character, Valor informado no campo Classificacao
@return logical, .T. valido / .F. invalido
@history 13/11/2026, TOTVS, MIT031 ID244 - nova lista (1 a 6; Estoque e 9 sairam). Com FS_L010511: AI aceita 1 e 4; MC aceita
         2, 4 e 5 (trava nova); SV aceita 3, 4 e 6 (a confirmar). Regras na U_F0124401.
/*/
User Function F0105102(cProduto As Character, cClassif As Character) As Logical

    Local aArea         := FwGetArea()
    Local cChave        := FwXFilial("SB1") + AllTrim(cProduto)
    Local cErro         := ""
    Local cSoluc        := ""
    Local cTipo         := ""
    Local cAceitos      := ""
    Local aCodigos      := {}
    Local nI            := 0
    Local lRet          := .T.
    Local lValidClasf   := SuperGetMv("FS_L010511",.f.,.f.)

    If (AllTrim(Posicione("SB1", 1, cChave, "B1_IMPORT"))) == "S"
        FwRestArea(aArea)
        Return .T.
    EndIf

    If Empty(AllTrim(cClassif))
        cErro  := "O campo [Classificacao] e de preenchimento obrigatorio"  + ;
            " para produtos nao importados (Prod. Import = N-NAO)."
        cSoluc := "Informe a Classificacao antes de confirmar a linha."
        Help(, , "Classificação", , cErro, 1, 0, , , , , , {cSoluc})
        FwRestArea(aArea)
        Return .F.
    EndIf

    //MIT031 ID244 - codigo fora da lista nova (ex.: 9 - Outros, retirado)
    If !U_F0124401("VALIDO", cClassif)
        cErro  := "Classificacao [" + AllTrim(cClassif) + "] nao existe na lista atual."
        cSoluc := "Utilize uma das opcoes do campo Classificacao (" + StrTran(U_F0124401("LISTA"), ";", ", ") + ")."
        Help(, , "Classificação", , cErro, 1, 0, , , , , , {cSoluc})
        FwRestArea(aArea)
        Return .F.
    EndIf

    If lValidClasf
        cTipo := AllTrim(Posicione("SB1", 1, cChave, "B1_TIPO"))

        //MIT031 ID244 - codigos por tipo na U_F0124401 (AI, MC e SV); demais tipos sem restricao
        If !U_F0124401("TIPOOK", cTipo, cClassif)
            aCodigos := StrTokArr(U_F0124401("TIPOS", cTipo), ";")
            For nI := 1 To Len(aCodigos)
                cAceitos += IIf(Empty(cAceitos), "", "; ") + aCodigos[nI] + " - " + U_F0124401("DESCR", aCodigos[nI])
            Next nI
            cErro  := "Classificacao " + AllTrim(cClassif) + " - " + U_F0124401("DESCR", cClassif) +;
                " nao e aceita para produto do tipo " + cTipo + "."
            cSoluc := "Para produtos " + cTipo + ", utilize: " + cAceitos + "."
            Help(, , "Classificação", , cErro, 1, 0, , , , , , {cSoluc})
            FwRestArea(aArea)
            Return .F.
        EndIf
    EndIf

    FwRestArea(aArea)

Return lRet

/*/{Protheus.doc} F0105103
Gravacao de CNE_XTPSC no campo C7_XTPSC dos itens do Pedido de Compras gerado a partir da Medicao (CNTA121).
Chamada pelo PE CN121PED (PE_CN121PED.PRW).
Obtem o modelo ativo do CNTA121 via FwModelActive e percorre a CNEDETAIL para localizar o valor de CNE_XTPSC de cada
produto, inserindo-o no array de itens do PC.

@type	function
@author	Saulo Colpa
@since	15/04/2026
@param	aCabecalho, array, Cabecalho do PC recebido do PE
@param	aItens, array, Itens do PC recebidos do PE
@param  oModel, object, modelo de dados
@return	Nil
/*/
User Function F0105103(aCabecalho As Array, aItens As Array, oModel As Object)

    Local oModelCNE := Nil
    Local aSaveRows := {}
    Local nI        := 0
    Local nL        := 0
    Local nPos      := 0
    Local cProduto  := ""
    Local cXTPSC    := ""

    If oModel == Nil .Or. (oModelCNE := oModel:GetModel("CNEDETAIL")) == Nil
        Return
    EndIf

    For nI := 1 To Len(aItens)

        nPos     := AScan(aItens[nI], {|x| x[1] == "C7_PRODUTO"})
        cProduto := If(nPos > 0, AllTrim(aItens[nI][nPos][2]), "")
        cXTPSC   := ""

        If Empty(cProduto)
            Loop
        EndIf

        // Localiza o item na CNEDETAIL pelo produto
        aSaveRows := FwSaveRows(oModel)
        For nL := 1 To oModelCNE:Length()
            oModelCNE:GoLine(nL)
            If !oModelCNE:IsDeleted() .And. ;
               AllTrim(oModelCNE:GetValue("CNE_PRODUT")) == cProduto
                cXTPSC := AllTrim(oModelCNE:GetValue("CNE_XTPSC"))
                Exit
            EndIf
        Next nL
        FwRestRows(aSaveRows, oModel)

        AAdd(aItens[nI], {"C7_XTPSC", cXTPSC, Nil})

    Next nI

Return Nil

/*/{Protheus.doc} F0105104
Replica o campo C1_XTPSC (Classificacao) da Solicitacao de Compras para o campo C7_XTPSC do Pedido de Compras.
Chamada pelo PE MT120ISC (PE_MT120ISC.PRW), disparado pela funcao A120MovCampos do MATA120 no momento em que o usuario
referencia uma SC no PC. Nesse momento SC1 esta posicionada na SC referenciada e aCols[n] esta populado com os campos
da SC. Utiliza as variaveis privadas do MATA120: aHeader e n.

@type	function
@author	Saulo Colpa
@since	15/04/2026
@return	Nil
/*/
User Function F0105104()

    Local nPos := AScan(aHeader, {|x| AllTrim(x[2]) == "C7_XTPSC"})

    If nPos > 0
        aCols[n][nPos] := AllTrim(SC1->C1_XTPSC)
    EndIf

Return Nil

/*/{Protheus.doc} F0105105
Replica C1_XTPSC da Solicitacao de Compras para CNB_XTPSC da planilha do contrato.
Chamada pelo PE MVC CNTA300 no momento FORMLINEPOS da CNBDETAIL, apos a confirmacao de cada linha da planilha do contrato.
Busca SC1 por CNB_NUMSC + CNB_ITEMSC e aplica LoadValue para nao disparar gatilhos desnecessarios.

@type	function
@author Saulo Colpa
@since	15/04/2026
@param	oModelCNB, object, Modelo da grid CNBDETAIL
@return Nil
/*/
User Function F0105105(oModelCNB As Object)

    Local aAreaSC1  := SC1->(FwGetArea())
    Local cNumSC    := AllTrim(oModelCNB:GetValue("CNB_NUMSC"))
    Local cItemSC   := AllTrim(oModelCNB:GetValue("CNB_ITEMSC"))
    Local cXTPSC    := AllTrim(oModelCNB:GetValue("CNB_XTPSC"))

    If !(Empty(cNumSC)) .And. !(Empty(cItemSC))
        SC1->(DbSetOrder(1))
        If SC1->(MsSeek(FwXFilial("SC1") + cNumSC + cItemSC))
            cXTPSC := AllTrim(SC1->C1_XTPSC)
        EndIf
    EndIf

    oModelCNB:LoadValue("CNB_XTPSC", cXTPSC)

    FwRestArea(aAreaSC1)

Return Nil

/*/{Protheus.doc} F0105106
Posiciona no contrato e obtém o tipo de solicitação.
Também traz o Tipo de Operação do contrato para a medição (U_F0124403, MIT031 ID244, chamado 000992).

@type   function
@author Saulo Colpa
@since  15/04/2026
@param  oModel, object, modelo de dados geral
@return Nil
/*/
User Function F0105106(oModel As Object)

    Local aAreaCNB  := CNB->(FwGetArea())
    Local oModelCNE := oModel:GetModel("CNEDETAIL")
    Local cProduto  := oModelCNE:GetValue("CNE_PRODUT")
    Local cXTPSC    := oModelCNE:GetValue("CNE_XTPSC")
    Local cChave    := oModel:GetValue("CNDMASTER", "CND_FILCTR")   +;
                        oModelCNE:GetValue("CNE_CONTRA")            +;
                        oModelCNE:GetValue("CNE_REVISA")            +;
                        oModelCNE:GetValue("CNE_NUMERO")            +;
                        oModelCNE:GetValue("CNE_ITEM")

    If !(Empty(cProduto))
        CNB->(DbSetOrder(1)) //CNB_FILIAL + CNB_CONTRA + CNB_REVISA + CNB_NUMERO + CNB_ITEM
        If CNB->(MsSeek(cChave))
            While CNB->(!(EoF())) .And.;
                cChave == CNB->(CNB_FILIAL + CNB_CONTRA + CNB_REVISA + CNB_NUMERO + CNB_ITEM)

                If CNB->CNB_PRODUT == cProduto
                    cXTPSC := AllTrim(CNB->CNB_XTPSC)
                    Exit
                EndIf
                CNB->(DbSkip())
            End
        EndIf
    EndIf

    oModelCNE:LoadValue("CNE_XTPSC", cXTPSC)

    FwRestArea(aAreaCNB)

    //MIT031 ID244 - chamado 000992: Tipo de Operação do item do contrato (CNB_XOPER) no item da medição (CNE_XOPER)
    If FindFunction("U_F0124403")
        U_F0124403("CNE", oModel)
    EndIf

Return Nil
