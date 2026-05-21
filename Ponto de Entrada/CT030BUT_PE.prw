#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} CT030BUT
Ponto de Entrada menu Centro de Custo Valor, acrescenta dados para o menu 
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 19/03/2026
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function CT030BUT()
Local _aRotina       :=  AClone(PARAMIXB)   as Array //PARAMIXB[1]                                       As Array
    AAdd(_aRotina, {"Audit Trail" , "U_ZGENAUDIT('CTT',CTT->(Recno()))", 0, 0, 0, NIL})
Return _aRotina
