#include "totvs.ch"
#Include "Protheus.Ch"
#Include "TopConn.Ch"

/*/{Protheus.doc} ZFJOB001.PRW
Função de acionamento manual do JOB com interface de tela
@author Roberto Marques
@since 27/08/2024
@version 1.0
@type function
/*/
User Function ZFINF052()
    Local aParam := {FwCodEmp(), FwFilial()}        
    U_ZFJOB001(aParam)
REturn
