#Include "Totvs.ch"
/*/{Protheus.doc} SE5FI080
O ponto de entrada SE5FI080 será executado para gravar dados complementares na tabela SE5, FK2 e FK6. 
@type user function
@author Denis Rodrigues
@since 21/08/2026
@history 04/12/2026, Joni (TOTVS), Chamado 001041 (MIT031 GAP227): na Baixa em Massa/Lote CAOA (U_F0143201)
acrescenta ao cCamposE5 a referência bancária do lote (E5_XBCOEM, E5_XBXFIL, E5_XBXCTB), lida pelo LP da baixa
@version version
@param param_name, param_type, param_descr
@return return_var, return_type, return_description
@example(examples)
@see (links_or_references)
/*/
User Function SE5FI080()

    Local aArea     := FWGetArea()
    Local cCamposE5 := ParamIxb[1] 
    Local oSubModel := ParamIxb[2] 

    If oSubModel:cID == "FK2DETAIL" .And. !Empty( SE2->E2_XIDPART )
        /* 
        +------------------------------------+
        | Denis Rodrigues - 21/08/2026       |	
        | GAP 232 - Integração Patrimonial   |
        | Trecho para gravação dos campos de |
        | controle de integração da Natureza |
        +------------------------------------+ */
        Reclock("SE2",.F.)
            SE2->E2_XBXRM  := "B"
            SE2->E2_XBXDRM := CtoD("//")
        SE2->(MsUnlock())
    EndIf 

    //Chamado 001041 (GAP227) - Baixa em Massa/Lote CAOA: referência bancária do lote gravada antes do LP
    If FindFunction("U_F432E5C") .And. ValType(cCamposE5) == "C"
        cCamposE5 += U_F432E5C()
    EndIf

    FWRestArea( aArea )

Return( cCamposE5 )
