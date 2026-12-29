#INCLUDE "PROTHEUS.CH"
#INCLUDE "TOPCONN.CH"

// {Protheus.doc} F240TBOR
// Ponto de Entrada utilizado para bloquear o título recém-gerado com status "E" (Bloqueado).
// Esse status impede a geração do arquivo CNAB enquanto a aprovação não for realizada.
// 09/12/2026 - Joni (TOTVS) - Chamado 001042: PA sem movimento bancário que entra no borderô tem o PCC retido aqui (U_F0119909),
//                             para o CNAB levar o valor líquido
USER FUNCTION F240TBOR()

    ///Inserido por Rodrigo Salomão 17/10/2025 ///INICIO///
    Local aVars  := U_F0102005() //<== Carrega os Dados Salvos
    Local dDtBor := aVars[1]
    ///Inserido por Rodrigo Salomão 17/10/2025 ///FINAL///

    //Chamado 001042: PCC do PA retido no pagamento (SE2 do título posicionada pelo FINA240, dentro da transação do borderô)
    If AllTrim(SE2->E2_TIPO) == "PA" .And. FindFunction("U_F0119909")
        U_F0119909("FINA240")
    EndIf

    //if !SEA->EA_TIPOPAG $ "00"

        RecLock("SEA",.F.)
        Replace EA_APROVAC With "E" // ALTERADO POR RODRIGO DE B PARA E
        //Replace E2_XBLOCKP With "E"
        Replace EA_XDTPAG   With  dDtBor //DVENFIM240 alterado por Rodrigo salomão 13/10/2025
        MsUnlock( )
        FKCOMMIT()

        ///Inserido por Rodrigo Salomão 12/08/2025 ///INICIO///
        Reclock("P01",.T.)
            P01->P01_FILIAL  := SEA->EA_FILIAL            
            P01->P01_PREFIX  := SEA->EA_PREFIXO            
            P01->P01_NUM     := SEA->EA_NUM                
            P01->P01_PARCEL  := SEA->EA_PARCELA            
            P01->P01_PORTAD  := SEA->EA_PORTADO            
            P01->P01_AGEDEP  := SEA->EA_AGEDEP            
            P01->P01_NUMBOR  := SEA->EA_NUMBOR            
            P01->P01_DATBOR  := SEA->EA_DATABOR            
            P01->P01_TIPO    := SEA->EA_TIPO                 
            P01->P01_CART    := SEA->EA_CART                 
            P01->P01_FORNEC  := SEA->EA_FORNECE            
            P01->P01_LOJA    := SEA->EA_LOJA                
            P01->P01_NUMCON  := SEA->EA_NUMCON            
            P01->P01_MODELO  := SEA->EA_MODELO            
            P01->P01_TIPPAG  := SEA->EA_TIPOPAG            
            P01->P01_TRANSF  := SEA->EA_TRANSF            
            P01->P01_SITUAC  := SEA->EA_SITUACA            
            P01->P01_SITUAN  := SEA->EA_SITUANT            
            P01->P01_SALDO   := SEA->EA_SALDO                     
            P01->P01_OCORR   := SEA->EA_OCORR                     
            P01->P01_FILORI  := SEA->EA_FILORIG            
            P01->P01_PORTAN  := SEA->EA_PORTANT            
            P01->P01_AGEANT  := SEA->EA_AGEANT            
            P01->P01_CONTAN  := SEA->EA_CONTANT            
            P01->P01_DEBITO  := SEA->EA_DEBITO            
            P01->P01_CCD     := SEA->EA_CCD                        
            P01->P01_ITEMD   := SEA->EA_ITEMD                          
            P01->P01_CLVLDB  := SEA->EA_CLVLDB            
            P01->P01_CREDIT  := SEA->EA_CREDIT            
            P01->P01_CCC     := SEA->EA_CCC                  
            P01->P01_ITEMC   := SEA->EA_ITEMC                    
            P01->P01_CLVLCR  := SEA->EA_CLVLCR            
            P01->P01_ORIGEM  := SEA->EA_ORIGEM            
            P01->P01_VERSAO  := SEA->EA_VERSAO            
            P01->P01_BORAPI  := SEA->EA_BORAPI            
            P01->P01_APIMSG  := SEA->EA_APIMSG            
            P01->P01_SUBCTA  := SEA->EA_SUBCTA            
            P01->P01_ESPECI  := SEA->EA_ESPECIE            
            P01->P01_APIMAI  := SEA->EA_APIMAIL            
            P01->P01_APILOG  := SEA->EA_APILOG            
            P01->P01_IDTRAN  := SEA->EA_IDTRANS            
            P01->P01_APROVA  := SEA->EA_APROVAC            
            P01->P01_XDTPAG  := SEA->EA_XDTPAG            
        P01->(MsUnlock())
        ///Inserido por Rodrigo Salomão 12/08/2025 ///FINAL///
    //Endif



    if Select("QRYSE2") > 0
        QRYSE2->(DbCloseArea())
    endif

    cQuery := "SELECT SE2.R_E_C_N_O_ AS RecSE2 FROM " + RetSqlName("SE2") +" SE2"
    cQuery += " WHERE D_E_L_E_T_ = ' ' "
    cQuery += " AND E2_NUMBOR = '" + SEA->EA_NUMBOR  + "'"
    cQuery += " AND E2_NUM    = '" + SEA->EA_NUM  + "' "
    cQuery += " AND E2_PREFIXO = '" + SEA->EA_PREFIXO + "' "  //  Aplica o filtro de prefixo corretamente
    //cQuery += " AND E2_TIPO   = '" + _TIPO + "' "          //  Aplica o filtro de tipo corretamente
    cQuery += " AND E2_FORNECE = '" + SEA->EA_FORNECE  + "' "  //  Aplica o filtro de fornecedor corretamente
    cQuery += " AND E2_LOJA    = '" + SEA->EA_LOJA  + "' "            //  Aplica o filtro de loja corretamente

    If !Empty(SEA->EA_PARCELA)
        cQuery += "AND E2_PARCELA = '" + SEA->EA_PARCELA + "' "
    EndIf

    TcQuery cQuery NEW ALIAS "QRYSE2"

    While !QRYSE2->(Eof())

        SE2->(DbGoTo(QRYSE2->RecSE2))

        If Reclock("SE2", .F.)
            SE2->E2_XAGECAO  := SEA->EA_XDTPAG  //alterado por Rodrigo salomão 18/10/2025
            SE2->(MsUnlock())
        EndIf
        QRYSE2->(DbSkip())
    EndDo

    QRYSE2->(DbCloseArea()) // alterado por Rodrigo
//Endif



RETURN
