#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} FI040ROT
Ponto de Entrada menu Contas a Receber, acrescenta dados no menu 
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 14/03/2026
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function FI040ROT()
Local _aRotina       :=  AClone(PARAMIXB) as array //PARAMIXB[1]                                 As Array

    //AAdd(_aRotina, {"Audit Plano Contas" , "U_ZGENAUDIT('CT1',CT1->(Recno()))", 0, 2, 0, NIL})
   	ADD OPTION _aRotina TITLE "Audit Trail"    	ACTION "U_ZGENAUDIT('SE1',SE1->(Recno()))"	OPERATION 6 ACCESS 0
   // ADD OPTION _aRotina TITLE "Boletos - CAOA"  ACTION "U_MULTIBOL()"	                    OPERATION 6 ACCESS 0

Return _aRotina
