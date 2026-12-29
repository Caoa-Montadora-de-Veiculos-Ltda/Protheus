#Include 'Protheus.ch'

//-----------------------------------------------------------------------------
/*/{Protheus.doc} F750FILB
Ponto de Entrada desenvolvido para realizar filtros
no Broswer do funções Contas a Pagar
@type function
@author Edson Bella - TOTVS
@since 11/03/2025
@version 2.0
/*/
//-----------------------------------------------------------------------------
 User Function F750FILB()
    //--- Declaração de Variáveis ---
    Local cFiltro	As Character

    //Função criada para filtros avançados ao selecionar a rotina
    cFiltro := U_F0166701()

	If !ValFiltro(cFiltro) // se não encontrar nenhum registro, retira o filtro feito pelo usuário para não travar o browser do FINA050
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
±±ºDesc.     ³ Valida filtro					            		              º±±
±±º          ³ Financeiro   02 612                    					     º±±
±±ÌÍÍÍÍÍÍÍÍÍÍØÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¹±±
±±ºUso       ³CAOA                                                        º±±
±±ÈÍÍÍÍÍÍÍÍÍÍÏÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍÍ¼±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
*/
Static Function ValFiltro(cFiltro)

	Local cCodZAP 	:= SuperGetMV("CAOA_PROR3",.F.,"000010") // contas a pagar
	Local cQuery 	:= ""
	Local cAlias	:= ""
	Local lRet		:= .F.	
	
	Default cFiltro := ""
	
	If !Empty(cFiltro)
	
		cQuery := " SELECT DISTINCT ZAP_TABELA "
		cQuery += "   FROM " + RetSqlName("ZAP") 
		cQuery += "  WHERE D_E_L_E_T_ = ' ' "
		cQuery += "    AND ZAP_FILIAL = '" + xFilial("ZAP") + "'"
		cQuery += "    AND ZAP_COD    = '" + cCodZAP + "'"
		cQuery += "  ORDER BY ZAP_TABELA"
		
		cAlias := MPSysOpenQuery(ChangeQuery(cQuery))
		
		While (cAlias)->(!Eof()) .And. !lRet		
			lRet := RQuery(cFiltro,(cAlias)->ZAP_TABELA)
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
