
/*/{Protheus.doc} F0120110
            Retorna cliente/loja para geração do título de reembolso de viagem

@type       User Function
@author     Alexandre Caetano
@since      12/06/2026
@aParam     
@Return     aCliDest    ,array  ,[1] - Cliente
                                 [2] - Loja    
/*/
User Function F0120110( cCliOri     as character    ,;
                        cLojaOri    as character    ,;
                        cPartic     as character     ;
                      )

    Local aCliDest      as character

    aCliDest            := Array(2)     //[1] - Cliente 
                                        //[2] - Loja                                            

    //Posicionando o ponteiro do RD0 no registro do cliente participante  
    RD0->( dbSetOrder(1) )//RD0_FILIAL+RD0_CODIGO

    If RD0->( msSeek( xFilial("RD0") + cPartic ) )

        If !Empty( RD0->RD0_XCLIENT ) .And.  !Empty( RD0->RD0_XLOJA )

            aCliDest[1] := RD0->RD0_XCLIENT
            aCliDest[2] := RD0->RD0_XLOJA  

        Else 

            aCliDest[1] := cCliOri
            aCliDest[2] := cLojaOri

        EndIf   

    Else

        aCliDest[1] := cCliOri
        aCliDest[2] := cLojaOri

    EndIf
 
Return( aCliDest )
