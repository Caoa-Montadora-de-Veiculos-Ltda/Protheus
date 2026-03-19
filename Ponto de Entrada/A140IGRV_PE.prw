#INCLUDE "TOTVS.CH"
#INCLUDE "RWMAKE.CH"

/*/{Protheus.doc} A140IGRV
Ponto de entrada na importação do XML da Pré-Nota
@type function
@version 12.1
@author A.Carlos
@since 12/03/2026
/*/
User Function A140IGRV()   //ExecBlock("A140IGRV",.F.,.F.,{cDoc,cSerie,cCodigo,cLoja,oXml})
    //cDoc     := StrZero(Val(AllTrim(oXML:_InfNfe:_Ide:_nNF:Text)),TamSx3("F1_DOC")[1])
    //cSerie   := PadR(oXML:_InfNfe:_Ide:_Serie:Text,SerieNfId("SF1",6,"F1_SERIE"))
    //SDS - Cabeçalho
    //SDT - Item

Local aCab := PARAMIXB[1]
Local aItens := PARAMIXB[2]
Local aRet := {}
    
    Local cAliasSD1 := PARAMIXB[1] // Alias temporário da tabela de itens (SD1)
    Local cProdFor  := PARAMIXB[2] // Código do Produto do Fornecedor
    Local aItemXML  := PARAMIXB[3] // Array com dados do item XML (pode variar conforme a versão)
    Local cTabela   := "SD2"
    Local cIndTmp   := "SD2INDT"
    Local cCampo    := "SD2->D2_COD+SD2->D2_ITEM+SD2->D2_DOC+SD2->D2_SERIE"

    // Exemplo: Se a NF for de Devolução, gravar a TES DEV
    If SD1->D1_TIPO == "D"
        //Agora monta o índice temporário

        IndRegua(cTabela, cIndTmp, cCampos) 
        dbSelectArea(cTabela)
	    dbGoTop()
        
        While (cTabela)->(!Eof())
            If (SDT->DT_COD = cTabela->D2_COD .AND. SDT->DT_ITEMORI = cTabela->D2_ITEM .AND. SDT->DT_NFORI = cTabela->D2_DOC .AND. SDT->DT_SERIORI = cTabela->D2_SERIE)

                DbSelectArea("SF4")
                SF4->(DbSeek(xFilial("SF4") + cTabela->D2_TES))
                RecLock("SF1",.F.)
                    SDT->DT_TES := SF4->F4_TESDV
                SF1->(MsUnlock())

            EndIf
            (cTabela)->(DbSkip())
        End

    EndIf

Return Nil
