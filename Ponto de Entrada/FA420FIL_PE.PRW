#Include 'Protheus.ch'

/*/{Protheus.doc} F420FIL
Ponto de Entrada para filtro de titulos na geracao de CNAB a Pagar.
Versao Simplificada: Confia no RpcSetEnv da rotina chamadora.

@author     User
@since      17/12/2025
@version    4.0 
/*/
User Function F420FIL()
    Local cRet       := "1=1"
    Local aBordProc  := {}
    Local nI         := 0
    Local cListaBor  := ""
    Local nTamBor    := TamSx3("E2_NUMBOR")[1]

    // 1. Recebe o Array Multidimensional da CnabGeral
    // Estrutura: { {"000161","01"}, {"000162","01"} }
    If Type("aBords") == "A"
        aBordProc := aBords
    EndIf

    // 2. Monta Lista Simples (Apenas Numeros)
    If Len(aBordProc) > 0
        
        cListaBor := ""
        
        For nI := 1 To Len(aBordProc)
            // Lemos a posicao [1] que é o NUMERO, ignoramos a [2] pois ja estamos na filial
            If ValType(aBordProc[nI]) == "A" .And. Len(aBordProc[nI]) >= 1
                cListaBor += "'" + PadR(AllTrim(aBordProc[nI][1]), nTamBor) + "',"
            EndIf
        Next
        
        If !Empty(cListaBor)
            cListaBor := SubStr(cListaBor, 1, Len(cListaBor) - 1)
            
            // SQL Limpo e Leve: Apenas E2_NUMBOR
            cRet := " E2_NUMBOR IN (" + cListaBor + ") "
            //  MsgAlert(cRet)
        EndIf
        
    EndIf

Return cRet
