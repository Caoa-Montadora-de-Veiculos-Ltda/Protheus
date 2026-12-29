#INCLUDE 'TOTVS.CH'
#INCLUDE 'FWMVCDEF.CH'
/*/{Protheus.doc} F0102530
			Esta rotina retorna as permissões do usuário / Layout solicitados
            Baseado nas tabelas P41            
            
@author 	Alexandre Caetano
@since 		07/08/2025
@version 	12.1.2410
@type 		User function
@param      cLayout     ,character  ,Código do Layout P02
            cUsuario    ,character  ,Usuário
            cAcao       ,character  ,ação 
                                            ["I"]-Inclusão
                                            ["A"]-Alteração
                                            ["E"]-Exclusão
                                            ["B"]-Baixa
                                            ["S"]-Estorno Baixa
                                            ["C"]-Compensação
                                            ["T"]-Estrorno Compensação

@return     lRet        ,logical    ,retorna acesso para a ação solicitada [.t.=permitido/.f.=sem acesso]
                                
/*/         
User Function F0102530( cLayout     as character    ,;
                        cUsuario    as character    ,;
                        cAcao       as character     ;
                      )

    Local aAreas        as array
    Local lRet          as logical

    Default cLayout     := ""
    Default cUsuario    := ""
    Default cAcao       := ""
    
    aAreas 	            :=  {   P40->( FWGetArea() )    ,;
                                P41->( FWGetArea() )	,;
                                FWGetArea()   	         ;
                            }

    lRet                := .f.

    dbSelectArea("P40")
    P40->(dbSetOrder(2) ) //P40_FILIAL + P40_LAYP02

    if P40->( msSeek( FWxFilial("P40") + cLayout ) )

        if P40->P40_ATIVO == "1"

            dbSelectArea("P41")              
            P41->(dbSetOrder(1) ) //P41_FILIAL + P41_LAYP02 + P41_USUARI

            if P41->( msSeek( FWxFilial("P41") + cLayout + cUsuario ) )

                if      cAcao == "I"    .and. P41->P41_INCLUI == "1"
                    lRet    := .t.
                elseif  cAcao == "A"    .and. P41->P41_ALTERA == "1"        
                    lRet    := .t.
                elseif  cAcao == "E"    .and. P41->P41_EXCLUI == "1"
                    lRet    := .t.
                elseif  cAcao == "B"    .and. P41->P41_BAIXA  == "1"
                    lRet    := .t.
                elseif  cAcao == "S"    .and. P41->P41_ESTBAI == "1"
                    lRet    := .t.
                elseif  cAcao == "C"    .and. P41->P41_COMPEN == "1"
                    lRet    := .t.
                elseif  cAcao == "T"    .and. P41->P41_ESTCOM == "1" 
                    lRet    := .t.
                endif

            Endif
        Else
            lRet    := .t.
        Endif

    Endif

    aEval( aAreas	,{|x| FWRestArea(x)} )

Return( lRet )
