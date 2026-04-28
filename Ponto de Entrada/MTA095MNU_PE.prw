#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} MTA095MNU
Ponto de Entrada menu Cadastro de Aprovadores, acrescenta dados no menu 
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 18/03/2026
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function MTA095MNU()
Local _aParam       := PARAMIXB[1]                                 As Array
Local _aRotina      := _aParam
    AAdd(_aRotina, {"Audit Trail" , "U_ZGENAUDIT('SAK',SAK->(Recno()))", 0, 0, 0, NIL})
Return _aRotina
