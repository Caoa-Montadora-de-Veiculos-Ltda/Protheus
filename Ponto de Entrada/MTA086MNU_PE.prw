#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} MTA086MNU
Ponto de Entrada menu Grupo de Compras, acrescenta dados no menu 
@author      
@since         
@history     GAP588 - Inclusão da chamada do Audit  DAC 14/03/2026
@version     P11,P12
@database     ORACLE
@See 
/*/

User Function MTA086MNU()
Local _aRotina       := PARAMIXB[1]                                 As Array
    //AAdd(_aRotina, {"Audit Plano Contas" , "U_ZGENAUDIT('SAJ',SAJ->(Recno()))", 0, 2, 0, NIL})
// Trecho descontinuado BSO MigCli
//    ADD OPTION _aRotina TITLE 'Audit Trail'        ACTION 'U_ZGENAUDIT("SAJ",SAJ->(Recno()))'    OPERATION 6 ACCESS 0
    aAdd(_aRotina, {'Audit Trail', 'U_ZGENAUDIT("SAJ",SAJ->(Recno()))', 0, 6, 0, .F.})
Return _aRotina
