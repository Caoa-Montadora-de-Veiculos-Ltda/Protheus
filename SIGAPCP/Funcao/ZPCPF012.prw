#INCLUDE "PROTHEUS.CH"

/*/
@param  	
@author   	Antonio Oliveira
@version  	P12.1.33
@since  	   13/04/2026
@return  	NIL
@obs        Ativar manutenção no PCP 
@project
@history    Chamado pelo PE MA200BUT_PE
/*/
User Function ZPCPF012(cProduto,lAltera)
Local _lRet	 := .T.

IF lAltera

    WHILE SGG->GG_COD = cProduto

		IF SGG->(RecLock("SGG",.F.))
			SGG->GG_STATUS := '1' 
			SGG->(MSUnlock())  
		ENDIF
		
		SGG->(DbSkip()) 		
		
	END
		
ENDIF
    
Return(_lRet) 
