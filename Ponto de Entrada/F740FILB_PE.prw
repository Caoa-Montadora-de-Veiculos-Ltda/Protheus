#Include 'TOTVS.ch'

//-----------------------------------------------------------------------------
/*/{Protheus.doc} F740FILB
Ponto de Entrada desenvolvido para realizar filtros
no Broswer do funções Contas a receber
@type function
@author Edson Bella - TOTVS
@since 12/12/2025
@version 2.0
/*/
//-----------------------------------------------------------------------------
 User Function F740FILB()
    //--- Declaração de Variáveis ---
    Local cFiltro 	As Character

    //Função criada para filtros avançados ao selecionar a rotina
    cFiltro := U_F0142501()

	If !ValFiltro(cFiltro) // se não encontrar nenhum registro, retira o filtro feito pelo usuário para não travar o browser do FINA740
		Alert("Nenhum dado encontrado com o(s) filtro(s) selecionado(s)")
		cFiltro := "1=1"
	EndIf

Return cFiltro


/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±ÉÍÍÍÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍ»±±
±±ºPrograma  ValFiltro  º Autor:Eduardo Bego Mantoan  º Data ³  26/02/26  º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºDesc.     ³ Valida filtro					            		      º±±
±±º          ³ Financeiro   02 612                    					  º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºUso       ³CAOA                                                        º±±
±±ÈÍÍÍÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¼±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
*/
Static Function ValFiltro(cFiltro)

	Local cCodZCR 	:= SuperGetMV("CAOA_PRE1C",.F.,"000003") // contas a receber
	Local cQuery 	:= ""
	Local cAlias	:= ""
	Local lRet		:= .F.
			
	Default cFiltro := ""
	
	If !Empty(cFiltro)
	
		cQuery := " SELECT DISTINCT ZCR_TABELA "
		cQuery += "   FROM " + RetSqlName("ZCR")
		cQuery += "  WHERE D_E_L_E_T_ = ' '"
		cQuery += "    AND ZCR_FILIAL = '" + xFilial("ZCR") + "'"
		cQuery += "    AND ZCR_COD    = '" + cCodZCR + "'"
		cQuery += "  ORDER BY ZCR_TABELA"
		
		cAlias := MPSysOpenQuery(ChangeQuery(cQuery))
		
		While (cAlias)->(!Eof()) .And. !lRet		
			lRet := RQuery(cFiltro,(cAlias)->ZCR_TABELA)
			(cAlias)->(DbSkip())
		End
		
		(cAlias)->(DbCloseArea())
		
	EndIf

Return lRet

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±ÉÍÍÍÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍËÍÍÍÍÍÍÑÍÍÍÍÍÍÍÍÍÍÍÍÍ»±±
±±ºPrograma  RQuery     º Autor:Eduardo Bego Mantoan  º Data ³  26/02/26  º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÊÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºDesc.     ³ Executa filtro					            		              º±±
±±º          ³ Financeiro   02 612                    					     º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºUso       ³CAOA                                                        º±±
±±ÈÍÍÍÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¼±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
*/
Static Function RQuery(cFiltro,cTab)
		
	Local cAlias	As Character
	Local cCampo	As Character
	Local cGetDb	As Character
	Local cQuery 	As Character
	Local lOk 		:= .T.
	Local nI		:= 0

	//PCCRFO - 07/12/2026 - Valida se os campos do filtro existem na Tabela
	While (nI := At("_",cFiltro, nI+1)) > 0 .And. lOk 
		nI := RAt(" ",Left(cFiltro,nI)) + 1
		cCampo := SubStr(cFiltro,nI,At(" ",cFiltro,nI)-nI)
		nI += Len(cCampo)
		cCampo := GetSX3Cache(cCampo,"X3_ARQUIVO")
		lOk := cCampo == Nil .Or. cCampo == cTab
	End

	If lOk 

		cGetDb := Upper(TcGetDb())

		If (cCampo := FWSIXUtil():GetAliasIndexes(cTab)[1][1]) == Nil
			cCampo := "*"
		EndIf

		cQuery := "SELECT "
		If "MSSQL" $ cGetDb
			cQuery += "TOP 1 "
		EndIf
		cQuery += cCampo
		cQuery += " FROM " + RetSqlName(cTab)
		cQuery += " WHERE D_E_L_E_T_ = ' '"
		If cCampo <> "*"
			cQuery += " AND " + cCampo + " = '" + xFilial(cTab) + "'"
		EndIf
		cQuery += " AND " + AllTrim(cFiltro) 
		If "ORACLE" $ cGetDb
			cQuery += " AND ROWNUM = 1"
		EndIf
		
		cAlias := MPSysOpenQuery(ChangeQuery(cQuery))
			
		lOk := (cAlias)->(!Eof())
		
		(cAlias)->(DbCloseArea())

	EndIf

Return lOk
