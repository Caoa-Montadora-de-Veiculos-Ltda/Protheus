#INCLUDE "TOTVS.CH"
/*/{Protheus.doc} OS010END
Inclui ou Altera Tabela de Preço
@type     function
@author      Eurai Rapelli
@since       2023.01.01
/*/
User Function OS010END()
Local nTipo     := ParamIXB[01] as numeric
Local nOpc      := ParamIXB[02] as numeric


    if DA0->DA0_ATIVO == "1"
        if cTabGara == "S"
            PUTMV('CMV_PECTGA',DA0->DA0_CODTAB)
        Else
            PUTMV('CMV_PECTPR',DA0->DA0_CODTAB)
        EndIf
    EndIf


Return
