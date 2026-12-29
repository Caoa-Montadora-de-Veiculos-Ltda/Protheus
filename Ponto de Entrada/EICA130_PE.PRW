#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} EICA130
Ponto de Entrada em MVC NCM .                 
@author 	 
@since 		
@history 	07/12/2020 CAOA - Valter Carvalho 
            Alteração no cadastro de N.C.M refletindo no cadastro de Produtos
            
            GAP588 - Inclusão da chamada do Audit  DAC 21/03/2026
			Implementado chaamada do Audit Trail para o cadastro de NCM rotina MENU
@version 	P11,P12
@database 	ORACLE
@See 
/*/

User Function EICA130()

    If ParamIxb == 'GRV_CPOS'
        If FindFunction("U_ZEICF006")
            U_ZEICF006() // ataliza campos na SB1
        Endif
    Elseif ParamIxb == 'MENU'
	    ADD OPTION aRotina TITLE 'Audit Trail'    	ACTION 'U_ZGENAUDIT("SYD",SYD->(Recno()))'	OPERATION 6 ACCESS 0
    EndIf 

Return Nil

