#INCLUDE "PROTHEUS.CH" 
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} MA080MNU
Ponto de Entrada menu TES, acrescenta dados no menu 
@author      
@since         
@history     GAP588 - Inclusão da chamada do Audit  DAC 16/03/2026
@version     P11,P12
@database     ORACLE
@See 
/*/

User Function MA080MNU()
Local _aParam       := PARAMIXB[1]                                 As Array
// Trecho descontinuado BSO MigCli
//Local _aRotina      := _aParam
//    //AAdd(_aRotina, {"Audit Plano Contas" , "U_ZGENAUDIT('CT1',CT1->(Recno()))", 0, 2, 0, NIL})
//    ADD OPTION _aRotina TITLE 'Audit Trail'        ACTION 'U_ZGENAUDIT("SF4",SF4->(Recno()))'    OPERATION 6 ACCESS 0
//Return _aRotina
Local aRotina      := _aParam
    //AAdd(aRotina, {"Audit Plano Contas" , "U_ZGENAUDIT('CT1',CT1->(Recno()))", 0, 2, 0, NIL})
    aAdd(aRotina, {'Audit Trail', 'U_ZGENAUDIT("SF4",SF4->(Recno()))', 0, 6, 0, .F.})
Return aRotina
