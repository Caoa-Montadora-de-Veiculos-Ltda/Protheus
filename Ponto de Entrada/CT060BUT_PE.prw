#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} CT060BUT
Ponto de Entrada menu Classe Valor, Retorna dados para o menu 
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 14/03/2026
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function CT060BUT()
Local _aRotina       :=  AClone(PARAMIXB)   as Array //PARAMIXB[1]                                       As Array
    AAdd(_aRotina, {"Audit Trail" , "U_ZGENAUDIT('CTH',CTH->(Recno()))", 0, 0, 0, NIL})
Return _aRotina

