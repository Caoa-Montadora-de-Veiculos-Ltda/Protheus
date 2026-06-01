#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} GFEA61F1
Ponto de Entrada menu TARIFA DA TABELA DE FRETE, acrescenta dados no menu 
@author 	 
@since 		
@history 	GAP588 - Inclusão da chamada do Audit  DAC 15/03/2026
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function GFEA61F1()
Local _aRotUser := {}
    AAdd(_aRotUser , {"Audit Trail" , "U_ZGENAUDIT('GV6',GV6->(Recno()))", 0, 0, 0, NIL})
    
Return _aRotUser

