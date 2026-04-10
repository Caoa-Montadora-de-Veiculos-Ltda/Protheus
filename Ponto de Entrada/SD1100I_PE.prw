#include "totvs.ch"

/*/{Protheus.doc} SD1100I
Ponto de Entrada após a Inclusão da SD1 no Documento de Entrada
@type function
@version 1.00
@author Indefinido
@since 00/00/0000
/*/
User Function SD1100I()

    If Findfunction("U_CMVEST03")
        U_CMVEST03()
    EndIf

    // Função para validar D1_NUMSEQ duplicado. Se Encontra no Fonte SD1140I_PE.PRW
    If Findfunction("U_fValiNUmSeq")
        U_fValiNUmSeq()
    EndIf
Return()
