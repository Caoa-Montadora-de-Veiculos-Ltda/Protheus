#INCLUDE "TOTVS.ch"
#INCLUDE 'FWBROWSE.CH'

/*
Autor: Renato B
Data: 15/01/2026
Descricao: Seleção do titulo que terá o saldo na compensaçaõ entre carteiras (FINA450)
eXECUTADO NO pe f450vldcrp
*/
User Function F0153201()
	Local aColuna	:= {}
	Local nSeq
	Local _aTmpFld	:= {}

	Local oTRB		:= Nil
	Local cTitulo	:= "Clique Duplo no Título desejado"

    Static oDlg

	Private _aDados	:= {}
	Private nCposTrb:= TRB->(FCount())

	DBSELECTAREA("TRB")
	TRB->(DBGOTOP())
	WHILE ! TRB->(EOF())
		If TRB->MARCA == cMarca
			_aTmpFld := {}
			For nSeq := 1 to nCposTrb
				Aadd( _aTmpFld, FIELDGET( nSeq) )
			Next
			Aadd( _aDados, _aTmpFld)
		Endif
		Reclock("TRB", .F.)
		TRB->(DBDELETE())
		TRB->(DBSKIP())
	ENDDO

	For nSeq := 1 to nCposTrb
		aadd(aColuna,{FIELD( nSeq)})
	Next

	DEFINE MSDIALOG oDLG TITLE cTitulo FROM 0,0 TO 400,1010 OF oMainWnd PIXEL

	oTRB := TWBrowse():New(000,000,000,000,, aColuna,{30,50,50,50,50,50},oDlg,,,,,,,,,,,,,,.T.,,,,,)
	oTRB:Align := CONTROL_ALIGN_ALLCLIENT
	oTRB:SetArray(_aDados)
	oTRB:bLDblClick  := {|| TRBInclui(oTRB:nAt) }
	oTRB:bLine := {|| { _aDados[oTRB:nAt][1],;
		_aDados[oTRB:nAt][2],;
		_aDados[oTRB:nAt][3],;
		_aDados[oTRB:nAt][4],;
		_aDados[oTRB:nAt][5],;
		_aDados[oTRB:nAt][6]}}

	ACTIVATE MSDIALOG oDLG CENTERED

Return Nil


/*
Autor: Renato B
Data: 15/01/2026
Descricao: Regrava a tabela temporária TRB, de acordo com a ordem selecionada
*/
Static Function TRBInclui( nPos)
	Local nTotLin := Len( _aDados)
	Local nLin := 1
	Local lExec := .F.

	While nLin <= nTotLin

		cKey := _aDados[ nLin][ 1]
		While nLin  <= nTotLin .and. cKey == _aDados[ nLin][ 1]
			If nPos <> nLin
				TRBRegistro(nLin)
			Else
				lExec := .T.
			Endif
			++nLin
		Enddo
		If lExec	// Inclui no final do tipo "R" ou "P"
			TRBRegistro(nPos)
			lExec := .F.
		Endif
	Enddo
	oDlg:End()

RETURN NIL

/*
Autor: Renato B
Data: 15/01/2026
Descricao: Grava o novo registro em TRB, de acordo com a ordem enviada no parâmetro nX
*/
Static Function TRBRegistro(nX)
	Local nY

	Reclock("TRB", .T.)
	For nY := 1 to nCposTrb
		TRB->(FieldPut( nY , _aDados[nX][ nY]))
	Next
	TRB->(MSUNLOCK())

RETURN NIL
