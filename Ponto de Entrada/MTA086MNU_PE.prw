#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} MTA086MNU
Ponto de Entrada menu Grupo de Compras, acrescenta dados no menu 
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 14/03/2026
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function MTA086MNU()
Local _aParam       := PARAMIXB[1]                                 As Array
Local _aRotina      := _aParam
    //AAdd(_aRotina, {"Audit Plano Contas" , "U_ZGENAUDIT('SAJ',SAJ->(Recno()))", 0, 2, 0, NIL})
	ADD OPTION _aRotina TITLE 'Audit Trail'    	ACTION 'U_ZGENAUDIT("SAJ",SAJ->(Recno()))'	OPERATION 6 ACCESS 0
Return _aRotina
