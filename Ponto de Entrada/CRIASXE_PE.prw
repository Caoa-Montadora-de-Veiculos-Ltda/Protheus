#include "protheus.ch"
 
User Function CRIASXE()
    // o retorno desse ponto de entrada precisa ser nil para tabelas que não serão tratadas
    Local cNum := NIL
    /*Local _aArea := FwGetArea()
    Local cAlias    := paramixb[1]
    Local cCpoSx8   := paramixb[2]
    Local cAliasSx8 := paramixb[3]
    Local nOrdSX8   := paramixb[4]
    */
    Local lCampo := .T.
    Local nTamanho := TamSx3('D2_NUMSEQ')[1]   

    cNum := NextDocSeq(lCampo, nTamanho)

Return cNum
