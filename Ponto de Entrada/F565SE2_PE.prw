#include "totvs.ch"


/*/{Protheus.doc} F0129101

Esta rotina tem como finalidade informar dados necessários à gravação complementar 
dos titulos gerados após a liquidação.

@author 	Gilvan Reis
@since  	28/01/26

/*/

User Function F565SE2()

    Local aTpCaoa := {}

    //aadd(aTpCaoa,{"E2_XTPSAP","TI"})
    SED->(dbSetOrder(1))
	IF SED->(DBSeek(xFilial("SED") + SE2->E2_NATUREZ))
		SE2->E2_XTPSAP	:= SED->ED_XTIPO
	Endif

Return aTpCaoa
