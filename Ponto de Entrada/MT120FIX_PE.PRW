#INCLUDE "totvs.ch"
//-----------------------------------------------------------------------------
/*/{Protheus.doc} MT120FIX
Função para manipular ordem dos campos em Pedido de Compras.
@type     function
@author     
@since       23/09/2024
/*/
//-----------------------------------------------------------------------------
User function MT120FIX ()
    Local aFixe := {}
    Local nI    := 0

    //Alimentando aFixe com os valores padrão
    For nI := 1 to len(PARAMIXB)
        AADD(aFixe,PARAMIXB[nI])
    Next

    If FindFunction("U_F0168202")
        U_F0168202()
    EndIf

    AjX7OprTes() // Corrige se necessário o gatilho padrão do campo C7_OPER

Return(aFixe)

//-----------------------------------------------------------------------------
/*/{Protheus.doc} AjX7OprTes
    Esta função percorre a tabela SX7 e identifica registros do campo C7_OPER 
    cujo contradomínio (X7_CDOMIN) é igual a "C7_TES" 
    e cuja regra (X7_REGRA) contenha a string "MaTesInt". 
    Ao encontrar, substitui a regra pelo conteúdo da função "U_ZFATF041()".

@type  static function
@author Wanderley M Silva
@since  26/06/2025
@version 1.0
@return lAchou, lógico indicando se houve ou não alteração
@example
    AjX7OprTes()
/*/
//-----------------------------------------------------------------------------
Static Function AjX7OprTes()
    Local aArea     := GetArea()
    Local lAchou    := .F.

    SX7->(dbSetOrder(1)) // Ordem por X7_CAMPO

    If SX7->(DbSeek("C7_OPER"))
        While !SX7->(Eof()) .And. AllTrim(SX7->X7_CAMPO) == "C7_OPER"
            If AllTrim(SX7->X7_CDOMIN) == "C7_TES" .And. ;
               "MaTesInt" $ SX7->X7_REGRA

                RecLock("SX7", .F.)
                SX7->X7_REGRA := "U_ZFATF041()"
                //SX7->X7_REGRA := 'MaTesInt(1,M->C7_OPER,cA120Forn,cA120Loj,"F",M->C7_PRODUTO,"C7_TES")'
                SX7->(MsUnlock())

                lAchou := .T.
            EndIf

            SX7->(DbSkip())
        EndDo
    EndIf

    RestArea(aArea)

Return(lAchou)
