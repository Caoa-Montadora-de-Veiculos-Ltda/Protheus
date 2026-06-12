#Include "Protheus.ch"

/*/{Protheus.doc} A261TOK_PE
@author 	Evandro Mariano
@version  	P12.1.23
@since  	14/07/2023
@return  	NIL
@obs        Ponto de entrada do MATA261
@project
@history    
*/ 
 
User Function A261TOK()
Local _lRet         := .F.
Local _aArea        := GetArea()
Local _cGrpMot      := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))
//Local _cGrpPec      := AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033001"))
Local _cFilFR       := AllTrim(SuperGetMV("CMP_FIL301",,"2010033003")) 
Local _cFilRT       := AllTrim(SuperGetMV("CMP_FIL401",,"2010044001"))                                                                                                                                                                                                                                            "
     
    //If ( AllTrim(FwCodEmp()) == "2010" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Anapolis
    //MONTADORA - ATUAL 2010   
   If ( AllTrim(FWCodFil()) $ _cGrpMot ) //ANAPOLIS  GAP474
        _lRet := .T.
    //ElseIf ( ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) .Or. ( AllTrim(FwCodEmp()) == "9010" .And. AllTrim(FwFilial()) == "HAD1" ) ) //Empresa 02-Franco da Rocha | 90- HMB
    //FRANCO - ATUAL 2020
   ElseIf ( AllTrim(FWCodFil()) $ _cFilFR )   //FRANCO DA ROCHA GAP474
         If lAutoma261 == .F. //executa somente quando não é execauto.
   		    _lRet := U_ZESTF010()
        Else
            _lRet     := .T.
        EndIf
   ElseIf ( AllTrim(FWCodFil()) $ _cFilRT )   //Raposo Tavares GAP474
        _lRet := .T.
   EndIf
RestArea(_aArea)
Return(_lRet)
