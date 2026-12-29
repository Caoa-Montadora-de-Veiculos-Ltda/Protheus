#INCLUDE "PROTHEUS.CH"

/*/{Protheus.doc} MT120LOK
Ponto de entrada localizado no linha OK.

@type       User Function
@author     Denis Amaral Galvani
@update     Rafael Riego, validação correta do centro de custo quando não informado rateio
@since      20/05/19
@project    CAOA
@param      lInclusao, logical, se é inclusão ou não
/*/
User Function MT120LOK() As Logical

    Local cCCusto   As Character
    Local lRateio   As Logical
    Local lRetorno  As Logical
    Local cProduto  As Character
    Local cClassif  As Character
    Local cMovEst   As Character
    Local cDesatv   As Character
    Local nPosIC    := 0
    Local nPosDesat := 0


    cCCusto     := aCols[n][AScan(aHeader, {|header| AllTrim(header[2]) == "C7_CC"})]
    lRateio     := aCols[n][AScan(aHeader, {|header| AllTrim(header[2]) == "C7_RATEIO"})] == "1"
    cProduto    := aCols[n][AScan(aHeader, {|header| AllTrim(header[2]) == "C7_PRODUTO"})]
    cClassif    := aCols[n][AScan(aHeader, {|header| AllTrim(header[2]) == "C7_XTPSC"})]
    cMovEst     := aCols[n][AScan(aHeader, {|header| AllTrim(header[2]) == "C7_XMOVEST"})]
    nPosDesat   := AScan(aHeader, {|header| AllTrim(header[2]) == "C7_XDESATV"})
    cDesatv     := IIf(nPosDesat > 0, aCols[n][nPosDesat], "")

    lRetorno    := .T.

    //Apenas linhas não deletadas - Adicionar validações abaixo
    If !(aCols[n][Len(aHeader) + 1])
        /*Id 222 -  Retirado trecho de validação da SCH pois o fonte padrão já valida as amarrações
                    Apenas validando quando linha não deletada + sem rateio + CC em branco */
        If !lRateio .And. Empty(cCCusto)
            lRetorno := .F.
            Help(Nil, Nil, "Centro de Custo", Nil, "Centro de Custo não informado.", 1, 0, Nil, Nil, Nil, Nil, Nil,;
                {"Informe um Centro de Custo para prosseguir."})
        EndIf

        //Valida Centro de Custo linha a linha (caso não tenha rateio)
        If lRetorno .And. !lRateio
            lRetorno := U_CMVDCOM02(cCCusto, .T.)
        EndIf

        //Gap 051
        lRetorno := lRetorno .And. U_F0105102(cProduto, cClassif)

        //ID 237 - Não permite avançar a linha do Pedido de Compra quando o item - Edson Bella - TOTVS
        //for de Uso e Consumo e o Gera Estoque (C7_XMOVEST)
        //for do tipo Ativo e o Cont. Unitar (C7_XDESATV)
        //não estiver preenchido
        //MIT031 ID244 - 13/11/2026 - Gera Estoque no 2 e no 5 (lista de 6; era o 4), pela U_F0124401; exceção do CMV_TESINT mantida;
        //Chamado 001066 - 11/12/2026 - trava do Cont. Unitar religada (estava comentada)

       	If lRetorno
            If !U_F0124401("FILEXC", AllTrim(xFilial()))
                If U_F0124401("GERAEST", cClassif) .And. Empty(cMovEst)
                    lRetorno := .F.
                    Help(Nil, Nil, "MT120LOK", Nil, "Verificar o campo Gera Estoque.", 1, 0, Nil, Nil, Nil, Nil, Nil,;
                            {"Informar Gera Estoque para a classificação " + AllTrim(cClassif) + " - " + U_F0124401("DESCR", cClassif) + "."})
                EndIf
            EndIf
            //Chamado 001066 - 11/12/2026 - Cont. Unitar (C7_XDESATV) obrigatório na classificação do Ativo ou em produto do
            //tipo AI, em todas as filiais. Regra na U_F0124401; a confirmação do pedido valida todas as linhas (MT120OK).
            If lRetorno .And. nPosDesat > 0
                lRetorno := U_F0124401("VALIDCU", cClassif, cProduto, cDesatv)
            EndIf

            //MIT031 ID244 - Ordem Interna = Item Contábil (C7_ITEMCTA), obrigatória nas classificações 1 a 4 (U_F0124401)
            If lRetorno
                nPosIC   := AScan(aHeader, {|header| AllTrim(header[2]) == "C7_ITEMCTA"})
                lRetorno := U_F0124401("VALIDOI", cClassif, "SC7", IIf(nPosIC > 0, aCols[n][nPosIC], Nil), IIf(lRateio, "1", "2"))
            EndIf
        EndIf

        If FindFunction("U_F0122608") .And. lRetorno .And. FwIsInCallStack("CN121Encerr")
            U_F0122608(cProduto, aCols[n][AScan(aHeader, {|header| AllTrim(header[2]) == "C7_ITEMED"})])
        EndIf
    EndIf

Return lRetorno
