#Include "TOTVS.ch"

/*/{Protheus.doc} A100TR02
			
    Rotina: FINA100 - Baixa de títulos / Lançamentos no SE5
    Objetivo: O ponto de entrada A100TR02 é utilizado durante a gravacao dos dados de transferencia bancaria. 
              Apos gravar o SE5 e antes da atualizacao dos saldos bancarios do registro de entrada destino.

@type 		User Function
@author 	Gilvan Reis
@since 		15/05/2026
@version 	12.1.2410
@param 		
@return 	lRet										
/*/
User Function A100TR02()
    
    Local lEstorno := PARAMIXB

    //Mov. bancario caixa Dealernet - Grava o ID da P46 no movimento bancario de trasnferencia
    IF IsInCallStack("U_xVisZZR") .AND. !lEstorno
        SE5->E5_XIDP46 := P46->P46_ID 
    Endif

Return Nil
