#Include "Totvs.ch"

/*/{Protheus.doc} WM330AEX
Ponto de Entrada antes da execução de serviços no WMSA330.
@type Function
@return Logical, .T. permite a execução, .F. bloqueia.
/*/
User Function WM330AEX()
    Local aArea     := GetArea()
    Local aAreaSDB  := SDB->(GetArea())
    Local lRet      := .T.
    Local cFuncao   := ""

    // Verifica se há parâmetros passados via PARAMIXB
    If Type("PARAMIXB") == "A" .And. Len(PARAMIXB) >= 1
        cFuncao := PARAMIXB[1]
    EndIf

    // Exemplo de validação: Bloquear execução se o serviço for de apanhe ("001")
    // e o campo customizado de liberação na SDB não estiver preenchido
    If SB1->B1_TIPO = "MP" .AND. SB5->B5_CTRWMS = "1" .AND. Empty(M->DCF_ENDER)
        Help(,, "WM330AEX",, "Este serviço obriga o preenchimento do Endereço.", 1, 0)
        lRet := .F.
    EndIf

    RestArea(aAreaSDB)
    RestArea(aArea)

Return lRet
