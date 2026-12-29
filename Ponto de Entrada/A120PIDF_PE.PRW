#Include "Protheus.ch"
#INCLUDE "RWMAKE.CH"

/*/{Protheus.doc} A120PIDF
Ponto de entrad que altera o filtro da solicitaçao de compras/contrato de parceria.
https://tdn.totvs.com.br/display/public/PROT/A120PIDF+-+Exclui+Filtro+nas+tabelas+SC1
@type Function

@author Joni Lima do Carmo
@since 12/09/2019
@version P12
/*/
User Function A120PIDF()

    Local _cRestrito    := GetNewPar("MV_CLRESTR", "ZRES")
    Local cVar1         := ' C1_APROV <> "R" .AND. C1_APROV <> "B" '
    Local cVar2         := " C1_APROV <> 'R' AND C1_APROV <> 'B' "

    If Pergunte("A120PIDF",.T.)
        If nTipoPed == 2
            cVar1 += ' .AND. C3_FILIAL = "'         + FwXFilial("SC3")  + '" '
            cVar1 += ' .AND. C3_NUM >= "'           + MV_PAR01          + '" '
            cVar1 += ' .AND. C3_NUM <= "'           + MV_PAR02          + '" '
            cVar1 += ' .AND. C3_EMISSAO >= STOD("'  + DToS(MV_PAR03)    + '") ' 
            cVar1 += ' .AND. C3_EMISSAO <= STOD("'  + DToS(MV_PAR04)    + '") '

            cVar1 += ' .AND. ((C3_XTPREQ $ "'       + _cRestrito        + '" ' 
            cVar1 += ' .AND. C3_FORNECE = "'        + ca120Forn         + '" '
            cVAr1 += ' .AND. C3_LOJA = "'           + ca120Loj          + '") '
            cVar1 += ' .OR. (!C3_XTPREQ $ "'        + _cRestrito        + '")) '
            /*
                    If !Empty(cC7_XTPREQ)
                        cVar1 += ' .AND. C3_XTPCON == "'+cC7_XTPREQ+'" '
                        If cC7_XTPREQ $ _cRestrito
                            cVar1 += ' .AND. C3_FORNECE == "'+ca120Forn+'" '
                            cVAr1 += ' .AND. C3_LOJA == "'+ca120Loj+'" '
                        EndIf
                    EndIf
            */
            cVar2 += " AND C3_FILIAL = '"           + FwXFilial("SC3")  + "' "
            cVar2 += " AND C3_NUM >= '"             + MV_PAR01          + "' "
            cVar2 += " AND C3_NUM <= '"             + MV_PAR02          + "' "
            cVar2 += " AND C3_EMISSAO >= '"         + DToS(MV_PAR03)    + "' "
            cVar2 += " AND C3_EMISSAO <= '"         + DToS(MV_PAR04)    + "' "

            cVar2 += " AND ((C3_XTPREQ IN ('"       + _cRestrito        + "') "
            cVar2 += " AND C3_FORNECE = '"          + ca120Forn         + "' "
            cVar2 += " AND C3_LOJA = '"             + ca120Loj          + "') "
            cVar2 += " OR (C3_XTPREQ NOT IN ('"     + _cRestrito        + "'))) "
            /* 
                    If !Empty(cC7_XTPREQ)
                        cVar2 += " And C3_XTPCON = '"+cC7_XTPREQ+"' "
                        If cC7_XTPREQ $ _cRestrito
                            cVar2 += " And C3_FORNECE = '"+ca120Forn+"' "
                            cVar2 += " And C3_LOJA = '"+ca120Loj+"' "
                        EndIf
                    EndIf
            */
        Else
            cVar1 += ' .AND. C1_FILIAL = "'         + FwXFilial("SC1")  + '" '
            cVar1 += ' .AND. C1_NUM >= "'           + MV_PAR01          + '" '
            cVar1 += ' .AND. C1_NUM <= "'           + MV_PAR02          + '" '
            cVar1 += ' .AND. C1_EMISSAO >= STOD("'  + DToS(MV_PAR03)    + '") ' 
            cVar1 += ' .AND. C1_EMISSAO <= STOD("'  + DToS(MV_PAR04)    + '") '

            cVar1 += ' .AND. ((C1_XTPREQ $ "'       + _cRestrito        + '" ' 
            cVar1 += ' .AND. C1_FORNECE = "'        + ca120Forn         + '" '
            cVAr1 += ' .AND. C1_LOJA = "'           + ca120Loj          + '") '
            cVar1 += ' .OR. (!C1_XTPREQ $ "'        + _cRestrito        + '")) ' 
            /*
                    If !Empty(cC7_XTPREQ)
                        cVar1 += ' .AND. C1_XTPREQ == "'+cC7_XTPREQ+'" '
                        If cC7_XTPREQ $ _cRestrito
                            cVar1 += ' .AND. C1_FORNECE == "'+ca120Forn+'" '
                            cVAr1 += ' .AND. C1_LOJA == "'+ca120Loj+'" '
                        EndIf
                    EndIf
            */
            cVar2 += " AND C1_FILIAL = '"           + FwXFilial("SC1")  + "' "
            cVar2 += " AND C1_NUM >= '"             + MV_PAR01          + "' "
            cVar2 += " AND C1_NUM <= '"             + MV_PAR02          + "' "
            cVar2 += " AND C1_EMISSAO >= '"         + DToS(MV_PAR03)    + "' "
            cVar2 += " AND C1_EMISSAO <= '"         + DToS(MV_PAR04)    + "' "

            cVar2 += " AND ((C1_XTPREQ IN ('"       + _cRestrito        + "') "
            cVar2 += " AND C1_FORNECE = '"          + ca120Forn         + "' "
            cVar2 += " AND C1_LOJA = '"             + ca120Loj          + "') "
            cVar2 += " OR (C1_XTPREQ NOT IN ('"     + _cRestrito        + "'))) "
            /*
                    If !Empty(cC7_XTPREQ)
                        cVar2 += " AND C1_XTPREQ = '"+cC7_XTPREQ+"' "
                        If cC7_XTPREQ $ _cRestrito
                            cVar2 += " AND C1_FORNECE = '"+ca120Forn+"' "
                            cVar2 += " AND C1_LOJA = '"+ca120Loj+"' "
                        EndIf
                    EndIf
            */
        EndIf
    EndIf

    Pergunte("MTA120",.F.)

Return {cVar1, cVar2}
