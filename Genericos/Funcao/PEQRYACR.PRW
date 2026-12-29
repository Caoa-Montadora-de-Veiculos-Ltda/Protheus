#Include 'Protheus.ch'
#Include 'TopConn.ch'
#include "rwmake.ch"
#include "TOTVS.ch"
/*/{Protheus.doc} ZPECF013
@param  	
@author 	CAOA - A.Carlos
@version  	P12.1.23
@since  	06/05/2022
@return  	NIL
@obs         
@project
@history    Alterar a query da analise de crédito.   
/*/	
User Function PEQRYACR()
    
	Local aArea		        := GetArea()
    Local _cGrpPec  := AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033001")) // GAP474 - FRANCO DA ROCHA
    
    Private cAliasFiltro    := ""
    Private cQuery          := ""
    Private cCliente        := ""
    Private cLoja           := ""

    If ( AllTrim(FWCodFil()) $ _cGrpPec ) // GAP474 - FRANCO DA ROCHA

        cQuery := U_ZPECF018()
    
    EndIf

    RestArea(aArea)

Return(cQuery)
