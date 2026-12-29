#include "totvs.ch"

//-------------------------------------------------------------------
/*/{Protheus.doc} F0121609
Gravador unico da P55 com controle de registro ativo.
Grava P55_FILIAL, P55_ID, P55_CODUSR, P55_NOMUSR, P55_DATA e P55_HORA
e depois os pares de aCampos.
Chave do titulo: P55_RECWB, senao P55_RECE2, senao P55_RECSE2, senao P55_RECE1.
A linha nova nasce com P55_ATIVO = S e as ativas da mesma chave passam
para N na mesma transacao. Operacao 3 (carta) so desativa outra linha
da operacao 3. As demais operacoes nao desativam a carta.
Chave zero grava a linha com P55_ATIVO = N.
Com lHerda, a linha nova recebe P55_BLOQUE e P55_CHAVEA da ativa anterior.
Com nRecEsp maior que zero, so grava se a ativa da chave for esse recno.
Sem o campo P55_ATIVO no dicionario, grava a linha sem controle.
Dentro de transacao externa (PEs do financeiro e do EICAP100), uma falha
nao desarma a transacao: as linhas desativadas voltam para S.

@type function
@author Pedro Henrique
@since 23/10/2026
@version 1.2.0
@param aCampos, array, pares {campo, valor} da linha nova
@param lHerda, logical, .T. herda P55_BLOQUE e P55_CHAVEA da ativa anterior
@param nRecEsp, numeric, recno que precisa ser o ativo; zero nao confere
@return array, {logical gravou, numeric recno novo, character mensagem}
@history 08/11/2026, Joni, depois de gravar, garante no banco que so a linha nova fica ativa na chave do titulo (F21609Uni): teste da CAOA achou PR e PA ativos na mesma parcela apos a liquidacao
/*/
//-------------------------------------------------------------------
User Function F0121609(aCampos, lHerda, nRecEsp)
	Local aRet := {.F., 0, ""}
	Local aArea := {}
	Local aAreaP55 := {}
	Local aAtivas := {}
	Local aDesat := {}
	Local cChave := ""
	Local cSema := ""
	Local cBloq := ""
	Local cBco := ""
	Local lSema := .F.
	Local lExt := .F.
	Local lMudou := .F.
	Local nTent := 0

	Default aCampos := {}
	Default lHerda := .F.
	Default nRecEsp := 0

	If ValType(aCampos) <> "A"
		aCampos := {}
	EndIf

	aArea := GetArea()
	If !F21609Abr()
		aRet[3] := "Tabela P55 nao disponivel."
		F21609Log(aRet[3])
		RestArea(aArea)
		Return aRet
	EndIf
	aAreaP55 := P55->(GetArea())

	cChave := F21609Chv(aCampos)
	If Empty(cChave)
		aRet := F21609Ins(aCampos, .F., "", "", "N")
		RestArea(aAreaP55)
		RestArea(aArea)
		Return aRet
	EndIf

	cSema := "F0121609_" + AllTrim(cFilAnt) + "_" + cChave
	For nTent := 1 To 10
		lSema := LockByName(cSema, .T., .F.)
		If lSema
			Exit
		EndIf
		Sleep(300)
	Next nTent
	If !lSema
		aRet[3] := "Titulo em uso por outro usuario."
		F21609Log(aRet[3] + " Chave " + cChave)
		RestArea(aAreaP55)
		RestArea(aArea)
		Return aRet
	EndIf

	lExt := InTransact()
	Begin Transaction
		For nTent := 1 To 3
			aDesat := {}
			lMudou := .F.
			aAtivas := F21609Atv(aCampos)
			If nRecEsp > 0 .And. (Len(aAtivas) == 0 .Or. aAtivas[1] <> nRecEsp)
				aRet[3] := "Registro nao e mais o ativo do titulo."
				Exit
			EndIf
			If F21609Des(aAtivas, @cBloq, @cBco, @aDesat, @lMudou)
				aRet := F21609Ins(aCampos, lHerda, cBloq, cBco, "S")
				If aRet[1]
					F21609Uni(aCampos, aRet[2])
				EndIf
				Exit
			EndIf
			F21609Rea(aDesat)
			aDesat := {}
			aRet[3] := "Falha ao desativar o registro anterior."
			If lMudou .And. nRecEsp > 0
				aRet[3] := "Registro nao e mais o ativo do titulo."
			EndIf
			If !lMudou .Or. nRecEsp > 0
				Exit
			EndIf
		Next nTent
		If !aRet[1]
			If lExt
				F21609Rea(aDesat)
			Else
				DisarmTransaction()
			EndIf
		EndIf
	End Transaction

	UnLockByName(cSema, .T., .F.)
	If !aRet[1]
		F21609Log(aRet[3] + " Chave " + cChave)
	EndIf
	RestArea(aAreaP55)
	RestArea(aArea)

Return aRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F21609Chv
Chave do titulo a partir dos recnos de aCampos.

@type static function
@author Pedro Henrique
@since 23/10/2026
@version 1.0.0
@param aCampos, array, pares {campo, valor}
@return character, W, E, S ou R seguido do recno; vazio se nao ha recno
/*/
//-------------------------------------------------------------------
Static Function F21609Chv(aCampos)
	Local cChave := ""
	Local nWb := 0
	Local nE2 := 0
	Local nS2 := 0
	Local nE1 := 0

	nWb := F21609Num(aCampos, "P55_RECWB")
	nE2 := F21609Num(aCampos, "P55_RECE2")
	nS2 := F21609Num(aCampos, "P55_RECSE2")
	nE1 := F21609Num(aCampos, "P55_RECE1")
	If nWb > 0
		cChave := "W" + cValToChar(nWb)
	ElseIf nE2 > 0
		cChave := "E" + cValToChar(nE2)
	ElseIf nS2 > 0
		cChave := "S" + cValToChar(nS2)
	ElseIf nE1 > 0
		cChave := "R" + cValToChar(nE1)
	EndIf

Return cChave

//-------------------------------------------------------------------
/*/{Protheus.doc} F21609Num
Valor numerico de um campo em aCampos. Vale o ultimo par do campo.

@type static function
@author Pedro Henrique
@since 23/10/2026
@version 1.0.0
@param aCampos, array, pares {campo, valor}
@param cCampo, character, nome do campo
@return numeric, valor ou zero
/*/
//-------------------------------------------------------------------
Static Function F21609Num(aCampos, cCampo)
	Local nVal := 0
	Local xVal := NIL
	Local nI := 0

	For nI := Len(aCampos) To 1 Step -1
		If ValType(aCampos[nI]) == "A" .And. Len(aCampos[nI]) >= 2 .And. Upper(AllTrim(aCampos[nI][1])) == cCampo
			xVal := aCampos[nI][2]
			Exit
		EndIf
	Next nI
	If ValType(xVal) == "N"
		nVal := xVal
	ElseIf ValType(xVal) == "C"
		nVal := Val(xVal)
	EndIf

Return nVal

//-------------------------------------------------------------------
/*/{Protheus.doc} F21609Chr
Texto de um campo em aCampos. Vale o ultimo par do campo.

@type static function
@author Pedro Henrique
@since 30/10/2026
@version 1.0.0
@param aCampos, array, pares {campo, valor}
@param cCampo, character, nome do campo
@return character, texto ou vazio
/*/
//-------------------------------------------------------------------
Static Function F21609Chr(aCampos, cCampo)
	Local cVal := ""
	Local xVal := NIL
	Local nI := 0

	For nI := Len(aCampos) To 1 Step -1
		If ValType(aCampos[nI]) == "A" .And. Len(aCampos[nI]) >= 2 .And. Upper(AllTrim(aCampos[nI][1])) == cCampo
			xVal := aCampos[nI][2]
			Exit
		EndIf
	Next nI
	If ValType(xVal) == "C"
		cVal := xVal
	ElseIf xVal <> NIL
		cVal := cValToChar(xVal)
	EndIf

Return cVal

//-------------------------------------------------------------------
/*/{Protheus.doc} F21609Uni
Garante uma unica linha ativa na chave do titulo: depois de gravar a
linha nova, as demais ativas da mesma chave (mesma regra do F21609Atv,
mesma separacao da operacao 3) passam para N no banco, na mesma
transacao. Cobre o caso de a linha anterior nao ter sido desativada
por outro caminho (ex.: teste da CAOA de 08/11: PR e PA ativos na
mesma parcela depois da liquidacao). Falha aqui so vai para o log.

@type static function
@author Joni
@since 08/11/2026
@version 1.0.0
@param aCampos, array, pares {campo, valor} da linha nova
@param nNovo, numeric, recno da linha nova (fica S)
@return nil
/*/
//-------------------------------------------------------------------
Static Function F21609Uni(aCampos, nNovo)
	Local cWhere := ""
	Local cSql := ""
	Local nWb := 0
	Local nE2 := 0
	Local nS2 := 0
	Local nE1 := 0
	Local cOper := ""

	If nNovo <= 0
		Return NIL
	EndIf
	nWb := F21609Num(aCampos, "P55_RECWB")
	nE2 := F21609Num(aCampos, "P55_RECE2")
	nS2 := F21609Num(aCampos, "P55_RECSE2")
	nE1 := F21609Num(aCampos, "P55_RECE1")
	If nWb > 0
		cWhere := "AND P55_RECWB = " + cValToChar(nWb) + " "
	ElseIf nE2 > 0
		cWhere := "AND P55_RECWB = 0 AND P55_RECE2 = " + cValToChar(nE2) + " "
	ElseIf nS2 > 0
		cWhere := "AND P55_RECWB = 0 AND P55_RECE2 = 0 AND P55_RECSE2 = " + cValToChar(nS2) + " "
	ElseIf nE1 > 0
		cWhere := "AND P55_RECWB = 0 AND P55_RECE2 = 0 AND P55_RECSE2 = 0 AND P55_RECE1 = " + cValToChar(nE1) + " "
	Else
		Return NIL
	EndIf
	cOper := AllTrim(F21609Chr(aCampos, "P55_OPERAC"))
	If cOper == "3"
		cWhere += "AND TRIM(P55_OPERAC) = '3' "
	Else
		cWhere += "AND TRIM(P55_OPERAC) <> '3' "
	EndIf

	cSql := "UPDATE " + RetSqlName("P55") + " SET P55_ATIVO = 'N' "
	cSql += "WHERE D_E_L_E_T_ = ' ' "
	cSql += "AND P55_FILIAL = '" + StrTran(xFilial("P55"), "'", "''") + "' "
	cSql += "AND P55_ATIVO = 'S' "
	cSql += "AND R_E_C_N_O_ <> " + cValToChar(nNovo) + " "
	cSql += cWhere
	If TCSqlExec(cSql) < 0
		F21609Log("Falha ao garantir linha ativa unica: " + AllTrim(TCSqlError()))
	EndIf

Return NIL

//-------------------------------------------------------------------
/*/{Protheus.doc} F21609Atv
Recnos das linhas ativas da chave, do maior para o menor.

@type static function
@author Pedro Henrique
@since 23/10/2026
@version 1.0.0
@param aCampos, array, pares {campo, valor}
@return array, recnos ativos
/*/
//-------------------------------------------------------------------
Static Function F21609Atv(aCampos)
	Local aRecs := {}
	Local cAlias := ""
	Local cQuery := ""
	Local cFil := ""
	Local cOper := ""
	Local nWb := 0
	Local nE2 := 0
	Local nS2 := 0
	Local nE1 := 0
	Local xRec := NIL

	nWb := F21609Num(aCampos, "P55_RECWB")
	nE2 := F21609Num(aCampos, "P55_RECE2")
	nS2 := F21609Num(aCampos, "P55_RECSE2")
	nE1 := F21609Num(aCampos, "P55_RECE1")

	cFil := StrTran(xFilial("P55"), "'", "''")
	cQuery := "SELECT R_E_C_N_O_ AS RECP55 " + CRLF
	cQuery += "FROM " + RetSqlName("P55") + " " + CRLF
	cQuery += "WHERE D_E_L_E_T_ = ' ' " + CRLF
	cQuery += "AND P55_FILIAL = '" + cFil + "' " + CRLF
	cQuery += "AND P55_ATIVO = 'S' " + CRLF
	If nWb > 0
		cQuery += "AND P55_RECWB = " + cValToChar(nWb) + " " + CRLF
	ElseIf nE2 > 0
		cQuery += "AND P55_RECWB = 0 " + CRLF
		cQuery += "AND P55_RECE2 = " + cValToChar(nE2) + " " + CRLF
	ElseIf nS2 > 0
		cQuery += "AND P55_RECWB = 0 " + CRLF
		cQuery += "AND P55_RECE2 = 0 " + CRLF
		cQuery += "AND P55_RECSE2 = " + cValToChar(nS2) + " " + CRLF
	ElseIf nE1 > 0
		cQuery += "AND P55_RECWB = 0 " + CRLF
		cQuery += "AND P55_RECE2 = 0 " + CRLF
		cQuery += "AND P55_RECSE2 = 0 " + CRLF
		cQuery += "AND P55_RECE1 = " + cValToChar(nE1) + " " + CRLF
	Else
		Return aRecs
	EndIf
	cOper := AllTrim(F21609Chr(aCampos, "P55_OPERAC"))
	If cOper == "3"
		cQuery += "AND TRIM(P55_OPERAC) = '3' " + CRLF
	Else
		cQuery += "AND TRIM(P55_OPERAC) <> '3' " + CRLF
	EndIf
	cQuery += "ORDER BY R_E_C_N_O_ DESC"

	cAlias := MPSysOpenQuery(cQuery)
	If !Empty(cAlias) .And. Select(cAlias) > 0
		While (cAlias)->(!Eof())
			xRec := (cAlias)->RECP55
			If ValType(xRec) == "C"
				xRec := Val(xRec)
			EndIf
			If ValType(xRec) == "N" .And. xRec > 0
				aAdd(aRecs, xRec)
			EndIf
			(cAlias)->(DbSkip())
		EndDo
		(cAlias)->(DbCloseArea())
	EndIf

Return aRecs

//-------------------------------------------------------------------
/*/{Protheus.doc} F21609Des
Passa as linhas ativas para P55_ATIVO = N.
Devolve P55_BLOQUE e P55_CHAVEA da maior delas.
Depois do RecLock, linha que ja nao esta S indica outra gravacao
concorrente: para e devolve lMudou.

@type static function
@author Pedro Henrique
@since 23/10/2026
@version 1.0.0
@param aAtivas, array, recnos ativos, do maior para o menor
@param cBloq, character, retorno do P55_BLOQUE da ativa anterior
@param cBco, character, retorno do P55_CHAVEA da ativa anterior
@param aDesat, array, retorno dos recnos passados para N
@param lMudou, logical, retorno .T. se a ativa mudou depois da consulta
@return logical, .T. se desativou todas
/*/
//-------------------------------------------------------------------
Static Function F21609Des(aAtivas, cBloq, cBco, aDesat, lMudou)
	Local lOk := .T.
	Local lHer := .F.
	Local bErro := NIL
	Local nI := 0

	cBloq := ""
	cBco := ""
	aDesat := {}
	lMudou := .F.
	bErro := ErrorBlock({|oErr| Break(oErr)})
	Begin Sequence
		For nI := 1 To Len(aAtivas)
			P55->(dbGoto(aAtivas[nI]))
			If P55->(Eof()) .Or. P55->(RecNo()) <> aAtivas[nI]
				lOk := .F.
				Exit
			EndIf
			If P55->(Deleted())
				Loop
			EndIf
			If !RecLock("P55", .F.)
				lOk := .F.
				Exit
			EndIf
			If AllTrim(F21609Get("P55_ATIVO")) <> "S"
				P55->(MsUnLock())
				lMudou := .T.
				lOk := .F.
				Exit
			EndIf
			If !lHer
				cBloq := F21609Get("P55_BLOQUE")
				cBco := F21609Get("P55_CHAVEA")
				lHer := .T.
			EndIf
			P55->P55_ATIVO := "N"
			P55->(MsUnLock())
			aAdd(aDesat, aAtivas[nI])
		Next nI
	Recover
		P55->(MsUnLock())
		lOk := .F.
	End Sequence
	ErrorBlock(bErro)

Return lOk

//-------------------------------------------------------------------
/*/{Protheus.doc} F21609Rea
Devolve P55_ATIVO = S as linhas desativadas numa gravacao que falhou.
Usado quando nao ha DisarmTransaction (transacao externa) ou antes
de nova tentativa.

@type static function
@author Pedro Henrique
@since 23/10/2026
@version 1.0.0
@param aDesat, array, recnos passados para N
@return nil
/*/
//-------------------------------------------------------------------
Static Function F21609Rea(aDesat)
	Local bErro := NIL
	Local nI := 0

	bErro := ErrorBlock({|oErr| Break(oErr)})
	Begin Sequence
		For nI := 1 To Len(aDesat)
			P55->(dbGoto(aDesat[nI]))
			If !P55->(Eof()) .And. RecLock("P55", .F.)
				P55->P55_ATIVO := "S"
				P55->(MsUnLock())
			EndIf
		Next nI
	Recover
		P55->(MsUnLock())
		F21609Log("Falha ao reativar registro anterior")
	End Sequence
	ErrorBlock(bErro)

Return NIL

//-------------------------------------------------------------------
/*/{Protheus.doc} F21609Ins
Inclui a linha nova da P55.

@type static function
@author Pedro Henrique
@since 23/10/2026
@version 1.0.0
@param aCampos, array, pares {campo, valor}
@param lHerda, logical, .T. grava cBloq e cBco herdados
@param cBloq, character, P55_BLOQUE herdado
@param cBco, character, P55_CHAVEA herdado
@param cAtivo, character, S, N ou vazio quando o campo nao existe
@return array, {logical gravou, numeric recno novo, character mensagem}
/*/
//-------------------------------------------------------------------
Static Function F21609Ins(aCampos, lHerda, cBloq, cBco, cAtivo)
	Local aRet := {.F., 0, "Falha de gravacao."}
	Local bErro := NIL
	Local oErr := NIL
	Local cCodUsr := ""
	Local lLock := .F.
	Local nI := 0

	cCodUsr := RetCodUsr()
	bErro := ErrorBlock({|oE| Break(oE)})
	Begin Sequence
		RecLock("P55", .T.)
		lLock := .T.
		F21609Put("P55_FILIAL", xFilial("P55"))
		F21609Put("P55_ID", FWUUIDV4())
		F21609Put("P55_CODUSR", cCodUsr)
		F21609Put("P55_NOMUSR", UsrRetName(cCodUsr))
		F21609Put("P55_DATA", Date())
		F21609Put("P55_HORA", Time())
		For nI := 1 To Len(aCampos)
			If ValType(aCampos[nI]) == "A" .And. Len(aCampos[nI]) >= 2 .And. ValType(aCampos[nI][2]) <> "U"
				F21609Put(aCampos[nI][1], aCampos[nI][2])
			EndIf
		Next nI
		If lHerda
			F21609Put("P55_BLOQUE", cBloq)
			F21609Put("P55_CHAVEA", cBco)
		EndIf
		If !Empty(cAtivo)
			F21609Put("P55_ATIVO", cAtivo)
		EndIf
		aRet[2] := P55->(RecNo())
		P55->(MsUnLock())
		lLock := .F.
		aRet[1] := .T.
		aRet[3] := "Registro gravado com sucesso."
	Recover Using oErr
		If lLock
			P55->(MsUnLock())
		EndIf
		aRet[1] := .F.
		aRet[2] := 0
		aRet[3] := "Falha de gravacao."
		If ValType(oErr) == "O"
			aRet[3] += " " + AllTrim(oErr:Description)
		EndIf
	End Sequence
	ErrorBlock(bErro)

Return aRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F21609Put
Grava campo na P55 somente se existir no dicionario.

@type static function
@author Pedro Henrique
@since 23/10/2026
@version 1.0.0
@param cCampo, character, nome do campo
@param xValor, variant, valor
@return nil
/*/
//-------------------------------------------------------------------
Static Function F21609Put(cCampo, xValor)
	Local nPos := 0

	nPos := P55->(FieldPos(cCampo))
	If nPos > 0
		P55->(FieldPut(nPos, xValor))
	EndIf
Return NIL

//-------------------------------------------------------------------
/*/{Protheus.doc} F21609Get
Le campo da linha posicionada da P55.

@type static function
@author Pedro Henrique
@since 23/10/2026
@version 1.0.0
@param cCampo, character, nome do campo
@return character, conteudo ou vazio se o campo nao existe
/*/
//-------------------------------------------------------------------
Static Function F21609Get(cCampo)
	Local xVal := ""
	Local nPos := 0

	nPos := P55->(FieldPos(cCampo))
	If nPos > 0
		xVal := P55->(FieldGet(nPos))
	EndIf

Return xVal

//-------------------------------------------------------------------
/*/{Protheus.doc} F21609Abr
Garante a area P55 aberta.

@type static function
@author Pedro Henrique
@since 23/10/2026
@version 1.0.0
@return logical, .T. se a area existe
/*/
//-------------------------------------------------------------------
Static Function F21609Abr()
	Local lOk := .F.

	If Select("P55") > 0
		Return .T.
	EndIf
	Begin Sequence
		ChkFile("P55")
		lOk := Select("P55") > 0
	Recover
		lOk := .F.
	End Sequence

Return lOk

//-------------------------------------------------------------------
/*/{Protheus.doc} F21609Log
Registra mensagem do gravador no console.

@type static function
@author Pedro Henrique
@since 23/10/2026
@version 1.0.0
@param cMsg, character, mensagem
@return nil
/*/
//-------------------------------------------------------------------
Static Function F21609Log(cMsg)
	ConOut("[F0121609] - " + cMsg + ": " + DToC(dDataBase) + " " + Time())
Return NIL
