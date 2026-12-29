#INCLUDE "PROTHEUS.CH"

/*/{Protheus.doc} F0112401
Reescreve a query da consulta especifica do campo Numero do Contrato
(CNDMedEsp), incluindo as colunas de identificacao do fornecedor do contrato.
Chamada a partir do ponto de entrada CN120QCC.
@type function
@version 1.3
@author Saulo Colpa
@since 14/05/2026
@history 14/05/2026; Saulo Colpa; v1.1 - subconsulta correlacionada trocada por
         derived table com LEFT JOIN.
@history 14/05/2026; Saulo Colpa; v1.2 - cada braco do UNION envelopado como
         subquery, eliminando conflito com o GROUP BY da query padrao (ORA-00979).
@history 14/05/2026; Saulo Colpa; v1.3 - separa a clausula ORDER BY do cQuery5
         antes de envelopar o segundo braco, posicionando-a apos o segundo
         LEFT JOIN externo (ORA-01740).
@param aParam, array, {cQuery1, cQuery2, cQuery3, cQuery4, cQuery5}
@return cRet, caracter, query final reescrita
/*/
User Function F0112401(aParam)

	Local cQuery1    := ""
	Local cQuery2    := ""
	Local cQuery3    := ""
	Local cQuery4    := ""
	Local cQuery5    := ""
	Local cQrySemCNN := ""
	Local cColsAdc   := ""
	Local cJoin      := ""
	Local cTabCN9    := ""
	Local cGrpAtu    := ""
	Local cGrpNovo   := ""
	Local cFilSA2    := ""
	Local cRet       := ""

	If aParam == Nil .Or. Len(aParam) < 5
		Return Nil
	EndIf

	cQuery1 := aParam[1]
	cQuery2 := aParam[2]
	cQuery3 := aParam[3]
	cQuery4 := aParam[4]
	cQuery5 := aParam[5]

	cFilSA2 := xFilial("SA2")
	cTabCN9 := RetSqlName("CN9") + " CN9"
	cGrpAtu := "GROUP BY CN9_NUMERO, CN9_FILCTR"
	cGrpNovo := "GROUP BY CN9_NUMERO, CN9_FILIAL, CN9_FILCTR"

	//-- Colunas adicionais da consulta: fornecedor do contrato e dados da SA2
	cColsAdc := " , MAX(CNC.CNC_CODIGO) AS CNC_CODIGO "
	cColsAdc += " , MAX(CNC.CNC_LOJA)   AS CNC_LOJA "
	cColsAdc += " , MAX(SA2.A2_NOME)    AS A2_NOME "
	cColsAdc += " , MAX(SA2.A2_CGC)     AS A2_CGC "

	//-- JOIN direto: CNC relacionada por filial+numero do contrato e SA2 pelos
	//-- dados do fornecedor da CNC. LEFT JOIN preserva contratos sem fornecedor.
	cJoin := " LEFT JOIN " + RetSqlName("CNC") + " CNC "
	cJoin += "   ON CNC.CNC_FILIAL = CN9.CN9_FILIAL "
	cJoin += "  AND CNC.CNC_NUMERO = CN9.CN9_NUMERO "
	cJoin += "  AND CNC.D_E_L_E_T_ = ' ' "
	cJoin += " LEFT JOIN " + RetSqlName("SA2") + " SA2 "
	cJoin += "   ON SA2.A2_FILIAL  = '" + cFilSA2 + "' "
	cJoin += "  AND SA2.A2_COD     = CNC.CNC_CODIGO "
	cJoin += "  AND SA2.A2_LOJA    = CNC.CNC_LOJA "
	cJoin += "  AND SA2.D_E_L_E_T_ = ' ' "

	//-- Adiciona as colunas do fornecedor antes da clausula FROM
	cQuery1 := StrTran(cQuery1, " FROM ", cColsAdc + " FROM ", , 1)

	//-- Injeta os LEFT JOIN logo apos a tabela CN9, antes da vigula que
	//-- separa as demais tabelas no FROM
	cQuery1 := StrTran(cQuery1, cTabCN9, cTabCN9 + cJoin, , 1)

	//-- Inclui CN9_FILIAL no GROUP BY para suportar o JOIN com a CNC
	cQuery4 := StrTran(cQuery4, cGrpAtu, cGrpNovo, , 1)

	//-- Remonta a query mantendo o mesmo padrao de uniao da rotina padrao
	cQrySemCNN := StrTran(cQuery1, RetSqlName("CNN") + " CNN, ", "")

	cRet := cQrySemCNN
	cRet += cQuery2 + " " + cQuery4
	cRet += " UNION "
	cRet += cQuery1
	cRet += cQuery3 + " " + cQuery4 + " " + cQuery5

Return cRet


/*/{Protheus.doc} F0112402
Adiciona as colunas do fornecedor do contrato no cabecalho/estrutura da
consulta especifica do campo Numero do Contrato (CNDMedEsp).
Chamada a partir do ponto de entrada CN120CMP.
@type function
@version 1.0
@author Saulo Colpa
@since 14/05/2026
@param aParam, array, {aCab, aCampos}
@return aRet, array, {aCab, aCampos} com as colunas adicionais
/*/
User Function F0112402(aParam)

	Local aCab    := {}
	Local aCampos := {}
	Local aCpoAdc := {"CNC_CODIGO", "CNC_LOJA", "A2_NOME", "A2_CGC"}
	Local nX      := 0

	If aParam == Nil .Or. Len(aParam) < 2
		Return Nil
	EndIf

	aCab    := aParam[1]
	aCampos := aParam[2]

	For nX := 1 To Len(aCpoAdc)
		If !Empty(GetSx3Cache(aCpoAdc[nX], "X3_TITULO"))
			AAdd(aCab, GetSx3Cache(aCpoAdc[nX], "X3_TITULO"))
			AAdd(aCampos, {	aCpoAdc[nX],;
							GetSx3Cache(aCpoAdc[nX], "X3_TIPO"),;
							GetSx3Cache(aCpoAdc[nX], "X3_CONTEXT"),;
							GetSx3Cache(aCpoAdc[nX], "X3_PICTURE") })
		EndIf
	Next nX

Return {aCab, aCampos}


/*/{Protheus.doc} F0112403
Habilita o campo de pesquisa (GridSeek) no grid de Itens da Medicao (CNE)
da rotina CNTA121.
Chamada a partir do ponto de entrada C121VCPO.
@type function
@version 1.0
@author Saulo Colpa
@since 14/05/2026
@param aParam, array, {oStruCND, oStruCXN, oStruCNE, oView}
@return Nil
/*/
User Function F0112403(aParam)

	Local oView := Nil

	If aParam == Nil .Or. Len(aParam) < 4
		Return Nil
	EndIf

	oView := aParam[4]

	If oView <> Nil
		//-- Habilita o grid no modelo novo (pre-requisito do GridSeek)
		oView:SetViewProperty("VIEW_CNE", "ENABLENEWGRID")
		//-- Habilita o campo de pesquisa por codigo/descricao no grid de itens
		oView:SetViewProperty("VIEW_CNE", "GRIDSEEK", {.T.})
	EndIf

Return Nil
