#Include "TOTVS.ch"

/*/{Protheus.doc} F0120801
Função que realiza a gravação de campos extras no final da inclusão da nota fiscal de devolução.
Obs.: necessário estar posicionado na nota fiscal (SF1) e no primeiro item da nota(SD1).

@type       User Function
@author     Rafael Riego
@since      18/09/2025
@project    CAOA
@param      cAliasTit, character, Alias do título SE1 ou SE2
/*/
User Function F0120801(cAliasTit As Character)

    Local aArea As Array

    Default cAliasTit := IIf(Type("cArqSE") == "C", cArqSE, "") //variável private função ADupCred - Fonte MATXATU

    aArea := {SE1->(GetArea()), SED->(GetArea()), GetArea()}

    If cAliasTit == "SE1"
        RecLock("SE1", .F.)
        SE1->E1_HIST    := IIF("N" $ SF1->F1_TIPO, "Nota Fiscal ref" + SF1->F1_DOC, "Nota de Devolução ref NF Venda " + SD1->D1_NFORI)
        SE1->E1_XCHASSI := SD1->D1_CHASSI
        SE1->E1_XTPSAP  := Posicione("SED", 1, FwXFilial("SED") + SE1->E1_NATUREZ, "ED_XTIPO")
        //Chamado 001087 - NCC da devolução: Tipo CAOA "DV" e campos CAOA do título da NF de origem
        If SF1->F1_TIPO == "D"
            U_F0120802()
        EndIf
        U_F0120301(.T.)
        SE1->(MsUnlock())
    EndIf

    AEval(aArea, {|area| RestArea(area)})
    FwFreeArray(aArea)

Return Nil

/*/{Protheus.doc} F0120802
Chamado 001087 - NCC gerado pela nota fiscal de devolução (SF1 tipo D).
Grava o Tipo CAOA "DV" (Devolução) e copia do título da NF de venda de origem
(SD1->D1_NFORI/D1_SERIORI -> SF2 -> SE1 pelo F2_PREFIXO/F2_DUPL) os campos
E1_XEMP, E1_XDIVIS, E1_XFIL, E1_XNUMATR e E1_XREFER que estiverem vazios no NCC.
Usa a mesma parcela do NCC quando existir na origem; senão a primeira parcela.
Obs.: o SE1 do NCC deve estar posicionado e travado (RecLock) por quem chama;
a origem é lida por SQL para não desposicionar nem destravar o SE1.

@type       User Function
@author     Joni
@since      21/12/2026
@project    CAOA
/*/
User Function F0120802()

    Local cAliasOri As Character
    Local cParcNCC  As Character
    Local cTipoOri  As Character
    Local aOrig     As Array

    aOrig     := {}
    cParcNCC  := SE1->E1_PARCELA
    cAliasOri := GetNextAlias()

    BeginSql Alias cAliasOri
        SELECT  SE1.E1_PARCELA, SE1.E1_TIPO, SE1.E1_XEMP, SE1.E1_XDIVIS, SE1.E1_XFIL, SE1.E1_XNUMATR, SE1.E1_XREFER
        FROM    %Table:SD1% SD1
        INNER JOIN %Table:SF2% SF2
            ON  SF2.F2_FILIAL  = %xFilial:SF2%
            AND SF2.F2_DOC     = SD1.D1_NFORI
            AND SF2.F2_SERIE   = SD1.D1_SERIORI
            AND SF2.F2_CLIENTE = SD1.D1_FORNECE
            AND SF2.F2_LOJA    = SD1.D1_LOJA
            AND SF2.%NotDel%
        INNER JOIN %Table:SE1% SE1
            ON  SE1.E1_FILIAL  = %xFilial:SE1%
            AND SE1.E1_PREFIXO = SF2.F2_PREFIXO
            AND SE1.E1_NUM     = SF2.F2_DUPL
            AND SE1.E1_CLIENTE = SF2.F2_CLIENTE
            AND SE1.E1_LOJA    = SF2.F2_LOJA
            AND SE1.%NotDel%
        WHERE   SD1.D1_FILIAL  = %xFilial:SD1%
            AND SD1.D1_DOC     = %Exp:SF1->F1_DOC%
            AND SD1.D1_SERIE   = %Exp:SF1->F1_SERIE%
            AND SD1.D1_FORNECE = %Exp:SF1->F1_FORNECE%
            AND SD1.D1_LOJA    = %Exp:SF1->F1_LOJA%
            AND SD1.D1_NFORI   <> ' '
            AND SD1.%NotDel%
        ORDER BY SD1.D1_ITEM, SE1.E1_PARCELA
    EndSql

    While (cAliasOri)->(!EoF())
        cTipoOri := AllTrim((cAliasOri)->E1_TIPO)
        //ignora abatimentos (XX-), créditos e provisórios: o título da venda é o principal
        If !(Right(cTipoOri, 1) == "-" .Or. cTipoOri $ "NCC|RA|PR")
            If Empty(aOrig) .Or. (cAliasOri)->E1_PARCELA == cParcNCC
                aOrig := {(cAliasOri)->E1_XEMP, (cAliasOri)->E1_XDIVIS, (cAliasOri)->E1_XFIL, (cAliasOri)->E1_XNUMATR, (cAliasOri)->E1_XREFER}
                If (cAliasOri)->E1_PARCELA == cParcNCC
                    Exit
                EndIf
            EndIf
        EndIf
        (cAliasOri)->(DbSkip())
    EndDo
    (cAliasOri)->(DbCloseArea())

    SE1->E1_XTPSAP := "DV"

    If !Empty(aOrig)
        If Empty(SE1->E1_XEMP)
            SE1->E1_XEMP := aOrig[1]
        EndIf
        If Empty(SE1->E1_XDIVIS)
            SE1->E1_XDIVIS := aOrig[2]
        EndIf
        If Empty(SE1->E1_XFIL)
            SE1->E1_XFIL := aOrig[3]
        EndIf
        If Empty(SE1->E1_XNUMATR)
            SE1->E1_XNUMATR := aOrig[4]
        EndIf
        If Empty(SE1->E1_XREFER)
            SE1->E1_XREFER := aOrig[5]
        EndIf
        FwFreeArray(aOrig)
    EndIf

Return Nil
