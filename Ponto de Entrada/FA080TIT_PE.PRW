#INCLUDE "TOTVS.CH"


/*/{Protheus.doc} FA080TIT
Ponto de Entrada - Baixa Manual de Contas a Pagar (FINA080)

Funcionalidades:
1. Valida aprovação do título (Workflow)
2. Gera movimentação bancária automática a RECEBER quando baixar título em DÓLAR (moeda 2)

@type User Function
@author Roberto Marques / CAOA
@since 02/01/2025
@history 15/05/2026, Plinio Ribeiro, Titulos DealerNet bloqueia baixa parcial
@version 2.0

@return lRet - Lógico - .T. permite baixa, .F. bloqueia baixa

Momento de execução: Após confirmação da baixa do título

/*/
User Function FA080TIT()

    Local lAPROV := .F.
    Local lRet   := .T.

    // ========================================
    // VALIDAÇÃO 1: Aprovação do Título (Workflow)
    // ========================================
    // Verifica se a função U_CheckWF existe
    If FindFunction("U_CheckWF")
        lAPROV := U_CheckWF()
    EndIf
    
    If lAPROV
        If SE2->E2_XSTAPRO == " "
            lRet := .T.
        Else    
            If AllTrim(SE2->E2_XSTAPRO) $ "P~R"
                Alert('Título não foi realizado aprovação, bloqueado para baixa, favor verificar!')
                lRet := .F.
            Else
                lRet := .T.
            EndIf
        EndIf
    EndIf
    
    //15/05/2026 - PCCRFO - Titulos DealerNet
    If lRet .And. AllTrim(SE2->E2_ORIGEM) == "CTPAGP20" .And. !Empty(SE2->E2_XIDP20)
        If !(lRet := NVALPGTO == SE2->E2_SALDO)
            Help(,,"FA080TIT",,"Baixa parcial não permitida para títulos DealerNet.",1,0,,,,,,{"Realize a baixa total do título."})
        EndIf
    EndIf
    
    // =======================================================
    // VALIDAÇÃO 2: Gera Movimentação Bancária de Dólar
    // Autor: Patini || data: 26/12/2025
    // =======================================================
    // Verifica se o título está em DÓLAR (moeda 2)
    If lRet .And. SE2->E2_MOEDA == 2
        // Chama função para gerar movimentação bancária automática
        // Não bloqueia a baixa mesmo se houver erro
        BEGIN SEQUENCE
            u_ZFINF053()
        RECOVER
            // Log do erro mas não bloqueia a baixa
        END SEQUENCE
    EndIf

Return lRet
