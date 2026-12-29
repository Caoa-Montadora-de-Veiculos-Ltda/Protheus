#Include 'protheus.ch'
#Include 'totvs.ch'


Static cRetSXB := Space(254) as character


/*/{Protheus.doc} MULTZB
Consutlta padrao multiplas escolhas Bloqueio de credito - MULTZB
@type function
@version 1.0
@author odair junior
@since 12/05/2026
/*/
User Function MULTZB()

	Local cTitulo	:= ""
	Local lRet		:= .T.
	Local cTabela	:= "ZB"
	Local aBox		:= {}
	Local nTam		:= TamSX3("E1_XBLQREC")[1]
	Local nX		:= 0
	Local mvPar
	Local MvParDef	:= ""
	Local aRetSX5	:= {}
	Local cRetCpo := ""

	If !IsBlind()
		aRetSX5 := FWGetSX5( cTabela, ,"pt-br")

		cTitulo := AllTrim('Bloqueio de Titulos - MULTZB')

		// Monta opcoes para selecao de acordo com os itens da tabela do SX5
		For nX := 1 to len(aRetSX5)
			AAdd( aBox, AllTrim( aRetSX5[nX][3] ) + " - " + Alltrim( aRetSX5[nX][4] ) )
			MvParDef+=Left(aRetSX5[nX][3],1)
		Next nX

		mvPar := {}

		If Len(aBox) > 0
			lRet := f_Opcoes(	@mvPar,;		// uVarRet
			cTitulo,;		// cTitulo
			@aBox,;			// aOpcoes
			@MvParDef,;		// cOpcoes
			,;				// nLin1
			,;				// nCol1
			.F.,;				// l1Elem
			nTam,; 			// nTam
			Len( aBox ),;	// nElemRet
			.T.,;				// lMultSelect
			.F.,;				// lComboBox
			Nil,;				// cCampo
			.F.,;				// lNotOrdena
			.F.,;				// NotPesq
			.T.,;			// ForceRetArr
			)				// F3

			If lRet
				For nX:=1 To Len(mvPar)
					If !Empty(mvPar[nX])
						cRetCpo+= Alltrim(mvPar[nX])+","
					EndIf
				Next 
				cRetCpo := SubStr(cRetCpo,1,Len(cRetCpo)-1) // Remove ultima virgula
				cRetSXB := cRetCpo
			else
				cRetSXB := ""
			EndIf

		EndIf

	Endif

	FwFreeArray(aBox)
	FwFreeArray(aRetSX5)

Return lRet

User Function RTMULTZB
Return cRetSXB
