#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} CN230ROT
Ponto de Entrada menu tipos de planilhau 
@author      
@since         
@history     GAP588 - Inclusão da chamada do Audit  DAC 14/03/2026
@version     P11,P12
@database     ORACLE
@See 
/*/

User Function CN230ROT()
// Trecho descontinuado BSO MigCli
//Local _aRotina      := {}
//    //AAdd(_aRotina, {"Audit Plano Contas" , "U_ZGENAUDIT('CT1',CT1->(Recno()))", 0, 2, 0, NIL})
//    ADD OPTION _aRotina TITLE 'Audit Trail'        ACTION 'U_ZGENAUDIT("CNL",CNL->(Recno()))'    OPERATION 6 ACCESS 0
//Return _aRotina
Local aRotina      := {}
    //AAdd(aRotina, {"Audit Plano Contas" , "U_ZGENAUDIT('CT1',CT1->(Recno()))", 0, 2, 0, NIL})
    aAdd(aRotina, {'Audit Trail', 'U_ZGENAUDIT("CNL",CNL->(Recno()))', 0, 6, 0, .F.})
Return aRotina
