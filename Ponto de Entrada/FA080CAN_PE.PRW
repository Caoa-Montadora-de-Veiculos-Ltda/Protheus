#INCLUDE "TOTVS.CH"
#INCLUDE "PROTHEUS.CH"

/*/{Protheus.doc} FA080CAN
Tratamento cancelamento da baixa do titulo a pagar
Chama ZFINF053 para cancelar movimentação bancária se título for em moeda estrangeira
@type    function
@author  Patini  ||CAOA
@since   29/12/2025
@history 15/05/2026, Plinio Ribeiro, Cancelamento da Baixa - Titulos DealerNet
@history 09/12/2026, Joni, Chamado 001054 (TSC): dentro do cancelamento da TSC o envio DealerNet fica guardado e vai depois do commit
/*/
User Function FA080CAN()
   
    Local aAreas   := {SE2->(FwGetArea()),FwGetArea()}

    //15/05/2026 - PCCRFO - Titulos DealerNet
    If AllTrim(SE2->E2_ORIGEM) == "CTPAGP20" .And. !Empty(SE2->E2_XIDP20)
        If Type("_aTSCDeal") == "A"	//Chamado 001054 (TSC): enviado pelo motor depois do commit
            aAdd(_aTSCDeal, {"P", SE2->(Recno()), .F.})
        Else
            U_F01DCPBX(.F.)
        EndIf
    EndIf
    // Verifica se o título está em moeda estrangeira (DÓLAR = moeda 2)
    If SE2->E2_MOEDA == 2
        u_fGravaLog("[FA080CAN] Título em DÓLAR detectado - Chamando ZFINF053 para cancelar movimentação bancária")
        // Chama a função ZFINF053 para excluir a movimentação bancária a RECEBER
        // A função irá identificar automaticamente que é um estorno pelo E5_TIPODOC
        If !U_ZFINF053()
            u_fGravaLog("[FA080CAN] AVISO: Erro ao cancelar movimentação bancária no ZFINF053")
            // Não bloqueia o cancelamento mesmo se houver erro na exclusão da mov. bancária
        Else
            u_fGravaLog("[FA080CAN] Movimentação bancária cancelada com sucesso")
        EndIf
    EndIf
    /* 
    +------------------------------------+
    | Denis Rodrigues - 21/08/2026       |	
    | GAP 232 - Integração Patrimonial   |
    | Trecho para gravação dos campos de |
    | controle de integração da Natureza |
    +------------------------------------+ */    
    If !Empty( SE2->E2_XIDPART )
        Reclock("SE2",.F.)
            SE2->E2_XBXRM  := "B"
            SE2->E2_XBXDRM := CtoD("//")
        SE2->(MsUnlock())
    
    EndIf 

    aEval(aAreas, {|x| FwRestArea(x)})
   
Return(.T.)
