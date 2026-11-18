#include "protheus.ch"

/*/{Protheus.doc} MT410CPY
Ponto de Entrada após a cópia de todos os dados no grid e validação da cópia.
@type function
@version 1.00
@author Luiz Alves Felizardo
@since 16/11/2026
@return logical, True para permitir a cópia, False para impedir a cópia
/*/
User Function MT410CPY() as logical

    Local aArea     := FwGetArea()           as array
    Local aAreaSF4  := FwGetArea("SF4")      as array
    Local lRet      := .T.                   as logical
    Local nPosOper  := GdFieldPos("C6_OPER") as numeric
    Local nPosTes   := GdFieldPos("C6_TES")  as numeric
    Local nLinAtu   := 0                     as numeric
    Local cFilSF4   := FWxFilial("SF4")      as character

    //Percorrendo linhas da grid 
    For nLinAtu := 1 To Len(aCols)
        //Se encontrar o campo na grid, sobrepõe o valor
        If nPosOper > 0 .AND. nPosTes > 0 .AND. Empty(aCols[nLinAtu][nPosOper])
            If SF4->(MsSeek(cFilSF4 + aCols[nLinAtu][nPosTes]))
                aCols[nLinAtu][nPosOper] := SF4->F4_XOPER
            EndIf
        EndIf
    Next nLinAtu
 
    RestArea(aArea)
    RestArea(aAreaSF4)
Return lRet
