#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} AF012ROT
Ponto de Entrada menu Plano Contas, acrescenta dados no menu 
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 18/03/2026
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function AF012ROT()
Local _aParam       := PARAMIXB[1]                                      As Array
Local _aRotina      := _aParam                                          As Array
If ValType(_aRotina)  <> "A"
    _aRotina      := {}
Else
// Trecho descontinuado BSO MigCli
//    ADD OPTION _aRotina TITLE 'Audit Trail'        ACTION 'U_ZGENAUDIT("SN1",SN1->(Recno()))'    OPERATION 6 ACCESS 0
    aAdd(_aRotina, {'Audit Trail', 'U_ZGENAUDIT("SN1",SN1->(Recno()))', 0, 6, 0, .F.})
Endif
Return _aRotina
