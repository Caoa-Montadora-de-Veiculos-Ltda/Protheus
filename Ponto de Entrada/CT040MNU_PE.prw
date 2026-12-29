#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} CT040MNU
Ponto de Entrada menu Item Contabil, acrescenta dados no menu 
@author      
@since         
@history     GAP588 - Inclusão da chamada do Audit  DAC 14/03/2026
@version     P11,P12
@database     ORACLE
@See 
/*/

User Function CT040MNU()
Local _aParam       := PARAMIXB[1]                                 As Array
Local _aRotina      := _aParam
    //AAdd(_aRotina, {"Audit Plano Contas" , "U_ZGENAUDIT('CT1',CT1->(Recno()))", 0, 2, 0, NIL})
// Trecho descontinuado BSO MigCli
//     ADD OPTION _aRotina TITLE 'Audit Trail'        ACTION 'U_ZGENAUDIT("CTD",CTD->(Recno()))'    OPERATION 6 ACCESS 0
    aAdd(_aRotina, {'Audit Trail', 'U_ZGENAUDIT("CTD",CTD->(Recno()))', 0, 6, 0, .F.})
Return _aRotina
