#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} F050ROT
Ponto de Entrada menu Contas a Pagar, acrescenta dados no menu 
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 18/03/2026
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function F050ROT()
Local _aParam       := PARAMIXB[1]                                 As Array
Local _aRotina      := _aParam
    //AAdd(_aRotina, {"Audit Plano Contas" , "U_ZGENAUDIT('CT1',CT1->(Recno()))", 0, 2, 0, NIL})
	ADD OPTION _aRotina TITLE 'Audit Trail'    	ACTION 'U_ZGENAUDIT("SE2",SE2->(Recno()))'	OPERATION 6 ACCESS 0
Return _aRotina
