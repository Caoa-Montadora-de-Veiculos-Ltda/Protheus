#INCLUDE "TOTVS.CH"
#INCLUDE "PROTHEUS.CH"
#INCLUDE "TOPCONN.CH"

/*

Execauto para inclusao/alteracao/exclusao dos dados da tabela MURO da Api CAOA - Autoware
@type function
@version 1.0
@author Eduardo Amaral
@since 23/04/2025

*/

User Function ZMUROAW(cTenantId,cTipo,cStatus,nIDInt,cBody,cRet,cTab)

    Local cChassi   := ""
    Local cCnpjFor  := ""
    Local cCodZAW   := ""
    Local cEmissao  := ""
    Local cHist     := ""
    Local cNumero   := ""
    Local cPlaca    := ""
    Local cTipoCaoa := ""
    Local dEmissao  := CtoD("")
    Local nValor    := 0
    Local oDados    := Nil
    Local oJson     := Nil

    cCodZAW := fProxCod("ZAW","ZAW_COD")
    oJson   := JsonObject():New()

    If ValType(cBody) == "C" .And. !Empty(AllTrim(cBody))
        oJson:FromJson(cBody)
        If ValType(oJson["DADOS"]) == "J"
            oDados    := oJson["DADOS"]
            cNumero   := fJsonTxt(oDados, "NUMERO")
            cCnpjFor  := fJsonTxt(oDados, "CNPJFOR")
            cEmissao  := fJsonTxt(oDados, "EMISSAO")
            cHist     := fJsonTxt(oDados, "HISTORICO")
            cTipoCaoa := fJsonTxt(oDados, "TIPOCAOA")
            cChassi   := fJsonTxt(oDados, "CHASSI")
            cPlaca    := fJsonTxt(oDados, "PLACA")
            If ValType(oDados["VALOR"]) == "N"
                nValor := oDados["VALOR"]
            Else
                nValor := Val(cValToChar(oDados["VALOR"]))
            EndIf
            If "/" $ cEmissao
                dEmissao := CtoD(cEmissao)
            Else
                dEmissao := StoD(StrTran(cEmissao, "-", ""))
            EndIf
        EndIf
    EndIf

    //insere dados na tabela muro
    IF RecLock("ZAW", .T.)

        ZAW->ZAW_FILIAL := Substr(cTenantId,At(",",cTenantId)+1,4)
        ZAW->ZAW_COD    := cCodZAW
        ZAW->ZAW_TIPO   := cTipo
        ZAW->ZAW_STATUS := cStatus
        ZAW->ZAW_DESCST := IF(cStatus=="I","Integrado com Sucesso","Erro Integracao")
        ZAW->ZAW_DTINT  := DATE()
        ZAW->ZAW_HRINT  := TIME()
        ZAW->ZAW_USER   := UsrRetName(RetCodUsr())
        ZAW->ZAW_ALIAS  := cTab
        ZAW->ZAW_JSON   := cBody
        ZAW->ZAW_JSONR  := cRet
        ZAW->ZAW_IDINT  := nIDInt
        ZAW->ZAW_NUMERO := SubStr(cNumero, 1, TamSX3("ZAW_NUMERO")[1])
        ZAW->ZAW_CNPJFO := SubStr(cCnpjFor, 1, TamSX3("ZAW_CNPJFO")[1])
        ZAW->ZAW_EMISSA := dEmissao
        ZAW->ZAW_VALOR  := nValor
        ZAW->ZAW_HISTOR := SubStr(cHist, 1, TamSX3("ZAW_HISTOR")[1])
        ZAW->ZAW_TIPOCA := SubStr(cTipoCaoa, 1, TamSX3("ZAW_TIPOCA")[1])
        ZAW->ZAW_CHASSI := SubStr(cChassi, 1, TamSX3("ZAW_CHASSI")[1])
        ZAW->ZAW_PLACA  := SubStr(cPlaca, 1, TamSX3("ZAW_PLACA")[1])

        ZAW->(MsUnlock())
        ConfirmSX8()

    ELSE

        RollbackSx8()

    ENDIF

    FreeObj(oJson)

Return


//Funcao responsavel por retornar o proximo codigo disponivel (Codigo Sequencial).
Static Function fProxCod(cTab,cCampo)

    Local cNovaChave := ""
    Local aArea := GetArea()
    Local cChave
    Local nIndex := 0

    DbSelectArea("ZAW")

    If cTab == "ZAW"
        ZAW->(dbSetOrder(1))
        nIndex := 1
        cChave := "ZAW_FILIAL+ZAW_COD"
    EndIf

    While .T.
        (cTab)->(dbSetOrder(nIndex))
        cNovaChave := GetSXEnum(cTab,cCampo,cChave,nIndex)
        //ConfirmSX8()
        If cTab == "ZAW"
            If (cTab)->(!dbSeek(xFilial(cTab) + cNovaChave) )
                Exit
            EndIf
        Else
            If (cTab)->(!dbSeek(cNovaChave) )
                Exit
            EndIf
        EndIf
    EndDo

    RestArea(aArea)

Return cNovaChave

/*/{Protheus.doc} fJsonTxt
Texto de uma chave do objeto JSON, vazio quando a chave nao existe.

@type function
@author Pedro Oliveira
@since 09/11/2026
@version 1.0.0
@param oDados, object, Objeto DADOS
@param cChave, character, Nome da propriedade
@return character, Conteudo sem espacos laterais
/*/
Static Function fJsonTxt(oDados, cChave)

    Local xValor := Nil

    If ValType(oDados) <> "J" .Or. Empty(cChave)
        Return ""
    EndIf

    xValor := oDados[cChave]
    If xValor == Nil
        Return ""
    EndIf

Return AllTrim(cValToChar(xValor))
